--!nocheck
-- A whole pretend experience: the real lobby, match and story servers of tests/match/roblox.luau, several
-- at a time on one clock, sharing Roblox's stores and messages, with players who travel between them by the
-- game's own Travel code. One save goes from the first join to the end of the story.
--   local net = Net.new({ seed = 1 })
--   local who = net:person("Dana", { client = true })    client: their own machine runs too (one per server)
--   net:enter(who)          joins a lobby         net:quit(who)      closes the game
--   net:run(5)   net:till(60, function() return ... end)
--   net:ask(who, "buy", "skill:Quake")   a request, as their machine sends it; waits for the answer
--   net:save(who)           the live save where they are     net:stored(who)   what Roblox has kept
--   net:nextDay()           another day          net.slow = 5   seconds a store takes to answer
--   net:crash(place)        a server that dies at once, with nothing saved
local World = require("../match/roblox")
local Net = {}
Net.__index = Net
local PLACES = { [75213009679455] = "lobby", [106441035816891] = "match", [113162958013648] = "story" }
local MAIN = { lobby = { "server/lobby/Main.server", "client/lobby/Main.client" }, match = { "server/match/Main.server", "client/match/Main.client" }, story = { "server/story/Main.server", "client/story/Main.client" } }
Net.GAME = 10794475950 -- the private test version, whose numbers stand in content/Places

function Net.new(o)
	o = o or {}
	local self = setmetatable({
		t = 100, skipped = 0, slow = 0.1, fail = nil, saves = {}, maps = {}, topics = {}, places = {}, people = {}, errors = {}, warnings = {}, trips = {},
		story = not o.released, public = o.released, -- released: the public files, without the story, the Guardian Fights and the test version
		seed = o.seed or 1, frame = o.frame or 1 / 30, screen = o.screen, made = 0, opened = 0, missing = 0, refuse = nil, later = {},
	}, Net)
	return self
end
function Net.roll(self)
	self.seed = self.seed * 48271 % 2147483647
	return self.seed / 2147483647
end
-- The clock jumps, but nobody has been away for it: a save that is open stays as fresh as it was, or other
-- servers would take its owner for dead.
function Net.nextDay(self)
	self.skipped += 86400
	for _, s in self.saves do for _, v in s do
		if type(v) == "table" and type(v.MetaData) == "table" and v.MetaData.LastUpdate then v.MetaData.LastUpdate += 86400 end
	end end
end
function Net.at(self, seconds, fn) table.insert(self.later, { t = self.t + seconds, fn = fn }) end

---------------------------------------------------------------- What all servers share
local INFO = { GetUserIds = function() return {} end, GetMetadata = function() return {} end, Version = "1", CreatedTime = 0, UpdatedTime = 0 }
local function refuse(v) -- what Roblox will not store
	if type(v) == "number" then assert(v == v and math.abs(v) ~= math.huge, "not a storable number")
	elseif type(v) == "string" then assert(utf8.len(v), "not utf8")
	elseif type(v) == "table" then
		local n = 0
		for k, x in v do n += 1; refuse(k); refuse(x) end
		assert(#v == 0 or #v == n, "a mixed table")
	else assert(type(v) == "boolean", "cannot store a " .. type(v)) end
end
function Net.connect(self, w, service, _make, raw, signal, copy)
	local task = w.task
	local function trip(op, store, key)
		task.wait(self.slow * (0.5 + self:roll()))
		if self.fail and self.fail(op, store, key) then error("502: the store did not answer") end
	end
	local function store(name)
		self.saves[name] = self.saves[name] or {}
		local s = self.saves[name]
		return {
			GetAsync = function(_, k) trip("get", name, k); return copy(s[k]) end,
			UpdateAsync = function(_, k, fn)
				trip("update", name, k)
				local v = fn(copy(s[k]), INFO)
				if v == nil then return nil end
				refuse(v)
				s[k] = copy(v)
				return copy(v), INFO
			end,
			GetSortedAsync = function(_, up, most)
				trip("sorted", name, "")
				local list = {}
				for k, v in s do table.insert(list, { key = k, value = v }) end
				table.sort(list, function(a, b) return if up then a.value < b.value else a.value > b.value end)
				while #list > most do table.remove(list) end
				return { GetCurrentPage = function() return list end }
			end,
		}
	end
	service("DataStoreService", { GetDataStore = function(_, name) return store(name) end, GetOrderedDataStore = function(_, name) return store(name) end })
	local function map(name)
		self.maps[name] = self.maps[name] or {}
		local m = self.maps[name]
		local function read(k)
			local v = m[k]
			if v and v.dies <= self.t then m[k] = nil; v = nil end
			return v
		end
		local function put(k, v, keep, sort) refuse(v); m[k] = { value = copy(v), dies = self.t + keep, sort = sort } end
		local x = {}
		function x:GetAsync(k) task.wait(0.05); local v = read(k); return v and copy(v.value), v and v.sort end
		function x:SetAsync(k, v, keep, sort) task.wait(0.05); put(k, v, keep, sort) end
		function x:UpdateAsync(k, fn, keep)
			task.wait(0.05)
			local old = read(k)
			local v, sort = fn(old and copy(old.value), old and old.sort)
			if v ~= nil then put(k, v, keep, sort) end
			return v and copy(v), sort
		end
		function x:RemoveAsync(k) task.wait(0.05); m[k] = nil end
		function x:GetRangeAsync(way, most, _, upper)
			task.wait(0.05)
			local list = {}
			for k in table.clone(m) do local v = read(k); if v and (not upper or v.sort < upper.sortKey) then table.insert(list, { key = k, value = copy(v.value), sortKey = v.sort }) end end
			local down = way.Name == "Descending"
			table.sort(list, function(a, b) if a.sortKey == b.sortKey then return a.key < b.key end; return if down then a.sortKey > b.sortKey else a.sortKey < b.sortKey end)
			while #list > most do table.remove(list) end
			return list
		end
		return x
	end
	service("MemoryStoreService", { GetHashMap = function(_, n) return map("h:" .. n) end, GetSortedMap = function(_, n) return map("s:" .. n) end })
	service("MessagingService", {
		SubscribeAsync = function(_, topic, fn)
			task.wait(0.1)
			self.topics[topic] = self.topics[topic] or {}
			local sub = { fn = fn, w = w }
			table.insert(self.topics[topic], sub)
			return { Disconnect = function() sub.fn = nil end }
		end,
		PublishAsync = function(_, topic, data)
			local sent = copy(data)
			self:at(0.5, function() for _, s in self.topics[topic] or {} do if s.fn and not s.w.dead then s.w.task.spawn(s.fn, { Data = copy(sent) }) end end end)
		end,
	})
	service("AssetService", { GetGamePlacesAsync = function()
		task.wait(0.3)
		local page = {}
		for id, name in PLACES do table.insert(page, { Name = "Four Elements " .. name, PlaceId = id }) end
		return { IsFinished = true, GetCurrentPage = function() return page end }
	end })
	local failed = signal()
	w.refused = failed
	local tele = service("TeleportService", {
		TeleportAsync = function(_, id, list, options)
			local place = assert(PLACES[id], "no place " .. tostring(id))
			task.wait(0.2)
			if self.refuse then local why = self.refuse(place, list); if why then error(why) end end
			local own = raw(options)
			local data = own.own.data
			local key = own.props.ReservedServerId
			local back = own.props.ServerInstanceId
			local people = {}
			for _, p in list do table.insert(people, self:who(w, p)) end
			-- A server that has closed: Roblox shows the player an error and leaves them where they are.
			local open = back == nil
			for _, x in self.places do if x.job == back and not x.closing then open = true end end
			if not open then
				self.missing += 1
				local Results = w.server.env.Enum.TeleportResult
				self:at(0.5, function() for _, p in list do if p.Parent then failed:Fire(p, Results.GameEnded, "the server is gone") end end end)
				return
			end
			for _, who in people do
				who.moving = place
				local from = who.at
				local gone = 0.3 + self:roll()
				self:at(gone, function() if who.at == from then self:out(who) end end)
				-- Sometimes the new server sees them before the old one has said goodbye.
				self:at(gone + (if self.early then -0.2 else 0.5 + self:roll() * 2), function() if who.moving == place and not who.quit then self:enter(who, { place = place, key = key, job = back, data = data }) end end)
			end
		end,
	})
	raw(tele).signals.TeleportInitFailed = failed
end

---------------------------------------------------------------- Servers and people
function Net.open(self, kind, key)
	self.opened += 1
	local job = kind .. self.opened
	local w = World.new({ net = self, story = self.story, public = self.public, t = self.t, seed = 1 + math.floor(self:roll() * 1e6), frame = self.frame, screen = self.screen, place = { id = ({ lobby = 75213009679455, match = 106441035816891, story = 113162958013648 })[kind], game = Net.GAME, job = job, private = key or "" } })
	local place = { w = w, kind = kind, key = key, job = job, people = {}, since = self.t }
	table.insert(self.places, place)
	w.heard = function(p, remote, a, b)
		local who = self:who(w, p)
		if not who then return end
		if remote == "Profile" then who.view = a elseif remote == "Toast" then table.insert(who.toasts, a) end
		who.last[remote] = who.last[remote] or {}
		if type(a) == "string" then who.last[remote][a] = b end
		if self.heard then self.heard(who, remote, a, b) end
	end
	if self.prepare then self.prepare(place) end
	w.boot(MAIN[kind][1])
	return place
end
function Net.who(self, w, p)
	for _, who in self.people do if who.p == p and who.at and who.at.w == w then return who end end
	return nil
end
function Net.person(self, name, o)
	o = o or {}
	self.made += 1
	local who = { id = o.id or 1000 + self.made, name = name, client = o.client, toasts = {}, last = {}, places = {} }
	table.insert(self.people, who)
	return who
end
-- Into the server with this key or job, or any lobby; a new one opens when there is none.
function Net.enter(self, who, o)
	o = o or {}
	local kind = o.place or "lobby"
	if who.at then who.old = who.at; self:out(who, true) end
	local to = nil
	for _, x in self.places do
		if x.closing or x.kind ~= kind then continue end
		if o.key and x.key == o.key or o.job and x.job == o.job or not o.key and not o.job and kind == "lobby" then to = x end
	end
	if not to and o.job then return self:enter(who, { place = kind, data = o.data }) end
	to = to or self:open(kind, o.key)
	who.at, who.moving, who.quit, who.last, who.view = to, nil, false, {}, nil
	to.people[who], to.empty = true, nil
	table.insert(who.places, kind)
	local mine = who.client and not to.taken
	if mine then to.taken = true end
	who.hands = mine
	-- The body is known to this file before the server hears of it.
	local new = to.w.player(who.name, { id = who.id, follow = o.follow, ["local"] = mine, join = { TeleportData = o.data }, first = function(p) who.p = p end })
	who.p = new
	if kind == "lobby" then to.w.task.delay(0.5, function() if new.Parent then new:LoadCharacterWithHumanoidDescriptionAsync() end end) end
	if mine then to.w.join(MAIN[kind][2]) end
	return who
end
-- Roblox's own "Join" on a friend. A lobby lets them in; a battle or a chapter runs in a reserved server, so
-- Roblox opens an ordinary server of that place. net.closed: the places are closed to outsiders. quiet: Roblox does not tell the game whom they followed.
function Net.follow(self, who, friend, quiet)
	local at = friend.at
	if self.closed then return self:enter(who, { follow = if quiet then nil else friend.id }) end -- to the start place
	return self:enter(who, { place = at.kind, job = if at.kind == "lobby" then at.job else nil, follow = if quiet then nil else friend.id })
end
function Net.out(self, who, late)
	local at, p = who.at, who.p
	if not at then return end
	who.at, who.p = nil, nil
	at.people[who] = nil
	if next(at.people) == nil then at.empty = self.t end
	if late then at.empty = nil; self:at(0.4, function() if at.dead then return end; at.w.leave(p); if next(at.people) == nil then at.empty = self.t end end) else at.w.leave(p) end
end
function Net.quit(self, who) who.quit, who.moving = true, nil; self:out(who) end
local function gather(self, x)
	for _, e in x.w.errors do table.insert(self.errors, x.job .. ": " .. e) end
	for _, e in x.w.warnings do table.insert(self.warnings, x.job .. ": " .. e) end
	x.w.errors, x.w.warnings = {}, {}
end
local function remove(self, x)
	gather(self, x)
	x.dead, x.w.dead = true, true
	table.remove(self.places, table.find(self.places, x))
end
function Net.crash(self, x)
	for who in table.clone(x.people) do who.at, who.p, who.quit = nil, nil, true end
	remove(self, x)
end
-- Every server in step.
function Net.run(self, seconds, stop)
	local till = self.t + seconds
	while self.t < till - 1e-9 do
		self.t += self.frame
		for i = #self.later, 1, -1 do local e = self.later[i]; if e and e.t <= self.t then table.remove(self.later, i); e.fn() end end
		for _, x in table.clone(self.places) do
			x.w.run(self.t - x.w.t)
			if #x.w.errors > 0 or #x.w.warnings > 0 then gather(self, x) end
			if x.empty and not x.closing and self.t - x.empty > 3 then
				-- Roblox closes an empty server and gives it up to 30 seconds.
				x.closing = self.t
				for _, fn in x.w.closers or {} do x.w.task.spawn(fn) end
			end
			if x.closing and self.t - x.closing > 30 then remove(self, x) end
		end
		if stop and stop() then return true end
	end
	return stop == nil
end
function Net.till(self, seconds, stop) return stop() or self:run(seconds, stop) end
function Net.ask(self, who, name, ...)
	local at, p = who.at, who.p
	assert(at, who.name .. " is nowhere")
	local out, done = nil, false
	local a = table.pack(...)
	at.w.task.spawn(function()
		local fn = at.w.raw(at.w.services.ReplicatedStorage.Remotes.Action).own.OnServerInvoke
		out = fn(p, name, table.unpack(a, 1, a.n))
		done = true
	end)
	self:till(70, function() return done or at.dead end)
	return out
end
function Net.data(self, who) return who.at and who.at.w.server.load("server/common/Data") end
function Net.save(self, who) local D = self:data(who); return D and D.get(who.p) end
function Net.stored(self, who) local s = (self.saves.player_v3 or {})["p_" .. who.id]; return s and s.Data end
return Net
