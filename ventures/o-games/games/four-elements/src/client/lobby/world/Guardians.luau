--!strict
-- The four temple Guardians on their roosts. Asleep they are grey stone and do not move; once this
-- player has woken one in the story it has its colours back, glows and breathes.
-- Each builder's frame looks outward, so the Guardian faces the plaza at +z of the frame.
local Kit = require(script.Parent.Kit)
local Guardians = {}
local M, C = Enum.Material, Color3.fromRGB
local V = Vector3.new

type Skin = { body: Color3, dark: Color3, light: Color3, glow: Color3, m: Enum.Material, glowM: Enum.Material }
local function skin(awake: boolean, tint: Color3, body: Color3, dark: Color3, light: Color3, glow: Color3): Skin
	if awake then return { body = body, dark = dark, light = light, glow = glow, m = M.SmoothPlastic, glowM = M.Neon } end
	local function sleep(c: Color3, k: number): Color3 return C(128, 124, 130):Lerp(tint, 0.12):Lerp(c, 0.1):Lerp(Color3.new(), k) end
	return { body = sleep(body, 0.12), dark = sleep(dark, 0.34), light = sleep(light, 0), glow = sleep(glow, 0.4), m = M.Slate, glowM = M.Slate }
end
-- Collects everything drawn by `draw`, so a whole group can sway together.
local function group(k: Kit.Kit, draw: () -> ()): { { p: BasePart, at: CFrame } }
	local before = {}
	for _, c in k.folder:GetChildren() do before[c] = true end
	draw()
	local out = {}
	for _, c in k.folder:GetChildren() do if not before[c] and c:IsA("BasePart") then table.insert(out, { p = c, at = c.CFrame }) end end
	return out
end
local function sway(k: Kit.Kit, from: CFrame, list: { { p: BasePart, at: CFrame } }, how: (number) -> CFrame)
	local at = Kit.grown(k, from)
	local back = at:Inverse()
	Kit.move(k, at.Position, function(t)
		local turn = at * how(t) * back
		for _, x in list do x.p.CFrame = turn * x.at end
	end)
end
-- Draws one Guardian at `size` times the measures below.
local function big(k: Kit.Kit, f: CFrame, size: number, draw: () -> ())
	k.zoom, k.pivot = size, f.Position
	draw()
	k.zoom = 1
end
local OFF: Kit.Opts = { solid = false }

local function firebird(k: Kit.Kit, f: CFrame, awake: boolean)
	local s = skin(awake, C(150, 80, 60), C(226, 74, 34), C(150, 34, 28), C(255, 176, 64), C(255, 220, 120))
	-- o is outward (behind the bird); it looks towards the plaza, so forward is -o.
	Kit.egg(k, f, 0, 10, 0, 11, 17, 12, s.body, s.m, { rx = 0.25, solid = false })
	Kit.egg(k, f, 0, 11, -3.4, 8, 12, 7, s.light, s.m, { rx = 0.25, solid = false })
	Kit.curve(k, f, 5, function(t) return V(0, 17 + t * 9, -2 - math.sin(t * 2.4) * 2.6) end, 6.4, 3.6, s.body, s.m, OFF)
	Kit.egg(k, f, 0, 27.4, -4.4, 5.4, 5.2, 6.6, s.body, s.m, OFF)
	Kit.bar(k, f, V(0, 27.4, -7), V(0, 25.4, -11.6), 1.9, 2, s.glow, if awake then M.Metal else s.m, OFF)
	Kit.bar(k, f, V(0, 25.6, -11), V(0, 24.2, -11.8), 1.2, 1.2, s.glow, if awake then M.Metal else s.m, OFF)
	for x = -1, 1, 2 do Kit.box(k, f, x * 2.4, 27.6, -6, 0.7, 1, 1.5, if awake then C(255, 250, 220) else s.dark, s.glowM, OFF) end
	for i = -2, 2 do Kit.curve(k, f, 3, function(t) return V(i * (0.5 + t * 1.7), 29 + t * (7.5 - math.abs(i)), -3.4 + t * 5) end, 1.2, 0.5, if i % 2 == 0 then s.glow else s.light, s.glowM, OFF) end
	for x = -1, 1, 2 do
		local wing = group(k, function()
			Kit.curve(k, f, 5, function(t) return V(x * (4 + t * 23), 14 + math.sin(t * 2.2) * 15, 1 + t * 2) end, 4.4, 1.8, s.dark, s.m, OFF)
			for i = 0, 9 do
				local t = 0.12 + i / 9 * 0.88
				local rx, ry = 4 + t * 23, 14 + math.sin(t * 2.2) * 15
				local lean, long = -0.25 + t * 1.25, 12 + t * 11
				local tipx, tipy = rx + math.sin(lean) * long, ry - math.cos(lean) * long
				Kit.bar(k, f, V(x * rx, ry, 2 + t * 2), V(x * tipx, tipy, 4 + t * 2), 0.7, 3.6, if i % 2 == 0 then s.body else s.light, s.m, { solid = false, shadow = i % 3 == 0 })
				Kit.bar(k, f, V(x * (rx + (tipx - rx) * 0.8), ry + (tipy - ry) * 0.8, 3.6 + t * 2), V(x * (rx + (tipx - rx) * 1.12), ry + (tipy - ry) * 1.12, 4 + t * 2), 0.8, 2, s.glow, s.glowM, { solid = false, d = 2 })
			end
		end)
		if awake then sway(k, f * CFrame.new(x * 4, 14, 0), wing, function(t) return CFrame.Angles(0, x * math.sin(t * 0.9) * 0.05, x * math.sin(t * 0.9) * 0.06) end) end
		for i = 0, 2 do Kit.bar(k, f, V(x * 2.6, 3, -1), V(x * (2.6 + (i - 1) * 1.2), 0, -3.6), 0.9, 0.9, s.glow, if awake then M.Metal else s.m, OFF) end
	end
	for i = -2, 2 do
		Kit.curve(k, f, 6, function(t) return V(i * (1 + t * 5.6), 6 - t * 24 + math.abs(i) * 1.2, 5 + math.sin(t * 2.6) * 7) end, 2.6, 1.5, if i % 2 == 0 then s.light else s.body, s.m, OFF)
		Kit.egg(k, f, i * 6.8, -18.6 + math.abs(i) * 1.2, 8.4, 3.4, 6.4, 1.4, s.glow, s.glowM, OFF)
	end
	if awake then
		local heart = Kit.spot(k, f, 0, 12, 0, 12)
		Kit.puff(k, heart, { texture = "fire_main.dds", a = C(255, 210, 110), b = C(240, 70, 20), size = 9, rate = 12, life = 1.3, speed = 9, glow = 0.8, clear = 0.45, spread = 50 })
		Kit.light(k, heart, C(255, 130, 50), 60, 2.4)
	end
end

local function leviathan(k: Kit.Kit, f: CFrame, awake: boolean)
	local s = skin(awake, C(90, 130, 150), C(28, 122, 164), C(16, 66, 108), C(158, 226, 232), C(130, 248, 255))
	-- Out of the pool, over in two loops, and up into a raised neck.
	local function spine(t: number): Vector3
		if t < 0.62 then
			local a = t / 0.62 * math.pi * 2
			return V(math.cos(a) * 15, -6 + math.abs(math.sin(a)) * 21, 6 + math.sin(a) * 6)
		end
		local q = (t - 0.62) / 0.38
		return V(15 - 15 * math.sin(q * math.pi / 2), -6 + 50 * q, 6 - math.sin(q * 2.9) * 9 - q * 2)
	end
	local n = 34
	local segments: { { p: BasePart, at: CFrame, i: number } } = {}
	for i = 0, n do
		local t = i / n
		local a, b = spine(t), spine(math.min(1, t + 0.02))
		if i == n then a, b = spine(0.98), spine(1) end
		local w = 4.2 + math.sin(math.min(1, t * 1.15) * math.pi * 0.72) * 5
		local d = (b - a).Unit
		local cf = CFrame.lookAt(a, a + d, if math.abs(d.Y) > 0.96 then V(0, 0, 1) else Vector3.yAxis)
		-- spine() is written in x, y, outward; the frame's z is the other way round.
		local at = f * CFrame.lookAt(V(a.X, a.Y, -a.Z), V(b.X, b.Y, -b.Z), if math.abs(d.Y) > 0.96 then V(0, 0, 1) else Vector3.yAxis)
		local _ = cf
		local scale = Kit.egg(k, at, 0, 0, 0, w, w, 9, if i % 2 == 0 then s.body else s.dark, s.m, { solid = false, shadow = i % 2 == 0 })
		table.insert(segments, { p = scale, at = scale.CFrame, i = i })
		local belly = Kit.egg(k, at, 0, -w * 0.16, 0, w * 0.78, w * 0.8, 8.4, s.light, s.m, { solid = false, d = 2, shadow = false })
		table.insert(segments, { p = belly, at = belly.CFrame, i = i })
		if i % 2 == 1 and i < n - 1 then
			local fin = Kit.wedge(k, at, 0, w * 0.42, 0, 0.5, w * 0.62, 4.4, s.glow, s.glowM, { solid = false, shadow = false, t = if awake then 0.1 else 0 })
			table.insert(segments, { p = fin, at = fin.CFrame, i = i })
		end
	end
	local head = f * CFrame.new(0, 45, -4 + 5) * CFrame.Angles(0, 0, 0)
	local face = group(k, function()
		Kit.egg(k, head, 0, 1, 0, 11, 8.4, 13, s.body, s.m, OFF)
		Kit.egg(k, head, 0, 0.8, -6, 8, 5, 11, s.body, s.m, OFF)
		Kit.egg(k, head, 0, -2.8, -4.6, 7, 3, 11, s.light, s.m, { rx = 0.28, solid = false })
		for x = -1, 1, 2 do
			Kit.egg(k, head, x * 4, 2.6, -3.8, 1.5, 2, 2.6, if awake then C(255, 236, 130) else s.dark, s.glowM, OFF)
			Kit.curve(k, head, 5, function(t) return V(x * (3 + t * 6), 4 + t * 7 + math.sin(t * 2) * 2, 2 + t * 9) end, 1.9, 0.5, s.light, s.m, OFF)
			for i = 0, 3 do Kit.bar(k, head, V(x * 4.6, 1 - i, 3), V(x * (12 - i * 0.8), 5 - i * 3.6, 6), 0.4, 2.6, if i % 2 == 0 then s.glow else s.body, if i % 2 == 0 then s.glowM else s.m, { solid = false, shadow = false }) end
			Kit.curve(k, head, 5, function(t) return V(x * (3 + math.sin(t * 3) * 4), -1 - t * 8, -9 - math.sin(t * 2.4) * 2) end, 0.7, 0.3, s.light, s.m, { solid = false, d = 2 })
			for i = 0, 2 do Kit.wedge(k, head, x * (1.4 + i * 0.7), -2.6, -10 + i * 2.4, 0.6, 1.6, 0.8, C(250, 250, 240), M.SmoothPlastic, { solid = false, rz = math.pi, d = 2 }) end
		end
	end)
	if awake then
		sway(k, head, face, function(t) return CFrame.new(math.sin(t * 0.7) * 1.6, math.sin(t * 1.1) * 0.8, 0) * CFrame.Angles(math.sin(t * 0.9) * 0.05, math.sin(t * 0.5) * 0.14, 0) end)
		Kit.move(k, f.Position, function(t)
			for _, x in segments do
				local q = math.max(0, x.i / n - 0.62) / 0.38
				x.p.CFrame = CFrame.new(f.RightVector * math.sin(t * 0.7 - (1 - q) * 1.4) * 1.6 * q + V(0, math.sin(t * 1.1 - x.i * 0.35) * 0.5, 0)) * x.at
			end
		end)
		local heart = Kit.spot(k, f, 0, 20, 0, 12)
		Kit.light(k, heart, C(80, 210, 255), 60, 2)
		Kit.puff(k, Kit.spot(k, f, 0, 1, 0, 26), { a = C(230, 250, 255), b = C(180, 230, 245), size = 9, rate = 8, life = 2.4, speed = 5, clear = 0.6, spread = 60 })
	end
end

local function colossus(k: Kit.Kit, f: CFrame, awake: boolean)
	local s = skin(awake, C(170, 120, 84), C(186, 132, 88), C(128, 84, 60), C(222, 176, 126), C(150, 255, 128))
	local moss = if awake then C(112, 168, 70) else C(132, 134, 112)
	local rock = if awake then M.Sandstone else M.Slate
	-- Seated, fists on its knees.
	Kit.box(k, f, 0, 0, 10, 40, 19, 15, s.dark, rock)
	Kit.box(k, f, 0, 17, 6, 27, 9, 15, s.dark, rock, OFF)
	Kit.box(k, f, 0, 25, 6, 31, 12, 17, s.body, rock, { rx = 0.06, solid = false })
	Kit.box(k, f, 0, 36, 6, 37, 11, 18, s.light, rock, { rx = 0.1, solid = false })
	Kit.box(k, f, 0, 33, -4.2, 9, 9, 1.6, s.glow, s.glowM, { rz = math.pi / 4, solid = false })
	Kit.box(k, f, 0, 31.8, -3.6, 13, 13, 1.4, s.dark, rock, { rz = math.pi / 4, solid = false })
	local head = group(k, function()
		Kit.box(k, f, 0, 46, 4, 9, 4, 9, s.dark, rock, OFF)
		Kit.box(k, f, 0, 48.6, 2.4, 15, 13, 13, s.body, rock, OFF)
		Kit.box(k, f, 0, 57, -4.6, 16.4, 3.4, 3, s.dark, rock, OFF)
		Kit.box(k, f, 0, 51, -5, 3, 7, 2.6, s.light, rock, OFF)
		Kit.box(k, f, 0, 47.4, -4.4, 11, 4.6, 2.2, s.dark, rock, OFF)
		for x = -1, 1, 2 do Kit.box(k, f, x * 4, 54.4, -4.4, 3.8, 2, 0.8, s.glow, s.glowM, OFF) end
		Kit.box(k, f, 0, 61.4, 2.4, 13, 2.2, 11, moss, M.Grass, { ry = 0.1, solid = false })
		for i = 0, 2 do Kit.wedge(k, f, (i - 1) * 5, 61, 5 + i % 2 * 2, 4, 8 + i % 2 * 3, 5, s.light, rock, { ry = (i - 1) * 0.3, solid = false }) end
	end)
	for x = -1, 1, 2 do
		Kit.box(k, f, x * 24, 35, 6, 15, 13, 16, s.body, rock, { rz = -x * 0.18, solid = false })
		Kit.box(k, f, x * 24, 47, 6, 13, 1.6, 14, moss, M.Grass, { rz = -x * 0.18, solid = false })
		Kit.bar(k, f, V(x * 26, 37, 5), V(x * 27.4, 25, 0), 9.6, 9.6, s.dark, rock, OFF)
		Kit.bar(k, f, V(x * 27.4, 27, 1), V(x * 20, 20.6, -15), 9, 9, s.body, rock, OFF)
		Kit.box(k, f, x * 18.6, 15.4, -18, 10.6, 9.4, 10.6, s.light, rock, { ry = x * 0.3, solid = false })
		for i = 0, 3 do Kit.box(k, f, x * 18.6 + (i - 1.5) * 2.6, 16, -23.6, 2.2, 6.6, 2.4, s.body, rock, { ry = x * 0.3, solid = false, d = 2 }) end
		Kit.box(k, f, x * 16, 5, -7, 13, 12, 24, s.body, rock)
		Kit.box(k, f, x * 16, -6, -17, 11, 13, 11, s.dark, rock)
		Kit.box(k, f, x * 16, 6, -22.8, 5, 5, 1.2, s.glow, s.glowM, { rz = math.pi / 4, solid = false })
		Kit.box(k, f, x * 16, -7, -20, 13, 5, 17, s.light, rock)
	end
	if awake then
		sway(k, f * CFrame.new(0, 47, -4), head, function(t) return CFrame.new(0, math.sin(t * 0.8) * 0.35, 0) * CFrame.Angles(math.sin(t * 0.8) * 0.02, math.sin(t * 0.33) * 0.2, 0) end)
		Kit.light(k, Kit.spot(k, f, 0, 38, -10), C(150, 255, 120), 56, 1.8)
		Kit.tree(k, f, 22, 48, 8, 9, C(110, 166, 72), C(190, 214, 100), 5)
	end
end

local function storm(k: Kit.Kit, f: CFrame, awake: boolean)
	local s = skin(awake, C(140, 152, 172), C(214, 230, 244), C(96, 118, 150), C(250, 252, 255), C(150, 236, 255))
	local heart = f * CFrame.new(0, 6, 0)
	if not awake then heart = f * CFrame.new(0, -18, 0) end -- asleep it has sunk onto its stand
	Kit.ball(k, heart, 0, 0, 0, 8, s.light, s.m, OFF)
	Kit.egg(k, heart, 0, 0, -5.6, 10.4, 10.4, 6, s.glow, s.glowM, OFF)
	Kit.egg(k, heart, 0, 0, -7.6, 3.4, 8, 3, if awake then C(24, 44, 74) else s.dark, M.SmoothPlastic, OFF)
	for x = -1, 1, 2 do Kit.curve(k, heart, 6, function(t) return V((t - 0.5) * 15, x * (4.6 + math.sin(t * math.pi) * 2.4), -5.6 - math.sin(t * math.pi) * 2.6) end, 1.8, 1.8, s.dark, s.m, OFF) end
	-- Rings of storm cloud, each tipped its own way.
	for i, r in { 14, 20, 27 } do
		local count = 10 + i * 4
		local tip = CFrame.Angles(({ 0.35, -0.3, 0.16 })[i], 0, ({ 0.2, -0.28, 0.1 })[i])
		if not awake then tip = CFrame.Angles(0.05 * i, 0, 0.04 * i) + V(0, -6 - i * 0.6, 0) end
		local ring = group(k, function()
			for j = 1, count do
				local a = j / count * math.pi * 2
				local at = heart * tip * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -r)
				local gap = i == 2 and j % 6 == 0
				if gap then continue end
				if awake then
					Kit.egg(k, at, 0, math.sin(j * 2.3) * 0.8, 0, 7.4, 3 + j % 3, 4.6, if j % 3 == 0 then s.dark else s.body, s.m, { solid = false, t = 0.06, shadow = j % 3 == 0, d = if j % 4 == 3 then 2 else 1 })
				else
					Kit.box(k, at, 0, -1, 0, 6.6, 2, 3, if j % 2 == 0 then s.dark else s.body, s.m, { solid = false, rz = math.sin(j * 4) * 0.12, d = if j % 4 == 3 then 2 else 1 })
				end
				if j % 3 == 0 then Kit.box(k, at, 0, 1.2, 0, 3, 0.5, 0.6, s.glow, s.glowM, { solid = false, rz = 0.3, d = 2, shadow = false }) end
			end
		end)
		if awake then sway(k, heart * tip, ring, function(t) return CFrame.Angles(0, t * (0.5 - i * 0.12) * (if i == 2 then -1 else 1), 0) end) end
	end
	-- Four great feathers of wind.
	for i = 0, 3 do
		local a = math.pi / 4 + i * math.pi / 2
		Kit.curve(k, heart, 6, function(t) return V(math.cos(a) * (9 + t * 19) - math.sin(a) * math.sin(t * 2) * 6, math.sin(a) * (9 + t * 14) + math.cos(a) * math.sin(t * 2) * 6, 3 + t * 3) end, 3, 0.7, s.light, s.m, OFF)
	end
	if awake then
		Kit.light(k, Kit.spot(k, heart, 0, 0, -10), C(170, 230, 255), 60, 2)
	end
end
local SIZE = { firebird = 1.45, leviathan = 1.15, colossus = 1.35, storm = 1.1 }
for name, draw in { firebird = firebird, leviathan = leviathan, colossus = colossus, storm = storm } do
	(Guardians :: any)[name] = function(k: Kit.Kit, f: CFrame, awake: boolean) big(k, f, SIZE[name], function() draw(k, f, awake) end) end
end
return Guardians
