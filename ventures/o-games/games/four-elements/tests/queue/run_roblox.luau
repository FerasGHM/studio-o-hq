--!strict
-- Runs the two files that talk to Roblox, Queue and Travel, as they are, against stand-ins for the
-- Roblox services: the calls they make, with which options, and what they do when Roblox refuses.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local task = require("@lune/task")
local C = require("../lib/check")

local function signal(): any
	local s: any = { list = {} }
	function s:Connect(fn: any) table.insert(self.list, fn) end
	function s:Fire(...: any) for _, fn in self.list do task.spawn(fn, ...) end end
	return s
end
local places = { lobby = 11, match = 22, story = 33 }

-- One server. `memory` is shared between servers.
local function server(memory: any, private: string): any
	local s: any = { teleports = {}, sent = {}, invoke = nil, refuse = 0, saves = {}, warned = {} }
	local players: any = { MaxPlayers = 30, PlayerRemoving = signal(), PlayerAdded = signal(), list = {} }
	function players:GetPlayers() return table.clone(self.list) end
	function players:GetPlayerByUserId(id: number) for _, p in self.list do if p.UserId == id then return p end end return nil end
	local function map(name: string): any
		memory[name] = memory[name] or {}
		local m: any = {}
		function m:GetAsync(key) local v = memory[name][key]; return v and v.value, v and v.sort end
		function m:SetAsync(key, value, keep, sort) assert(type(key) == "string" and #key <= 128 and keep > 0); memory[name][key] = { value = value, sort = sort } end
		function m:UpdateAsync(key, fn, keep)
			assert(keep > 0)
			local v = memory[name][key]
			local new, sort = fn(v and v.value, v and v.sort)
			if new == nil then return nil end
			memory[name][key] = { value = new, sort = sort }
			return new, sort
		end
		function m:RemoveAsync(key) memory[name][key] = nil end
		function m:GetRangeAsync(direction, most, _low, high)
			local list = {}
			for k, v in memory[name] do if not high or v.sort < high.sortKey then table.insert(list, { key = k, value = v.value, sortKey = v.sort }) end end
			table.sort(list, function(a, b) return if direction == "Descending" then a.sortKey > b.sortKey else a.sortKey < b.sortKey end)
			assert(#list <= most)
			return list
		end
		return m
	end
	local teleport: any = { TeleportInitFailed = signal() }
	function teleport:TeleportAsync(place, list, options)
		if s.refuse > 0 then s.refuse -= 1; error("Roblox refused") end
		table.insert(s.teleports, { place = place, players = table.clone(list), options = options })
	end
	local services: any = {
		Players = players, TeleportService = teleport,
		MemoryStoreService = { GetHashMap = function(_, name) return map(name) end, GetSortedMap = function(_, name) return map(name) end },
		HttpService = { GenerateGUID = function() memory.guid = (memory.guid or 0) + 1; return "guid-" .. memory.guid end },
	}
	local game: any = { JobId = "job-" .. private, PrivateServerId = private, PrivateServerOwnerId = 0, GameId = 1 }
	function game:BindToClose(fn) s.close = fn end
	function game:GetService(name: string) return assert(services[name], name) end

	-- Modules by path, with stand-ins for those that need more of Roblox than this test is about.
	local loaded: any = {}
	local stubs: any = {
		["src/shared/api/Net"] = setmetatable({}, { __index = function(_, name)
			return { FireClient = function(_, p, ...) table.insert(s.sent, { name = name, to = p, args = { ... } }) end, OnServerEvent = signal() }
		end }),
		["src/shared/content/Places"] = { of = function() return places end },
		["src/server/common/Data"] = {
			get = function(p) return p.save end, save = function(p) table.insert(s.saves, p) end,
			change = function(p, fn) return fn(p.save) end,
		},
		["src/server/common/Actions"] = { on = function(name, fn) s.actions[name] = fn end },
	}
	s.actions = {}
	local node
	local function path(n: any): string return rawget(n, "path") end
	node = function(at: string): any
		return setmetatable({ path = at }, { __index = function(_, name)
			if name == "Parent" then return node((string.gsub(at, "/[^/]+$", ""))) end
			return node(at .. "/" .. name)
		end })
	end
	services.ReplicatedStorage = { Shared = node("src/shared") }
	local env: any
	local function load(at: string): any
		if stubs[at] then return stubs[at] end
		if loaded[at] then return loaded[at] end
		local file = if fs.isFile(at .. ".luau") then at .. ".luau" else at .. "/init.luau"
		local scope = table.clone(env)
		scope.script = node(at)
		scope.require = function(want: any)
			if type(want) ~= "string" then return load(path(want)) end
			local to = string.gsub(at, "/[^/]+$", "")
			for _, part in string.split(want, "/") do
				if part == ".." then to = string.gsub(to, "/[^/]+$", "") elseif part ~= "." then to ..= "/" .. part end
			end
			return load(to)
		end
		loaded[at] = luau.load(fs.readFile(file), { debugName = file, environment = scope :: any, injectGlobals = true })()
		return loaded[at]
	end
	local results: any = {}
	for _, n in { "Failure", "GameFull", "GameEnded", "Flooded", "Unauthorized", "IsTeleporting" } do results[n] = { Name = n } end
	env = {
		game = game, task = { spawn = task.spawn, delay = function(t, fn) return task.delay(t / 50, fn) end, wait = function(t: number?) return task.wait((t or 0) / 50) end },
		workspace = { GetServerTimeNow = function() return 1e9 + os.clock() * 50 end }, Players = players,
		Instance = { new = function(class) local o: any = { ClassName = class }; function o:SetTeleportData(d) self.data = d end; return o end },
		Random = { new = function() local r: any = {}; function r:NextInteger(a, b) return math.random(a, b) end; function r:NextNumber() return math.random() end; return r end },
		Enum = { TeleportResult = results, SortDirection = { Ascending = "Ascending", Descending = "Descending" } },
		warn = function(...) table.insert(s.warned, table.concat({ tostring(...) }, " ")) end,
	}
	s.load, s.players, s.results, s.teleport, s.game = load, players, results, teleport, game
	function s.join(id: number, sets: number?, back: string?): any
		local list = {}
		for i = 1, sets or 1 do list[i] = {} end
		local p: any = { UserId = id, DisplayName = "P" .. id, FollowUserId = 0, Parent = players, save = { slots = 2, sets = list, stats = { quick = 20 }, fights = 40, quits = {}, skill = { duel = 3 }, settings = {} } }
		function p:GetJoinData() return { TeleportData = if back then { back = back } else nil } end
		function p:IsFriendsWithAsync() return true end
		table.insert(players.list, p)
		return p
	end
	function s.gone(p: any)
		table.remove(players.list, table.find(players.list, p) :: number)
		players.PlayerRemoving:Fire(p)
		p.Parent = nil
	end
	return s
end
local function heard(s: any, p: any, kind: string): any
	for i = #s.sent, 1, -1 do local m = s.sent[i]; if m.to == p and m.args[1] == kind then return m.args[2] end end
	return nil
end
local function until_(fn: () -> any): boolean
	local from = os.clock()
	while os.clock() - from < 3 do if fn() then return true end; task.wait(0.01) end
	return false
end

-- Two lobbies share one memory; time runs 50 times faster.
local memory: any = {}
local a, b = server(memory, ""), server(memory, "")
a.game.JobId, b.game.JobId = "lobby-a", "lobby-b"
local qa, qb = a.load("src/server/lobby/queue/Queue"), b.load("src/server/lobby/queue/Queue")
qa.start(); qb.start()
local p, q = a.join(101), b.join(102)
C.that("every request of this stream is answered", a.actions.play and a.actions.cancel and a.actions.pad and a.actions.pc and a.actions.party and true)
C.that("play is accepted and remembered", a.actions.play(p, "duel") == true and p.save.settings.mode == "duel")
b.actions.play(q, "duel")
until_(function() return a.teleports[1] and b.teleports[1] end)
local ta, tb = a.teleports[1], b.teleports[1]
C.that("both lobbies send their player to the same reserved server in the Match place", ta and tb and ta.place == 22 and ta.options.ReservedServerId ~= nil and ta.options.ReservedServerId == tb.options.ReservedServerId)
C.that("saved before leaving, and the way back is noted", a.saves[1] == p and ta.options.data.back == "lobby-a" and tb.options.data.back == "lobby-b")
C.that("no second teleport option is set", ta.options.ServerInstanceId == nil and ta.options.ReservedServerAccessCode == nil)
local id = ta.options.ReservedServerId
do
	local match = server(memory, id)
	local Travel = match.load("src/server/common/Travel")
	local t = Travel.ticket()
	C.that("the match server finds its ticket", t ~= nil and t.mode == "duel" and #t.seats == 2 and t.source == "quick")
	local x, y, z = match.join(101, 1, "lobby-a"), match.join(102, 1, "lobby-b"), match.join(103, 1, "lobby-a")
	C.that("both lobbies are empty now, so neither is listed", next(memory.lobbies or {}) == nil)
	memory.lobbies = { ["lobby-a"] = { value = 20 }, ["lobby-b"] = { value = 20 } } -- others have come since
	C.that("home: everyone to their own lobby, those from one lobby together", Travel.home({ x, y, z }) == true and #match.teleports == 2)
	local sizes = {}
	for _, h in match.teleports do sizes[h.options.ServerInstanceId] = #h.players; if h.place ~= 11 then sizes.wrong = true end end
	C.that("home: the right lobbies", sizes["lobby-a"] == 2 and sizes["lobby-b"] == 1 and not sizes.wrong)
	match.teleport.TeleportInitFailed:Fire(x, match.results.GameEnded, "gone"); match.teleport.TeleportInitFailed:Fire(z, match.results.GameEnded, "gone")
	until_(function() return #match.teleports == 3 end)
	local again = match.teleports[3]
	C.that("their lobby closed at the last moment: together to another one", again ~= nil and #again.players == 2 and again.options.ServerInstanceId == nil and again.place == 11)
	-- Which lobbies are asked for: only open ones with places left.
	local function home(line: any, from: { string }): { any }
		local m = server(memory, id)
		local list = {}
		for i, back in from do table.insert(list, m.join(200 + i, 1, back)) end
		memory.lobbies["lobby-x"] = line
		m.load("src/server/common/Travel").home(list)
		return m.teleports
	end
	local h = home(nil, { "lobby-x", "lobby-x", "lobby-y" })
	C.that("closed lobbies are never asked for; their players go on together", #h == 1 and #h[1].players == 3 and h[1].options.ServerInstanceId == nil and h[1].place == 11)
	h = home({ value = 4 }, { "lobby-x", "lobby-x" })
	C.that("an open lobby takes both back", #h == 1 and h[1].options.ServerInstanceId == "lobby-x")
	h = home({ value = 3 }, { "lobby-x", "lobby-x" })
	C.that("a nearly full one is not asked for", #h == 1 and #h[1].players == 2 and h[1].options.ServerInstanceId == nil)
	memory.lobbies["lobby-x"] = nil
end
-- Roblox refuses
do
	local failed = {}
	a.load("src/server/common/Travel").onFailed(function(x) table.insert(failed, x) end)
	a.gone(p); qa.leave(p)
	local r = a.join(104)
	a.refuse = 2
	a.actions.pc(r, 4)
	C.that("two refusals: the third try works", #a.teleports == 2 and heard(a, r, "found").mode == "pc")
	for _ = 1, 4 do
		local n = #a.teleports
		a.teleport.TeleportInitFailed:Fire(r, a.results.Failure, "no")
		until_(function() return #a.teleports > n end)
	end
	C.that("refused later: tried again to the same server", #a.teleports == 6 and a.teleports[6].options.ReservedServerId == a.teleports[2].options.ReservedServerId)
	a.teleport.TeleportInitFailed:Fire(r, a.results.Failure, "no")
	until_(function() return heard(a, r, "cancelled") end)
	C.that("then it gives up, tells the player, and they are free", failed[1] == r and heard(a, r, "cancelled").why == "travel" and qa.stand(r, "duel", 1) == true)
	local seen: any, unknown = nil, 0
	for _, x in qa.pads() do
		if x.pad == "duel" then seen = x end
		if not table.find({ "duel", "2v2", "3v3", "brawl" }, x.mode) then unknown += 1 end
	end
	C.that("every battle spot of the lobby's layout is there", unknown == 0 and #qa.pads() == #a.load("src/shared/lobby/Layout").Pads)
	C.that("the lobby can read the pads", seen.pad == "duel" and seen.sides[1][1] == 104 and seen.sets["104"] == 1)
	qa.step(r)
	a.refuse = 3
	a.actions.pc(r, 4)
	C.that("refused outright: free again", heard(a, r, "cancelled") ~= nil and qa.stand(r, "duel", 1) == true)
	qa.step(r)
end
do -- A place that does not exist yet
	places.match = 0
	local r = b.join(105)
	b.actions.pc(r, 1)
	C.that("no Match place yet: refused politely", heard(b, r, "cancelled").why == "travel" and #b.teleports == 1)
	places.match = 22
end
do -- Party across the two real files, then a story gate moves one of them
	local r, t = b.join(106), b.join(107)
	b.actions.party(r, "invite", 107); b.actions.party(t, "accept", 106)
	C.that("party for the gates", #qb.party(r) == 2 and table.find(qb.party(r), t) ~= nil)
	until_(function() return memory.parties and memory.parties["107"] end)
	local Travel = b.load("src/server/common/Travel")
	C.that("the match can tell who is in one party", Travel.party(r) ~= nil and Travel.party(r) == Travel.party(t))
	b.actions.play(r, "2v2")
	C.that("a story chapter takes both out of the search", Travel.send({ r, t }, "story", { kind = "story", seats = {} }) == true and b.teleports[#b.teleports].place == 33 and #b.teleports[#b.teleports].players == 2)
	C.that("nobody is sent twice", Travel.send({ r }, "story", { kind = "story", seats = {} }) == false and b.actions.play(r, "duel") == false)
end
do -- Brawl server keeps itself listed
	local r = a.join(108)
	r.save.skill = {}
	a.actions.play(r, "brawl")
	until_(function() return a.teleports[#a.teleports].players[1] == r and memory["brawl:1"] end)
	local brawl = a.teleports[#a.teleports].options.ReservedServerId
	local match = server(memory, brawl)
	local Travel = match.load("src/server/common/Travel")
	local t = Travel.ticket()
	match.join(108)
	Travel.open(t)
	C.that("a Brawl server lists who is there", t.setCount == 1 and memory["brawl:1"][brawl].value.n == 1 and memory["brawl:1"][brawl].sort == 1)
	local second = b.join(109)
	b.actions.play(second, "brawl")
	until_(function() return b.teleports[#b.teleports].players[1] == second end)
	C.that("the next player from another lobby is sent there", b.teleports[#b.teleports].options.ReservedServerId == brawl)
	Travel.shut()
	C.that("closing takes it off the list", memory["brawl:1"][brawl] == nil)
	Travel.open({ mode = "brawl", seats = {} })
	C.that("closed Brawls are never listed", next(memory["brawl:1"]) == nil)
end
do -- The lobby's own line
	local c = server(memory, "")
	c.game.JobId = "lobby-c"
	c.load("src/server/lobby/queue/Queue").start()
	local function free(): any local v = memory.lobbies["lobby-c"]; return v and v.value end
	task.wait(0.2)
	C.that("an empty lobby is not listed", free() == nil)
	local x, y = c.join(120), c.join(121)
	C.that("two people: 28 places free", until_(function() return free() == 28 end))
	local Travel = c.load("src/server/common/Travel")
	Travel.send({ x }, "match", { mode = "pc", seats = {} })
	C.that("one on the way out no longer counts", until_(function() return free() == 29 end))
	Travel.send({ y }, "match", { mode = "pc", seats = {} })
	C.that("the last one on the way out: not listed", until_(function() return free() == nil end))
	c.gone(x); c.gone(y); c.join(122)
	C.that("someone new: listed again", until_(function() return free() == 29 end))
	c.close()
	task.wait(0.2)
	C.that("closing takes it off the list for good", free() == nil)
end
C.that("no unexpected warnings", (function() for _, s in { a, b } do for _, w in s.warned do if not string.match(w, "travel failed") then return false end end end return true end)(), table.concat(a.warned, " | "))
C.done()
