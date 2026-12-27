--!strict
-- What a fighter gives off: burning eyes and hands that grow with power, afterimages,
-- heat at the feet when sprinting, a kick of the element on every jump, and heavy landings.
local RunService = game:GetService("RunService")
local Grand = require(script.Parent.Grand)
local Palette = require(script.Parent.Palette)
local Quality = require(script.Parent.Quality)
local Tempo = require(script.Parent.Tempo)
local Aura = {}
type One = { model: Model, element: string, power: number, shown: number, surge: number, eyes: { ParticleEmitter }, hands: { ParticleEmitter }, feet: ParticleEmitter?, body: ParticleEmitter?, light: PointLight?, bits: { Instance }, ghosts: number, ghostAt: number, head: Instance? }
local all: { [Model]: One } = {}
local UPWARD = Grand.UPWARD
local FLAT = Vector3.new(1, 0, 1)
-- How much each element's haze adds light rather than covering what is behind it.
local SHINE = { Fire = 1, Water = 0.35, Earth = 0, Air = 0.2 }

local function clear(o: One)
	for _, b in o.bits do b:Destroy() end
	o.bits, o.eyes, o.hands, o.feet, o.body, o.light = {}, {}, {}, nil, nil, nil
end
local function dress(o: One)
	clear(o)
	local ink, fire = Palette.of(o.element, o.model).ink, o.element == "Fire"
	local function on(part: BasePart, cf: CFrame, s: Grand.Spray): ParticleEmitter
		local a = Grand.spot(part, cf)
		table.insert(o.bits, a)
		return Grand.emitter(a, s)
	end
	local head = o.model:FindFirstChild("Head") :: BasePart?
	o.head = head
	if head then
		local s = head.Size
		for _, side in { -1, 1 } do
			local at = CFrame.new(side * s.X * 0.17, s.Y * 0.09, -s.Z * 0.52)
			table.insert(o.eyes, on(head, at, { tex = "glow", color = { ink[1], ink[2] }, size = 0.3, clear = { 1, 0.45, 1 }, life = { 0.16 }, rate = 22, lock = true, front = 0.3, bright = 1, glow = 0.4 }))
			-- Streaks left in the air by the eyes when the head moves.
			table.insert(o.eyes, on(head, at, { tex = "glow", color = { ink[2], ink[3] }, size = { 0.2, 0 }, clear = { 0.5, 1 }, life = { 0.2 }, rate = 40 * Quality.level / 3, front = 0.1, bright = 1.1, glow = 0.5 }))
		end
	end
	for _, n in { "RightHand", "LeftHand" } do
		local hand = o.model:FindFirstChild(n) :: BasePart?
		if hand then
			table.insert(o.hands, on(hand, CFrame.new(0, -0.2, 0) * UPWARD, { tex = if fire then "flame" else "smoke", color = { ink[2], ink[3], ink[4] }, size = { 0.6, 1.1, 0.3 }, clear = { 0.3, 0.4, 1 }, life = { 0.18, 0.36 }, speed = { 1, 4 }, spread = 30, rate = 34 * Quality.level / 3, turn = 200, fall = Vector3.new(0, 14, 0), bright = if fire then 1.7 else 1, glow = SHINE[o.element] * 0.6, front = -0.4 }))
			table.insert(o.hands, on(hand, CFrame.new(0, -0.2, 0), { tex = "glow", color = { ink[2], ink[3] }, size = 1.5, clear = { 1, 0.9, 1 }, life = { 0.2 }, rate = 12, lock = true, front = -0.2, glow = 0.4 }))
		end
	end
	local root = o.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		o.feet = on(root, CFrame.new(0, -2.8, 0.4) * CFrame.Angles(0.5, math.pi, 0), { tex = if fire then "flame" else "smoke", color = { ink[1], ink[2], ink[3] }, size = { 0.5, 1.6, 0.4 }, clear = { 0.25, 0.4, 1 }, life = { 0.25, 0.5 }, speed = { 4, 12 }, spread = 25, rate = 30 * Quality.level / 3, turn = 160, fall = Vector3.new(0, 10, 0), bright = if fire then 2 else 1, glow = SHINE[o.element] })
		o.body = on(root, CFrame.new(0, -2.4, 0) * UPWARD, { tex = if fire then "flame" else "smoke", color = { ink[2], ink[3], ink[4] }, size = { 1.6, 3, 0.4 }, clear = { 1, 0.62, 1 }, life = { 0.4, 0.7 }, speed = { 5, 11 }, spread = 16, rate = 26 * Quality.level / 3, turn = 120, bright = if fire then 1.8 else 1, front = -1.6, glow = SHINE[o.element] })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = ink[3], 14, 0, root
		o.light = l
		table.insert(o.bits, l)
	end
end
function Aura.attach(model: Model, element: string)
	local o: One = { model = model, element = element, power = 0, shown = 0, surge = 0, eyes = {}, hands = {}, bits = {}, ghosts = 0, ghostAt = 0 }
	all[model] = o
	dress(o)
end
function Aura.detach(model: Model) if all[model] then clear(all[model]); all[model] = nil end end
function Aura.element(model: Model, e: string)
	local o = all[model]
	if o and o.element ~= e then o.element = e; dress(o) end
end
-- After another theme is put on (Palette.wear).
function Aura.refresh(model: Model) if all[model] then dress(all[model]) end end
-- 0 to 1: how close this fighter is to an ultimate.
function Aura.power(model: Model, k: number) if all[model] then all[model].power = k end end
-- Everything lit at full for a moment, as when an attack gathers.
function Aura.surge(model: Model, time: number) if all[model] then all[model].surge = math.max(all[model].surge, time) end end

local LIMB = { Head = true, UpperTorso = true, LowerTorso = true, RightUpperArm = true, RightLowerArm = true, RightHand = true, LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true, LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true }
local holder = Instance.new("Folder")
holder.Name = "Ghosts"
holder.Parent = workspace
-- The body itself vanishes for a while (0 brings it back).
local hidden: { [Model]: { [BasePart | Decal]: number } } = {}
function Aura.fade(model: Model, time: number)
	local was = hidden[model]
	if was then
		for p, v in was do (p :: any).LocalTransparencyModifier = v end
		hidden[model] = nil
	end
	if time <= 0 then return end
	local now: { [BasePart | Decal]: number } = {}
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") or p:IsA("Decal") then now[p] = p.LocalTransparencyModifier; p.LocalTransparencyModifier = 1 end
	end
	hidden[model] = now
	Tempo.after(time, function() if hidden[model] == now then Aura.fade(model, 0) end end)
end
-- A burning copy of the body, left behind in the pose it had.
function Aura.ghost(model: Model, element: string, time: number, clear0: number?)
	local ink = Palette.of(element, model).ink
	-- Air's ink is nearly white, and neon white hides the fighter in front of it.
	local pale = element == "Air"
	clear0 = math.max(clear0 or 0.35, if pale then 0.62 else 0)
	local set: { BasePart } = {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and LIMB[p.Name] then
			local g = p:Clone()
			g:ClearAllChildren()
			g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
			g.Material, g.Color = if pale then Enum.Material.SmoothPlastic else Enum.Material.Neon, ink[3]
			if g:IsA("MeshPart") then g.TextureID = "" end
			g.Transparency, g.CFrame, g.Parent = clear0 or 0.35, p.CFrame, holder
			table.insert(set, g)
		end
	end
	local from = clear0 or 0.35
	Tempo.run(time, function(k)
		for _, g in set do g.Transparency = from + (1 - from) * k; g.Color = ink[3]:Lerp(ink[4], k) end
	end, function() for _, g in set do g:Destroy() end end)
end
-- Afterimages for the next `n` steps of movement.
function Aura.ghosts(model: Model, n: number) if all[model] then all[model].ghosts = Quality.n(n); all[model].ghostAt = 0 end end

function Aura.jump(model: Model)
	local o, root = all[model], model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not o or not root then return end
	Palette.hand = { model = model, element = o.element }
	local foot = CFrame.new(root.Position - Vector3.new(0, 2.7, 0))
	Grand.shock(foot * UPWARD, o.element, 9, 0.3, 0.2)
	Grand.body(foot * CFrame.Angles(-math.pi / 2, 0, 0), o.element, 7, 1.7, 16, 60, 0.35, 2)
	if o.element == "Earth" then Grand.debris(foot.Position, 6, 1.5, 12) elseif o.element == "Fire" then Grand.sparks(foot * UPWARD, "Fire", 8, 22, 60, 30, 0.5) end
	Palette.hand = nil
end
-- `force`: how hard, 0 to 1.
function Aura.land(model: Model, force: number)
	local o, root = all[model], model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not o or not root then return end
	Palette.hand = { model = model, element = o.element }
	local foot = root.Position - Vector3.new(0, 2.85, 0)
	Grand.shock(CFrame.new(foot + Vector3.new(0, 0.2, 0)) * UPWARD, o.element, 7 + 12 * force, 0.32, 0.1)
	Grand.smoke(CFrame.new(foot) * UPWARD, 3 + 5 * force, 1.6 + 2 * force, 8 + 10 * force, 85, 0.7, Color3.fromRGB(150, 132, 112))
	if force > 0.45 then
		Grand.cracks(foot + Vector3.new(0, 0.1, 0), o.element, 3.5 + 5 * force, 6, 1.1)
		Grand.debris(foot, 4 + 6 * force, 2, 12 + 12 * force)
	end
	Palette.hand = nil
end

RunService.RenderStepped:Connect(function(dt)
	for model, o in all do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not model.Parent or not root then clear(o); all[model] = nil; continue end
		-- An avatar that finishes loading late swaps its parts, and the glow with them.
		if o.head and not o.head:IsDescendantOf(model) then o.head = nil end
		if not o.head and model:FindFirstChild("Head") then dress(o) end
		o.surge -= dt
		local want = if o.surge > 0 then 1 else o.power
		o.shown += (want - o.shown) * math.min(1, dt * (if want > o.shown then 10 else 3))
		local k = o.shown
		-- A body left out of somebody's close-up (the Director makes it see-through) must not leave
		-- its glowing eyes and its smoke floating there.
		local out = o.head ~= nil and (o.head :: BasePart).LocalTransparencyModifier >= 1
		if out then k = 0 end
		for _, e in o.eyes do e.Enabled = k > 0.9; if out then e:Clear() end end
		for _, e in o.hands do e.Enabled = k > 0.35; e.TimeScale = Tempo.rate; if out then e:Clear() end end
		local v = root.AssemblyLinearVelocity
		local speed = (v * FLAT).Magnitude
		if o.feet then o.feet.Enabled = speed > 13 and math.abs(v.Y) < 8 and not out end
		if o.body then o.body.Enabled = k > 0.96; if out then o.body:Clear() end end
		if o.light then o.light.Brightness = 0.6 * k * k end
		if o.ghosts > 0 then
			o.ghostAt -= dt
			if o.ghostAt <= 0 then
				o.ghostAt = 0.045
				o.ghosts -= 1
				Aura.ghost(model, o.element, 0.3)
			end
		end
	end
end)
return Aura
