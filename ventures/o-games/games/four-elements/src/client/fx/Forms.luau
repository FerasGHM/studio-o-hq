--!strict
-- The great shapes of water, earth and air: walls of water, whirlwinds, spikes, boulders,
-- a stone giant, lightning. Fire's own (serpent, bird, sun, pillar) are in Grand.
local Grand = require(script.Parent.Grand)
local Palette = require(script.Parent.Palette)
local Quality = require(script.Parent.Quality)
local Tempo = require(script.Parent.Tempo)
local Forms = {}
local V, C = Vector3.new, Color3.fromRGB
local INK, UPWARD = Grand.INK, Grand.UPWARD
local TAU = math.pi * 2
local function out(k: number): number return 1 - (1 - k) ^ 3 end

local folder = Instance.new("Folder")
folder.Name = "Forms"
folder.Parent = workspace

-- A strip that covers more than it glows, so water and wind keep their colour by day.
local function strip(host: Instance, a: Attachment, b: Attachment, tex: string, color: { Color3 }, w0: number, w1: number, clear: number, glow: number, long: number, scroll: number): Beam
	local x = Grand.ribbon(host, a, b, tex, color, w0, w1, clear, scroll, long, 1)
	x.LightEmission, x.Brightness = glow, 1
	return x
end
-- Fades a part when the lens is about to pass through it.
local function shy(p: BasePart, reach: number)
	local d = (workspace.CurrentCamera.CFrame.Position - p.Position).Magnitude - p.Size.Magnitude * 0.35
	p.LocalTransparencyModifier = math.clamp((reach - d) / reach, 0, 1)
end

-- A wall of water that rises, curls over and runs forward.
-- `foot`: floor, facing the way it runs.
function Forms.tide(foot: CFrame, wide: number, high: number, far: number, time: number, hold: number?)
	local ink = INK.Water
	local host = Grand.holder(foot)
	local n = if Quality.at(3) then 15 elseif Quality.at(2) then 10 else 7
	local cols = {}
	for i = 0, n - 1 do
		local u = i / (n - 1) * 2 - 1
		local a, b, c = Grand.spot(host), Grand.spot(host), Grand.spot(host)
		local w = wide / n
		local body = strip(host, a, b, "solid", { ink[4], ink[3] }, w * 2, w * 2, 0, 0, 1, 0)
		local shine = strip(host, a, b, "smoke", { ink[3], ink[2] }, w * 2.6, w * 3, 0.3, 0.1, high * 0.7, -1.2)
		local lip = strip(host, b, c, "smoke", { ink[2], ink[1] }, w * 3, w * 2, 0.1, 0.15, high * 0.4, -1.6)
		body.CurveSize0, shine.CurveSize0 = 0, 0
		local foam = Grand.emitter(b, { tex = "smoke", color = { ink[1], ink[2] }, size = { high * 0.2, high * 0.42, high * 0.46 }, clear = { 0.15, 0.35, 1 }, life = { 0.3, 0.6 }, speed = { 3, 9 }, spread = 60, rate = 22 * Quality.level / 3, turn = 90, fall = V(0, -22, 0), glow = 0.1 })
		local drops = Grand.emitter(b, { tex = "dot", color = { ink[1], ink[3] }, size = { 0.3, 0 }, life = { 0.4, 0.9 }, speed = { 6, 20 }, spread = 70, rate = 16 * Quality.level / 3, fall = V(0, -60, 0), squash = 1.6, facing = "along", glow = 0.5 })
		cols[i + 1] = { u = u, a = a, b = b, c = c, beams = { body, shine, lip }, sprays = { foam, drops }, lag = math.random(), thin = 0 }
	end
	hold = hold or 0
	Tempo.run(time, function(k)
		local rise = out(math.min(1, k * 3.4))
		local go = math.clamp((k - (hold :: number)) / (1 - (hold :: number)), 0, 1)
		local fall = math.clamp((k - 0.78) / 0.22, 0, 1)
		host.CFrame = foot * CFrame.new(0, 0, -far * go ^ 1.4)
		for _, x in cols do
			local h = high * rise * (1 - 0.3 * x.u * x.u) * (1 - 0.85 * fall * fall) * (0.95 + 0.07 * math.sin(k * 24 + x.lag * 6))
			local bend = high * (0.2 + 0.35 * k) * (1 + 0.4 * fall)
			local px, back = x.u * wide / 2, math.abs(x.u) * high * 0.3
			x.a.CFrame = CFrame.new(px, -1, back + 1.5)
			x.b.Position = V(px, h, back - bend * 0.45)
			x.c.Position = V(px, h * 0.78, back - bend)
			-- One solid body of water; it thins only where a fighter stands behind it.
			local thin = if Grand.covers(x.b.WorldPosition:Lerp(x.a.WorldPosition, 0.5), h * 0.9) then 0.72 else 0
			x.thin += (thin - x.thin) * 0.25
			for i, y in x.beams do
				local c = math.max(if i == 1 then x.thin else 0.25 + x.thin * 0.6, fall)
				-- The water thins out into its own foam at the top, so no strip shows an edge.
				y.Transparency = if i == 1 then NumberSequence.new({ NumberSequenceKeypoint.new(0, c), NumberSequenceKeypoint.new(0.62, c), NumberSequenceKeypoint.new(1, 1) }) else NumberSequence.new(c)
			end
		end
	end, function()
		for _, x in cols do for _, e in x.sprays do e.Enabled = false end; for _, y in x.beams do y.Enabled = false end end
		Tempo.clean(host, 1)
	end)
end

-- A turning funnel. `el` decides what it is made of. Returns a mover: call it with a new foot.
export type Twist = { move: (Vector3) -> (), stop: () -> () }
function Forms.twist(at: Vector3, el: string, r: number, high: number, time: number, flat: boolean?): Twist
	local ink = INK[el]
	local host = Grand.holder(CFrame.new(at))
	local rows = if Quality.at(3) then 8 elseif Quality.at(2) then 6 else 4
	local arcs = {}
	local tex = if el == "Fire" then "flame" else "smoke"
	for i = 1, rows do
		local u = (i - 0.5) / rows
		for j = 0, 1 do
			local a, b = Grand.spot(host), Grand.spot(host)
			local color = if (i + j) % 2 == 0 then { ink[1], ink[2] } else { ink[2], ink[3] }
			local w = high / rows * (if j == 0 then 1.7 else 0.32)
			local x = strip(host, a, b, if j == 0 then tex else "solid", color, w, w, 0, if el == "Earth" then 0 else 0.3, r * 2, 2.2)
			x.Segments = 14
			table.insert(arcs, { a = a, b = b, x = x, u = u, j = j, spin = 11 - 5 * u + j * 2, phase = i * 2.1 + j * 2.6, clear = if el == "Air" then (if j == 0 then 0.62 else 0.4) elseif j == 0 then 0.3 else 0.25 })
		end
	end
	local dust = Grand.emitter(Grand.spot(host, UPWARD), { tex = "smoke", color = { ink[2], ink[3] }, size = { r * 0.3, r * 0.7, r * 0.9 }, clear = { 0.5, 0.6, 1 }, life = { 0.5, 0.9 }, speed = { high * 0.4, high * 1.1 }, spread = 24, rate = 22 * Quality.level / 3, turn = 180, glow = 0.1 })
	local bits = Grand.emitter(Grand.spot(host, UPWARD), { tex = "dot", color = { ink[1], ink[3] }, size = { 0.3, 0.2, 0 }, life = { 0.4, 0.9 }, speed = { high * 0.6, high * 1.6 }, spread = 40, rate = 34 * Quality.level / 3, squash = 2, facing = "along", glow = 0.4 })
	local live, foot = true, at
	local t = 0
	local function shut()
		if not live then return end
		live = false
		dust.Enabled, bits.Enabled = false, false
		for _, s in arcs do s.x.Enabled = false end
		Tempo.clean(host, 0.9)
	end
	Tempo.run(time, function(k, dt)
		if not live then return end
		t += dt
		local open = out(math.min(1, k * 5)) * (1 - math.max(0, (k - 0.82) / 0.18) ^ 2)
		host.CFrame = CFrame.new(foot)
		for _, s in arcs do
			-- Narrow at the floor, wide at the top; or an even drum when `flat`.
			local rr = r * (if flat then 1 else 0.35 + 0.75 * s.u) * (0.4 + 0.6 * open) * (if s.j == 0 then 1 else 1.08)
			local w = s.phase + t * s.spin
			local sway = V(math.sin(t * 3 + s.u * 3), 0, math.cos(t * 2.6 + s.u * 3)) * r * 0.1 * s.u
			local function on(q: number): CFrame
				local p = V(math.cos(q) * rr, high * s.u * open + 0.4, math.sin(q) * rr) + sway
				return CFrame.fromMatrix(p, V(-math.sin(q), 0, math.cos(q)), Vector3.yAxis)
			end
			s.a.CFrame, s.b.CFrame = on(w), on(w + 2.2)
			s.x.CurveSize0, s.x.CurveSize1 = rr * 1.35, rr * 1.35
			local c = s.clear + (1 - s.clear) * (1 - open)
			if Grand.covers(s.a.WorldPosition:Lerp(s.b.WorldPosition, 0.5), high / rows * 2) then c = math.max(c, 0.85) end
			s.x.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.35, c), NumberSequenceKeypoint.new(0.75, c), NumberSequenceKeypoint.new(1, 1) })
		end
	end, shut)
	return { move = function(p: Vector3) foot = p end, stop = shut }
end

-- One spike of ice or rock that bursts out of the floor and sinks again.
function Forms.spike(at: Vector3, lean: Vector3, long: number, thick: number, el: string, stay: number)
	local ice = el == "Water"
	local up = (V(0, 1, 0) + lean).Unit
	local face = CFrame.lookAt(at, at + up) * UPWARD:Inverse()
	local set = {}
	for i = 0, if Quality.at(3) then 1 else 0 do
		local l, w = long * (1 - i * 0.45), thick * (1 - i * 0.3)
		-- Four corner wedges round one axis make a true point.
		local color = if ice then C(170, 226, 255):Lerp(C(90, 170, 240), math.random()) else C(150, 128, 104):Lerp(C(104, 88, 74), math.random())
		for q = 0, 3 do
			local p = Instance.new("CornerWedgePart")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Size, p.Color, p.Material = V(w * 0.5, l, w * 0.5), color:Lerp(Color3.new(), q * 0.05), if ice then Enum.Material.Ice else Enum.Material.Slate
			if ice then p.Transparency = 0.12; p.Reflectance = 0.12 end
			Grand.skin(p)
			local cf = face * CFrame.new(i * w * 0.5, 0, i * w * 0.3) * CFrame.Angles(i * 0.25, q * math.pi / 2 + 0.5, 0) * CFrame.new(-w * 0.25, 0, w * 0.25)
			p.Parent = folder
			table.insert(set, { p = p, cf = cf, l = l })
		end
	end
	Tempo.run(0.09, function(k)
		for _, s in set do s.p.CFrame = s.cf * CFrame.new(0, s.l * (-0.55 + 1.0 * out(k)), 0) end
	end)
	Tempo.run(stay, function() for _, s in set do shy(s.p, 5) end end, function()
		if ice then
			Grand.sparks(CFrame.new(at + up * long * 0.4) * UPWARD, "Water", 6, 22, 70, 50, 0.6)
			for _, s in set do s.p:Destroy() end
		else
			Tempo.run(0.45, function(k) for _, s in set do s.p.CFrame = s.cf * CFrame.new(0, s.l * (0.45 - k * k), 0) end end, function() for _, s in set do s.p:Destroy() end end)
		end
	end)
end
-- A square tower of rock that shoves whoever stands on it into the sky, and stands `stay` seconds.
function Forms.tower(at: Vector3, wide: number, high: number, stay: number)
	local set = {}
	for i = 0, if Quality.at(2) then 6 else 3 do
		local h = if i == 0 then high else high * (0.35 + math.random() * 0.5)
		local w = if i == 0 then wide else wide * (0.35 + math.random() * 0.25)
		local p = Grand.part(V(w, h + 4, w), C(150, 128, 104):Lerp(C(100, 84, 72), math.random()), if i % 3 == 1 then Enum.Material.Basalt else Enum.Material.Slate)
		local a = i * 1.05
		local cf = CFrame.new(at + (if i == 0 then Vector3.zero else V(math.cos(a), 0, math.sin(a)) * wide * 0.55) + V(0, h / 2 - 2, 0)) * CFrame.Angles((math.random() - 0.5) * 0.08, a, (math.random() - 0.5) * 0.08)
		p.Parent = folder
		table.insert(set, { p = p, cf = cf, h = h + 4 })
	end
	Tempo.run(0.12, function(k) for _, s in set do s.p.CFrame = s.cf * CFrame.new(0, -s.h * (1 - out(k)), 0) end end)
	Tempo.run(stay, function() for _, s in set do shy(s.p, 5) end end, function()
		Tempo.run(0.5, function(k) for _, s in set do s.p.CFrame = s.cf * CFrame.new(0, -s.h * k * k, 0) end end, function() for _, s in set do s.p:Destroy() end end)
	end)
end
-- Spikes that run away along a line, or stand in a ring.
function Forms.march(foot: CFrame, el: string, n: number, first: number, gap: number, long: number, stay: number)
	for i = 0, n - 1 do
		Tempo.after(i * 0.035, function()
			local at = (foot * CFrame.new((math.random() - 0.5) * 1.6, 0, -first - i * gap)).Position
			local l = long * (0.6 + 0.6 * i / n)
			Forms.spike(at, foot.LookVector * 0.35 + foot.RightVector * (math.random() - 0.5) * 0.6, l, l * 0.3, el, stay)
			for _, w in { -1, 1 } do Forms.spike(at + foot.RightVector * w * l * 0.3, foot.RightVector * w * 0.7 + foot.LookVector * 0.2, l * 0.5, l * 0.2, el, stay * 0.9) end
			Grand.debris(at, 3, 1, 16)
		end)
	end
end
function Forms.ring(at: Vector3, el: string, n: number, r: number, long: number, lean: number, stay: number)
	for i = 1, Quality.n(n) do
		local a = i / Quality.n(n) * TAU + math.random() * 0.2
		local d = V(math.cos(a), 0, math.sin(a))
		-- Leave a gap wherever a spike would stand between the lens and a fighter.
		if Grand.covers(at + d * r + V(0, long * 0.5, 0), long) then continue end
		Forms.spike(at + d * r, d * lean, long * (0.75 + math.random() * 0.5), long * 0.26, el, stay)
	end
end

-- A boulder of many faces. Drive it with set; burst breaks it.
export type Rock = { set: (CFrame, number?) -> (), burst: () -> (), stop: () -> () }
function Forms.rock(size: number, green: boolean?, bits: number?): Rock
	local host = Instance.new("Model")
	local set = {}
	local rng = Random.new(math.floor(size * 100))
	local n = bits or (if Quality.at(2) then 7 else 4)
	for i = 1, n do
		local s = size * (if i == 1 then 0.86 else 0.45 + rng:NextNumber() * 0.32)
		local p = Grand.part(V(s, s * (0.72 + rng:NextNumber() * 0.3), s * (0.8 + rng:NextNumber() * 0.3)), C(156, 134, 110):Lerp(C(106, 92, 80), rng:NextNumber()), if i % 3 == 0 then Enum.Material.Basalt else Enum.Material.Slate)
		p.CastShadow = true
		local cf = CFrame.Angles(rng:NextNumber() * 6, rng:NextNumber() * 6, rng:NextNumber() * 6)
		local d = if i == 1 then V(0, 0, 0) else rng:NextUnitVector() * size * 0.32
		p.Parent = host
		table.insert(set, { p = p, cf = CFrame.new(d) * cf, size = p.Size })
	end
	if green then -- turf still on top: this was part of the land a moment ago
		for i = 1, 3 do
			local s = size * (0.5 + rng:NextNumber() * 0.25)
			local p = Grand.part(V(s, size * 0.12, s), C(96, 132, 62):Lerp(C(70, 104, 50), rng:NextNumber()), Enum.Material.Grass)
			p.Parent = host
			table.insert(set, { p = p, cf = CFrame.new((rng:NextNumber() - 0.5) * size * 0.5, size * 0.46, (rng:NextNumber() - 0.5) * size * 0.5) * CFrame.Angles(0, i * 2, 0.1), size = p.Size })
		end
	end
	if green and size > 15 then -- the root of the hill still hangs under it, and trees stand on top
		for q = 0, 3 do
			local p = Instance.new("CornerWedgePart")
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Size, p.Color, p.Material = V(size * 0.46, size * 0.9, size * 0.46), C(120, 98, 78), Enum.Material.Ground
			Grand.skin(p)
			p.Parent = host
			table.insert(set, { p = p, cf = CFrame.Angles(math.pi, 0, 0) * CFrame.new(0, size * 0.66, 0) * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(-size * 0.23, 0, size * 0.23), size = p.Size })
		end
		for i = 1, 5 do
			local x, z = (rng:NextNumber() - 0.5) * size * 0.6, (rng:NextNumber() - 0.5) * size * 0.6
			local trunk = Grand.part(V(0.7, size * 0.2, 0.7), C(92, 66, 48), Enum.Material.Wood)
			local crown = Grand.part(Vector3.one * size * 0.17, C(74, 118, 52), Enum.Material.Grass, Enum.PartType.Ball)
			trunk.Parent, crown.Parent = host, host
			table.insert(set, { p = trunk, cf = CFrame.new(x, size * 0.58, z), size = trunk.Size })
			table.insert(set, { p = crown, cf = CFrame.new(x, size * 0.7, z), size = crown.Size })
		end
	end
	host.Parent = folder
	local at, live = CFrame.new(), true
	local function stop() live = false; host:Destroy() end
	return {
		set = function(cf: CFrame, k: number?)
			if not live then return end
			at = cf
			for _, s in set do
				if k then s.p.Size = s.size * math.max(0.02, k) end
				s.p.CFrame = cf * CFrame.new(s.cf.Position * (k or 1)) * s.cf.Rotation
				shy(s.p, 5)
			end
		end,
		burst = function()
			if not live then return end
			Grand.debris(at.Position, 10 + size, size * 0.4, 20 + size * 2)
			Grand.smoke(CFrame.new(at.Position) * UPWARD, 6 + size * 0.5, size * 0.6, size * 2.4, 180, 1.1, C(150, 130, 106))
			stop()
		end,
		stop = stop,
	}
end

-- A giant of stone, seen from the waist up. Pose it with fists in its own space (1 = its size).
export type Giant = { pose: (CFrame, Vector3, Vector3, number) -> (), burst: () -> (), stop: () -> () }
function Forms.giant(s: number): Giant
	local host = Instance.new("Model")
	local list = {}
	local STONE, DARK = C(128, 110, 90), C(84, 72, 62)
	local function add(size: Vector3, mat: Enum.Material?, color: Color3?): BasePart
		local p = Grand.part(size * s, color or STONE:Lerp(DARK, math.random()), mat or Enum.Material.Slate)
		p.CastShadow = true
		p.Parent = host
		table.insert(list, p)
		return p
	end
	-- Fixed to the body: { part, place }
	local body: { { p: BasePart, at: CFrame } } = {}
	local function on(size: Vector3, at: CFrame, mat: Enum.Material?, color: Color3?) table.insert(body, { p = add(size, mat, color), at = CFrame.new(at.Position * s) * at.Rotation }) end
	on(V(5.4, 4.4, 3.6), CFrame.new(0, 4.6, 0) * CFrame.Angles(0.1, 0, 0))
	on(V(4, 3.4, 3), CFrame.new(0, 1.6, 0.1))
	on(V(3.2, 2, 3.4), CFrame.new(-2.6, 6.4, 0) * CFrame.Angles(0, 0, 0.35), Enum.Material.Basalt)
	on(V(3.2, 2, 3.4), CFrame.new(2.6, 6.4, 0) * CFrame.Angles(0, 0, -0.35), Enum.Material.Basalt)
	on(V(2.1, 2.1, 2.1), CFrame.new(0, 7.6, -0.8) * CFrame.Angles(-0.15, 0, 0))
	on(V(2.5, 0.7, 1.4), CFrame.new(0, 8.3, -1.5) * CFrame.Angles(-0.25, 0, 0), nil, DARK) -- brow
	on(V(1.9, 0.8, 1.6), CFrame.new(0, 6.6, -1.5), nil, DARK) -- jaw
	for _, w in { -1, 1 } do
		on(V(0.5, 0.24, 0.2), CFrame.new(0.55 * w, 7.75, -1.92) * CFrame.Angles(0, 0, 0.25 * w), Enum.Material.Neon, C(255, 190, 70)) -- eyes
		on(V(1.6, 0.5, 1.6), CFrame.new(2.7 * w, 7.5, 0.2) * CFrame.Angles(0, 0.4 * w, -0.35 * w), Enum.Material.Grass, C(88, 122, 58))
	end
	-- Light in the cracks of the chest.
	for i, r in { 0.5, -0.4, 1.2 } do on(V(0.12, 2.4, 0.1), CFrame.new(-0.9 + i * 0.55, 4.7, -1.98) * CFrame.Angles(0.1, 0, r), Enum.Material.Neon, C(236, 150, 50)) end
	local arms = {}
	for _, w in { -1, 1 } do
		arms[w] = { upper = add(V(1.7, 1.7, 1)), lower = add(V(2.1, 2.1, 1), Enum.Material.Basalt), fist = add(V(2.9, 2.7, 2.9)), knuckle = add(V(3.1, 1.1, 1.2), nil, DARK) }
	end
	host.Parent = folder
	local live, root = true, CFrame.new()
	local function stop() live = false; host:Destroy() end
	local function limb(p: BasePart, a: Vector3, b: Vector3)
		p.Size = V(p.Size.X, p.Size.Y, (b - a).Magnitude * 1.12)
		p.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
	return {
		-- `up` 0 to 1: how far it has climbed out of the ground.
		pose = function(cf: CFrame, left: Vector3, right: Vector3, up: number)
			if not live then return end
			root = cf * CFrame.new(0, -10 * s * (1 - up), 0)
			for _, x in body do x.p.CFrame = root * x.at end
			for w, hand in { [-1] = left, [1] = right } do
				local arm = arms[w]
				local shoulder, fist = root * (V(3 * w, 6, 0) * s), root * (hand * s)
				local mid = (shoulder + fist) / 2
				local span = (fist - shoulder).Magnitude
				local bend = math.sqrt(math.max(0.2, (4.2 * s) ^ 2 - (span / 2) ^ 2))
				local elbow = mid + root:VectorToWorldSpace(V(0.7 * w, -0.5, 0.5).Unit) * math.min(bend, 3 * s)
				limb(arm.upper, shoulder, elbow)
				limb(arm.lower, elbow, fist)
				arm.fist.CFrame = CFrame.lookAt(fist, fist + (fist - elbow))
				arm.knuckle.CFrame = arm.fist.CFrame * CFrame.new(0, 0.3 * s, -1.2 * s)
			end
			for _, p in list do shy(p, 6) end
		end,
		burst = function()
			if not live then return end
			local at = root * V(0, 4 * s, 0)
			Grand.debris(at, 26, 4 * s, 26)
			Grand.smoke(CFrame.new(at) * UPWARD, 14, 3 * s, 16, 180, 1.4, C(150, 130, 106))
			stop()
		end,
		stop = stop,
	}
end

-- Lightning from one point to another: a jagged line that holds and fades. Thin on purpose:
-- it draws the eye without lighting the whole screen.
function Forms.bolt(from: Vector3, to: Vector3, wide: number, time: number, forks: number?)
	local host = Grand.holder(CFrame.new(from))
	local way = to - from
	local n = math.max(4, math.floor(way.Magnitude / 6))
	local cf = CFrame.lookAt(from, to)
	local last = Grand.spot(host)
	local all: { { x: Beam, w: number } } = {}
	local points = { from }
	for i = 1, n do
		local u = i / n
		local off = if i == n then 0 else way.Magnitude * 0.05
		local p = from + way * u + cf.RightVector * (math.random() - 0.5) * 2 * off + cf.UpVector * (math.random() - 0.5) * 2 * off
		local s = Grand.spot(host)
		s.WorldPosition = p
		table.insert(points, p)
		table.insert(all, { x = strip(host, last, s, "solid", { C(120, 190, 255) }, wide * 3, wide * 3, 0.7, 0.6, 1, 0), w = wide * 3 })
		table.insert(all, { x = strip(host, last, s, "solid", { C(236, 248, 255) }, wide, wide, 0, 0.8, 1, 0), w = wide })
		last = s
	end
	for i = 1, forks or 0 do
		local p = points[math.random(2, #points - 1)]
		Forms.bolt(p, p + way.Unit * way.Magnitude * 0.22 + V(math.random() - 0.5, 0, math.random() - 0.5) * way.Magnitude * 0.3, wide * 0.45, time * 0.8)
	end
	Tempo.run(time, function(k)
		local w = (1 - k) ^ 1.5
		for _, s in all do s.x.Width0, s.x.Width1 = s.w * w, s.w * w end
	end, function() host:Destroy() end)
end

-- A ball of deep water. Set its place and size; bodies inside show through.
export type Orb = { set: (Vector3, number) -> (), stop: () -> () }
function Forms.orb(): Orb
	local p = Grand.part(Vector3.one, if Palette.theme() then INK.Water[3] else C(36, 128, 226), Enum.Material.Neon, Enum.PartType.Ball)
	p.Transparency, p.Parent = 0.74, folder
	local skin = Grand.emitter(p, { tex = "smoke", color = { INK.Water[2], INK.Water[3] }, size = { 1.5, 4, 2 }, clear = { 1, 0.6, 1 }, life = { 0.5, 0.9 }, speed = { 0, 1 }, rate = 40 * Quality.level / 3, turn = 160, glow = 0.3 })
	skin.Shape, skin.ShapeStyle = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface
	local bubbles = Grand.emitter(p, { tex = "glow", color = { INK.Water[1] }, size = { 0.2, 0.5, 0.2 }, clear = { 0.4, 0.4, 1 }, life = { 0.5, 1.1 }, speed = { 0, 2 }, rate = 40 * Quality.level / 3, fall = V(0, 9, 0), glow = 0.5 })
	bubbles.Shape = Enum.ParticleEmitterShape.Sphere
	local live = true
	return {
		set = function(at: Vector3, d: number)
			if not live then return end
			p.Size, p.CFrame = Vector3.one * math.max(0.1, d), CFrame.new(at) * CFrame.Angles(0, os.clock(), 0)
			local near = (workspace.CurrentCamera.CFrame.Position - at).Magnitude < d * 0.55
			p.LocalTransparencyModifier = if near then 0.7 else 0
		end,
		stop = function()
			if not live then return end
			live = false
			p.Transparency, skin.Enabled, bubbles.Enabled = 1, false, false
			Tempo.clean(p, 1)
		end,
	}
end
return Forms
