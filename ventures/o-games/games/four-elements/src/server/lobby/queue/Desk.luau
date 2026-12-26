--!strict
-- Everything one lobby decides about getting its players into battles: Quick Match, the challenge
-- pads, parties and Versus PC. Pure: Roblox comes in through `env` (Queue.luau), so tests can run
-- hundreds of lobbies with players leaving at every step.
-- A player is in one place at a time: free, standing on a pad, searching, or travelling.
local Pads = require("./Pads")
local Pairing = require("./Pairing")
local Parties = require("./Parties")
local Search = require("./Search")
local Seats = require("./Seats")
local Desk = {}
Desk.__index = Desk
export type Who = any -- a Player; has UserId and DisplayName
export type Info = { sets: number, quick: number, fights: number, pause: number } -- quick: Quick Matches played; pause: seconds until allowed
export type Env = {
	now: () -> number, wait: (number) -> (), spawn: (() -> ()) -> (), id: () -> string, store: any,
	number: (string, number) -> number,
	present: (Who) -> boolean,
	info: (Who) -> Info?, -- nil before the first element is chosen
	skill: (Who, string) -> number, -- the hidden number for a mode
	friends: (Who, Who) -> boolean, -- may take a moment
	open: (string) -> boolean, -- is this mode switched on
	arena: (string, string) -> boolean, -- may this mode be played in this arena
	remember: (Who, string) -> (), -- the mode chosen last
	send: ({ Who }, any) -> boolean, -- a new server with this ticket
	join: ({ Who }, string) -> boolean, -- a server whose ticket is stored
	tell: (Who, string, any) -> (), -- Net.Queue
	toast: (Who, string, any?) -> (), -- one line of text
	log: (Who, any) -> (),
	hold: (any, { number }, number, number) -> any, taken: (any, number) -> number, list: (number) -> string, keep: number, -- Travel/Open
}
type Spot = { kind: string, key: string?, mode: string?, at: number }
type Rules = any

local GENTLE = 1 -- bot level for the first Quick Matches
local PARTY_BONUS = 0.25 -- skill added for each extra party member, who can plan together
local NOVICE = 15 -- fights; below this a pad shows the hint about Quick Match
local LEAST = 4 -- fighters in a Brawl from a spot; Trainees make up the number
local STUCK = 50 -- seconds of travelling after which a player is free again

-- spots: { id, mode? }, the battle spots of this lobby (shared/lobby/Layout.Pads).
function Desk.new(env: Env, modes: { [string]: any }, rules: Rules, content: any, rng: any, spots: { Pads.Spot })
	local self = setmetatable({
		env = env, modes = modes, rules = rules,
		pads = Pads.new(spots, modes), parties = Parties.new(env.id), seats = Seats.new(content, rng, env.now),
		spots = {} :: { [Who]: Spot }, quick = {} :: { [Who]: boolean }, -- quick: standing on the Quick Match pad
		searching = {} :: { [string]: { Who } }, search = nil :: any, watchers = {} :: { (any) -> () },
	}, Desk)
	self.search = Search.new({
		now = env.now, wait = env.wait, spawn = env.spawn, id = env.id, store = env.store, number = env.number,
		build = function(g) return self.seats:group(g) end,
		found = function(e, server, ticket) self:_found(e, server, ticket) end,
		failed = function(e) self:_free(self:_group(e.key), "travel") end,
	}, rules, modes)
	return self
end
export type Desk = typeof(Desk.new(nil :: any, nil :: any, nil, nil, nil, {}))

local function names(list: { Who }): { any }
	local out = {}
	for _, p in list do table.insert(out, { id = p.UserId, name = p.DisplayName }) end
	return out
end
local function ids(list: { Who }): { number }
	local out = {}
	for _, p in list do table.insert(out, p.UserId) end
	return out
end
-- The people of a search that has ended, and forget it.
function Desk._group(self: Desk, key: string): { Who }
	local list = self.searching[key] or {}
	self.searching[key] = nil
	return list
end
function Desk._free(self: Desk, list: { Who }, why: string?)
	for _, p in list do
		self.spots[p] = nil
		if why and self.env.present(p) then self.env.tell(p, "cancelled", { why = why }) end
	end
end
local function mean(self: Desk, list: { Who }, mode: string): number
	local n = 0
	for _, p in list do n += self.env.skill(p, mode) end
	return n / math.max(1, #list)
end
local function setsOf(self: Desk, p: Who): number
	local info = self.env.info(p)
	return if info then info.sets else 1
end
local function most(self: Desk, list: { Who }): number
	local n = 1
	for _, p in list do n = math.max(n, setsOf(self, p)) end
	return n
end
-- One group that goes together.
local function together(ticket: any, list: { Who })
	local party = {}
	if #list > 1 then for _, p in list do party[p.UserId] = 1 end end
	Seats.mark(ticket, party)
end
-- People who met on a pad: parties among them.
local function parties(self: Desk, ticket: any, list: { Who })
	local number: { [any]: number }, size, party, n = {}, {} :: { [any]: number }, {}, 0
	for _, p in list do
		local own = self.parties.of[p]
		if own then size[own] = (size[own] or 0) + 1 end
	end
	for _, p in list do
		local own = self.parties.of[p]
		if own and size[own] > 1 then
			if not number[own] then n += 1; number[own] = n end
			party[p.UserId] = number[own]
		end
	end
	Seats.mark(ticket, party)
end
-- Sends people to a new server, or to `server` when its ticket is stored already.
function Desk._go(self: Desk, all: { Who }, mode: string, ticket: any?, server: string?): boolean
	local list = {}
	for _, p in all do if self.env.present(p) then table.insert(list, p) end end
	if #list == 0 then return false end
	for _, p in list do
		self.spots[p] = { kind = "travel", at = self.env.now() }
		self.env.tell(p, "found", { mode = mode })
	end
	local good = if server then self.env.join(list, server) else self.env.send(list, ticket)
	if not good then
		for _, p in list do if self.spots[p] and self.spots[p].kind == "travel" then self:_free({ p }, "travel") end end
	end
	return good
end

---------------------------------------------------------------- Quick Match
function Desk._found(self: Desk, e: Pairing.Entry, server: string, ticket: any)
	local list = self:_group(e.key)
	for _, p in list do
		self.env.log(p, { mode = e.mode, seconds = math.max(0, math.floor(self.env.now() - e.at + 0.5)) })
		self.spots[p] = { kind = "travel", at = self.env.now() }
	end
	self.env.spawn(function() self:_go(list, e.mode, ticket, server) end)
end
function Desk._seek(self: Desk, list: { Who }, mode: string, at: number)
	local people, new = {}, false
	for _, p in list do
		local info = self.env.info(p)
		if info and info.quick < self.rules.newcomer then new = true end
		table.insert(people, { id = p.UserId, sets = setsOf(self, p) })
	end
	local e: any = {
		key = self.env.id(), mode = mode, people = people, sets = most(self, list),
		skill = mean(self, list, mode) + PARTY_BONUS * (#list - 1), new = new, at = at,
	}
	e.bucket = self.search:bucket(e)
	self.searching[e.key] = table.clone(list)
	for _, p in list do self.spots[p] = { kind = "search", key = e.key, mode = mode, at = at } end
	self.search:add(e)
	self:_searching(list, mode, at)
end
function Desk._searching(self: Desk, list: { Who }, mode: string, at: number)
	for _, p in list do self.env.tell(p, "searching", { mode = mode, since = at, players = names(list) }) end
end
-- Their first Quick Matches: gentle Trainees, nobody else.
function Desk._gentle(self: Desk, list: { Who }, mode: string)
	local ticket
	if mode == "brawl" then
		ticket = self.seats:brawl("quick", ids(list), self.modes.brawlBots - #list, most(self, list), GENTLE)
	else
		local size, sums = self.modes[mode].size, 0
		for _, p in list do sums += setsOf(self, p) end
		local bots = Pairing.botSets({ sums, 0 }, { size - #list, size }, most(self, list) > 1)
		ticket = self.seats:teams(mode, "quick", { ids(list), {} }, bots, GENTLE)
	end
	together(ticket, list)
	self:_go(list, mode, ticket)
end
-- The fullest open Brawl server with room for everyone, or a new one.
function Desk._brawl(self: Desk, list: { Who })
	local env, sets = self.env, most(self, list)
	local queue, places, who = env.list(sets), self.modes.brawl.teams, ids(list)
	local read, lines = env.store.qrange(queue, 5, places - #list + 0.5)
	if read then
		for _, line in lines do
			local good, kept = env.store.qupdate(queue, line.key, function(old)
				local new = old and env.hold(old, who, places, env.now())
				if not new then return nil end
				return new, env.taken(new, env.now())
			end, env.keep)
			if good and kept then self:_go(list, "brawl", nil, line.key); return end
		end
	end
	local id = env.id()
	local level = math.clamp(math.round(mean(self, list, "brawl")), 1, 8)
	local ticket = self.seats:brawl("quick", who, 0, sets, level, sets)
	together(ticket, list)
	if not env.store.put("tickets", id, ticket, 900) then self:_free(list, "travel"); return end
	local line = env.hold({ n = 0, held = {} }, who, places, env.now())
	if self:_go(list, "brawl", nil, id) then env.store.qput(queue, id, line, #who, env.keep) end
end

-- Play. The whole party goes, or the friends standing together on the Quick Match pad.
function Desk.play(self: Desk, p: Who, mode: string): boolean
	local env, now = self.env, self.env.now()
	local m = self.modes[mode]
	if not m or mode == "pc" or not env.info(p) then return false end
	if not env.open(mode) then env.toast(p, "queue.closed"); return false end
	local spot = self.spots[p]
	if spot and spot.kind == "travel" then return false end
	if spot and spot.kind == "search" then
		if spot.mode == mode then return true end
		if not self:cancel(p) then return false end
		if not env.present(p) or self.spots[p] then return false end
	end
	local cap = math.min(if mode == "brawl" then self.rules.party else m.size, self.rules.party)
	local list = self.parties:members(p)
	if #list > cap then env.toast(p, if mode == "duel" then "queue.duelparty" else "queue.toobig", { max = cap }); return false end
	if #list == 1 and self.quick[p] and cap > 1 then
		for q in table.clone(self.quick) do
			if q ~= p and #list < cap and not self.spots[q] and #self.parties:members(q) == 1 and env.friends(p, q) then table.insert(list, q) end
		end
		-- Asking Roblox takes a moment; someone may have gone.
		if not env.present(p) or (self.spots[p] and self.spots[p].kind ~= "pad") then return false end
		for i = #list, 2, -1 do
			local q = list[i]
			if not self.quick[q] or self.spots[q] or not env.info(q) or (env.info(q) :: Info).pause > 0 then table.remove(list, i) end
		end
	end
	local gentle = false
	for _, q in list do
		local info = env.info(q)
		if not info or (q ~= p and self.spots[q]) then env.toast(p, "queue.busy", { name = q.DisplayName }); return false end
		if info.pause > 0 then
			env.toast(p, if q == p then "queue.paused" else "queue.partypaused", { name = q.DisplayName, minutes = math.ceil(info.pause / 60) })
			return false
		end
		if info.quick < self.rules.gentle then gentle = true end
	end
	if self.pads:step(p, now) then env.tell(p, "pad", { on = false }) end
	env.remember(p, mode)
	if not gentle and mode ~= "brawl" then self:_seek(list, mode, now); return true end
	for _, q in list do self.spots[q] = { kind = "travel", at = now } end
	env.spawn(function() if gentle then self:_gentle(list, mode) else self:_brawl(list) end end)
	return true
end
-- Ends the search for the whole party. False when a match has just been found.
function Desk.cancel(self: Desk, p: Who, why: string?): boolean
	local spot = self.spots[p]
	if not spot then return true end
	if spot.kind ~= "search" then return false end
	if not self.search:cancel(spot.key) then
		-- Someone in the party left meanwhile and the others search on under a new number.
		local new = self.spots[p]
		return if new and new.kind == "search" and new.key ~= spot.key then self:cancel(p, why) else new == nil
	end
	self:_free(self:_group(spot.key :: string), why or "player")
	return true
end

---------------------------------------------------------------- Versus PC
function Desk.pc(self: Desk, p: Who, level: number, arena: string?): boolean
	local env = self.env
	if not env.info(p) or (arena and not env.arena("pc", arena)) then return false end
	if not env.open("pc") then env.toast(p, "queue.closed"); return false end
	local spot = self.spots[p]
	if spot and spot.kind == "search" then env.toast(p, "queue.searching") end
	if spot and spot.kind ~= "pad" then return false end
	if self.pads:step(p, env.now()) then env.tell(p, "pad", { on = false }) end
	local sets = setsOf(self, p)
	local ticket = self.seats:teams("pc", "pc", { { p.UserId }, {} }, { {}, { sets } }, level, arena)
	self.spots[p] = { kind = "travel", at = env.now() }
	return self:_go({ p }, "pc", ticket)
end

---------------------------------------------------------------- Pads
function Desk.stand(self: Desk, p: Who, pad: string, side: number): boolean
	local env, info = self.env, self.env.info(p)
	if not info then return false end
	if pad == "quick" then self.quick[p] = true; return true end
	local spot = self.spots[p]
	if spot then
		if spot.kind == "search" then env.toast(p, "queue.searching") end
		return false
	end
	local known = self.pads.pads[pad]
	if not known then return false end
	if not env.open(known.mode) then env.toast(p, "queue.closed"); return false end
	if not self.pads:stand(p, pad, side, env.now()) then env.toast(p, "queue.full"); return false end
	self.spots[p] = { kind = "pad", mode = known.mode, at = env.now() }
	if info.fights < NOVICE then env.toast(p, "queue.nomatching") end
	self:_show()
	return true
end
function Desk.step(self: Desk, p: Who)
	self.quick[p] = nil
	if not self.pads:step(p, self.env.now()) then return end
	self.spots[p] = nil
	if self.env.present(p) then self.env.tell(p, "pad", { on = false }) end
	self:_show()
end
-- The two buttons: START NOW ("fill": empty places get Trainees) and Quick Match.
function Desk.answer(self: Desk, p: Who, what: string): boolean
	local pad = self.pads.on[p] :: any
	if not pad then return false end
	if what == "quick" then
		local good = self:play(p, pad.mode)
		self:_show()
		return good
	end
	return self.pads:press(p)
end
function Desk.state(self: Desk, id: string): any
	local pad = self.pads.pads[id]
	local all, sets = Pads.standing(pad), {}
	for _, p in all do sets[tostring(p.UserId)] = setsOf(self, p) end
	return {
		pad = id, mode = pad.mode, places = pad.places, sides = { ids(pad.sides[1]), ids(pad.sides[2]) }, sets = sets, ends = pad.ends,
		count = #all, most = Pads.most(pad), need = self.pads:need(pad), ready = Pads.ready(pad),
	}
end
function Desk.states(self: Desk): { any }
	local out = {}
	for id in self.pads.pads do table.insert(out, self:state(id)) end
	return out
end
-- Tells the lobby and the people standing there about every pad that changed.
function Desk._show(self: Desk)
	for id in self.pads.changed do
		self.pads.changed[id] = nil
		local state = self:state(id)
		for _, fn in self.watchers do self.env.spawn(function() fn(state) end) end
		for _, p in Pads.standing(self.pads.pads[id]) do
			local mine = table.clone(state)
			mine.on, mine.offer, mine.pressed = true, true, self.pads.pads[id].pressed[p] == true
			self.env.tell(p, "pad", mine)
		end
	end
end
function Desk._begin(self: Desk, s: Pads.Start)
	local all = table.clone(s.sides[1])
	table.move(s.sides[2], 1, #s.sides[2], #all + 1, all)
	local level = math.clamp(math.round(mean(self, all, s.mode)), 1, 8)
	local ticket
	if s.mode == "brawl" then
		ticket = self.seats:brawl("pad", ids(all), math.max(0, LEAST - #all), most(self, all), level)
	else
		local sums, bots = { 0, 0 }, { 0, 0 }
		for side = 1, 2 do
			for _, p in s.sides[side] do sums[side] += setsOf(self, p) end
			bots[side] = self.modes[s.mode].size - #s.sides[side]
		end
		ticket = self.seats:teams(s.mode, "pad", { ids(s.sides[1]), ids(s.sides[2]) }, Pairing.botSets(sums, bots, most(self, all) > 1), level)
	end
	parties(self, ticket, all)
	for _, p in all do self.spots[p] = { kind = "travel", at = self.env.now() } end
	self.env.spawn(function() self:_go(all, s.mode, ticket) end)
end

---------------------------------------------------------------- Parties
local function show(self: Desk, list: { Who })
	for _, p in list do
		self.env.tell(p, "party", { members = names(if #list > 1 then list else {}) })
	end
end
function Desk.party(self: Desk, p: Who, what: string, other: Who?): boolean
	local env = self.env
	local spot = self.spots[p]
	if what == "invite" then
		if not other or not env.present(other) or not env.info(p) or not self.parties:invite(p, other, env.now()) then return false end
		env.tell(other, "party", { members = names(if self.parties.of[other] then self.parties:members(other) else {}), from = { id = p.UserId, name = p.DisplayName } })
		return true
	end
	if spot and spot.kind == "travel" then return false end
	if what == "accept" then
		if not other or not self.parties:invited(p, other, env.now()) then return false end
		-- Both searches end, because they were made for other groups.
		for _, q in { p, other } do
			local s = self.spots[q]
			if s and s.kind == "travel" then return false end
			if s and s.kind == "search" and not self:cancel(q, "party") then return false end
		end
		if not env.present(p) or not env.present(other) or not self.parties:invited(p, other, env.now()) then return false end
		local rest = self.parties:members(p)
		local party = self.parties:join(p, other)
		table.remove(rest, table.find(rest, p) :: number)
		show(self, rest)
		show(self, party.members)
		for _, q in table.clone(party.members) do env.spawn(function() env.store.put("parties", tostring(q.UserId), party.id, 3600) end) end
		return true
	end
	if #self.parties:members(p) < 2 then return false end
	if spot and spot.kind == "search" and not self:cancel(p, "party") then return false end
	show(self, self.parties:quit(p))
	show(self, { p })
	env.spawn(function() env.store.remove("parties", tostring(p.UserId)) end)
	return true
end

---------------------------------------------------------------- Coming and going
-- Back from a match: into the party they left with, if it still has people here.
function Desk.joined(self: Desk, p: Who)
	local good, id = self.env.store.get("parties", tostring(p.UserId))
	if not good or type(id) ~= "string" or not self.env.present(p) then return end
	local party = self.parties:back(p, id)
	if party and #party.members > 1 then show(self, party.members) end
end
-- Takes a player out of whatever they are in. The others of a search go on searching without them.
local function pull(self: Desk, p: Who)
	local spot = self.spots[p]
	self.quick[p], self.spots[p] = nil, nil
	if not spot then return end
	if spot.kind == "pad" then
		self.pads:step(p, self.env.now())
		self:_show()
	elseif spot.kind == "search" then
		self.search:drop(spot.key)
		local rest = self:_group(spot.key :: string)
		local i = table.find(rest, p)
		if i then table.remove(rest, i) end
		if #rest > 0 then self:_seek(rest, spot.mode :: string, spot.at) end
	end
end
-- Another part of the game (a story chapter, a Guardian Fight) is moving this player.
function Desk.moving(self: Desk, p: Who)
	local spot = self.spots[p]
	if spot and spot.kind == "travel" then return end
	pull(self, p)
	self.spots[p] = { kind = "travel", at = self.env.now() }
end
function Desk.failed(self: Desk, p: Who)
	local spot = self.spots[p]
	if spot and spot.kind == "travel" then self:_free({ p }, "travel") end
end
function Desk.leave(self: Desk, p: Who)
	pull(self, p)
	local rest = self.parties:forget(p)
	if #rest > 0 then show(self, rest) end
end
-- Call a few times a second.
function Desk.tick(self: Desk)
	local now = self.env.now()
	for _, s in self.pads:tick(now) do self:_begin(s) end
	self:_show()
	for p, spot in self.spots do if spot.kind == "travel" and now - spot.at > STUCK then self:_free({ p }, "travel") end end
end
function Desk.beat(self: Desk) self.search:beat() end
return Desk
