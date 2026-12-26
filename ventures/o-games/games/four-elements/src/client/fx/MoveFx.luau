--!strict
-- One look per move, built from a few cheap shapes: hollow shockwaves, curved slashes,
-- jets, spikes, columns and whirls. Drawn at the moment of contact, in front of the user.
local Debris = game:GetService("Debris")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Anim = require(script.Parent.Anim)
local Palette = require(script.Parent.Palette)
local MoveFx = {}

-- { core, body, dark }
local PLAIN = {
	Fire = { Color3.fromRGB(255, 232, 150), Color3.fromRGB(255, 122, 36), Color3.fromRGB(196, 38, 16) },
	Water = { Color3.fromRGB(214, 246, 255), Color3.fromRGB(66, 172, 250), Color3.fromRGB(22, 84, 190) },
	Earth = { Color3.fromRGB(226, 200, 142), Color3.fromRGB(148, 122, 88), Color3.fromRGB(84, 68, 54) },
	Air = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 232, 226), Color3.fromRGB(120, 176, 178) },
}
local INK = Palette.table(function(look, element)
	return if look == Palette.Base[element] then (PLAIN :: any)[element] else { look.ink[1], look.ink[3], look.ink[4] }
end)
local P = "rbxasset://textures/particles/"
local PUFF = { Fire = P .. "fire_main.dds", Water = P .. "smoke_main.dds", Earth = P .. "smoke_main.dds", Air = P .. "smoke_main.dds" }
local GLOW = { Fire = 0.75, Water = 0.25, Earth = 0, Air = 0.1 }
local few = if UserInputService.TouchEnabled then 0.6 else 1 -- phones draw fewer particles

local folder = Instance.new("Folder")
folder.Name = "MoveFx"
folder.Parent = workspace

-- Run `step(k)` with k going 0 to 1 over `time`, then clean up.
local function run(time: number, step: (number) -> (), done: () -> ())
	local t = 0
	local c: RBXScriptConnection
	c = RunService.RenderStepped:Connect(function(dt)
		t += dt
		step(math.min(1, t / time))
		if t >= time then c:Disconnect(); done() end
	end)
end
local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function part(size: Vector3, color: Color3, material: Enum.Material): Part
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material = size, color, material
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
local function holder(cf: CFrame): Part
	local p = part(Vector3.one * 0.1, Color3.new(), Enum.Material.Plastic)
	p.Transparency, p.CFrame, p.Parent = 1, cf, folder
	return p
end
local function beam(host: Instance, a: Attachment, b: Attachment, c0: number, c1: number, w0: number, w1: number, color: ColorSequence, glow: number, face: boolean): Beam
	local x = Instance.new("Beam")
	x.Attachment0, x.Attachment1, x.CurveSize0, x.CurveSize1, x.Width0, x.Width1 = a, b, c0, c1, w0, w1
	x.Color, x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments = color, glow, 0.2, face, 16
	x.Parent = host
	return x
end
local function anchor(host: BasePart, cf: CFrame): Attachment
	local a = Instance.new("Attachment")
	a.CFrame = cf
	a.Parent = host
	return a
end

-- A hollow ring lying in the plane of `cf` (its up axis is the ring's axis).
function MoveFx.wave(cf: CFrame, el: string, r0: number, r1: number, width: number, time: number)
	if el == "Air" and Anim.striking(cf.Position) then return end -- a gust has a direction: no ring round it
	local ink = (INK :: any)[el]
	local host = holder(cf)
	-- Beams leave an attachment along its X axis and lie flat across its Z axis.
	local a = anchor(host, CFrame.new())
	local b = anchor(host, CFrame.new())
	local color = ColorSequence.new(ink[1], ink[2])
	local one, two = beam(host, a, b, 0, 0, width, width, color, (GLOW :: any)[el], false), beam(host, b, a, 0, 0, width, width, color, (GLOW :: any)[el], false)
	run(time, function(k)
		local r = r0 + (r1 - r0) * out(k)
		-- Ring lies in the host's XZ plane: points at +-X, tangents along Z.
		a.CFrame = CFrame.fromMatrix(Vector3.new(-r, 0, 0), Vector3.zAxis, Vector3.xAxis)
		b.CFrame = CFrame.fromMatrix(Vector3.new(r, 0, 0), Vector3.zAxis, Vector3.xAxis)
		local c = r * 4 / 3
		one.CurveSize0, one.CurveSize1 = c, -c
		two.CurveSize0, two.CurveSize1 = -c, c
		local w = width * (1 - k)
		one.Width0, one.Width1, two.Width0, two.Width1 = w, w, w, w
		one.Transparency = NumberSequence.new(k * k)
		two.Transparency = one.Transparency
	end, function() host:Destroy() end)
end

-- A curved blade that sweeps open: `cf` looks along the cut, rolled to tilt it.
function MoveFx.slash(cf: CFrame, el: string, reach: number, width: number, time: number, drift: number?)
	local ink = (INK :: any)[el]
	local host = holder(cf)
	local a = anchor(host, CFrame.fromMatrix(Vector3.new(-reach * 0.8, 0, 0), -Vector3.zAxis, Vector3.xAxis))
	local b = anchor(host, CFrame.fromMatrix(Vector3.new(reach * 0.8, 0, 0), Vector3.zAxis, Vector3.xAxis))
	local x = beam(host, a, b, reach, reach, 0.05, 0.05, ColorSequence.new(ink[1], ink[2]), (GLOW :: any)[el], false)
	local y = beam(host, a, b, reach * 0.86, reach * 0.86, 0.05, 0.05, ColorSequence.new(ink[2], ink[3]), (GLOW :: any)[el], true)
	run(time, function(k)
		host.CFrame = cf * CFrame.new(0, 0, -(drift or 1.5) * out(k))
		local w = width * math.sin(math.pi * math.clamp(k * 1.1 + 0.12, 0, 1))
		x.Width0, x.Width1, y.Width0, y.Width1 = w * 0.25, w, w * 0.1, w * 0.4
		-- The blade is drawn from one end to the other, then fades behind itself.
		local head, tail = math.clamp(k * 2.6, 0.02, 1), math.clamp(k * 2 - 1, 0, 0.97)
		local keys = { NumberSequenceKeypoint.new(0, if tail > 0 then 1 else 0.6) }
		if tail > 0.01 and tail < head - 0.02 then table.insert(keys, NumberSequenceKeypoint.new(tail, 1)) end
		if head < 0.98 then
			table.insert(keys, NumberSequenceKeypoint.new(head, 0.05))
			table.insert(keys, NumberSequenceKeypoint.new(math.min(0.99, head + 0.01), 1))
			table.insert(keys, NumberSequenceKeypoint.new(1, 1))
		else
			table.insert(keys, NumberSequenceKeypoint.new(1, k * k))
		end
		x.Transparency = NumberSequence.new(keys)
		y.Transparency = x.Transparency
	end, function() host:Destroy() end)
end

-- Puffs of the element, thrown along the look direction of `cf`.
function MoveFx.jet(cf: CFrame, el: string, count: number, size: number, speed: number, spread: number, life: number)
	local ink = (INK :: any)[el]
	local host = holder(cf)
	local a = anchor(host, CFrame.new())
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.EmissionDirection = (PUFF :: any)[el], Enum.NormalId.Front
	e.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, ink[1]), ColorSequenceKeypoint.new(0.35, ink[2]), ColorSequenceKeypoint.new(1, ink[3]) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.35), NumberSequenceKeypoint.new(0.5, size), NumberSequenceKeypoint.new(1, size * 0.6) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if el == "Fire" then 0 else 0.35), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime, e.Speed, e.Drag = NumberRange.new(life * 0.6, life), NumberRange.new(speed * 0.45, speed), 3
	e.SpreadAngle, e.Rotation, e.RotSpeed = Vector2.new(spread, spread), NumberRange.new(0, 360), NumberRange.new(-160, 160)
	e.LightEmission, e.Enabled = (GLOW :: any)[el], false
	e.Parent = a
	e:Emit(math.ceil(count * few))
	Debris:AddItem(host, life + 0.1)
end

-- Bright streaks that fly with the blow. This is what sells a hit.
-- Told when the sparks are those of a guard taking an act's blow; answers true to draw it itself.
MoveFx.guarded = nil :: ((Vector3) -> boolean)?
function MoveFx.sparks(cf: CFrame, el: string, count: number, speed: number, spread: number, fall: number?)
	local own = MoveFx.guarded
	if own and el == "Air" and own(cf.Position) then return end
	local ink = (INK :: any)[el]
	local host = holder(cf)
	local a = anchor(host, CFrame.new())
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.EmissionDirection, e.Orientation = P .. "SquareParticle.png", Enum.NormalId.Front, Enum.ParticleOrientation.VelocityParallel
	e.Color = ColorSequence.new(ink[1], ink[2])
	e.Size = NumberSequence.new(if el == "Earth" then 0.28 else 0.2, 0)
	e.Squash = NumberSequence.new(if el == "Earth" then 0 else 2.2)
	e.Lifetime, e.Speed, e.Drag = NumberRange.new(0.14, 0.38), NumberRange.new(speed * 0.4, speed), 4
	e.Acceleration, e.SpreadAngle = Vector3.new(0, -(fall or 30), 0), Vector2.new(spread, spread)
	e.LightEmission, e.Enabled = if el == "Earth" then 0 else 0.9, false
	e.Parent = a
	e:Emit(math.ceil(count * few))
	Debris:AddItem(host, 0.5)
end

-- Rock (or any solid) that bursts out of the floor and sinks back.
function MoveFx.spike(at: Vector3, lean: CFrame, size: Vector3, el: string, stay: number)
	local ink = (INK :: any)[el]
	local p = part(size, ink[3]:Lerp(ink[2], math.random()), if el == "Earth" then Enum.Material.Slate else Enum.Material.Neon)
	local up = CFrame.new(at) * lean * CFrame.new(0, size.Y * 0.32, 0)
	local down = up * CFrame.new(0, -size.Y, 0)
	p.CFrame, p.Parent = down, folder
	TweenService:Create(p, TweenInfo.new(0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = up }):Play()
	task.delay(stay, function()
		TweenService:Create(p, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = down }):Play()
	end)
	Debris:AddItem(p, stay + 0.35)
end

-- A standing column of water that shoots up, thins and drops.
function MoveFx.column(at: Vector3, el: string, radius: number, height: number, time: number)
	local ink = (INK :: any)[el]
	for i, s in { 1, 0.62 } do
		local p = part(Vector3.new(0.1, 1, 1), if i == 1 then ink[2] else ink[1], if i == 1 then Enum.Material.Glass else Enum.Material.Neon)
		p.Shape = Enum.PartType.Cylinder
		p.Parent = folder
		run(time, function(k)
			local h = height * (if k < 0.35 then out(k / 0.35) else 1 - ((k - 0.35) / 0.65) ^ 2) + 0.05
			local r = radius * s * (0.7 + 0.5 * k)
			p.Size = Vector3.new(h, r * 2, r * 2)
			p.CFrame = CFrame.new(at + Vector3.new(0, h / 2, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			p.Transparency = (if i == 1 then 0.4 else 0.25) + 0.6 * k
		end, function() p:Destroy() end)
	end
end

-- Stacked arcs turning around a vertical axis: a whirlwind.
function MoveFx.whirl(at: Vector3, el: string, radius: number, height: number, time: number, arms: number)
	local ink = (INK :: any)[el]
	local host = holder(CFrame.new(at))
	local arcs = {}
	for i = 1, arms do
		local u = i / arms
		local r = radius * (0.35 + 0.65 * u)
		local spin = holder(CFrame.new(at))
		spin.Parent = host
		local a = anchor(spin, CFrame.fromMatrix(Vector3.new(-r, 0, 0), Vector3.zAxis, Vector3.xAxis))
		local b = anchor(spin, CFrame.fromMatrix(Vector3.new(r, 0, 0), Vector3.zAxis, Vector3.xAxis))
		local x = beam(spin, a, b, r * 4 / 3, -r * 4 / 3, 0.1, 0.3 + u * 0.35, ColorSequence.new(ink[2], ink[1]), 0.3, true)
		table.insert(arcs, { spin = spin, beam = x, y = height * u, a = i * 2.4 })
	end
	run(time, function(k)
		for _, s in arcs do
			s.spin.CFrame = CFrame.new(at + Vector3.new(0, s.y * out(math.min(1, k * 3)), 0)) * CFrame.Angles(0.12, -s.a - k * time * 15, 0)
			local fade = math.max(1 - k * 8, (k - 0.7) / 0.3, 0.45)
			local mid = math.min(1, fade)
			s.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.65, mid), NumberSequenceKeypoint.new(1, 1) })
		end
	end, function() host:Destroy() end)
end

-- A water lash or wall rolling forward: a tall arc that travels.
function MoveFx.surge(cf: CFrame, el: string, width: number, height: number, distance: number, time: number)
	local ink = (INK :: any)[el]
	local rows = {}
	local host = holder(cf)
	for i = 0, 3 do
		local a = anchor(host, CFrame.new())
		local b = anchor(host, CFrame.new())
		local x = beam(host, a, b, width * 0.3, width * 0.3, 1, 1, ColorSequence.new(if i == 3 then ink[1] else ink[2]:Lerp(ink[3], 0.6 - i * 0.2)), 0.15, true)
		table.insert(rows, { a = a, b = b, beam = x, u = (i + 0.5) / 4 })
	end
	run(time, function(k)
		local rise = math.sin(math.pi * math.clamp(k * 1.15 + 0.1, 0, 1))
		for _, s in rows do
			-- The crest runs ahead of the foot of the wave.
			local z = -distance * k - s.u * s.u * height * 0.7
			local y = height * rise * s.u
			s.a.CFrame = CFrame.fromMatrix(Vector3.new(-width / 2, y, z + 2), -Vector3.zAxis, Vector3.yAxis)
			s.b.CFrame = CFrame.fromMatrix(Vector3.new(width / 2, y, z + 2), Vector3.zAxis, Vector3.yAxis)
			local w = height * rise * 0.42
			s.beam.Width0, s.beam.Width1 = w * 0.5, w * 0.5
			s.beam.Transparency = NumberSequence.new(math.clamp(0.12 + (k - 0.6) * 2.2, 0.12, 1))
		end
	end, function() host:Destroy() end)
end

-- Small stones. Never bigger than a fist, so the fighters stay visible.
function MoveFx.chips(at: Vector3, color: Color3, n: number, speed: number)
	for _ = 1, math.ceil(n * few) do
		local s = 0.25 + math.random() * 0.55
		local p = part(Vector3.new(s, s * 0.8, s), color, Enum.Material.Slate)
		local v = Vector3.new(math.random() - 0.5, 0.7 + math.random() * 0.8, math.random() - 0.5) * speed
		local turn = Vector3.new(math.random(), math.random(), math.random()) * 9
		p.Parent = folder
		local life = 0.45 + math.random() * 0.3
		run(life, function(k)
			local t = k * life
			p.CFrame = CFrame.new(at + v * t - Vector3.new(0, 55 * t * t, 0)) * CFrame.Angles(turn.X * t, turn.Y * t, turn.Z * t)
		end, function() p:Destroy() end)
	end
end

-- Later, with the theme of the one who does it now.
local function later(seconds: number, fn: () -> ())
	local h = Palette.hand
	task.delay(seconds, function() Palette.with(h and h.model, h and h.element, fn) end)
end
local ROCK = Color3.fromRGB(120, 104, 88)
local DOWN = CFrame.Angles(-math.pi / 2, 0, 0) -- aims a jet at the floor
local UP = CFrame.Angles(math.pi / 2, 0, 0)

-- `cf`: at chest height, looking at the opponent. `foot`: the same on the floor.
type Look = (cf: CFrame, foot: CFrame, x: any) -> ()
local x = MoveFx
local function ringForward(cf: CFrame, el: string, z: number, r: number, w: number, t: number)
	x.wave(cf * CFrame.new(0, 0, -z) * UP, el, 0.4, r, w, t)
end
local LOOK: { [string]: Look } = {
	FireStrike1 = function(cf) x.jet(cf * CFrame.new(0.4, 0.3, -2.4), "Fire", 7, 1.3, 30, 9, 0.28) end,
	FireStrike2 = function(cf) x.slash(cf * CFrame.new(0, 0.4, -1) * CFrame.Angles(0, 0, 0.15), "Fire", 2.6, 1.1, 0.2) end,
	FireStrike3 = function(cf) x.jet(cf * CFrame.new(0.3, 0, -3) * CFrame.Angles(0.15, 0, 0), "Fire", 9, 1.5, 34, 12, 0.3) end,
	FireStrike4 = function(cf, foot)
		x.slash(cf * CFrame.new(0, 0.6, -1) * CFrame.Angles(0, 0, -1.1), "Fire", 3.6, 2, 0.28)
		x.jet(foot * CFrame.new(0, 0.5, -3) * CFrame.Angles(0.35, 0, 0), "Fire", 14, 2, 38, 24, 0.4)
	end,
	EmberRush = function(cf)
		x.jet(cf * CFrame.new(0, -0.6, 1) * CFrame.Angles(0, math.pi, 0), "Fire", 16, 2.2, 40, 12, 0.45) -- exhaust behind
		for i = 1, 3 do later(i * 0.05, function() ringForward(cf, "Fire", 2 + i * 3, 2.6 - i * 0.4, 0.5, 0.25) end) end
	end,
	EmberRushAir = function(_, foot)
		x.wave(foot * CFrame.new(0, 0.3, -2), "Fire", 1, 9, 1.4, 0.35)
		x.jet(foot * CFrame.new(0, 0.3, -2) * UP, "Fire", 18, 2.4, 40, 50, 0.45)
		x.chips(foot.Position, ROCK, 6, 22)
	end,
	FlareBurst = function(cf)
		for i = 0, 2 do later(i * 0.04, function() x.jet(cf * CFrame.new(0, 0, -2 - i * 2), "Fire", 12, 2.6 + i * 0.7, 62, 20, 0.45) end) end
		x.sparks(cf * CFrame.new(0, 0, -2), "Fire", 18, 90, 24)
	end,
	FlareBurstAir = function(cf)
		for i = 1, 8 do x.jet(cf * CFrame.Angles(0, i * math.pi / 4, 0) * CFrame.new(0, 0, -1), "Fire", 4, 2, 44, 8, 0.4) end
		x.wave(cf, "Fire", 1, 9, 1, 0.35)
	end,
	CinderKick = function(cf) x.slash(cf * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.pi / 2), "Fire", 4.6, 2.2, 0.34, 0.6) end,
	CinderKickAir = function(cf)
		for i = 0, 2 do later(i * 0.07, function() x.slash(cf * CFrame.new(0, -0.2 - i * 0.3, 0) * CFrame.Angles(0, i * 2.1, 0.3), "Fire", 4.4, 1.6, 0.24, 0.2) end) end
	end,
	Firebomb = function(cf) x.jet(cf * CFrame.new(0.5, 0.5, -2), "Fire", 10, 1.6, 26, 26, 0.35) end,
	Inferno = function(cf, foot)
		for i = 0, 11 do
			later(i * 0.05, function()
				x.jet(cf * CFrame.new(0, 0, -2) * CFrame.Angles(0, math.sin(i * 1.3) * 0.35, 0), "Fire", 10, 4.4, 95, 13, 0.55)
				if i % 3 == 0 then x.sparks(cf * CFrame.new(0, 0, -3), "Fire", 10, 120, 20); ringForward(cf, "Fire", 3 + i, 4 + i * 0.4, 1.2, 0.3) end
			end)
		end
		x.wave(foot * CFrame.new(0, 0.3, 0), "Fire", 2, 12, 1.5, 0.4)
	end,

	WaterStrike1 = function(cf) x.slash(cf * CFrame.new(0, 0.3, -1.5) * CFrame.Angles(0, 0, -0.2), "Water", 3.4, 1, 0.3) end,
	WaterStrike2 = function(cf) x.slash(cf * CFrame.new(0, 0.3, -1.5) * CFrame.Angles(0, 0, math.pi + 0.25), "Water", 3.4, 1, 0.3) end,
	WaterStrike3 = function(cf, foot) x.surge(foot * CFrame.new(0, 0, -1), "Water", 5, 3, 6, 0.32); x.sparks(cf * CFrame.new(0, 0, -3) * CFrame.Angles(0.6, 0, 0), "Water", 10, 34, 30, 90) end,
	WaterStrike4 = function(cf) x.slash(cf * CFrame.new(0, 0, -6) * CFrame.Angles(0, math.pi, 0.4), "Water", 4.2, 1.6, 0.34, 4) end,
	TideWhip = function(cf)
		-- The lash runs out to full reach, then snaps back.
		local ink = INK.Water
		local host = holder(cf)
		local a, b = anchor(host, CFrame.new(0.8, 0.3, -1) * CFrame.Angles(0, math.pi / 2, 0)), anchor(host, CFrame.new())
		local lash = beam(host, a, b, 6, -6, 0.9, 0.25, ColorSequence.new(ink[2], ink[1]), 0.3, true)
		local core = beam(host, a, b, 6, -6, 0.3, 0.1, ColorSequence.new(ink[1]), 0.8, true)
		run(0.36, function(k)
			local far = 23 * (if k < 0.35 then out(k / 0.35) else 1 - ((k - 0.35) / 0.65) ^ 2) + 1
			b.CFrame = CFrame.new(math.sin(k * 14) * 1.2, 0, -far) * CFrame.Angles(0, math.pi / 2, 0)
			local c = math.sin(k * 16) * far * 0.4
			lash.CurveSize0, lash.CurveSize1, core.CurveSize0, core.CurveSize1 = c, -c, c, -c
			lash.Transparency = NumberSequence.new(0.1 + 0.7 * k)
			core.Transparency = NumberSequence.new(k)
		end, function() host:Destroy() end)
	end,
	TideWhipAir = function(cf) x.slash(cf * CFrame.new(0, -0.5, -1) * CFrame.Angles(0, 0, -math.pi / 2), "Water", 5, 1.8, 0.36, 2) end,
	Geyser = function(_, foot)
		local at = (foot * CFrame.new(0, 0, -14)).Position
		x.column(at, "Water", 2.6, 17, 0.6)
		x.wave(CFrame.new(at + Vector3.new(0, 0.3, 0)), "Water", 1, 7, 1.2, 0.45)
		x.sparks(CFrame.new(at) * UP, "Water", 26, 80, 22, 120)
	end,
	Slipstream = function(cf, foot)
		x.wave(foot * CFrame.new(0, 0.4, 0), "Water", 1, 4.5, 0.8, 0.3)
		x.slash(cf * CFrame.new(0, -1.2, -1), "Water", 3.6, 1.4, 0.35, 9)
		x.sparks(foot * CFrame.new(0, 0.5, 0) * CFrame.Angles(0.5, math.pi, 0), "Water", 14, 44, 30, 90)
	end,
	Undertow = function(_, foot)
		x.surge(foot * CFrame.new(0, 0, -2), "Water", 11, 6, 7, 0.45)
		x.wave(foot * CFrame.new(0, 0.3, -7), "Water", 9, 1.5, 1.4, 0.4) -- closes inward: the pull
	end,
	GreatWave = function(cf, foot)
		x.surge(foot, "Water", 26, 13, 38, 0.95)
		later(0.12, function() x.surge(foot * CFrame.new(0, 0, 3), "Water", 20, 8, 34, 0.9) end)
		for i = 1, 5 do later(i * 0.12, function() x.sparks(foot * CFrame.new(math.random(-9, 9), 7, -i * 7) * CFrame.Angles(0.5, 0, 0), "Water", 14, 50, 45, 110) end) end
	end,

	EarthStrike1 = function(_, foot) x.chips((foot * CFrame.new(0, 0.2, -3)).Position, ROCK, 5, 16) end,
	EarthStrike2 = function(cf) x.sparks(cf * CFrame.new(0, 0, -2.6), "Earth", 12, 46, 26) end,
	EarthStrike3 = function(cf, foot) ringForward(cf, "Earth", 3, 3, 0.7, 0.24); x.chips((foot * CFrame.new(0, 0.2, -1)).Position, ROCK, 5, 16) end,
	EarthStrike4 = function(_, foot)
		for i = -1, 1 do x.spike((foot * CFrame.new(i * 1.5, 0, -4)).Position, foot.Rotation * CFrame.Angles(-0.35, i * 0.4, -i * 0.25), Vector3.new(1.1, 4.4, 1.1), "Earth", 0.35) end
	end,
	StoneShot = function(cf) x.sparks(cf * CFrame.new(0.4, 0, -2.4), "Earth", 14, 40, 40); ringForward(cf, "Earth", 2.4, 2.6, 0.6, 0.22) end,
	Pillar = function(_, foot)
		local at = (foot * CFrame.new(0, 0, -9)).Position
		x.spike(at, foot.Rotation, Vector3.new(3, 8, 3), "Earth", 0.55)
		for i = 1, 5 do local a = i * 1.26; x.spike(at + Vector3.new(math.cos(a), 0, math.sin(a)) * 3, CFrame.Angles(math.sin(a) * 0.5, 0, -math.cos(a) * 0.5), Vector3.new(1.1, 3.4, 1.1), "Earth", 0.45) end
		x.chips(at, ROCK, 8, 26)
	end,
	Bulwark = function(_, foot) x.jet(foot * CFrame.new(0, 0.3, -6) * UP, "Earth", 10, 2.4, 16, 60, 0.5); x.chips((foot * CFrame.new(0, 0, -6)).Position, ROCK, 8, 24) end,
	Quake = function(_, foot)
		-- Three rings of rock run outward.
		for ring = 1, 3 do
			later((ring - 1) * 0.07, function()
				local n = 4 + ring * 3
				for i = 1, n do
					local a = i / n * math.pi * 2 + ring
					local dir = Vector3.new(math.cos(a), 0, math.sin(a))
					x.spike(foot.Position + dir * (1.5 + ring * 4), CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(-0.55, 0, 0), Vector3.new(1.1, 1.8 + ring * 0.6, 1), "Earth", 0.4)
				end
			end)
		end
		x.wave(foot * CFrame.new(0, 0.4, 0), "Earth", 2, 16, 2, 0.4)
	end,
	QuakeAir = function(_, foot)
		-- A crater: slabs tipped up around the fist.
		for i = 1, 9 do local a = i * 0.7; local dir = Vector3.new(math.cos(a), 0, math.sin(a)); x.spike(foot.Position + dir * 5, CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(-0.9, 0, 0), Vector3.new(3, 4, 0.9), "Earth", 0.7) end
		x.wave(foot * CFrame.new(0, 0.4, 0), "Earth", 2, 15, 2.4, 0.4)
		x.chips(foot.Position, ROCK, 14, 36)
	end,
	Upheaval = function(_, foot)
		-- Rows of huge teeth race out in every direction.
		for ring = 1, 5 do
			later((ring - 1) * 0.06, function()
				local n = 5 + ring * 2
				for i = 1, n do
					local a = i / n * math.pi * 2 + ring * 0.5
					local dir = Vector3.new(math.cos(a), 0, math.sin(a))
					x.spike(foot.Position + dir * (ring * 4.4), CFrame.lookAt(Vector3.zero, dir) * CFrame.Angles(-0.4, 0, 0), Vector3.new(1.5, 2.2 + ring * 0.6, 1.3), "Earth", 0.75)
				end
			end)
		end
		x.wave(foot * CFrame.new(0, 0.5, 0), "Earth", 3, 26, 3, 0.55)
		x.chips(foot.Position, ROCK, 18, 44)
	end,

	AirStrike1 = function(cf) x.slash(cf * CFrame.new(0, 0.6, -0.8) * CFrame.Angles(0, 0, 1.3), "Air", 2.8, 0.7, 0.2) end,
	AirStrike2 = function(cf) x.slash(cf * CFrame.new(0, 0.6, -0.5), "Air", 3.2, 0.7, 0.22) end,
	AirStrike3 = function(cf) ringForward(cf, "Air", 3, 2.2, 0.35, 0.2); later(0.05, function() ringForward(cf, "Air", 4.4, 3, 0.35, 0.22) end) end,
	AirStrike4 = function(cf, foot) x.slash(cf * CFrame.new(0, 1, -0.6) * CFrame.Angles(0, 0, 1.57), "Air", 4, 1, 0.3); x.whirl((foot * CFrame.new(0, 0, -3.5)).Position, "Air", 2.6, 7, 0.4, 4) end,
	GustPalm = function(cf)
		for i = 0, 3 do later(i * 0.04, function() ringForward(cf, "Air", 2.5 + i * 3, 1.8 + i * 1.1, 0.5, 0.26) end) end
		x.sparks(cf * CFrame.new(0, 0, -2), "Air", 20, 110, 16, 0)
	end,
	Cyclone = function(_, foot) x.whirl((foot * CFrame.new(0, 0, -5)).Position, "Air", 5, 11, 0.7, 8) end,
	Skystep = function(_, foot) x.wave(foot * CFrame.new(0, 0.4, 0), "Air", 0.5, 5, 0.6, 0.3); x.jet(foot * CFrame.new(0, 0.5, 0) * UP, "Air", 5, 1.8, 14, 50, 0.35) end,
	Crescent = function(cf) x.slash(cf * CFrame.new(0, 0, -1), "Air", 4.4, 1.2, 0.26, 5) end,
	Tempest = function(cf, foot)
		local at = (foot * CFrame.new(0, 0, -8)).Position
		x.whirl(at, "Air", 9.5, 22, 1.3, 14)
		x.whirl(at, "Air", 6, 28, 1.3, 8)
		for i = 0, 3 do later(i * 0.2, function() x.wave(CFrame.new(at + Vector3.new(0, 0.5, 0)), "Air", 17, 3, 0.8, 0.4) end) end
	end,
}
local AIR: { [string]: string } = { EmberRush = "EmberRushAir", FlareBurst = "FlareBurstAir", CinderKick = "CinderKickAir", TideWhip = "TideWhipAir", Quake = "QuakeAir" }

function MoveFx.contact(id: string, air: boolean, root: BasePart)
	local look = LOOK[if air then AIR[id] or id else id]
	if not look then return end
	local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local cf = CFrame.lookAt(root.Position, root.Position + (if flat.Magnitude > 0.1 then flat else Vector3.xAxis))
	-- The floor, for moves that hit it; in the air it is wherever the ground really is.
	look(cf, cf - Vector3.new(0, root.Position.Y - 0.2, 0), nil)
end

-- The blow itself: streaks thrown the way the victim is thrown.
function MoveFx.impact(at: Vector3, dir: Vector3, el: string, heavy: boolean)
	local cf = CFrame.lookAt(at, at + (if dir.Magnitude > 0.1 then dir else Vector3.xAxis))
	x.sparks(cf, el, if heavy then 24 else 12, if heavy then 100 else 64, if heavy then 38 else 28)
	x.wave(cf * UP, el, 0.3, if heavy then 4.4 else 2.4, if heavy then 0.8 else 0.45, if heavy then 0.24 else 0.16)
	if heavy then x.jet(cf, el, 7, 1.8, 26, 40, 0.34) end
end
-- A body meeting the floor at this place.
function MoveFx.land(at: Vector3, hard: boolean)
	local foot = CFrame.new(at + Vector3.new(0, 0.25, 0))
	x.wave(foot, "Earth", 0.8, if hard then 6 else 3.4, if hard then 0.9 else 0.5, 0.3)
	x.jet(foot * UP, "Earth", if hard then 8 else 4, 2, 9, 80, 0.5)
	if hard then x.chips(foot.Position, ROCK, 6, 18) end
end
-- An ultimate gathering: rings close in on the user.
function MoveFx.gather(root: BasePart, el: string, time: number)
	for i = 0, 3 do
		later(i * time / 5, function()
			if root.Parent then x.wave(CFrame.new(root.Position + Vector3.new(0, -2.4 + i * 1.4, 0)), el, 10 - i, 1, 0.9, time / 2.5) end
		end)
	end
end
return MoveFx
