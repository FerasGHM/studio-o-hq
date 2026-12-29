--!nocheck
-- A small stand-in for a Roblox server, so the real files in src/server run in the cloud: services,
-- signals, remotes, saves, and a clock that only moves when told to. Whatever a script asks for that
-- is not here answers with a harmless blank, so new code in other folders does not break it.
--   local g = Fake.new({ inStudio = false })
--   local Guard = g.load("src/server/common/Guard")
--   local p = g.join(1001)      g.run(5)      g.leave(p)
-- g.calls counts every call to a service that Roblox limits.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Fake = {}

local compiled = {}
local function chunk(path)
	compiled[path] = compiled[path] or luau.compile(fs.readFile(path .. ".luau"), { optimizationLevel = 2, debugLevel = 1 })
	return compiled[path]
end
local EnumLike = setmetatable({}, { __index = function(t, kind)
	local e = setmetatable({}, { __index = function(u, name) local v = { Name = name, EnumType = kind }; rawset(u, name, v); return v end })
	rawset(t, kind, e)
	return e
end })

function Fake.new(opts)
	opts = opts or {}
	local g = { now = 0, calls = {}, sent = {}, players = {}, warnings = {}, config = {}, configDown = false, sendCost = nil }
	local function count(name, n) g.calls[name] = (g.calls[name] or 0) + (n or 1) end

	---------------------------------------------------------------- time
	local sleeping, order = {}, 0
	local function resume(co, ...)
		local ok, err = coroutine.resume(co, ...)
		if not ok then error("in a script thread: " .. tostring(err) .. "\n" .. debug.traceback(co), 0) end
	end
	local function sleep(co, seconds, ...)
		order += 1
		table.insert(sleeping, { co = co, at = g.now + math.max(seconds or 0, 1 / 60), order = order, args = table.pack(...) })
	end
	local task = {}
	function task.spawn(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f); resume(co, ...); return co end
	function task.defer(f, ...) local co = if type(f) == "thread" then f else coroutine.create(f); sleep(co, 0, ...); return co end
	function task.delay(s, f, ...) local co = coroutine.create(f); sleep(co, s, ...); return co end
	function task.wait(s) local from = g.now; sleep(coroutine.running(), s); coroutine.yield(); return g.now - from end
	function task.cancel(co) for i, w in sleeping do if w.co == co then table.remove(sleeping, i); break end end end
	local function wake()
		local due, rest = {}, {}
		for _, w in sleeping do table.insert(if w.at <= g.now + 1e-9 then due else rest, w) end
		sleeping = rest
		table.sort(due, function(a, b) return a.order < b.order end)
		for _, w in due do resume(w.co, table.unpack(w.args, 1, w.args.n)) end
	end

	---------------------------------------------------------------- signals and instances
	local function signal()
		local s = { list = {} }
		function s:Connect(fn) table.insert(s.list, fn); return { Connected = true, Disconnect = function() local i = table.find(s.list, fn); if i then table.remove(s.list, i) end end } end
		s.Once = s.Connect
		function s:fire(...) for _, fn in table.clone(s.list) do task.spawn(fn, ...) end end
		return s
	end
	local blank
	blank = setmetatable({}, { __index = function() return blank end, __call = function() return blank end, __newindex = function() end })
	local Methods = {}
	local function make(class, name)
		local o = { ClassName = class, Name = name or class, kids = {}, attrs = {}, signals = {}, props = {} }
		return setmetatable(o, {
			__index = function(self, k)
				if self.props[k] ~= nil then return self.props[k] end
				if Methods[k] then return Methods[k] end
				if k == "Parent" then return nil end
				for _, c in self.kids do if c.Name == k then return c end end
				if string.match(k, "ed$") or string.match(k, "ing$") or string.match(k, "Event$") or k == "Heartbeat" or k == "PreSimulation" then
					self.signals[k] = self.signals[k] or signal()
					return self.signals[k]
				end
				if rawget(self, "lenient") then return function() return nil end end
				return nil
			end,
			__newindex = function(self, k, v)
				if k == "Parent" then
					local old = self.props.Parent
					if old then local i = table.find(old.kids, self); if i then table.remove(old.kids, i) end end
					if v then table.insert(v.kids, self) end
				end
				self.props[k] = v
			end,
			__tostring = function(self) return self.Name end,
		})
	end
	g.make, g.task = make, task
	g.vector, g.cframe, g.air = roblox.Vector3.new, roblox.CFrame.new, EnumLike.Material.Air
	function Methods:FindFirstChild(n) for _, c in self.kids do if c.Name == n then return c end end return nil end
	Methods.WaitForChild = Methods.FindFirstChild
	function Methods:FindFirstChildOfClass(n) for _, c in self.kids do if c.ClassName == n then return c end end return nil end
	Methods.FindFirstChildWhichIsA = Methods.FindFirstChildOfClass
	function Methods:GetChildren() return table.clone(self.kids) end
	function Methods:GetDescendants() local out = {}; local function walk(o) for _, c in o.kids do table.insert(out, c); walk(c) end end; walk(self); return out end
	function Methods:IsA(n) return self.ClassName == n or n == "Instance" or (n == "BasePart" and self.ClassName == "Part") end
	function Methods:Destroy() self.Parent = nil end
	function Methods:SetAttribute(k, v) self.attrs[k] = v; local s = self.signals["@" .. k]; if s then s:fire() end end
	function Methods:GetAttribute(k) return self.attrs[k] end
	function Methods:GetAttributeChangedSignal(k) self.signals["@" .. k] = self.signals["@" .. k] or signal(); return self.signals["@" .. k] end
	Methods.GetPropertyChangedSignal = Methods.GetAttributeChangedSignal
	function Methods:PivotTo(cf) local r = self:FindFirstChild("HumanoidRootPart"); if r then r.CFrame = cf; r.Position = cf.Position end end
	function Methods:Move() end
	function Methods:ChangeState() end
	function Methods:SetNetworkOwner() end
	-- A remote on the server side. g.sent counts messages and, when asked, their size.
	function Methods:FireClient(p, ...)
		local s = g.sent[self.Name] or { n = 0, bytes = 0, most = 0 }
		g.sent[self.Name] = s
		s.n += 1
		if g.size then local b = g.size(...); s.bytes += b; s.most = math.max(s.most, b) end
		if g.onSend then g.onSend(p, self.Name, ...) end
	end
	function Methods:FireAllClients(...) for _, p in g.players do self:FireClient(p, ...) end end

	---------------------------------------------------------------- services
	local services = {}
	local Shared
	local function service(name)
		local s = make(name, name)
		-- Unknown methods do nothing, except where scripts look for children.
		if name ~= "ReplicatedStorage" and name ~= "ServerScriptService" and name ~= "Workspace" then rawset(s, "lenient", true) end
		services[name] = s
		return s
	end
	local RunService = service("RunService")
	function RunService.props:IsServer() return true end
	function RunService.props:IsClient() return false end
	function RunService.props:IsStudio() return opts.inStudio == true end
	local Players = service("Players")
	function Players.props:GetPlayers() return table.clone(g.players) end
	function Players.props:GetPlayerByUserId(id) for _, p in g.players do if p.UserId == id then return p end end return nil end
	local Http, ids = service("HttpService"), 0
	function Http.props:JSONEncode(v) return serde.encode("json", v) end
	function Http.props:JSONDecode(v) return serde.decode("json", v) end
	function Http.props:GenerateGUID() ids += 1; return "id-" .. ids end
	-- Saves: kept as text, like the real thing, so nothing is shared by accident.
	local stores = {}
	g.stores = stores
	local DataStore = service("DataStoreService")
	function DataStore.props:GetDataStore(name)
		stores[name] = stores[name] or {}
		local data, s = stores[name], {}
		local function read(key) return if data[key] then serde.decode("json", data[key]) else nil end
		local info = { GetUserIds = function() return {} end, GetMetadata = function() return {} end, Version = "1", CreatedTime = 0, UpdatedTime = 0 }
		function s:GetAsync(key) count("data read"); task.wait(0.05); return read(key), info end
		function s:SetAsync(key, v) count("data write"); task.wait(0.05); data[key] = serde.encode("json", v) end
		function s:UpdateAsync(key, fn)
			count("data read"); count("data write")
			task.wait(0.05)
			local v = fn(read(key), info)
			if v ~= nil then data[key] = serde.encode("json", v); g.biggestSave = math.max(g.biggestSave or 0, #data[key]) end
			return v, info
		end
		function s:RemoveAsync(key) count("data write"); data[key] = nil end
		return s
	end
	DataStore.props.GetOrderedDataStore = DataStore.props.GetDataStore
	function DataStore.props:GetRequestBudgetForRequestType() return 1000 end
	local Messaging = service("MessagingService")
	function Messaging.props:PublishAsync() count("message sent") end
	function Messaging.props:SubscribeAsync() count("message subscribe"); return { Disconnect = function() end } end
	local maps = {}
	local Memory = service("MemoryStoreService")
	function Memory.props:GetHashMap(name)
		maps[name] = maps[name] or {}
		local data, s = maps[name], {}
		function s:SetAsync(k, v, keep) count("memory call"); data[k] = serde.encode("json", v); count("memory bytes kept x seconds", #data[k] * keep); return true end
		function s:GetAsync(k) count("memory call"); return if data[k] then serde.decode("json", data[k]) else nil end
		function s:RemoveAsync(k) count("memory call"); data[k] = nil end
		function s:UpdateAsync(k, fn, keep) count("memory call", 2); local v = fn(if data[k] then serde.decode("json", data[k]) else nil); if v ~= nil then data[k] = serde.encode("json", v) end; return v end
		return s
	end
	g.analytics = {}
	local Log = service("AnalyticsService")
	for _, name in { "LogCustomEvent", "LogEconomyEvent", "LogFunnelStepEvent", "LogOnboardingFunnelStepEvent" } do
		Log.props[name] = function(_, p, ...)
			assert(p and p.UserId, "analytics needs a player")
			count("analytics call")
			table.insert(g.analytics, { at = g.now, call = name, player = p, args = table.pack(...) })
		end
	end
	-- Live settings: g.config is what is published; g.configDown makes the service fail.
	local Configs = service("ConfigService")
	function Configs.props:GetConfigAsync()
		if g.configDown then error("config service unavailable") end
		count("config read")
		local shot = { UpdateAvailable = signal(), values = serde.decode("json", serde.encode("json", g.config)) }
		function shot:GetValue(k) return shot.values[k] end
		function shot:Refresh()
			count("config read")
			if not g.configDown then shot.values = serde.decode("json", serde.encode("json", g.config)) end
		end
		g.snapshot = shot
		return shot
	end
	local Stats = service("Stats")
	Stats.props.HeartbeatTimeMs = 3
	service("Workspace")
	local function getService(_, name)
		return services[name] or service(name)
	end

	---------------------------------------------------------------- scripts as instances
	local loaded, env = {}, nil
	local function folder(path, name, parent)
		local f = make("Folder", name)
		f.Parent = parent
		for _, n in fs.readDir(path) do
			local full = path .. "/" .. n
			if fs.isDir(full) then folder(full, n, f)
			elseif n == "init.luau" then rawset(f, "file", path .. "/init") -- the folder itself is a script
			elseif string.match(n, "%.luau$") then
				local s = make("ModuleScript", string.match(n, "^([^%.]+)"))
				rawset(s, "file", string.sub(full, 1, -6))
				s.Parent = f
			end
		end
		return f
	end
	local function run(s)
		if loaded[s] then return loaded[s].value end
		assert(rawget(s, "file"), "not a script: " .. tostring(s))
		loaded[s] = { value = nil }
		local mine = table.clone(env)
		mine.script = s
		mine.require = function(want)
			if type(want) ~= "string" then return run(want) end
			local at = s.Parent
			for _, part in string.split(want, "/") do if part == ".." then at = at.Parent elseif part ~= "." then at = at:FindFirstChild(part) end end
			return run(at)
		end
		loaded[s].value = luau.load(chunk(s.file), { debugName = s.file, environment = mine, codegenEnabled = opts.codegen == true })()
		return loaded[s].value
	end
	local Storage = service("ReplicatedStorage")
	Shared = folder("src/shared", "Shared", Storage)
	local Server = folder("src/server", "Server", service("ServerScriptService"))
	local game_ = setmetatable({ GetService = getService, PlaceId = 1, GameId = 1, JobId = "job", PrivateServerId = opts.privateServer or "", PrivateServerOwnerId = 0, PlaceVersion = 1,
		BindToClose = function(_, fn) g.closing = fn end }, { __index = function(_, k) return getService(nil, k) end })
	local warnings = g.warnings
	env = {
		game = game_, RaycastParams = { new = function() return {} end }, workspace = services.Workspace, task = task, Enum = EnumLike, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3,
		Instance = { new = function(class) local o = make(class); rawset(o, "lenient", string.match(class, "Options$") ~= nil); return o end },
		Random = { new = function(seed) local r = roblox.Random and roblox.Random.new; if r then return r(seed or 1) end; return { NextNumber = function(_, a, b) return (a or 0) + math.random() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return math.random(a, b) end, Shuffle = function() end } end },
		warn = function(...) local t = {}; for _, v in { ... } do table.insert(t, tostring(v)) end; table.insert(warnings, table.concat(t, " ")) end,
		print = print, os = setmetatable({ clock = function() return g.now end, time = function() return opts.startTime or 1.8e9 + math.floor(g.now) end }, { __index = os }),
		typeof = function(v) return if type(v) == "table" and rawget(v, "ClassName") then "Instance" else typeof(v) end,
	}
	for k, v in { assert = assert, error = error, ipairs = ipairs, pairs = pairs, next = next, pcall = pcall, xpcall = xpcall, select = select, setmetatable = setmetatable, getmetatable = getmetatable, rawget = rawget, rawset = rawset, rawequal = rawequal, rawlen = rawlen, tonumber = tonumber, tostring = tostring, type = type, unpack = unpack, math = math, string = string, table = table, coroutine = coroutine, bit32 = bit32, buffer = buffer, utf8 = utf8, debug = debug, newproxy = newproxy, vector = vector } do env[k] = v end

	function g.script(path) -- "src/server/common/Guard"
		local at = if string.match(path, "^src/shared/") then Shared else Server
		for _, part in string.split(string.gsub(path, "^src/%w+/", ""), "/") do at = at:FindFirstChild(part); assert(at, "no script " .. path) end
		return at
	end
	function g.load(path) return run(g.script(path)) end
	-- Moves time on, one frame at a time. `each` runs every frame.
	function g.run(seconds, each, frame)
		local dt = frame or 1 / 60
		local stop = g.now + seconds - 1e-9
		while g.now < stop do
			g.now += dt
			wake()
			RunService.Heartbeat:fire(dt)
			if each then each(dt) end
		end
	end
	function g.join(id)
		local p = make("Player", "Player" .. id)
		p.props.UserId, p.props.DisplayName = id, "Player" .. id
		p.props.GetNetworkPing = function() return 0.06 end
		p.props.Kick = function(_, text) p.props.kicked = text; g.leave(p) end
		p.Parent = Players
		table.insert(g.players, p)
		Players.PlayerAdded:fire(p)
		return p
	end
	function g.leave(p)
		if p.Parent ~= Players then return end
		Players.PlayerRemoving:fire(p)
		local i = table.find(g.players, p)
		if i then table.remove(g.players, i) end
		p.Parent = nil
	end
	-- What a player's device sends.
	function g.fire(p, remote, ...) Storage.Remotes:FindFirstChild(remote).OnServerEvent:fire(p, ...) end
	function g.invoke(p, ...)
		local out = nil
		local args = table.pack(...)
		task.spawn(function() out = table.pack(Storage.Remotes.Action.OnServerInvoke(p, table.unpack(args, 1, args.n))) end)
		return function() return if out then table.unpack(out, 1, out.n) else nil end
	end
	g.service = function(name) return getService(nil, name) end
	return g
end
return Fake
