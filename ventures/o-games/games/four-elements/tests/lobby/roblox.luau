--!nocheck
-- A small stand-in for Roblox, so the lobby's own client code runs headlessly: the world builders, the
-- screens and the first five minutes. It runs the real source files; only the engine is imitated.
--   local R = require("./roblox"); local world = R.new(); local mod = world.load("client/lobby/world/Kit")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local rbx = require("@lune/roblox")
local R = {}

local PARENT: { [string]: string } = {
	Motor6D = "JointInstance", Motor = "JointInstance", Weld = "JointInstance", JointInstance = "Instance",
	Part = "BasePart", WedgePart = "BasePart", CornerWedgePart = "BasePart", MeshPart = "BasePart", BasePart = "PVInstance", Model = "PVInstance", PVInstance = "Instance", Folder = "Instance",
	Frame = "GuiObject", TextLabel = "GuiObject", TextButton = "GuiButton", GuiButton = "GuiObject", ImageLabel = "GuiObject", ScrollingFrame = "GuiObject", ViewportFrame = "GuiObject", TextBox = "GuiObject", CanvasGroup = "GuiObject", GuiObject = "GuiBase2d",
	ScreenGui = "LayerCollector", BillboardGui = "LayerCollector", SurfaceGui = "LayerCollector", LayerCollector = "GuiBase2d", GuiBase2d = "Instance",
}
local SIGNALS: { [string]: boolean } = {}
for _, n in { "Activated", "InputBegan", "InputEnded", "InputChanged", "MouseButton1Click", "Changed", "Heartbeat", "RenderStepped", "PreRender", "PreSimulation", "PreAnimation", "Stepped", "Destroying", "ChildAdded", "DescendantAdded", "PlayerAdded", "PlayerRemoving", "CharacterAdded", "CharacterRemoving", "OnTeleport", "OnClientEvent", "OnServerEvent", "Completed", "Died", "Jumping", "Triggered", "MouseEnter", "MouseLeave", "Touched", "AncestryChanged", "ChildRemoved", "PromptShown", "PromptHidden", "TouchTap", "Ended", "StateChanged" } do SIGNALS[n] = true end

local function signal()
	local s = { list = {} }
	function s:Connect(fn)
		local c = { Connected = true }
		function c:Disconnect() c.Connected = false; s.list[c] = nil end
		s.list[c] = fn
		return c
	end
	function s:Once(fn) local c; c = s:Connect(function(...) c:Disconnect(); fn(...) end); return c end
	function s:Fire(...) for c, fn in table.clone(s.list) do if c.Connected then fn(...) end end end
	function s:Wait() return 0 end
	return s
end
R.signal = signal

function R.new(options: { [string]: any }?)
	local opts = options or {}
	local w: any = { now = 0, queue = {}, warnings = {}, made = 0 }
	local V3, V2, UD2 = rbx.Vector3, rbx.Vector2, rbx.UDim2
	local DEFAULT: { [string]: { [string]: any } } = {
		GuiObject = { Visible = true, BackgroundTransparency = 0, Size = UD2.new(), Position = UD2.new(), AnchorPoint = V2.new(), BackgroundColor3 = rbx.Color3.new(1, 1, 1), Rotation = 0, ZIndex = 1, LayoutOrder = 0, AbsoluteSize = V2.new(100, 100), AbsolutePosition = V2.new(), Text = "", TextTransparency = 0, TextSize = 14, ClipsDescendants = false, Active = false, Selectable = true },
		LayerCollector = { Enabled = true, AbsoluteSize = V2.new(1280, 720), AbsolutePosition = V2.new(), DisplayOrder = 0 },
		BasePart = { Transparency = 0, Reflectance = 0, Anchored = false, CanCollide = true, AssemblyLinearVelocity = V3.zero, CastShadow = true, LocalTransparencyModifier = 0 },
		Humanoid = { WalkSpeed = 22, JumpPower = 58, MoveDirection = V3.zero, Health = 100, FloorMaterial = rbx.Enum.Material.Marble, AutoRotate = true },
	}
	local Instance_, meta = {}, {}
	local function isa(class: string, want: string): boolean
		while class do
			if class == want then return true end
			class = PARENT[class]
		end
		return want == "Instance"
	end
	local M = {}
	local function make(class: string, name: string?)
		w.made += 1
		return setmetatable({ __class = class, __props = { Name = name or class }, __kids = {}, __sig = {}, __attr = {}, __changed = {} }, meta)
	end
	w.make = make
	meta.__tostring = function(self) return self.__props.Name end
	meta.__index = function(self, key)
		local props = rawget(self, "__props")
		if key == "ClassName" then return rawget(self, "__class") end
		if key == "Parent" then return rawget(self, "__parent") end
		if props[key] ~= nil then return props[key] end
		if SIGNALS[key] then
			local sig = rawget(self, "__sig")
			sig[key] = sig[key] or signal()
			return sig[key]
		end
		-- A module may be called Play or Stop, like a method of something else.
		local class = rawget(self, "__class")
		if class == "Folder" then for _, c in rawget(self, "__kids") do if c.__class == "ModuleScript" and c.__props.Name == key then return c end end end
		if M[key] then return M[key] end
		if key == "Position" and props.CFrame then return props.CFrame.Position end
		for _, c in rawget(self, "__kids") do if c.__props.Name == key then return c end end
		for base, list in DEFAULT do if list[key] ~= nil and isa(class, base) then return list[key] end end
		return nil
	end
	-- A misspelled property is an error in Roblox, so it is one here.
	local db, known = rbx.getReflectionDatabase(), {}
	local function has(class, key)
		local id = class .. "." .. key
		if known[id] == nil then
			local c = db:GetClass(class)
			known[id] = c == nil
			while c do
				if c.Properties[key] then known[id] = true end
				c = if c.Superclass then db:GetClass(c.Superclass) else nil
			end
		end
		return known[id]
	end
	meta.__newindex = function(self, key, value)
		if type(value) ~= "function" and type(value) ~= "table" and key ~= "Parent" and not has(rawget(self, "__class"), key) and w.strict then error(rawget(self, "__class") .. " has no property " .. tostring(key), 2) end
		if key == "Parent" then
			local old = rawget(self, "__parent")
			if old == value then return end
			if old then local i = table.find(old.__kids, self); if i then table.remove(old.__kids, i) end end
			rawset(self, "__parent", value)
			if value then table.insert(value.__kids, self) end
			return
		end
		if key == "Position" and isa(rawget(self, "__class"), "BasePart") then rawget(self, "__props").CFrame = rbx.CFrame.new(value); return end
		rawget(self, "__props")[key] = value
		local ch = rawget(self, "__changed")[key]
		if ch then ch:Fire() end
	end
	function M:IsA(want) return isa(self.ClassName, want) end
	function M:GetChildren() return table.clone(self.__kids) end
	function M:GetDescendants()
		local out = {}
		local function walk(n) for _, c in n.__kids do table.insert(out, c); walk(c) end end
		walk(self)
		return out
	end
	function M:FindFirstChild(name, deep) for _, c in if deep then self:GetDescendants() else self.__kids do if c.Name == name then return c end end return nil end
	function M:WaitForChild(name) return self:FindFirstChild(name) end
	function M:FindFirstChildOfClass(class) for _, c in self.__kids do if c.ClassName == class then return c end end return nil end
	M.FindFirstChildWhichIsA = function(self, class) for _, c in self.__kids do if c:IsA(class) then return c end end return nil end
	function M:FindFirstAncestorWhichIsA(class) local p = self.Parent; while p do if p:IsA(class) then return p end; p = p.Parent end return nil end
	function M:IsDescendantOf(o) local p = self.Parent; while p do if p == o then return true end; p = p.Parent end return false end
	function M:Destroy()
		if self.__sig.Destroying then self.__sig.Destroying:Fire() end
		for _, c in table.clone(self.__kids) do c:Destroy() end
		self.Parent = nil
		rawset(self, "__gone", true)
	end
	function M:ClearAllChildren() for _, c in table.clone(self.__kids) do c:Destroy() end end
	function M:SetAttribute(k, v) self.__attr[k] = v; local ch = self.__changed["@" .. k]; if ch then ch:Fire() end end
	function M:GetAttribute(k) return self.__attr[k] end
	function M:GetAttributeChangedSignal(k) self.__changed["@" .. k] = self.__changed["@" .. k] or signal(); return self.__changed["@" .. k] end
	function M:GetPropertyChangedSignal(k) self.__changed[k] = self.__changed[k] or signal(); return self.__changed[k] end
	function M:Clone(pairs_)
		local map = pairs_ or {}
		local o = make(self.ClassName, self.Name)
		map[self] = o
		for k, v in self.__props do o.__props[k] = v end
		for _, c in self.__kids do c:Clone(map).Parent = o end
		-- What points inside the copied thing (a joint's two parts) points inside the copy, as in Roblox.
		if not pairs_ then for _, new in map do for k, v in new.__props do if map[v] then new.__props[k] = map[v] end end end end
		return o
	end
	function M:PivotTo(cf)
		local root = self:FindFirstChild("HumanoidRootPart")
		if root then root.CFrame = cf end
		self.__props.Pivot = cf
	end
	function M:GetPivot() return self.__props.Pivot or rbx.CFrame.new() end
	function M:ChangeState() end
	function M:Move() end
	function M:Emit() end
	function M:Play() end
	function M:Stop() end
	function M:Pause() end
	function M:SetMaterialColor(m, c) w.colours = w.colours or {}; w.colours[m.Name] = c end
	function M:WriteVoxels(...) w.voxels = (w.voxels or 0) + 1 end
	function M:FillCylinder(...) w.fills = (w.fills or 0) + 1 end
	function M:Clear() end
	function M:SetCoreGuiEnabled() end
	function M:SetCore() end
	function M:FireServer(...) if w.toServer then w.toServer(self.Name, ...) end end
	function M:InvokeServer(...) return w.invoke(...) end
	Instance_.new = function(class, parent) local o = make(class); if parent then o.Parent = parent end return o end

	-- Services
	local game_ = make("DataModel", "game")
	local services = {}
	function M:GetService(name)
		if not services[name] then
			services[name] = make(name, name)
			services[name].Parent = game_
		end
		return services[name]
	end
	local ws = game_:GetService("Workspace")
	ws.Terrain = make("Terrain")
	local cam = make("Camera")
	cam.ViewportSize, cam.CFrame, cam.FieldOfView = opts.view or V2.new(1280, 720), rbx.CFrame.new(0, 12, 30), 70
	cam.Parent = ws
	ws.CurrentCamera = cam
	function ws:GetServerTimeNow() return w.now end
	function ws:Raycast() return nil end
	function ws:Blockcast() return nil end
	local Run = game_:GetService("RunService")
	function Run:IsServer() return false end
	function Run:IsClient() return true end
	function Run:IsStudio() return true end
	function Run:BindToRenderStep(name, _, fn) w.steps = w.steps or {}; w.steps[name] = fn end
	function Run:UnbindFromRenderStep(name) if w.steps then w.steps[name] = nil end end
	local Input = game_:GetService("UserInputService")
	Input.TouchEnabled, Input.PreferredInput = opts.touch == true, if opts.touch then "Touch" else "KeyboardAndMouse"
	local Tween = game_:GetService("TweenService")
	function Tween:Create(o, _, props)
		local t = make("Tween")
		t.Play = function() for k, v in props do o[k] = v end; t.Completed:Fire() end
		t.Cancel = function() end
		return t
	end
	local Players = game_:GetService("Players")
	local me = make("Player", "Tester")
	me.UserId, me.DisplayName, me.Parent = 1, "Tester", Players
	make("PlayerGui").Parent = me
	Players.LocalPlayer = me
	function Players:GetPlayers() local out = {}; for _, c in Players:GetChildren() do if c.ClassName == "Player" then table.insert(out, c) end end return out end
	function Players:GetPlayerByUserId(id) for _, p in Players:GetPlayers() do if p.UserId == id then return p end end return nil end
	function me:GetNetworkPing() return 0.05 end
	w.strict = true
	w.game, w.workspace, w.player, w.gui = game_, ws, me, me.PlayerGui

	-- Time: task.wait and task.delay run on a clock the test moves with w.pass(seconds).
	local task_ = {}
	local function at(time, co, ...) table.insert(w.queue, { t = time, co = co, args = table.pack(...) }) end
	local function resume(co, ...)
		local good, err = coroutine.resume(co, ...)
		if not good then table.insert(w.warnings, tostring(err) .. "\n" .. debug.traceback(co)) end
	end
	function task_.spawn(fn, ...) local co = if type(fn) == "thread" then fn else coroutine.create(fn); resume(co, ...); return co end
	function task_.defer(fn, ...) local co = coroutine.create(fn); at(w.now, co, ...); return co end
	function task_.delay(s, fn, ...) local co = coroutine.create(fn); at(w.now + s, co, ...); return co end
	function task_.wait(s) at(w.now + math.max(s or 0, 1 / 60), coroutine.running()); return coroutine.yield() or s end
	function task_.cancel(co) for i, q in w.queue do if q.co == co then table.remove(w.queue, i); return end end end
	function w.pass(seconds)
		local stop = w.now + seconds
		while w.now < stop do
			local dt = math.min(1 / 30, stop - w.now)
			w.now += dt
			local due = {}
			for i = #w.queue, 1, -1 do if w.queue[i].t <= w.now then table.insert(due, 1, table.remove(w.queue, i)) end end
			for _, q in due do if coroutine.status(q.co) == "suspended" then resume(q.co, table.unpack(q.args, 1, q.args.n)) end end
			for _, name in { "Heartbeat", "RenderStepped", "PreRender", "PreSimulation", "PreAnimation" } do Run[name]:Fire(dt) end
			for _, fn in w.steps or {} do fn(dt) end
		end
	end
	function w.run(fn, ...) w.main = task_.spawn(fn, ...) end

	-- The file tree as a place would have it.
	local files, sources = {}, {}
	local function mount(parent, name, path)
		local n
		if fs.isDir(path) then
			n = make("Folder", name)
			for _, f in fs.readDir(path) do
				local short = string.gsub(string.gsub(string.gsub(f, "%.luau$", ""), "%.client$", ""), "%.server$", "")
				if string.match(f, "%.luau$") or fs.isDir(path .. "/" .. f) then mount(n, short, path .. "/" .. f) end
			end
		else
			n = make("ModuleScript", name)
			files[n] = path
			sources[path] = fs.readFile(path) -- now, because reading later would stop the coroutine that asks
		end
		n.Parent = parent
		return n
	end
	mount(game_:GetService("ReplicatedStorage"), "Shared", "src/shared")
	w.client = mount(ws, "Client", "src/client")
	w.server = mount(ws, "Server", "src/server")
	local remotes = make("Folder", "Remotes")
	remotes.Parent = game_:GetService("ReplicatedStorage")
	for name, spec in require("../../src/shared/api/Remotes").Events do make(spec.class, name).Parent = remotes end
	w.remotes = remotes
	local loaded = {}
	w.fake = {} -- path below src/ -> what require gives instead of the file
	local load
	local env = {
		Instance = Instance_, CFrame = rbx.CFrame, Vector3 = V3, Vector2 = V2, Color3 = rbx.Color3, UDim2 = UD2, UDim = rbx.UDim, Enum = rbx.Enum, NumberSequence = rbx.NumberSequence, NumberSequenceKeypoint = rbx.NumberSequenceKeypoint,
		ColorSequence = rbx.ColorSequence, ColorSequenceKeypoint = rbx.ColorSequenceKeypoint, NumberRange = rbx.NumberRange, Region3 = rbx.Region3, Rect = rbx.Rect, Font = rbx.Font, game = game_, workspace = ws, task = task_, warn = function(...) table.insert(w.warnings, table.concat({ tostring((...)), tostring((select(2, ...))) }, " ")) end,
		TweenInfo = { new = function(t) return { Time = t or 1 } end },
		RaycastParams = { new = function() return {} end },
		Random = { new = function(seed)
			local s = (seed or 7) * 7919 % 2147483647 + 1
			local function roll() s = s * 48271 % 2147483647; return s / 2147483647 end
			return { NextNumber = function(_, a, b) return (a or 0) + roll() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return a + math.floor(roll() * (b - a + 1)) end }
		end },
		os = { clock = function() return w.now end, time = os.time, date = os.date },
		tick = function() return w.now end,
	}
	w.env = env
	function load(node)
		if loaded[node] then return loaded[node][1] end
		local path = files[node]
		assert(path, "require of something that is not a module: " .. tostring(node))
		local short = string.gsub(string.gsub(path, "^src/", ""), "%.luau$", "")
		if w.fake[short] ~= nil then return w.fake[short] end
		local mine = table.clone(env)
		mine.script = node
		mine.require = function(want)
			if type(want) ~= "string" then return load(want) end
			local at = node.Parent
			for _, part in string.split(want, "/") do
				if part == ".." then at = at.Parent elseif part ~= "." then at = at:FindFirstChild(part) end
				assert(at, short .. " requires " .. want)
			end
			return load(at)
		end
		local chunk = luau.load(sources[path], { debugName = short, environment = mine })
		loaded[node] = { chunk() }
		return loaded[node][1]
	end
	function w.load(path)
		local at = if string.match(path, "^client/") then w.client elseif string.match(path, "^server/") then w.server else game_:GetService("ReplicatedStorage").Shared
		for i, part in string.split(path, "/") do if i > 1 then at = at:FindFirstChild(part); assert(at, "no file " .. path) end end
		return load(at)
	end
	return w
end
return R
