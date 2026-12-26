--!nocheck
-- A pretend Roblox for the save code: several game servers sharing one data store, with their own
-- clocks running fast. Loads the real Data.luau, Saves.luau and ProfileStore. A server can crash,
-- the store can fail, and a write can succeed while its reply is lost.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local W = { t = 0, epoch = 1798300000, warnings = {}, errors = {}, fail = nil, latency = 0.15, writes = 0 }
local queue = {} -- heap of { at, order, run }
local order = 0

local function push(at, run)
	order += 1
	local e, i = { at = at, order = order, run = run }, #queue + 1
	queue[i] = e
	while i > 1 do
		local up = i // 2
		local u = queue[up]
		if u.at < at or (u.at == at and u.order < e.order) then break end
		queue[i], queue[up] = u, e
		i = up
	end
end
local function pop()
	local top, last = queue[1], table.remove(queue)
	if #queue > 0 then
		local i = 1
		while true do
			local c = i * 2
			if c > #queue then break end
			local a, b = queue[c], queue[c + 1]
			if b and (b.at < a.at or (b.at == a.at and b.order < a.order)) then c += 1; a = b end
			if last.at < a.at or (last.at == a.at and last.order < a.order) then break end
			queue[i] = a
			i = c
		end
		queue[i] = last
	end
	return top
end
local function resume(co, ...)
	local ok, err = coroutine.resume(co, ...)
	if not ok then table.insert(W.errors, tostring(err) .. "\n" .. debug.traceback(co)) end
end
-- Runs everything for this many seconds of game time.
function W.run(seconds)
	local stop = W.t + seconds
	while queue[1] and queue[1].at <= stop do
		local e = pop()
		W.t = math.max(W.t, e.at)
		e.run()
	end
	W.t = stop
end
local function copy(v)
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = copy(x) end
	return out
end
W.copy = copy
-- What Roblox refuses to store
local function refuse(v)
	if type(v) == "number" then assert(v == v and math.abs(v) ~= math.huge, "not a storable number")
	elseif type(v) == "string" then assert(utf8.len(v), "not utf8")
	elseif type(v) == "table" then
		local n = 0
		for k, x in v do n += 1; refuse(k); refuse(x) end
		assert(#v == 0 or #v == n, "a mixed table")
	else assert(type(v) == "boolean", "cannot store a " .. type(v)) end
end

W.stores = { player_v3 = {}, progress_v1 = {} }
local topics = {}
local info = { GetUserIds = function() return {} end, GetMetadata = function() return {} end, Version = "1", CreatedTime = 0, UpdatedTime = 0 }

-- options: studio
function W.server(name)
	local sv = { alive = true, closers = {}, handlers = {}, sent = {}, log = {}, off = {} }
	local task = {}
	local function later(s, fn) push(W.t + s, function() if sv.alive then fn() end end) end
	function task.spawn(f, ...)
		local co = if type(f) == "thread" then f else coroutine.create(f)
		resume(co, ...)
		return co
	end
	function task.wait(s)
		local co, from = coroutine.running(), W.t
		later(math.max(s or 0, 1 / 30), function() resume(co, W.t - from) end)
		return coroutine.yield()
	end
	function task.delay(s, f, ...) local a = table.pack(...); later(s, function() task.spawn(f, table.unpack(a, 1, a.n)) end) end
	function task.defer(f, ...) task.delay(0, f, ...) end
	sv.task = task

	local function call(op, store, key, fn)
		task.wait(W.latency)
		local bad = W.fail and W.fail(op, store, key)
		if bad == "before" then error("502: the store did not answer") end
		local a, b = fn()
		task.wait(W.latency)
		if bad == "after" then error("502: reply lost") end
		return a, b
	end
	local function getStore(_, storeName)
		return {
			GetAsync = function(_, key) return (call("get", storeName, key, function() return copy(W.stores[storeName][key]) end)) end,
			UpdateAsync = function(_, key, fn)
				return call("update", storeName, key, function()
					local new = fn(copy(W.stores[storeName][key]), info)
					if new == nil then return nil end
					refuse(new)
					W.stores[storeName][key] = copy(new)
					W.writes += 1
					return copy(new), info
				end)
			end,
		}
	end
	local Players = { GetPlayers = function() return {} end }
	sv.Players = Players
	local guid = 0
	local beats = {}
	local services = {
		DataStoreService = { GetDataStore = getStore },
		Players = Players,
		RunService = { IsStudio = function() return false end, IsServer = function() return true end, Heartbeat = { Connect = function(_, fn) table.insert(beats, fn) end } },
		HttpService = { GenerateGUID = function() guid += 1; return name .. guid end },
		MessagingService = {
			SubscribeAsync = function(_, topic, fn)
				task.wait(0.1)
				local sub = { fn = function(m) if sv.alive then task.spawn(fn, m) end end }
				topics[topic] = topics[topic] or {}
				table.insert(topics[topic], sub)
				return { Disconnect = function() sub.fn = function() end end }
			end,
			PublishAsync = function(_, topic, data)
				for _, s in topics[topic] or {} do push(W.t + 0.5, function() s.fn({ Data = copy(data) }) end) end
			end,
		},
	}
	-- script.Parent.X and Shared.a.b become paths under src
	local loaded = {}
	local function node(path)
		return setmetatable({}, {
			__index = function(_, k)
				if k == "Name" then return path[#path] end
				local at = table.clone(path)
				if k == "Parent" then table.remove(at) else table.insert(at, k) end
				return node(at)
			end,
			__call = function() return table.concat(path, "/") end,
		})
	end
	services.ReplicatedStorage = { Shared = node({ "shared" }) }
	local stubs = {
		["shared/api/Net"] = { Profile = { FireClient = function(_, p, v) sv.sent[p] = copy(v) end } },
		["server/common/Config"] = { on = function(m) return not sv.off[m] end, number = function(_, n) return n end },
		["server/common/Analytics"] = { log = function(p, what, f) table.insert(sv.log, { p = p, name = what, fields = f }) end, match = function(p, d, r) table.insert(sv.log, { p = p, name = "match", save = d, result = r }) end },
		["server/common/Actions"] = { on = function(n, fn) sv.handlers[n] = fn end },
	}
	local env = {}
	local function load(path)
		if stubs[path] then return stubs[path] end
		if string.match(path, "^shared/") then return (require)("../../src/" .. path) end
		if loaded[path] == nil then
			local e = table.clone(env)
			e.script = node(string.split(path, "/"))
			loaded[path] = luau.load(luau.compile(fs.readFile("src/" .. path .. ".luau")), { debugName = path, environment = e, injectGlobals = false })()
		end
		return loaded[path]
	end
	env.game = { GameId = W.game or 1, PlaceId = 1, JobId = name, GetService = function(_, s) return assert(services[s], "no service " .. s) end, BindToClose = function(_, fn) table.insert(sv.closers, fn) end }
	for _, name in { "assert", "error", "getmetatable", "ipairs", "next", "pairs", "pcall", "print", "rawequal", "rawget", "rawset", "select", "setmetatable", "tonumber", "tostring", "type", "typeof", "xpcall", "bit32", "buffer", "coroutine", "debug", "math", "string", "table", "utf8" } do env[name] = (getfenv())[name] end
	env.task = task
	env.os = { clock = function() return W.t end, time = function() return math.floor(W.epoch + W.t) end }
	env.warn = function(...)
		local t = {}
		for _, v in { ... } do table.insert(t, tostring(v)) end
		table.insert(W.warnings, table.concat(t, " "))
	end
	env.Instance = { new = function() return { SetExperimentalFeatures = function() end } end }
	env.Random = { new = function() return { NextInteger = function(_, a, b) return math.random(a, b) end } end }
	env.require = function(n) return load(n()) end

	local Data, Saves = load("server/common/Data"), load("server/common/Saves")
	sv.Data, sv.load = Data, load
	sv.fighting = {}
	Saves.start(function(p) return sv.fighting[p] == true end)
	local function beat() for _, fn in beats do task.spawn(fn) end; later(1, beat) end
	beat()

	function sv.join(userId)
		local p = { UserId = userId, Parent = Players }
		task.spawn(function() Data.load(p) end)
		return p
	end
	function sv.leave(p) p.Parent = nil; Data.drop(p) end
	function sv.ask(p, what, ...)
		local out
		local args = table.pack(...)
		task.spawn(function() out = sv.handlers[what](p, table.unpack(args, 1, args.n)) end)
		return out
	end
	function sv.crash() sv.alive = false end
	function sv.close() for _, fn in sv.closers do task.spawn(fn) end end
	return sv
end
return W
