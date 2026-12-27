--!strict
-- A pretend Roblox for testing purchases: several servers running the real server code (saves, receipts,
-- the vendored ProfileStore) against one shared set of DataStores and one shared shop, on a clock that
-- jumps ahead. Servers can crash, saves can fail, and receipts can be sent again, at any moment.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local World = {}
type Any = any

-- Read before anything runs: reading a file pauses the thread that asks.
local source: { [string]: string } = {}
local function readAll(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then readAll(path) elseif string.match(name, "%.luau$") then source[string.gsub(path, "%.luau$", "")] = fs.readFile(path) end
	end
end
readAll("src/shared"); readAll("src/server")

local function copy(v: Any): Any
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = copy(x) end
	return out
end
World.copy = copy

local function signal(): Any
	local s: Any = { list = {} }
	function s:Connect(fn)
		table.insert(s.list, fn)
		return { Disconnect = function() local i = table.find(s.list, fn); if i then table.remove(s.list, i) end end }
	end
	return s
end

function World.new(seed: number): Any
	local w: Any = { now = 0, jobs = {}, order = 0, stores = {}, servers = {}, purchases = {}, errors = {}, asks = 0, messages = {}, passes = {}, groups = {}, failSave = 0, failAfter = 0, loseAnswer = 0 }
	local s = seed
	function w.roll(): number s = (s * 48271) % 2147483647; return s / 2147483647 end

	---------------------------------------------------------------- Time and threads
	local owner: { [thread]: Any } = {}
	local function resume(server: Any, co: thread, ...: Any)
		if server and server.dead then return end
		owner[co] = server
		local good, err = coroutine.resume(co, ...)
		if not good then table.insert(w.errors, tostring(err)); print("ERROR", err, debug.traceback(co)) end
	end
	local function at(server: Any, when: number, co: thread, ...: Any)
		w.order += 1
		table.insert(w.jobs, { t = when, n = w.order, co = co, server = server, args = table.pack(...) })
	end
	-- Runs until `untilTime`.
	function w.run(seconds: number)
		local stop = w.now + seconds
		while true do
			local best, bi
			for i, j in w.jobs do if not best or j.t < best.t or (j.t == best.t and j.n < best.n) then best, bi = j, i end end
			if not best or best.t > stop then break end
			table.remove(w.jobs, bi)
			w.now = math.max(w.now, best.t)
			resume(best.server, best.co, table.unpack(best.args, 1, best.args.n))
		end
		w.now = stop
	end
	local function pause(server: Any, seconds: number)
		at(server, w.now + seconds, coroutine.running())
		coroutine.yield()
	end
	local function toThread(f: Any): thread return if type(f) == "thread" then f else coroutine.create(f) end

	---------------------------------------------------------------- DataStores
	local function store(server: Any, name: string): Any
		w.stores[name] = w.stores[name] or {}
		local data = w.stores[name]
		local st: Any = {}
		function st:UpdateAsync(key, fn)
			pause(server, 0.1 + w.roll() * 0.4)
			if w.roll() < w.failSave then error("502: store is down") end
			local new = fn(copy(data[key]))
			if new == nil then return nil end
			data[key] = copy(new)
			pause(server, 0.05 + w.roll() * 0.2)
			if w.roll() < w.failAfter then error("504: no answer") end -- stored, but the server never hears it
			return copy(new), {}
		end
		function st:GetAsync(key) pause(server, 0.1); return copy(data[key]) end
		function st:SetAsync(key, v) pause(server, 0.1); data[key] = copy(v) end
		return st
	end

	---------------------------------------------------------------- One server
	function w.server(place: number): Any
		local server: Any = { dead = false, players = {}, sent = {}, told = {}, closing = {} }
		w.asks += 1
		server.job = "job" .. w.asks
		table.insert(w.servers, server)
		local players: Any = { PlayerAdded = signal(), PlayerRemoving = signal() }
		function players:GetPlayers() return table.clone(server.players) end
		function players:GetPlayerByUserId(id) for _, p in server.players do if p.UserId == id then return p end end return nil end
		local market: Any = { PromptGamePassPurchaseFinished = signal() }
		server.market = market
		server.prompts = {}
		function market:UserOwnsGamePassAsync(id, pass) pause(server, 0.1); if w.passDown then error("down") end return w.passes[id] == pass end
		function market:PromptProductPurchase(p, id) table.insert(server.prompts, { p, id }) end
		function market:PromptGamePassPurchase(p, id) table.insert(server.prompts, { p, id }) end
		local services: { [string]: Any } = {
			Players = players, MarketplaceService = market,
			DataStoreService = { GetDataStore = function(_, name) return store(server, name) end },
			RunService = { IsStudio = function() return false end, IsServer = function() return true end, Heartbeat = signal() },
			HttpService = { GenerateGUID = function() w.asks += 1; return "guid" .. w.asks end, JSONEncode = function(_, t) local out = {}; for k, v in t do table.insert(out, k .. "=" .. tostring(v)) end table.sort(out); return table.concat(out, ",") end },
			GroupService = { GetGroupsAsync = function(_, id) pause(server, 0.1); return if w.groups[id] then { { Id = w.groups[id] } } else {} end },
			MessagingService = {
				SubscribeAsync = function(_, topic, fn)
					pause(server, 0.1)
					local e = { server = server, topic = topic, fn = fn }
					table.insert(w.messages, e)
					return { Disconnect = function() local i = table.find(w.messages, e); if i then table.remove(w.messages, i) end end }
				end,
				PublishAsync = function(_, topic, data)
					pause(server, 0.2)
					for _, e in table.clone(w.messages) do if e.topic == topic and not e.server.dead then resume(e.server, coroutine.create(e.fn), { Data = copy(data) }) end end
				end,
			},
			ReplicatedStorage = { SetAttribute = function() end },
			-- Live settings with nothing changed, and the numbers the platform code reads.
			ConfigService = { GetConfigAsync = function() pause(server, 0.1); return { GetValue = function(_, k) return if k == "modes" then { story = true } else nil end, Refresh = function() end, UpdateAvailable = signal() } end },
			Stats = { HeartbeatTimeMs = 1 },
			AssetService = {},
			AnalyticsService = setmetatable({}, { __index = function() return function() end end }),
		}
		local function node(path: string): Any
			return setmetatable({ path = path }, { __index = function(_, k) return if k == "Parent" then node((string.gsub(path, "/[^/]+$", ""))) else node(path .. "/" .. k) end })
		end
		services.ReplicatedStorage.Shared = node("src/shared")
		local taskLib = {
			spawn = function(f, ...) local co = toThread(f); resume(server, co, ...); return co end,
			defer = function(f, ...) local co = toThread(f); at(server, w.now, co, ...); return co end,
			delay = function(t, f, ...) local co = toThread(f); at(server, w.now + t, co, ...); return co end,
			wait = function(t) local from = w.now; pause(server, math.max(t or 0, 0.05)); return w.now - from end,
			cancel = function() end,
		}
		local remote = function() return { FireClient = function(_, p, ...) table.insert(server.sent, { p.UserId, ... }) end, FireAllClients = function(_, ...) table.insert(server.told, { ... }) end, OnServerEvent = signal() } end
		local loaded: { [string]: Any } = {}
		local env: Any
		local function load(path: string): Any
			if loaded[path] == nil then
				local e = table.clone(env)
				e.script = setmetatable({ Name = path }, { __index = node(path) })
				e.require = function(want: Any)
					if type(want) == "string" then
						local at_ = string.gsub(path, "/[^/]+$", "")
						for part in string.gmatch(want, "[^/]+") do
							if part == ".." then at_ = string.gsub(at_, "/[^/]+$", "") elseif part ~= "." then at_ ..= "/" .. part end
						end
						return load(at_)
					end
					return load(want.path)
				end
				loaded[path] = (luau.load(source[path], { debugName = path, environment = e }) :: any)()
			end
			return loaded[path]
		end
		env = {
			workspace = { SetAttribute = function() end },
			game = { GameId = 0, PlaceId = place, JobId = server.job, GetService = function(_, n) return assert(services[n], n) end, BindToClose = function(_, fn) table.insert(server.closing, fn) end },
			task = taskLib, warn = function() end, print = function() end,
			os = { clock = function() return w.now end, time = function() return 1800000000 + math.floor(w.now) end, date = os.date },
			Enum = setmetatable({}, { __index = function(_, e) return setmetatable({}, { __index = function(_, v) return e .. "." .. v end }) end }),
			Instance = { new = function(class) return if string.find(class, "Remote") then remote() else { SetExperimentalFeatures = function() end } end },
		}
		server.load = load
		function server.start(fn: () -> ()) resume(server, coroutine.create(fn)) end
		server.start(function()
			w.tune(load);-- product numbers and the like, before anything reads them
			load("src/server/common/Boot").start({})
			while true do -- ProfileStore's own autosave runs on this
				for _, fn in services.RunService.Heartbeat.list do fn() end
				pause(server, 5)
			end
		end)

		function server.join(userId: number): Any
			local p: Any = { UserId = userId, Name = "p" .. userId, Parent = players }
			table.insert(server.players, p)
			for _, fn in players.PlayerAdded.list do resume(server, coroutine.create(fn), p) end
			w.send(server, userId)
			return p
		end
		function server.leave(p: Any)
			local i = table.find(server.players, p)
			if not i then return end
			table.remove(server.players, i)
			p.Parent = nil
			for _, fn in players.PlayerRemoving.list do resume(server, coroutine.create(fn), p) end
		end
		-- Stops at once: nothing more runs, nothing more is saved.
		function server.crash() server.dead = true end
		-- One request from a player, as Actions would run it.
		function server.ask(p: Any, name: string, ...: Any): Any
			local args, out = table.pack(...), nil
			server.start(function() out = server.net().Action.OnServerInvoke(p, name, table.unpack(args, 1, args.n)) end)
			w.run(1)
			return out
		end
		function server.net(): Any return load("src/shared/api/Net") end
		return server
	end

	---------------------------------------------------------------- The shop's side: money taken, receipts sent until they are answered
	function w.send(server: Any, userId: number)
		for _, buy in w.purchases do
			if buy.user ~= userId or buy.done then continue end
			resume(server, coroutine.create(function()
				local answer = server.market.ProcessReceipt({ PurchaseId = buy.id, PlayerId = userId, ProductId = buy.product, CurrencySpent = buy.spent })
				if answer == "ProductPurchaseDecision.PurchaseGranted" and w.roll() >= w.loseAnswer then
					buy.done = true
					buy.doneAt = buy.doneAt or w.now
				end
			end))
		end
	end
	function w.buy(server: Any, userId: number, product: number, spent: number): Any
		w.asks += 1
		local buy = { id = "purchase" .. w.asks, user = userId, product = product, spent = spent, done = false }
		table.insert(w.purchases, buy)
		if server and not server.dead then w.send(server, userId) end
		return buy
	end
	-- What is really stored for a player.
	function w.saved(userId: number): Any
		local v = (w.stores.player_v3 or {})["p_" .. userId]
		return v and v.Data
	end
	return w
end
return World
