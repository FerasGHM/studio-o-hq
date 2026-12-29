--!strict
-- Bodies for everybody the server gave no character: creatures and bosses (Creature, drawn from data), and
-- people (copies of the rigs in ReplicatedStorage.StoryRigs). The server moves one invisible part per
-- fighter in workspace.StoryBodies; here each body follows its part smoothly.
--   Cast.body(info, fighter) -> Model     for FightClient.body
--   Cast.message(kind, info)              poses, hiding, creatures that only show themselves
--   Cast.boss(id) -> scene?               what a boss file gets, see README.md "A boss's body and effects"
--   Cast.step(dt)   Cast.clear()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Text = require(Shared.api.Text)
local Client = script.Parent.Parent
local Fx = require(Client.fx.Fx)
local MoveFx = require(Client.fx.MoveFx)
local Sfx = require(Client.fx.Sfx)
local Bodies = require(script.Parent.Bodies)
local Creature = require(script.Parent.Creature)
local Palette = require(Shared.story.Palette)
local Cast = {}
Cast.t = 0 -- the chapter's clock, kept by Play
local AWAY = Vector3.new(0, -90, 0) -- where a hidden creature waits

type One = {
	id: any, body: string?, model: Model?, root: BasePart?, creature: any, cf: CFrame, was: Vector3, goal: CFrame?, hidden: boolean, gone: number?,
	mode: string, dead: boolean, scene: any, file: any,
}
local all: { [any]: One } = {}
local folder: Folder? = nil
local origin = Vector3.zero
local place: Instance? = nil
local waiting: { { t: number, fn: () -> () } } = {}
local ELEMENT = { Fire = true, Water = true, Earth = true, Air = true }

local function home(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "StoryCast", workspace
		folder = f
	end
	return folder :: Folder
end
function Cast.open(at: Vector3, map: Instance?) origin, place = at, map end

-- The description of a body: a temple's own file first, then the ordinary enemies.
local files: { [string]: any } = {}
local function fileOf(body: string): any
	if files[body] ~= nil then return files[body] end
	local list = script.Parent:FindFirstChild("bosses")
	local m = list and list:FindFirstChild(body)
	local got: any = false
	if m then
		local good, res = pcall(require, m)
		if good then got = res else warn("boss file", body, res) end
	end
	if not got and Bodies[body] then got = { creature = Bodies[body] } end
	files[body] = got
	return got
end

---------------------------------------------------------------- What a boss file can use
local function tint(element: string?): string return if element and ELEMENT[element] then element else "Air" end
Cast.tint = tint
local function sceneFor(o: One): any
	local s: any = { creature = o.creature, origin = origin, data = {}, t = 0 }
	local mine: { Instance } = {}
	s.mine = mine
	function s.at(): Vector3 return o.cf.Position - origin end
	function s.prop(look: string, x: number, y: number, z: number, w: number, h: number, d: number, opts: any?): BasePart
		local more = opts or {}
		local kind = Palette[look]
		assert(kind, "no look called " .. tostring(look))
		local p: any = Instance.new(if more.shape == "Wedge" then "WedgePart" else "Part")
		if more.shape == "Ball" then p.Shape = Enum.PartType.Ball elseif more.shape == "Cylinder" then p.Shape = Enum.PartType.Cylinder end
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		p.Material, p.Color = (Enum.Material :: any)[kind[1]], more.color or Color3.fromRGB(kind[2], kind[3], kind[4])
		p.Transparency = more.clear or kind[5] or 0
		local cf = CFrame.new(origin + Vector3.new(x, y - h / 2, z)) * CFrame.Angles(math.rad(more.tilt or 0), math.rad(more.turn or 0), math.rad(more.roll or 0))
		if more.shape == "Cylinder" then p.Size, p.CFrame = Vector3.new(h, w, w), cf * CFrame.Angles(0, 0, math.pi / 2) else p.Size, p.CFrame = Vector3.new(w, h, d), cf end
		p.Parent = home()
		table.insert(mine, p)
		return p
	end
	function s.ring(x: number, z: number, radius: number, element: string?)
		MoveFx.wave(CFrame.new(origin + Vector3.new(x, Cast.floor(x, z) + 0.4, z)), tint(element), radius * 0.2, radius, 2, 0.5)
	end
	function s.burst(x: number, y: number, z: number, element: string?, size: number?)
		local k = size or 4
		MoveFx.sparks(CFrame.new(origin + Vector3.new(x, y, z)) * CFrame.Angles(math.pi / 2, 0, 0), tint(element), math.floor(6 + k * 2), 12 + k * 3, 1)
	end
	function s.shake(strength: number) Fx.kick(math.clamp(strength, 0, 1.5)) end
	function s.sound(name: string, x: number?, z: number?)
		Sfx.play(name, origin + (if x and z then Vector3.new(x, Cast.floor(x, z), z) else o.cf.Position - origin))
	end
	function s.later(seconds: number, fn: () -> ()) table.insert(waiting, { t = Cast.t + seconds, fn = function() if all[o.id] == o then fn() end end }) end
	-- A second body from the same data: no health, no warnings.
	function s.twin(): any
		local c = Creature.new(o.file.creature, home())
		local twin: any = { creature = c, x = 0, z = 0 }
		table.insert(mine, c.model)
		function twin.step(_: any, x: number, y: number, z: number, fx: number, fz: number, dt: number)
			twin.x, twin.z = x, z
			local at = origin + Vector3.new(x, y, z)
			c:step(CFrame.lookAt(at, at + Vector3.new(fx, 0, if fx == 0 and fz == 0 then 1 else fz)), dt)
		end
		function twin.destroy(_: any) c:destroy() end
		return twin
	end
	-- Lets a model of the map go down into the ground, on this screen only.
	function s.sink(name: string)
		local m = place and place:FindFirstChild(name, true)
		if not m then return end
		local parts, from = {}, {}
		if m:IsA("BasePart") then table.insert(parts, m) end
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then table.insert(parts, d) end end
		for i, p in parts do from[i] = (p :: BasePart).CFrame end
		local began = Cast.t
		task.spawn(function()
			while Cast.t - began < 2 and Cast.t >= began do
				local k = math.min(1, (Cast.t - began) / 2)
				for i, p in parts do if p.Parent then (p :: BasePart).CFrame = from[i] - Vector3.new(0, 40 * k * k, 0) end end
				task.wait()
			end
		end)
	end
	return s
end
-- Height of the ground at a place; Play answers for a chapter's ledges.
Cast.floor = function(_x: number, _z: number): number return 0 end

---------------------------------------------------------------- Bodies
local function plain(parent: Instance): (Model, BasePart)
	local m = Instance.new("Model")
	m.Name = "Body"
	local r = Instance.new("Part")
	r.Name, r.Size, r.Transparency = "HumanoidRootPart", Vector3.new(2, 2, 1), 1
	r.Anchored, r.CanCollide, r.CanTouch, r.CanQuery, r.CastShadow = true, false, false, false, false
	r.Parent = m
	local h = Instance.new("Humanoid")
	h.RequiresNeck, h.DisplayDistanceType = false, Enum.HumanoidDisplayDistanceType.None
	h.Parent = m
	m.PrimaryPart = r
	m.Parent = parent
	return m, r
end
local function person(look: string?): (Model, BasePart)
	local rigs = ReplicatedStorage:FindFirstChild("StoryRigs")
	local from = rigs and (look and rigs:FindFirstChild(look) or rigs:FindFirstChild("Hushed"))
	if not from then
		-- The bodies could not be made: a grey block still shows where the enemy is.
		local m, r = plain(home())
		r.Transparency, r.Size, r.Color = 0, Vector3.new(2, 5, 1.4), Color3.fromRGB(126, 126, 134)
		return m, r
	end
	local m = from:Clone() :: Model
	local r = m:FindFirstChild("HumanoidRootPart") :: BasePart
	r.Anchored = true
	m.Parent = home()
	return m, r
end
local function target(id: any): CFrame?
	local list = workspace:FindFirstChild("StoryBodies")
	local p = list and list:FindFirstChild(tostring(id)) :: BasePart?
	return if p then p.CFrame else nil
end
local function clear(o: One)
	if all[o.id] == o then all[o.id] = nil end
	if o.creature then o.creature:destroy() end
	if o.scene then for _, i in o.scene.mine do i:Destroy() end end
	if o.model then o.model:Destroy() end
end

function Cast.body(info: any, f: any): Model?
	origin = info.origin
	f.name = Text.get(f.name)
	if all[f.id] then clear(all[f.id]) end
	local at = target(f.id) or CFrame.new(origin + Vector3.new(0, 3, 0))
	local file = f.body and fileOf(f.body)
	local o: One = { id = f.id, body = f.body, model = nil, root = nil, creature = nil, cf = at, was = at.Position, goal = nil, hidden = false, gone = nil, mode = "rest", dead = false, scene = nil, file = file }
	local m, r
	if file and file.creature then
		m, r = plain(home())
		o.creature = Creature.new(file.creature, m)
		o.scene = sceneFor(o)
	else
		m, r = person(f.look or f.kind)
		if file then o.scene = sceneFor(o) end
	end
	r.CFrame = at
	o.model, o.root = m, r
	all[f.id] = o
	return m
end
function Cast.boss(id: any): any local o = all[id]; return if o then o.scene else nil end

---------------------------------------------------------------- What the server says
local function pose(o: One, names: { string? }, time: number?)
	if o.creature then o.creature:pose(names, time) end
end
function Cast.message(kind: string, info: any)
	if kind == "boss" or kind == "pose" then
		local o = all[info.id]
		if o then
			o.mode = info.mode
			local n = tostring(info.phase or "")
			pose(o, { info.attack and info.attack .. n, info.attack, info.mode .. n, info.mode }, if info.mode == "show" then math.min(0.5, (info.time or 0.6) * 0.6) elseif info.mode == "open" then 0.25 else 0.4)
			if info.mode == "dead" then o.dead = true end
		end
	elseif kind == "land" then
		-- The blow itself: the body swings through as the mark lands.
		for _, o in all do if o.creature and o.mode == "show" then pose(o, { (info.attack or "") .. "Hit", info.attack }, 0.12) end end
	elseif kind == "foe" then
		local o = all[info.id]
		if o then
			local out = o.hidden and not info.hidden
			o.hidden = info.hidden
			if info.hidden then MoveFx.land(o.cf.Position - Vector3.new(0, 2.6, 0), false)
			elseif out and info.x then
				local at = origin + Vector3.new(info.x, Cast.floor(info.x, info.z), info.z)
				o.cf = CFrame.new(at + Vector3.new(0, 3, 0))
				MoveFx.land(at, true)
			end
		end
	elseif kind == "fell" then
		local o = all[info.id]
		if o then o.dead = true; pose(o, { "dead" }, 0.4) end
	elseif kind == "thing" then
		local key = "thing:" .. info.id
		local o = all[key]
		if info.gone then if o then clear(o) end; return end
		local at = origin + Vector3.new(info.x, info.y or 0, info.z)
		local fx, fz = info.fx or 0, info.fz or 0
		local cf = CFrame.lookAt(at, at + Vector3.new(fx, 0, if fx == 0 and fz == 0 then 1 else fz))
		if o and o.body ~= info.body then clear(o); o = nil :: any end
		if not o then
			local file = fileOf(info.body)
			if not file then return end
			o = { id = key, body = info.body, model = nil, root = nil, creature = Creature.new(file.creature, home()), cf = cf, was = at, goal = cf, hidden = false, gone = nil, mode = "rest", dead = false, scene = nil, file = file }
			o.scene = sceneFor(o)
			all[key] = o
		end
		o.goal = cf
		if info.pose then pose(o, { info.pose }, 0.4) end
	end
	for _, o in table.clone(all) do
		local fn = o.file and o.file.on and o.file.on[kind]
		if fn and o.scene then
			o.scene.t = Cast.t
			local good, err = pcall(fn, info, o.scene)
			if not good then warn("boss", o.body, kind, err) end
		end
	end
end
-- A fighter's state from the snapshots.
function Cast.state(id: number, state: string)
	local o = all[id]
	if o and state == "dead" and not o.dead then o.dead = true; pose(o, { "dead" }, 0.4) end
end

---------------------------------------------------------------- Every frame, before the camera
-- alive(id) = whether the fight still has this fighter.
function Cast.step(dt: number, alive: (number) -> boolean)
	for n = #waiting, 1, -1 do
		local w = waiting[n]
		if Cast.t >= w.t then
			table.remove(waiting, n)
			local good, err = pcall(w.fn)
			if not good then warn("boss effect", err) end
		end
	end
	local k = 1 - math.exp(-dt * 16)
	for id, o in table.clone(all) do
		if type(id) == "number" and not alive(id) then
			-- Fades out where it lay instead of blinking away.
			MoveFx.sparks(CFrame.new(o.cf.Position) * CFrame.Angles(math.pi / 2, 0, 0), "Air", 8, 10, 1)
			clear(o)
			continue
		end
		local to = o.goal or target(id)
		if to then
			if (to.Position - o.cf.Position).Magnitude > 24 then o.cf = to; o.was = to.Position
			else o.cf = o.cf:Lerp(to, k) end
		end
		local v = (o.cf.Position - o.was) / math.max(dt, 1e-3)
		o.was = o.cf.Position
		local cf = if o.hidden then o.cf + AWAY else o.cf
		if o.root then
			o.root.CFrame = cf
			o.root.AssemblyLinearVelocity = if v.Magnitude > 90 then Vector3.zero else v
		end
		if o.creature then o.creature:step(if o.goal then cf else cf * CFrame.new(0, -3, 0), dt) end
		if o.file and o.file.frame and o.scene and o.scene then
			o.scene.t = Cast.t
			local good, err = pcall(o.file.frame, o.scene, dt)
			if not good then warn("boss frame", o.body, err); o.file = table.clone(o.file); o.file.frame = nil end
		end
	end
end
function Cast.clear()
	for _, o in table.clone(all) do clear(o) end
	table.clear(waiting)
	if folder then folder:Destroy(); folder = nil end
	place = nil
end
return Cast
