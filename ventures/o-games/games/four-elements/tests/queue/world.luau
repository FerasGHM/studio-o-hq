--!strict
-- A small Roblox for the matchmaking tests: a clock that jumps, lobbies on separate servers, a shared
-- memory with delays and failures, and match servers that note who arrives.
local Desk = require("../../src/server/lobby/queue/Desk")
local Search = require("../../src/server/lobby/queue/Search")
local Open = require("../../src/server/common/Travel/Open")
local Modes = require("../../src/shared/content/Modes")
local Skills = require("../../src/shared/content/Skills")
local Moves = require("../../src/shared/rules/Moves")
local World = {}
World.__index = World
World.modes = table.clone(Modes.ById) :: any
World.modes.brawlBots, World.modes.brawlPadBots = Modes.Brawl.bots, Modes.Brawl.padBots
World.rules = Modes.Queue
World.spots = { { id = "quick" }, { id = "duel" }, { id = "duel2", mode = "duel" }, { id = "pc" }, { id = "2v2" }, { id = "3v3" }, { id = "brawl" }, { id = "brawl2", mode = "brawl" } }

function World.new(seed: number, options: { fail: number?, slow: number? }?)
	local o: any = options or {}
	local self = setmetatable({
		t = 1000, events = {} :: { any }, order = 0, rng = Random and (Random :: any).new(seed) or nil,
		maps = {} :: any, tickets = {} :: any, servers = {} :: any, lobbies = {} :: any,
		fail = o.fail or 0, slow = o.slow or 1, units = 0, ids = 0, travelFails = 0, down = false, travelTime = 0,
	}, World)
	if not self.rng then
		-- Outside Roblox: a small generator with the two calls the code uses.
		local state = seed * 7919 + 17
		local r: any = {}
		function r:NextNumber(a: number?, b: number?) state = (state * 1103515245 + 12345) % 2147483648; local v = (state // 8) / 268435456; return if a and b then a + v * (b - a) else v end
		function r:NextInteger(a: number, b: number) return a + math.min(b - a, math.floor(r:NextNumber() * (b - a + 1))) end
		self.rng = r
	end
	return self
end

---------------------------------------------------------------- Clock (a heap of sleeping threads)
local function push(self: any, t: number, co: any)
	self.order += 1
	local h, i = self.events, #self.events + 1
	h[i] = { t = t, n = self.order, co = co }
	while i > 1 do
		local up = i // 2
		if h[up].t < h[i].t or (h[up].t == h[i].t and h[up].n < h[i].n) then break end
		h[up], h[i] = h[i], h[up]
		i = up
	end
end
local function pop(self: any): any
	local h = self.events
	local top, last = h[1], table.remove(h)
	if #h > 0 then
		h[1] = last
		local i = 1
		while true do
			local c = i * 2
			if c > #h then break end
			if c < #h and (h[c + 1].t < h[c].t or (h[c + 1].t == h[c].t and h[c + 1].n < h[c].n)) then c += 1 end
			if h[i].t < h[c].t or (h[i].t == h[c].t and h[i].n < h[c].n) then break end
			h[i], h[c] = h[c], h[i]
			i = c
		end
	end
	return top
end
local function resume(co: any)
	local good, err = coroutine.resume(co)
	if not good then error(debug.traceback(co, tostring(err))) end
end
function World.spawn(_self: any, fn: () -> ()) resume(coroutine.create(fn)) end
function World.wait(self: any, s: number)
	push(self, self.t + s, coroutine.running())
	coroutine.yield()
end
function World.at(self: any, s: number, fn: () -> ()) push(self, self.t + s, coroutine.create(fn)) end
function World.run(self: any, seconds: number)
	local stop = self.t + seconds
	while self.events[1] and self.events[1].t <= stop do
		local e = pop(self)
		self.t = e.t
		resume(e.co)
	end
	self.t = stop
end

---------------------------------------------------------------- Shared memory: 40 to 160 ms a call, may fail
local function copy(v: any): any
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = copy(x) end
	return out
end
local function store(self: any): any
	local s = {}
	local function trip(units: number): boolean
		self.units += units
		self:wait(self.rng:NextNumber(0.02, 0.08) * self.slow)
		return not self.down and self.rng:NextNumber() >= self.fail
	end
	local function map(name: string): any
		self.maps[name] = self.maps[name] or {}
		return self.maps[name]
	end
	local function read(name: string, key: string): any
		local v = map(name)[key]
		if v and v.dies <= self.t then map(name)[key] = nil; v = nil end
		return v
	end
	local function back() self:wait(self.rng:NextNumber(0.02, 0.08) * self.slow) end
	function s.get(name, key)
		if not trip(1) then return false, "refused" end
		local v = read(name, key)
		local out = v and copy(v.value)
		back()
		return true, out
	end
	function s.put(name, key, value, keep, sort: number?)
		if not trip(1) then return false end
		map(name)[key] = { value = copy(value), dies = self.t + keep, sort = sort }
		if name == "tickets" then self.tickets[key] = copy(value) end
		back()
		-- Sometimes it was written although the answer got lost.
		return self.rng:NextNumber() >= self.fail / 2
	end
	function s.update(name, key, fn, keep)
		if not trip(2) then return false, "refused" end
		local v = read(name, key)
		local new, sort = fn(v and copy(v.value))
		if new ~= nil then map(name)[key] = { value = copy(new), dies = self.t + keep, sort = sort or (v and v.sort) } end
		back()
		return true, new
	end
	function s.remove(name, key)
		if not trip(1) then return false end
		map(name)[key] = nil
		back()
		return true
	end
	s.qget, s.qupdate, s.qremove = s.get, s.update, s.remove
	function s.qput(name, key, value, sort, keep) return s.put(name, key, value, keep, sort) end
	function s.qrange(name, most, below: number?)
		if not trip(0) then return false, "refused" end
		local list = {}
		for key in table.clone(map(name)) do
			local v = read(name, key)
			if v and (not below or v.sort < below) then table.insert(list, { key = key, value = copy(v.value), sortKey = v.sort }) end
		end
		table.sort(list, function(a, b)
			if a.sortKey ~= b.sortKey then return if below then a.sortKey > b.sortKey else a.sortKey < b.sortKey end
			return a.key < b.key
		end)
		while #list > most do table.remove(list) end
		self.units += math.max(1, #list)
		back()
		return true, list
	end
	return s
end

---------------------------------------------------------------- Players and lobbies
-- options: sets, skill, quick, fights, friends
function World.player(self: any, options: any?): any
	self.ids += 1
	local o = options or {}
	return {
		UserId = self.ids, DisplayName = "P" .. self.ids, lobby = nil, server = nil,
		sets = o.sets or 1, skill = o.skill or 3, quick = o.quick or 50, fights = o.fights or 60, pause = 0,
		heard = {} :: { any }, toasts = {} :: { string }, trips = 0,
	}
end
-- What a player was last told of this kind.
function World.last(p: any, kind: string): any
	for i = #p.heard, 1, -1 do if p.heard[i][1] == kind then return p.heard[i][2] end end
	return nil
end
function World.lobby(self: any): any
	local lobby: any = { players = {}, dead = false, logs = {} }
	local shared = store(self)
	local n = 0
	local name = "L" .. #self.lobbies + 1
	local function move(list: { any }, server: string): boolean
		self:wait(self.rng:NextNumber(0.1, 0.4))
		if self.travelFails > 0 and self.rng:NextNumber() < self.travelFails then return false end
		local s = self.servers[server] or { arrived = {}, opened = self.t }
		self.servers[server] = s
		for _, p in list do
			if lobby.players[p] and not lobby.dead then
				lobby.players[p] = nil
				p.trips += 1
				p.server, p.lobby = server, nil
				table.insert(s.arrived, p)
				lobby.desk:leave(p)
				if self.arrived then self.arrived(p, server) end
			end
		end
		return true
	end
	lobby.desk = Desk.new({
		now = function() return self.t end, wait = function(s) self:wait(s) end,
		spawn = function(fn) self:spawn(fn) end,
		id = function() n += 1; return name .. "-" .. n end,
		store = shared, number = function(_, usual) return usual end,
		present = function(p) return lobby.players[p] == true end,
		info = function(p) return if p.sets == 0 then nil else { sets = p.sets, quick = p.quick, fights = p.fights, pause = p.pause } end,
		skill = function(p) return p.skill end,
		friends = function(p, q) self:wait(0.1); return p.friends ~= nil and p.friends[q] == true end,
		open = function(mode) return self.closed ~= mode end,
		arena = function(_, id) return id == "PlazaRing" end,
		remember = function(p, mode) p.mode = mode end,
		send = function(list, ticket)
			n += 1
			local id = name .. "-s" .. n
			return shared.put("tickets", id, ticket, 900) and move(list, id)
		end,
		join = function(list, server) return move(list, server) end,
		tell = function(p, kind, info) table.insert(p.heard, { kind, info }) end,
		toast = function(p, key) table.insert(p.toasts, key) end,
		log = function(_, info) table.insert(lobby.logs, info) end,
		hold = Open.hold, taken = Open.taken, list = Open.list, keep = Open.KEEP,
	}, World.modes, World.rules, { Skills = Skills, Moves = Moves }, self.rng, World.spots)
	lobby.store = shared
	table.insert(self.lobbies, lobby)
	self:at(self.rng:NextNumber(0, 0.25), function() while not lobby.dead do lobby.desk:tick(); self:wait(0.25) end end)
	self:at(self.rng:NextNumber(0, Search.TICK), function() while not lobby.dead do lobby.desk:beat(); self:wait(Search.TICK) end end)
	return lobby
end
function World.enter(self: any, p: any, lobby: any)
	p.lobby, p.server = lobby, nil
	lobby.players[p] = true
	self:spawn(function() lobby.desk:joined(p) end)
end
-- The player closes the game.
function World.quit(_self: any, p: any)
	local lobby = p.lobby
	if not lobby then return end
	lobby.players[p] = nil
	p.lobby = nil
	lobby.desk:leave(p)
end
-- The whole lobby server crashes: nothing of it runs any more.
function World.crash(_self: any, lobby: any)
	lobby.dead = true
	for p in table.clone(lobby.players) do lobby.players[p] = nil; p.lobby = nil end
	lobby.desk.env.found = function() end
end
function World.play(self: any, p: any, mode: string) self:spawn(function() p.lobby.desk:play(p, mode) end) end
function World.ticketOf(self: any, p: any): any return p.server and self.tickets[p.server] end

-- Everything wrong with a ticket. people: user id -> player.
function World.problems(ticket: any, people: { [number]: any }): { string }
	local out = {}
	local function need(ok: boolean, what: string) if not ok then table.insert(out, what) end end
	local mode = World.modes[ticket.mode]
	local count, sums, seen = {}, {}, {}
	for _, s in ticket.seats do
		count[s.team] = (count[s.team] or 0) + 1
		need((s.userId ~= nil) ~= (s.botLevel ~= nil), "seat is a person or a bot")
		if s.userId then
			need(not seen[s.userId], "same person twice")
			seen[s.userId] = true
			sums[s.team] = (sums[s.team] or 0) + people[s.userId].sets
		elseif s.botLevel > 0 then
			need(s.botLevel >= 1 and s.botLevel <= 8 and s.botLevel % 1 == 0, "bot level")
			need(#s.kit.sets >= 1 and #s.kit.sets <= 2, "bot sets")
			for _, set in s.kit.sets do
				need(#set.skills >= 2 and #set.skills <= 3 and Skills.UltById[set.ult] ~= nil, "bot kit")
				for i, id in set.skills do need(Skills.ById[id] ~= nil and Skills.ById[id].element == set.lead and table.find(set.skills, id) == i, "bot skill") end
			end
			sums[s.team] = (sums[s.team] or 0) + #s.kit.sets
		end
	end
	if ticket.mode == "brawl" then
		need(#ticket.seats <= 12, "too many in a Brawl")
		for _, n in count do need(n == 1, "Brawl teams of one") end
	else
		need(count[1] == mode.size and count[2] == mode.size, "teams are not full")
	end
	if ticket.mode == "duel" and ticket.source == "quick" then need(sums[1] == sums[2], "Duel mixes set counts") end
	return out
end
return World
