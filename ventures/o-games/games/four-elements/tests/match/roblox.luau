--!nocheck
-- A pretend Roblox that runs the real Match place outside Studio: the server's code and one player's
-- client code, each in its own environment, over one tree of instances, on a clock that jumps.
-- Property names and types are checked against Roblox's own class list, so a misspelt one fails here.
--   local w = World.new({ ticket = nil | Ticket, seed = 1 })
--   local p = w.player("Dana", { local = true })   the first local player also runs the client's code
--   w.boot(server?, client?)   the main files to run; default the Match place
--   w.ground = function(x, y, z) -> height or nil   what there is to stand on; default flat at 0
--   options.net: many places that share saves and send players around, see tests/game/net.luau
--   w.run(seconds)    w.errors    w.each(fn)  called every frame before anything else
-- What it is not: bodies are simple boxes that walk, fall and are pushed; nothing is drawn.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local db = roblox.getReflectionDatabase()
local World = {}
local kind = typeof

local source, folders = {}, {}
local function readAll(dir, as) -- as: the name it gets in place of "src"
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then folders[if as then as .. "/" .. name else string.sub(path, 5)] = true; readAll(path, as and as .. "/" .. name) elseif string.match(name, "%.luau$") then source[string.gsub(if as then as .. "/" .. name else string.sub(path, 5), "%.luau$", "")] = fs.readFile(path) end
	end
end
readAll("src")
readAll("places/story/maps", "maps")
readAll("tests/reel", "reel")
local compiled = {}

---------------------------------------------------------------- What Roblox knows about each class
local classes = {}
local function classOf(name)
	local c = classes[name]
	if c then return c end
	local d = db:GetClass(name)
	assert(d, "unknown class " .. tostring(name))
	c = { name = name, is = { [name] = true }, props = {}, defaults = {} }
	local up = name
	while up do
		local u = db:GetClass(up)
		c.is[up] = true
		for k, v in u.Properties do if not c.props[k] then c.props[k] = v end end
		for k, v in u.DefaultProperties do if c.defaults[k] == nil then c.defaults[k] = v end end
		up = u.Superclass
	end
	classes[name] = c
	return c
end
local NUMBERS = { Float32 = true, Float64 = true, Int32 = true, Int64 = true }
local SAME = { Content = "ContentId", ContentId = "string", String = "string", Bool = "boolean", BinaryString = "string" }
local function fits(p, v)
	local want = p.Datatype
	local is = typeof(v)
	if v == nil then return want == "Ref" or want == "OptionalCFrame" or string.find(tostring(want), "Instance") ~= nil end
	if want == "Ref" then return is == "Instance" or (is == "table" and v.ClassName ~= nil) end
	if NUMBERS[want] then return is == "number" and v == v end
	if want == "Enum" then return is == "EnumItem" or is == "Enum" or is == "number" or is == "string" end
	if string.sub(tostring(want), 1, 5) == "Enum." or is == "EnumItem" then return is == "EnumItem" end
	return is == want or is == SAME[want] or string.lower(tostring(want)) == string.lower(is) or db:GetClass(want) ~= nil
end

-- Defaults the class list leaves out
local E = roblox.Enum
local FIRST = { AutomaticSize = E.AutomaticSize.None, VerticalAlignment = E.VerticalAlignment.Top, HorizontalAlignment = E.HorizontalAlignment.Left, FillDirection = E.FillDirection.Vertical, ApplyStrokeMode = E.ApplyStrokeMode.Contextual }

function World.new(options)
	options = options or {}
	local frameTime = options.frame or 1 / 60
	local w = { t = options.t or 100, errors = {}, warnings = {}, frames = {}, sent = {}, made = 0, options = options, homes = {}, opened = 0, terrain = {}, biggest = 0, logged = {} }
	local V3, CF = roblox.Vector3, roblox.CFrame

	---------------------------------------------------------------- Time and threads
	local queue, order = {}, 0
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
		if coroutine.status(co) == "dead" then return end
		local ok, err = coroutine.resume(co, ...)
		if not ok then table.insert(w.errors, tostring(err) .. "\n" .. debug.traceback(co)) end
	end
	local task = {}
	function task.spawn(f, ...)
		local co = if type(f) == "thread" then f else coroutine.create(f)
		resume(co, ...)
		return co
	end
	function task.wait(s)
		local co, from = coroutine.running(), w.t
		push(w.t + math.max(s or 0, frameTime), function() resume(co, w.t - from) end)
		return coroutine.yield()
	end
	function task.delay(s, f, ...)
		local a = table.pack(...)
		push(w.t + (s or 0), function() task.spawn(f, table.unpack(a, 1, a.n)) end)
	end
	function task.defer(f, ...) task.delay(0, f, ...) end
	w.task = task

	local function signal()
		local s = { list = {} }
		function s:Connect(fn)
			local c = { fn = fn, Connected = true }
			function c:Disconnect() c.Connected = false; local i = table.find(s.list, c); if i then table.remove(s.list, i) end end
			table.insert(s.list, c)
			return c
		end
		function s:Once(fn) local c; c = s:Connect(function(...) c:Disconnect(); fn(...) end); return c end
		function s:Wait() local co = coroutine.running(); s:Once(function(...) resume(co, ...) end); return coroutine.yield() end
		function s:Fire(...) if s.list[1] then for _, c in table.clone(s.list) do if c.Connected then task.spawn(c.fn, ...) end end end end
		return s
	end

	---------------------------------------------------------------- Instances
	local SIGNALS = {
		"Changed", "ChildAdded", "ChildRemoved", "DescendantAdded", "Destroying", "Activated", "Completed", "Ended", "InputBegan", "InputEnded", "InputChanged", "OnClientEvent", "OnServerEvent",
		"PlayerAdded", "PlayerRemoving", "CharacterAdded", "OnTeleport", "Heartbeat", "PreRender", "RenderStepped", "PreAnimation", "PreSimulation", "PostSimulation", "TouchTapInWorld", "TouchTap", "Jumping", "Died", "StateChanged",
		"TeleportInitFailed", "PromptGamePassPurchaseFinished", "PromptProductPurchaseFinished", "MouseEnter", "MouseLeave", "MouseButton1Click", "Event", "Idled", "LocalPlayerArrivedFromTeleport", "JumpRequest", "AncestryChanged", "Touched",
	}
	local isSignal = {}
	for _, n in SIGNALS do isSignal[n] = true end
	local methods, special, make = {}, {}, nil
	local Meta = {}
	local function raw(o) return rawget(o, "_") end
	local function typeof(v) return if type(v) == "table" and getmetatable(v) == Meta then "Instance" else kind(v) end
	local function changed(o, k)
		local r = raw(o)
		if r.watch and r.watch[k] then r.watch[k]:Fire() end
	end
	local function setParent(o, to)
		local r = raw(o)
		if r.dead and to then error("The Parent property of " .. r.props.Name .. " is locked") end
		local from = r.parent
		if from == to then return end
		if from then
			local list = raw(from).children
			table.remove(list, table.find(list, o))
			if raw(from).signals.ChildRemoved then raw(from).signals.ChildRemoved:Fire(o) end
		end
		r.parent = to
		if to then
			table.insert(raw(to).children, o)
			if raw(to).signals.ChildAdded then raw(to).signals.ChildAdded:Fire(o) end
			local up = to
			while up do
				if raw(up).signals.DescendantAdded then
					raw(up).signals.DescendantAdded:Fire(o)
					for _, d in o:GetDescendants() do raw(up).signals.DescendantAdded:Fire(d) end
				end
				up = raw(up).parent
			end
		end
	end
	local function cframe(o)
		local r = raw(o)
		if r.follow then return cframe(r.follow) * r.offset end
		return r.props.CFrame or CF.new()
	end
	Meta.__type = "Instance"
	Meta.__tostring = function(o) return raw(o).props.Name end
	Meta.__index = function(o, k)
		local r = raw(o)
		local v = r.props[k]
		if v ~= nil and k ~= "CFrame" then return v end
		if k == "Parent" then return r.parent end
		if k == "ClassName" then return r.class.name end
		local s = special[k]
		if s and (not s.on or r.class.is[s.on]) then return s.get(o, r) end
		if isSignal[k] then
			local g = r.signals[k] or signal()
			r.signals[k] = g
			return g
		end
		if r.own and r.own[k] ~= nil then return r.own[k] end
		for _, c in r.children do if raw(c).props.Name == k then return c end end
		if methods[k] then return methods[k] end
		local p = r.class.props[k]
		if p then
			local v = r.class.defaults[k]
			if v == nil then v = if NUMBERS[p.Datatype] then 0 elseif p.Datatype == "Bool" then false elseif p.Datatype == "String" then "" else FIRST[k] end
			return v
		end
		error(k .. " is not a valid member of " .. r.class.name .. ' "' .. tostring(r.props.Name) .. '"', 2)
	end
	Meta.__newindex = function(o, k, v)
		local r = raw(o)
		if k == "Parent" then setParent(o, v); return end
		if k == "OnServerInvoke" or k == "OnInvoke" or k == "ProcessReceipt" then r.own[k] = v; return end
		local s = special[k]
		if s and s.set and (not s.on or r.class.is[s.on]) then s.set(o, r, v)
		else
			local p = r.class.props[k]
			if not p then error(k .. " is not a valid member of " .. r.class.name, 2) end
			if r.props[k] == v and v ~= nil then return end
			if not fits(p, v) then error(string.format("%s.%s wants %s, got %s", r.class.name, k, tostring(p.Datatype), typeof(v)), 2) end
			r.props[k] = v
		end
		if r.watch then changed(o, k) end
	end
	function make(class, props)
		local c = classOf(class)
		w.made += 1
		local o = setmetatable({ _ = { class = c, props = { Name = class }, children = {}, signals = {}, attributes = {}, own = {}, parent = nil } }, Meta)
		for k, v in props or {} do o[k] = v end
		return o
	end
	w.make = make

	-- Places of parts and attachments
	local function moveTo(o, r, cf) if r.follow then r.follow.CFrame = cf * r.offset:Inverse() else r.props.CFrame = cf end end
	special.CFrame = { get = function(o, r) return if r.class.is.BasePart then cframe(o) elseif r.class.is.Attachment then r.props.CFrame or CF.new() else r.props.CFrame or r.class.defaults.CFrame or CF.new() end, set = function(o, r, v) assert(typeof(v) == "CFrame", "CFrame expected"); assert(v.X == v.X and math.abs(v.X) < 1e7, "CFrame is not a place"); if r.class.is.BasePart then moveTo(o, r, v) else r.props.CFrame = v end end }
	special.Position = { on = "BasePart", get = function(o) return cframe(o).Position end, set = function(o, r, v) local cf = cframe(o); moveTo(o, r, cf - cf.Position + v) end }
	special.Orientation = { on = "BasePart", get = function() return V3.zero end, set = function(o, r, v) moveTo(o, r, CF.new(cframe(o).Position) * CF.fromOrientation(math.rad(v.X), math.rad(v.Y), math.rad(v.Z))) end }
	special.AssemblyLinearVelocity = { get = function(_, r) return r.velocity or V3.zero end, set = function(_, r, v) assert(v.X == v.X and v.Y == v.Y, "velocity is not a number"); r.velocity = v end }
	special.AssemblyAngularVelocity = { get = function() return V3.zero end, set = function() end }
	special.AssemblyMass = { get = function() return 12 end }
	special.AssemblyRootPart = { get = function(o) return o end }
	local function around(o) -- the part an attachment sits on
		local p = o.Parent
		return if p and raw(p).class.is.BasePart and raw(p).class.name ~= "Terrain" then cframe(p) else CF.new()
	end
	local atBase = { get = function(_, r) return (r.props.CFrame or CF.new()).Position end, set = function(_, r, v) local cf = r.props.CFrame or CF.new(); r.props.CFrame = cf - cf.Position + v end, on = "Attachment" }
	local partPosition = special.Position
	special.Position = {
		get = function(o, r) if r.class.is.BasePart then return partPosition.get(o) elseif r.class.is.Attachment then return atBase.get(o, r) end return r.props.Position or r.class.defaults.Position end,
		set = function(o, r, v) if r.class.is.BasePart then partPosition.set(o, r, v) elseif r.class.is.Attachment then atBase.set(o, r, v) else assert(typeof(v) == "UDim2", "Position wants UDim2"); r.props.Position = v end end,
	}
	special.WorldPosition = { on = "Attachment", get = function(o, r) return (around(o) * (r.props.CFrame or CF.new())).Position end, set = function(o, r, v) r.props.CFrame = CF.new(around(o):PointToObjectSpace(v)) end }
	special.WorldCFrame = { on = "Attachment", get = function(o, r) return around(o) * (r.props.CFrame or CF.new()) end, set = function(o, r, v) r.props.CFrame = around(o):Inverse() * v end }
	local SCREEN = options.screen or roblox.Vector2.new(812, 375)
	special.ViewportSize = { get = function() return SCREEN end }
	special.AbsoluteSize = { get = function() return SCREEN end }
	special.AbsolutePosition = { get = function() return roblox.Vector2.zero end }
	special.PlaybackLoudness = { get = function() return 0 end }
	special.IsPlaying = { get = function(_, r) return r.playing == true end }
	special.IsLoaded = { get = function() return true end }
	special.TimeLength = { get = function() return 60 end }

	---------------------------------------------------------------- Methods
	function methods.GetChildren(o) return table.clone(raw(o).children) end
	function methods.GetDescendants(o)
		local out = {}
		local function add(x) for _, c in raw(x).children do table.insert(out, c); add(c) end end
		add(o)
		return out
	end
	function methods.FindFirstChild(o, name, deep)
		for _, c in raw(o).children do if raw(c).props.Name == name then return c end end
		if raw(o).own[name] ~= nil then return raw(o).own[name] end
		if deep then for _, c in o:GetDescendants() do if raw(c).props.Name == name then return c end end end
		return nil
	end
	function methods.FindFirstChildOfClass(o, class) for _, c in raw(o).children do if raw(c).class.name == class then return c end end return nil end
	function methods.FindFirstChildWhichIsA(o, class) for _, c in raw(o).children do if raw(c).class.is[class] then return c end end return nil end
	function methods.WaitForChild(o, name, most)
		local from = w.t
		while true do
			local c = o:FindFirstChild(name)
			if c then return c end
			if most and w.t - from >= most then return nil end
			if w.t - from > 60 then error("waited for " .. name .. " for ever") end
			task.wait()
		end
	end
	function methods.IsA(o, class) return raw(o).class.is[class] == true end
	function methods.IsDescendantOf(o, of) local p = raw(o).parent; while p do if p == of then return true end; p = raw(p).parent end return false end
	function methods.ClearAllChildren(o) for _, c in o:GetChildren() do c:Destroy() end end
	function methods.Destroy(o)
		local r = raw(o)
		if r.dead then return end
		if r.signals.Destroying then r.signals.Destroying:Fire() end
		setParent(o, nil)
		r.dead = true
		for _, c in table.clone(r.children) do c:Destroy() end
		r.signals = {}
	end
	function methods.Clone(o)
		local r = raw(o)
		local n = make(r.class.name)
		for k, v in r.props do raw(n).props[k] = v end
		for _, c in r.children do c:Clone().Parent = n end
		return n
	end
	function methods.GetPropertyChangedSignal(o, k)
		local r = raw(o)
		r.watch = r.watch or {}
		r.watch[k] = r.watch[k] or signal()
		return r.watch[k]
	end
	function methods.SetAttribute(o, k, v) raw(o).attributes[k] = v; if raw(o).watch then changed(o, "@" .. k) end end
	function methods.GetAttributeChangedSignal(o, k) return o:GetPropertyChangedSignal("@" .. k) end
	function methods.BulkMoveTo(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end
	function methods.GetAttribute(o, k) return raw(o).attributes[k] end
	function methods.GetFullName(o) return tostring(o) end
	function methods.PivotTo(o, cf) if raw(o).class.is.BasePart then o.CFrame = cf else local root = o:FindFirstChild("HumanoidRootPart"); assert(root, "PivotTo needs a root"); root.CFrame = cf end end
	-- Roblox answers for an emptied model too: an effect may outlive the enemy it follows.
	function methods.GetPivot(o)
		local part = if raw(o).class.is.BasePart then o else o:FindFirstChild("HumanoidRootPart")
		return if part then part.CFrame else roblox.CFrame.new()
	end
	function methods.SetNetworkOwner() end
	function methods.Invoke(o, ...) return raw(o).own.OnInvoke(...) end
	function methods.SetExperimentalFeatures() end
	function methods.Play(o) raw(o).playing = true end
	function methods.Resume(o) raw(o).playing = true end
	function methods.Pause(o) raw(o).playing = false end
	function methods.Stop(o) raw(o).playing = false end
	function methods.Emit() end
	function methods.Clear(o) if raw(o).class.name == "Terrain" then table.clear(w.terrain) end end
	-- Humanoids
	function methods.Move(o, v) raw(o).props.MoveDirection = v end
	function methods.SetStateEnabled(o, s, on) raw(o).barred = raw(o).barred or {}; raw(o).barred[s.Name] = not on end
	function methods.GetStateEnabled(o, s) return not (raw(o).barred and raw(o).barred[s.Name]) end
	function methods.ChangeState(o, s) if raw(o).barred and raw(o).barred[s.Name] then return end; raw(o).state = s; if s == roblox.Enum.HumanoidStateType.Jumping then raw(o).jump = true end end
	function methods.GetState(o) return raw(o).state end
	-- Terrain keeps what was drawn, so a scenery can be looked at outside Studio.
	function methods.GetMaterialColor() return roblox.Color3.fromRGB(106, 127, 63) end
	-- A ray that goes down meets the floor four studs below its start, a ray to the side meets nothing.
	function methods.Blockcast() return nil end -- the walls here stop bodies by themselves
	function methods.Raycast(o, from, way)
		-- A test that knows where the floor is (w.floorY) gets the true height, whatever the ray starts from.
		if w.floorY and way.Y < 0 and from.Y >= w.floorY and from.Y + way.Y <= w.floorY then
			local k = (from.Y - w.floorY) / -way.Y
			return { Instance = o.Terrain, Material = roblox.Enum.Material.Grass, Position = from + way * k, Normal = V3.new(0, 1, 0), Distance = way.Magnitude * k }
		elseif w.floorY then return nil end
		if way.Y > -4 then return nil end
		return { Instance = o.Terrain, Material = roblox.Enum.Material.Grass, Position = from + way * (4 / -way.Y), Normal = V3.new(0, 1, 0), Distance = way.Magnitude * 4 / -way.Y }
	end
	function methods.FillBlock(_, cf, size, m) table.insert(w.terrain, { kind = "block", cf = cf, size = size, m = m.Name }) end
	function methods.FillCylinder(_, cf, h, r, m) table.insert(w.terrain, { kind = "cylinder", cf = cf, size = V3.new(r * 2, h, r * 2), m = m.Name }) end
	function methods.FillBall(_, at, r, m) table.insert(w.terrain, { kind = "ball", cf = CF.new(at), size = V3.new(r * 2, r * 2, r * 2), m = m.Name }) end
	function methods.WriteVoxels(_, region, size, mats, occ) table.insert(w.terrain, { kind = "voxels", cf = region.CFrame, size = region.Size, grain = size, mats = mats, occ = occ }) end
	function methods.SetMaterialColor() end
	function methods.GetPartsObscuringTarget() return {} end
	function methods.GetPartBoundsInRadius() return {} end
	-- Screens
	function methods.WorldToViewportPoint(o, at)
		local p = o.CFrame:PointToObjectSpace(at)
		return V3.new(SCREEN.X / 2 + p.X * 10, SCREEN.Y / 2 - p.Y * 10, -p.Z), p.Z < 0
	end

	---------------------------------------------------------------- Services
	local services = {}
	local function service(name, extra)
		local s = make(name)
		for k, v in extra or {} do raw(s).own[k] = v end
		services[name] = s
		return s
	end
	local workspace = service("Workspace")
	workspace.Gravity = 196.2
	w.workspace = workspace
	local terrain = make("Terrain", { Parent = workspace })
	local camera = make("Camera", { Parent = workspace })
	raw(workspace).own.Terrain, raw(workspace).props.CurrentCamera = terrain, camera
	raw(camera).props.CFrame, raw(camera).props.CameraType = CF.new(0, 20, 40), roblox.Enum.CameraType.Custom
	function methods.GetServerTimeNow() return 1798300000 + w.t + (if options.net then options.net.skipped else 0) end
	service("Lighting"); service("SoundService"); service("StarterGui"); service("ReplicatedStorage"); service("ServerStorage"); service("GuiService", { IsTenFootInterface = function() return false end }); service("CollectionService"); service("TextService")
	raw(services.StarterGui).own.SetCoreGuiEnabled = function() end
	service("PhysicsService", { RegisterCollisionGroup = function() end, CollisionGroupSetCollidable = function() end })
	service("ContentProvider", { PreloadAsync = function() end })
	service("Debris", { AddItem = function(_, o, s) assert(raw(o), "AddItem wants an instance"); task.delay(s or 10, function() o:Destroy() end) end })
	service("HttpService", { GenerateGUID = function() w.made += 1; return (if options.place and options.place.job then options.place.job .. "-" else "") .. "id" .. w.made end, JSONEncode = function(_, v) return tostring(v) end })
	service("UserInputService"); raw(services.UserInputService).props.PreferredInput = roblox.Enum.PreferredInput.Touch
	raw(services.UserInputService).props.TouchEnabled = SCREEN.X < 1200
	service("MarketplaceService", { UserOwnsGamePassAsync = function() return false end, GetProductInfoAsync = function() return { PriceInRobux = 5 } end, PromptProductPurchase = function() end, PromptGamePassPurchase = function() end })
	service("GroupService", { GetGroupsAsync = function() return {} end })
	service("TweenService", { Create = function(_, o, info, goals)
		local r = raw(o)
		assert(r, "a tween wants an instance")
		for k, v in goals do local p = r.class.props[k]; assert(p or special[k], "cannot tween " .. k .. " of " .. r.class.name) end
		local t = make("Tween")
		raw(t).own.Play = function() task.delay(info.Time + info.DelayTime, function() if not r.dead then for k, v in goals do o[k] = v end end; t.Completed:Fire() end) end
		raw(t).own.Cancel = function() end
		return t
	end })
	local saves = {}
	local function copy(v)
		if type(v) ~= "table" then return v end
		local out = {}
		for k, x in v do out[k] = copy(x) end
		return out
	end
	w.saves = saves
	service("DataStoreService", { GetDataStore = function(_, name)
		saves[name] = saves[name] or {}
		local s = saves[name]
		local info = { GetUserIds = function() return {} end, GetMetadata = function() return {} end, Version = "1", CreatedTime = 0, UpdatedTime = 0 }
		return {
			GetAsync = function(_, k) task.wait(0.05); return copy(s[k]) end,
			UpdateAsync = function(_, k, fn) task.wait(0.05); local v = fn(copy(s[k]), info); if v ~= nil then s[k] = copy(v) end; return copy(s[k]), info end,
		}
	end })
	service("MessagingService", { SubscribeAsync = function() return { Disconnect = function() end } end, PublishAsync = function() end })
	service("TeleportService"); service("Stats", { GetTotalMemoryUsageMb = function() return 900 end })
	service("AssetService", {})
	service("AnalyticsService", { LogCustomEvent = function() end, LogEconomyEvent = function() end, LogOnboardingFunnelStepEvent = function() end, LogFunnelStepEvent = function() end, LogProgressionEvent = function() end })
	service("ConfigService", { GetConfigAsync = function() task.wait(0.2); return { GetValue = function() return nil end, Refresh = function() end, UpdateAvailable = signal() } end })
	-- Travel between places is tested by the matchmaking stream; here it only hands over the ticket and notes the rest.
	w.trips, w.tickets = {}, {}
	local travel
	travel = {
		moving = function() return false end,
		send = function(players, place, ticket) table.insert(w.tickets, { place = place, ticket = ticket }); travel.home(players); return true end,
		ticket = function() task.wait(0.2); return options.ticket end,
		home = function(players)
			for _, p in players do table.insert(w.trips, p); task.delay(1, function() w.leave(p) end) end
			return true
		end,
		open = function(ticket) assert(ticket, "Travel.open wants the ticket"); w.opened += 1; w.shut = false end,
		shut = function() w.shut = true end,
		party = function() return nil end,
	}

	-- What a player's trip carries, and the services many servers share.
	function methods.SetTeleportData(o, v) raw(o).own.data = v end
	if options.net then options.net:connect(w, service, make, raw, signal, copy) end

	-- Frames: each signal of RunService in Roblox's own order
	local binds = {}
	local run = service("RunService")
	local function sided(isServer)
		return setmetatable({
			IsServer = function() return isServer end, IsClient = function() return not isServer end, IsStudio = function() return options.studio == true end, IsRunning = function() return true end,
			BindToRenderStep = function(_, name, priority, fn) table.insert(binds, { name = name, p = priority, fn = fn }); table.sort(binds, function(a, b) return a.p < b.p end) end,
			UnbindFromRenderStep = function(_, name) for i = #binds, 1, -1 do if binds[i].name == name then table.remove(binds, i) end end end,
		}, { __index = run })
	end

	---------------------------------------------------------------- People and bodies
	local list = {}
	local Players
	local characters = {}
	local LIMBS = { -- joint, part, on, size, offset from the root
		{ "Root", "LowerTorso", "HumanoidRootPart", V3.new(2, 0.4, 1), V3.new(0, -0.8, 0) }, { "Waist", "UpperTorso", "LowerTorso", V3.new(2, 1.6, 1), V3.new(0, 0.2, 0) }, { "Neck", "Head", "UpperTorso", V3.new(1.2, 1.2, 1.2), V3.new(0, 1.6, 0) },
		{ "RightShoulder", "RightUpperArm", "UpperTorso", V3.new(1, 1.2, 1), V3.new(1.5, 0.4, 0) }, { "RightElbow", "RightLowerArm", "RightUpperArm", V3.new(1, 1, 1), V3.new(1.5, -0.4, 0) }, { "RightWrist", "RightHand", "RightLowerArm", V3.new(1, 0.3, 1), V3.new(1.5, -1, 0) },
		{ "LeftShoulder", "LeftUpperArm", "UpperTorso", V3.new(1, 1.2, 1), V3.new(-1.5, 0.4, 0) }, { "LeftElbow", "LeftLowerArm", "LeftUpperArm", V3.new(1, 1, 1), V3.new(-1.5, -0.4, 0) }, { "LeftWrist", "LeftHand", "LeftLowerArm", V3.new(1, 0.3, 1), V3.new(-1.5, -1, 0) },
		{ "RightHip", "RightUpperLeg", "LowerTorso", V3.new(1, 1.2, 1), V3.new(0.5, -1.4, 0) }, { "RightKnee", "RightLowerLeg", "RightUpperLeg", V3.new(1, 1.2, 1), V3.new(0.5, -2.2, 0) }, { "RightAnkle", "RightFoot", "RightLowerLeg", V3.new(1, 0.3, 1), V3.new(0.5, -2.85, 0) },
		{ "LeftHip", "LeftUpperLeg", "LowerTorso", V3.new(1, 1.2, 1), V3.new(-0.5, -1.4, 0) }, { "LeftKnee", "LeftLowerLeg", "LeftUpperLeg", V3.new(1, 1.2, 1), V3.new(-0.5, -2.2, 0) }, { "LeftAnkle", "LeftFoot", "LeftLowerLeg", V3.new(1, 0.3, 1), V3.new(-0.5, -2.85, 0) },
	}
	-- Where each part turns, from the root: shoulders, elbows and knees, not the middle of the part.
	local HINGE = { Root = V3.new(0, -1, 0), Waist = V3.new(0, -0.6, 0), Neck = V3.new(0, 1, 0), Shoulder = V3.new(1, 0.8, 0), Elbow = V3.new(1.5, 0, 0), Wrist = V3.new(1.5, -0.85, 0), Hip = V3.new(0.5, -1, 0), Knee = V3.new(0.5, -2, 0), Ankle = V3.new(0.5, -2.75, 0) }
	local function character(name)
		local m = make("Model", { Name = name })
		local root = make("Part", { Name = "HumanoidRootPart", Size = V3.new(2, 2, 1), Transparency = 1, Parent = m })
		root.CFrame = CF.new(0, 60, 0)
		for _, l in LIMBS do
			local p = make("Part", { Name = l[2], Size = l[4], Parent = m })
			raw(p).follow, raw(p).offset = root, CF.new(l[5])
			local on = m:FindFirstChild(l[3])
			local j = make("Motor6D", { Name = l[1], Part0 = on, Part1 = p })
			local left = string.find(l[1], "Left") ~= nil
			local turn = HINGE[(string.gsub((string.gsub(l[1], "Right", "")), "Left", ""))]
			if left then turn = V3.new(-turn.X, turn.Y, turn.Z) end
			j.C0, j.C1 = CF.new(root.Position + turn - on.Position), CF.new(turn - l[5])
			j.Parent = p
		end
		make("Decal", { Name = "face", Parent = m.Head })
		local h = make("Humanoid", { Parent = m })
		raw(h).props.MoveDirection, raw(h).props.FloorMaterial = V3.zero, roblox.Enum.Material.Plastic
		make("Animator", { Parent = h })
		raw(m).props.PrimaryPart = root
		characters[m] = { root = root, hum = h }
		return m
	end
	Players = service("Players", {
		GetPlayers = function() return table.clone(list) end,
		GetPlayerByUserId = function(_, id) for _, p in list do if p.UserId == id then return p end end return nil end,
		GetHumanoidDescriptionFromUserIdAsync = function() task.wait(0.1); return make("HumanoidDescription") end,
		CreateHumanoidModelFromDescriptionAsync = function(_, d, _rig) assert(d.ClassName == "HumanoidDescription"); task.wait(0.05); return character("Rig") end,
	})
	local client = {} -- the local player's side
	function w.player(name, o)
		o = o or {}
		local p = make("Player", { Name = name })
		raw(p).props.UserId, raw(p).props.DisplayName = o.id or (100 + #list), name
		make("PlayerGui", { Name = "PlayerGui", Parent = p })
		local own = raw(p).own
		own.GetNetworkPing = function() return 0.06 end
		own.IsFriendsWithAsync = function() return true end
		own.GetJoinData = function() return o.join or {} end
		own.LoadCharacterWithHumanoidDescriptionAsync = function(_, d)
			task.wait(0.1)
			if p.Character then p.Character:Destroy() end
			local c = character(name)
			raw(p).props.Character = c
			c.Parent = workspace
			p.CharacterAdded:Fire(c)
		end
		if o.first then o.first(p) end
		if o["local"] then w.me = p; raw(Players).props.LocalPlayer = p end
		p.Parent = Players
		table.insert(list, p)
		if w.booted then Players.PlayerAdded:Fire(p) end
		return p
	end
	function w.leave(p)
		if not table.find(list, p) then return end
		Players.PlayerRemoving:Fire(p)
		table.remove(list, table.find(list, p))
		if p.Character then p.Character:Destroy() end
		p:Destroy()
	end

	-- Bodies: walking, falling, being pushed. The floor is at y = 0 and the walls stand at the arena's edge.
	local function physics(dt)
		local arenas = {}
		for _, m in workspace:GetChildren() do if raw(m).class.name == "Model" and m:FindFirstChild("Ground") then table.insert(arenas, m.Ground) end end
		for m, c in characters do
			if raw(m).dead then characters[m] = nil; continue end
			if not raw(m).parent then continue end
			local root, r, h = c.root, raw(c.root), raw(c.hum)
			local v = r.velocity or V3.zero
			local cf = r.props.CFrame
			local at = cf.Position
			local drive, force
			for _, x in r.children do
				local n = raw(x).class.name
				if n == "LinearVelocity" and x.Enabled then drive = x.PlaneVelocity elseif n == "VectorForce" then force = x.Force end
			end
			local go = h.props.MoveDirection * (h.props.WalkSpeed or 16)
			local base = if w.ground then (w.ground(at.X, at.Y - 3, at.Z) or -1e3) + 3 else 3
			local floor = at.Y <= base + 0.02 and v.Y <= 0.1
			if h.jump then h.jump = nil; if floor then v = V3.new(v.X, 58, v.Z); floor = false; c.hum.Jumping:Fire(true) end end
			local vx, vz = if drive then drive.X else go.X, if drive then drive.Y else go.Z
			local vy = if floor then 0 else v.Y - (workspace.Gravity - (if force then force.Y / 12 else 0)) * dt
			local x, y, z = at.X + vx * dt, at.Y + vy * dt, at.Z + vz * dt
			if y < base then y, vy = base, math.max(0, vy) end
			for _, g in arenas do
				local o = g.Position
				local half = (g.Size.X - 20) / 2 - 1.5
				if math.abs(x - o.X) < half + 30 and math.abs(z - o.Z) < half + 30 then x, z = math.clamp(x, o.X - half, o.X + half), math.clamp(z, o.Z - half, o.Z + half) end
			end
			r.velocity = V3.new(vx, vy, vz)
			r.props.CFrame = cf - at + V3.new(x, y, z)
			h.props.FloorMaterial = if y <= base + 0.02 and vy <= 0.1 then roblox.Enum.Material.Plastic else roblox.Enum.Material.Air
		end
	end

	---------------------------------------------------------------- Remotes: 40 ms each way, and only what Roblox can send
	local function parcel(v, path)
		local t = typeof(v)
		if t == "table" then
			local n, words = 0, false
			local out = {}
			for k, x in v do
				n += 1
				if type(k) == "string" then words = true elseif type(k) ~= "number" then error("cannot send a table with " .. typeof(k) .. " keys: " .. path) end
				out[k] = parcel(x, path .. "." .. tostring(k))
			end
			if getmetatable(v) then error("sending a table with a metatable: " .. path) end
			if #v > 0 and words then error("a list with named fields loses them: " .. path) end
			if not words and n ~= #v then error("a list with gaps is cut: " .. path) end
			return out
		elseif t == "buffer" then
			local b = buffer.create(buffer.len(v))
			buffer.copy(b, 0, v)
			return b
		elseif t == "function" or t == "thread" then error("cannot send a " .. t .. ": " .. path) end
		return v
	end
	local function send(o, what, fire, ...)
		local a = table.pack(...)
		for i = 1, a.n do a[i] = parcel(a[i], raw(o).props.Name .. "[" .. i .. "]") end
		if raw(o).class.name == "UnreliableRemoteEvent" then
			for i = 1, a.n do if typeof(a[i]) == "buffer" then w.biggest = math.max(w.biggest, buffer.len(a[i])); if buffer.len(a[i]) > 900 then error("too large to send: " .. raw(o).props.Name) end end end
		end
		task.delay(0.04, function() fire(table.unpack(a, 1, a.n)) end)
	end
	function methods.FireClient(o, p, ...)
		assert(p and raw(p).class.name == "Player", "FireClient wants a player")
		w.sent[raw(o).props.Name] = (w.sent[raw(o).props.Name] or 0) + 1
		local a = table.pack(...)
		if w.heard then w.heard(p, raw(o).props.Name, ...) end
		if raw(p).dead then return end
		send(o, "client", function(...) if p == w.me and client.on then o.OnClientEvent:Fire(...) end end, table.unpack(a, 1, a.n))
	end
	function methods.FireAllClients(o, ...) for _, p in list do o:FireClient(p, ...) end end
	function methods.FireServer(o, ...) send(o, "server", function(...) if not raw(w.me).dead then o.OnServerEvent:Fire(w.me, ...) end end, ...) end
	function methods.InvokeServer(o, ...)
		local co, a = coroutine.running(), table.pack(...)
		task.delay(0.04, function()
			while not raw(o).own.OnServerInvoke do task.wait() end -- Roblox keeps the call until somebody answers
			local res = raw(o).own.OnServerInvoke(w.me, table.unpack(a, 1, a.n))
			res = parcel(res, "answer")
			task.delay(0.04, function() resume(co, res) end)
		end)
		return coroutine.yield()
	end
	-- As if another player's machine sent it.
	function w.says(p, remote, ...) services.ReplicatedStorage.Remotes[remote].OnServerEvent:Fire(p, ...) end
	function w.asks(p, name, ...)
		local out
		local a = table.pack(...)
		task.spawn(function() out = services.ReplicatedStorage.Remotes.Action.OnServerInvoke(p, name, table.unpack(a, 1, a.n)) end)
		return out
	end

	---------------------------------------------------------------- Running the game's files
	local function node(path)
		return setmetatable({}, {
			__index = function(_, k)
				if k == "Name" then return path[#path] end
				if k == "FindFirstChild" then return function(_, n) if n == "Dev" then return if options.dev then node({ "server", "Dev" }) else nil end; local at = table.concat(path, "/") .. "/" .. n; return if source[at] or source[at .. "/init"] or folders[at] then node(string.split(at, "/")) else nil end end
				local at = table.clone(path)
				if k == "Parent" then table.remove(at) else table.insert(at, k) end
				return node(at)
			end,
			__call = function() return table.concat(path, "/") end,
		})
	end
	raw(services.ReplicatedStorage).own.Shared = node({ "shared" })
	raw(services.ServerStorage).own.Maps = node({ "maps" })
	raw(services.ReplicatedStorage).own.Reel = node({ "reel" }) -- tests/reel
	local G = getfenv()
	local function side(isServer)
		local env, loaded = {}, {}
		for _, n in { "assert", "error", "getmetatable", "ipairs", "next", "pairs", "pcall", "print", "rawequal", "rawget", "rawset", "select", "setmetatable", "tonumber", "tostring", "type", "typeof", "xpcall", "bit32", "buffer", "coroutine", "debug", "math", "string", "table", "utf8", "unpack" } do env[n] = G[n] end
		for _, n in { "CFrame", "Color3", "ColorSequence", "ColorSequenceKeypoint", "Enum", "Font", "NumberRange", "NumberSequence", "NumberSequenceKeypoint", "PhysicalProperties", "Rect", "Region3", "UDim", "UDim2", "Vector2", "Vector3" } do env[n] = roblox[n] end
		env.typeof = typeof
		env.TweenInfo = { new = function(t, style, direction, count, back, delay) return { Time = t or 1, DelayTime = delay or 0 } end }
		env.RaycastParams = { new = function() return {} end }
		env.task, env.workspace = task, workspace
		env.os = { clock = function() return w.t end, time = function() return 1798300000 + math.floor(w.t) + (if options.net then options.net.skipped else 0) end, date = os.date }
		env.warn = function(...)
			local t = {}
			for _, v in { ... } do table.insert(t, tostring(v)) end
			table.insert(w.warnings, table.concat(t, " "))
		end
		env.Instance = { new = function(class, parent) local o = make(class); if parent then o.Parent = parent end; return o end }
		env.Random = { new = function(seed)
			local s = (seed or options.seed or 1) * 7919 % 2147483646 + 1
			local r = {}
			function r:NextNumber(a, b) s = s * 48271 % 2147483647; local v = s / 2147483647; return if a then a + v * (b - a) else v end
			function r:NextInteger(a, b) assert(a <= b, "invalid argument #2 to 'NextInteger' (interval is empty)"); return a + math.min(b - a, math.floor(r:NextNumber() * (b - a + 1))) end
			function r:NextUnitVector() return V3.new(r:NextNumber(-1, 1), r:NextNumber(-1, 1), r:NextNumber(-1, 1) + 0.001).Unit end
			function r:Shuffle(t) for i = #t, 2, -1 do local j = r:NextInteger(1, i); t[i], t[j] = t[j], t[i] end end
			return r
		end }
		local runs = sided(isServer)
		local place = options.place or {}
		env.game = setmetatable({
			PlaceId = place.id or 1, GameId = place.game or 1, JobId = place.job or "job", PrivateServerId = place.private or "", PrivateServerOwnerId = 0,
			GetService = function(_, n) return if n == "RunService" then runs else assert(services[n], "no service " .. n) end, BindToClose = function(_, fn) w.closers = w.closers or {}; table.insert(w.closers, fn) end,
		}, { __index = function(_, k) return assert(services[k], k .. " is not a valid member of DataModel") end })
		local function load(path)
			if path == "server/Dev" then path = "dev/Dev" end
			path = if source[path] then path elseif source[path .. "/init"] then path .. "/init" else path
			if path == "server/common/Travel/init" and not options.net then return travel end
			if loaded[path] == nil then
				assert(source[path], "no module " .. path)
				local e = table.clone(env)
				local parts = string.split(path, "/")
				if parts[#parts] == "init" then table.remove(parts) end
				e.script = node(parts)
				e.require = function(n)
					if type(n) == "string" then
						local at = string.split(path, "/")
						table.remove(at)
						for _, s in string.split(n, "/") do if s == ".." then table.remove(at) elseif s ~= "." then table.insert(at, s) end end
						return load(table.concat(at, "/"))
					end
					return load(n())
				end
				-- options.public: the public files, as tools/release.sh builds them.
				-- options.story: a release that has the story and the Guardian Fights switched on.
				local on = options.story and path == "shared/content/Flags"
				local public = options.public and path == "shared/content/Looks"
				local key = if on then path .. " with the story" elseif public then path .. " in public" else path
				if not compiled[key] then
					local text, n = source[path], 1
					if on then text, n = string.gsub(text, "story = false, guardian = false", "story = true, guardian = true") end
					if public then text, n = string.gsub(text, "local LAUNCHED = false", "local LAUNCHED = true") end
					assert(n == 1, "a switch in content/Flags or content/Looks has moved")
					compiled[key] = luau.compile(text, { optimizationLevel = 1, debugLevel = 1 })
				end
				local out = luau.load(compiled[key], { debugName = path, environment = e, injectGlobals = false })()
				loaded[path] = if out == nil then true else out
			end
			return loaded[path]
		end
		return { load = load, env = env, loaded = loaded }
	end
	w.server, w.client = side(true), side(false)

	function w.boot(serverMain, clientMain)
		w.booted = true
		task.spawn(function() w.server.load(serverMain or "server/match/Main.server") end)
		if w.me then w.join(clientMain) end
	end
	-- The local player's own machine starts.
	function w.join(clientMain) task.delay(0.1, function() client.on = true; w.client.load(clientMain or "client/match/Main.client") end) end
	local function frame()
		local dt = frameTime
		for _, fn in w.frames do fn(dt) end
		run.PreRender:Fire(dt); run.RenderStepped:Fire(dt)
		for _, b in table.clone(binds) do task.spawn(b.fn, dt) end
		run.PreAnimation:Fire(dt); run.PreSimulation:Fire(dt)
		physics(dt)
		run.PostSimulation:Fire(dt); run.Heartbeat:Fire(dt)
	end
	function w.each(fn) table.insert(w.frames, fn) end
	-- Runs everything for this many seconds, or until `stop()` is true.
	local nextFrame = w.t
	function w.run(seconds, stop)
		local till = w.t + seconds
		while w.t < till and #w.errors < 20 do
			if queue[1] and queue[1].at <= nextFrame then
				local e = pop()
				w.t = math.max(w.t, e.at)
				e.run()
			else
				w.t = nextFrame
				nextFrame += frameTime
				frame()
				if stop and stop() then return true end
			end
		end
		return stop == nil
	end
	-- Everything on a screen that a player can read.
	function w.words(o)
		local out = {}
		for _, d in (o or w.me.PlayerGui):GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and d.Visible then table.insert(out, d.Text) end end
		return out
	end
	function w.click(text)
		for _, d in w.me.PlayerGui:GetDescendants() do if d:IsA("TextButton") and string.find(d.Text, text, 1, true) then d.Activated:Fire(); return true end end
		return false
	end
	w.services, w.roblox, w.raw = services, roblox, raw
	return w
end
return World
