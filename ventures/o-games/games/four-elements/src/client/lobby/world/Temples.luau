--!strict
-- The four temples. Each is an open court behind a tall gate: the Altar of Skills with its practice ring,
-- the mentor by the door, and the Guardian's Roost rising at the back, seen from the whole plaza.
-- Frame: x across, y up from the plaza floor, o outward from the plaza's centre.
local Layout = require(game:GetService("ReplicatedStorage").Shared.lobby.Layout)
local Kit = require(script.Parent.Kit)
local Plaza = require(script.Parent.Plaza)
local Guardians = require(script.Parent.Guardians)
local Temples = {}
local M, C = Enum.Material, Color3.fromRGB
local V = Vector3.new
local GOLD, TINT = Plaza.GOLD, Plaza.TINT
local F0, F1 = 100, 184 -- where the court starts and ends
local Y = Layout.COURT.floor

type Look = { floor: Color3, floorM: Enum.Material, tile: Color3, tileM: Enum.Material, stone: Color3, stoneM: Enum.Material, dark: Color3 }

-- What all four share: the raised floor, the steps up to it, the practice ring and the altar.
local function court(k: Kit.Kit, f: CFrame, e: string, l: Look)
	for i = 0, 3 do Kit.box(k, f, 0, -3, 93 + i * 2 + 1, 30 - i * 1.4, 4 + i, 2.2, if i % 2 == 0 then l.stone else l.tile, l.stoneM, { shadow = false }) end
	-- An invisible slope over the steps, so nobody trips on a phone.
	Kit.bar(k, f, V(0, -0.1, 91.4), V(0, Y - 0.1, 100.4), 28, 0.2, l.stone, l.stoneM, { t = 1, shadow = false })
	Kit.box(k, f, 0, -4, (F0 + F1) / 2, 72, Y + 4, F1 - F0, l.floor, l.floorM, { shadow = false })
	Kit.box(k, f, 0, Y - 0.3, F0 + 0.3, 72.6, 0.36, 0.5, GOLD, M.Metal, { solid = false, shadow = false })
	Kit.box(k, f, 0, Y, 128, 13, 0.12, 56, l.tile, l.tileM, { solid = false, shadow = false })
	-- Practice ring
	local r = Layout.RING
	Kit.pillar(k, f, 0, Y - 1, r.out, r.radius, 1.2, GOLD, M.Metal, { shadow = false })
	Kit.pillar(k, f, 0, Y - 1, r.out, r.radius - 0.7, 1.25, l.dark, M.Slate, { shadow = false })
	Kit.pillar(k, f, 0, Y - 1, r.out, r.radius - 3.4, 1.3, l.tile, l.tileM, { shadow = false })
	Kit.pillar(k, f, 0, Y - 1, r.out, 4.4, 1.35, TINT[e], M.Neon, { shadow = false, t = 0.35 })
	Kit.pillar(k, f, 0, Y - 1, r.out, 3.8, 1.4, l.dark, M.Slate, { shadow = false })
	for i = 0, 7 do
		local a = i * math.pi / 4 + math.pi / 8
		Kit.box(k, f * CFrame.new(math.sin(a) * (r.radius - 2), 0, -r.out - math.cos(a) * (r.radius - 2)) * CFrame.Angles(0, -a, 0), 0, Y, 0, 0.8, 0.34, 2.4, TINT[e], M.Neon, { shadow = false, solid = false, d = 2 })
	end
	-- Altar of Skills: a stepped stone with the element burning above it, and a stone for each skill.
	local o = Layout.ALTAR.out
	Kit.pillar(k, f, 0, Y, o, 9, 0.8, l.stone, l.stoneM, { shadow = false })
	Kit.pillar(k, f, 0, Y + 0.8, o, 6.6, 0.8, l.tile, l.tileM)
	Kit.pillar(k, f, 0, Y + 0.9, o, 6.8, 0.4, GOLD, M.Metal, { solid = false, shadow = false })
	Kit.pillar(k, f, 0, Y + 1.6, o, 2.2, 2.6, l.dark, M.Slate)
	Kit.pillar(k, f, 0, Y + 4.2, o, 3.3, 0.8, GOLD, M.Metal)
	Kit.pillar(k, f, 0, Y + 4.6, o, 2.7, 0.6, TINT[e], M.Neon, { solid = false })
	for i = 1, 5 do
		local a = (i - 3) * 0.62
		local x, z = math.sin(a) * 6.4, o + 2 + math.cos(a) * 4.6
		Kit.box(k, f, x, Y + 0.8, z, 2, 6.4 - math.abs(i - 3) * 0.7, 1, l.stone, l.stoneM, { ry = -a })
		Kit.box(k, f, x, Y + 4.4 - math.abs(i - 3) * 0.4, z - 0.55, 0.9, 0.9, 0.3, TINT[e], M.Neon, { ry = -a, rz = math.pi / 4, solid = false })
	end
	Kit.spot(k, f, 0, Y + 12, o).Name = "Sign_altar_" .. e
	Kit.spot(k, f, 0, 40, 104).Name = "Sign_temple_" .. e
	-- The mentor's mat by the door
	local m = Layout.MENTOR
	Kit.pillar(k, f, m.side, Y, m.out, 4, 0.3, GOLD, M.Metal, { shadow = false })
	Kit.pillar(k, f, m.side, Y, m.out, 3.6, 0.38, TINT[e]:Lerp(l.dark, 0.5), M.Fabric, { shadow = false })
end
local function brazier(k: Kit.Kit, f: CFrame, x: number, y: number, o: number, s: number)
	Kit.pillar(k, f, x, y, o, 0.7 * s, 3 * s, C(70, 56, 58), M.Slate)
	Kit.pillar(k, f, x, y + 3 * s, o, 1.9 * s, 0.9 * s, GOLD, M.Metal)
	Kit.flame(k, f, x, y + 3.8 * s, o, 2.8 * s)
end

---------------------------------------------------------------- Emberhold: a forge on terraces of black rock
local function ember(k: Kit.Kit, f: CFrame, awake: boolean)
	local l: Look = { floor = C(112, 88, 86), floorM = M.Slate, tile = C(160, 78, 58), tileM = M.Brick, stone = C(126, 96, 92), stoneM = M.Slate, dark = C(64, 50, 54) }
	local red, lava, brick = C(186, 52, 42), C(255, 132, 40), C(146, 72, 58)
	court(k, f, "Fire", l)
	-- The gate: two tapering towers, a doubled roof and a burning crest.
	for s = -1, 1, 2 do
		for i = 0, 2 do Kit.box(k, f, s * (23 - i * 0.4), Y - 5 + (if i == 0 then 0 else 5 + i * 8 - 8), 105, 15 - i * 2, if i == 0 then 13 else 8, 13 - i * 2, if i % 2 == 0 then l.dark else brick, if i % 2 == 0 then M.Slate else M.Brick) end
		for i = 0, 1 do Kit.box(k, f, s * (22.8 - i * 0.4), Y + 7.6 + i * 8, 105, 14.4 - i * 2, 0.9, 12.4 - i * 2, GOLD, M.Metal, { solid = false }) end
		Kit.roof(k, f, s * 22.4, Y + 17, 105, 17, 14, 7, red, GOLD)
		Kit.box(k, f, s * 22.4, Y + 23, 105, 5, 6, 5, l.dark, M.Slate, { solid = false })
		Kit.flame(k, f, s * 22.4, Y + 29, 105, 6)
		Kit.box(k, f, s * 21.4, Y + 1, 98.8, 0.8, 14, 0.5, lava, M.Neon, { solid = false })
		Kit.box(k, f, s * 24.6, Y + 1, 98.8, 0.8, 14, 0.5, lava, M.Neon, { solid = false, d = 2 })
		Kit.box(k, f, s * 11, Y + 2.6, 99.5, 4, 14, 0.25, red, M.Fabric, { solid = false })
		Kit.box(k, f, s * 11, Y + 7.6, 99.2, 1.8, 1.8, 0.3, GOLD, M.Metal, { rz = math.pi / 4, solid = false })
		brazier(k, f, s * 17, 0.4, 91, 1.3)
	end
	Kit.box(k, f, 0, Y + 16.6, 105, 34, 3.6, 5, l.dark, M.Slate, { solid = false })
	Kit.box(k, f, 0, Y + 18, 102.3, 33, 0.9, 0.5, lava, M.Neon, { solid = false })
	Kit.roof(k, f, 0, Y + 21.6, 105, 30, 14, 7.5, red, GOLD)
	-- Terraces climb both sides, each with a run of lava.
	for s = -1, 1, 2 do
		for i = 0, 2 do
			Kit.box(k, f, s * (32 + i * 7), -4, 146, 8, 12 + i * 8, 74 - i * 6, if i == 1 then C(92, 70, 70) else l.dark, M.Basalt)
			Kit.box(k, f, s * (28.4 + i * 7), 7.4 + i * 8, 146, 1.2, 0.9, 74 - i * 6, GOLD, M.Metal, { solid = false, shadow = false, d = if i == 2 then 2 else 1 })
			for j = 0, 1 do
				local o = 126 + j * 36 + i * 4
				Kit.box(k, f, s * (27.8 + i * 7), if i == 0 then Y else i * 8, o, 0.7, if i == 0 then 4.2 else 8.2, 3.4, lava, M.Neon, { solid = false, shadow = false })
				Kit.box(k, f, s * (32 + i * 7), 7.7 + i * 8, o, 8, 0.6, 3.4, lava, M.Neon, { solid = false, shadow = false, d = 2 })
			end
		end
		for i = 0, 1 do brazier(k, f, s * 30, 8, 118 + i * 52, 1.1) end
		Kit.box(k, f, s * 24.6, Y, 146, 2, 0.2, 70, lava, M.Neon, { solid = false, shadow = false })
		-- Anvils and tongs of the forge.
		Kit.box(k, f, s * 18, Y, 152, 2.4, 2, 2, l.dark, M.Metal)
		Kit.box(k, f, s * 18, Y + 2, 152, 5.4, 1.4, 2.2, C(96, 92, 104), M.Metal)
	end
	Kit.flame(k, f, 0, Y + 5.2, Layout.ALTAR.out, 4.6)
	-- The roost: a stair of basalt columns with lava between them.
	local rng = Random.new(3)
	for i = 0, 22 do
		local a = i * 2.39996
		local r = math.sqrt(i) * 4.6
		local h = 56 - r * 1.7 + rng:NextNumber(-3, 3)
		Kit.box(k, f, math.cos(a) * r, -4, 206 + math.sin(a) * r * 0.8, 7.4, h, 7.4, (if i % 3 == 0 then C(88, 68, 70) else l.dark), M.Basalt, { ry = a, solid = i < 1 or i > 12 })
	end
	for i, x in { -9, 3, 12 } do Kit.box(k, f, x, Y, 186.4 + i * 0.6, 2.6, 24 - i * 3, 1.4, lava, M.Neon, { solid = false, shadow = false }) end
	local mouth = Kit.spot(k, f, 0, 46, 212, 8)
	Kit.puff(k, mouth, { a = C(255, 160, 90), b = C(90, 74, 80), size = 16, rate = 3, life = 5, speed = 7, clear = 0.6, spread = 20 })
	Guardians.firebird(k, f * CFrame.new(0, 54, -206), awake)
end

---------------------------------------------------------------- Tidewatch: pools and bridges by the sea
local function tide(k: Kit.Kit, f: CFrame, awake: boolean)
	local l: Look = { floor = C(206, 222, 224), floorM = M.Marble, tile = C(104, 172, 186), tileM = M.Marble, stone = C(236, 240, 236), stoneM = M.Marble, dark = C(40, 88, 112) }
	local roof, pool, foam, coral = C(26, 128, 146), C(56, 170, 206), C(226, 248, 252), C(250, 136, 122)
	court(k, f, "Water", l)
	-- The gate: two shell towers under domes, joined by a breaking wave.
	for s = -1, 1, 2 do
		for i = 0, 3 do Kit.pillar(k, f, s * 24, Y - 6 + (if i == 0 then 0 else 6 + (i - 1) * 7), 106, 8.4 - i * 0.9, if i == 0 then 6.4 else 7, if i % 2 == 0 then l.stone else C(206, 226, 230), M.Marble) end
		for i = 0, 3 do Kit.pillar(k, f, s * 24, Y - 0.2 + i * 7, 106, 8.6 - i * 0.8, 0.9, if i % 2 == 0 then GOLD else roof, M.Metal, { solid = false }) end
		Kit.egg(k, f, s * 24, Y + 21, 106, 15, 15, 15, roof, M.Slate, { solid = false })
		Kit.pillar(k, f, s * 24, Y + 27.6, 106, 1.2, 3.6, GOLD, M.Metal, { solid = false })
		Kit.ball(k, f, s * 24, Y + 32.6, 106, 1.8, C(240, 252, 255), M.Neon, { solid = false })
		for i = -1, 1 do Kit.box(k, f, s * 24 + i * 3, Y + 8.4, 106 - 7.2 + math.abs(i) * 0.9, 1.3, 4, 0.5, C(170, 240, 255), M.Neon, { solid = false, d = if i == 0 then 1 else 2 }) end
		-- Wave curling in from each tower.
		Kit.curve(k, f, 9, function(t) local a = t * 4.1; local r = 13 * (1 - t * 0.72); return V(s * (17 - 11 * math.min(1, t * 1.5) + math.sin(a) * r * 0.35), Y + 14 + math.sin(a * 0.8) * 9 * (1 - t * 0.5) + t * 4, 105) end, 4.6, 1.4, pool, M.Glass, { solid = false, t = 0.1 })
		Kit.curve(k, f, 9, function(t) local a = t * 4.1; local r = 13 * (1 - t * 0.72); return V(s * (17 - 11 * math.min(1, t * 1.5) + math.sin(a) * r * 0.35), Y + 16.4 + math.sin(a * 0.8) * 9.6 * (1 - t * 0.5) + t * 4, 105) end, 1.6, 0.9, foam, M.Neon, { solid = false, d = 2, t = 0.1 })
	end
	-- Pools on both sides of the way in, fed by falls from the side walls.
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 27, Y, 146, 17, 0.7, 72, l.stone, M.Marble, { shadow = false })
		local face = Kit.box(k, f, s * 27, Y + 0.3, 146, 14.6, 0.5, 69.6, pool, M.Glass, { t = 0.25, shine = 0.25, shadow = false })
		face.CanCollide = true
		Kit.box(k, f, s * 27, Y + 0.05, 146, 14.6, 0.7, 69.6, C(30, 116, 150), M.SmoothPlastic, { shadow = false, solid = false })
		Kit.box(k, f, s * 38, -4, 146, 5, 24, 78, l.stone, M.Marble)
		Kit.box(k, f, s * 38, 20, 146, 6.4, 1, 79, GOLD, M.Metal, { solid = false })
		Kit.box(k, f, s * 38, 21, 146, 4, 1.4, 77, pool, M.Neon, { solid = false, t = 0.2, shadow = false })
		for i = 0, 2 do
			local o = 122 + i * 24
			local fall = Kit.box(k, f, s * 35, Y + 0.6, o, 0.7, 16.6, 8, C(150, 222, 240), M.Glass, { t = 0.2, solid = false, shadow = false })
			local base = fall.CFrame
			for j = 0, 2 do
				local streak = Kit.box(k, f, s * 34.5, Y + 6, o + (j - 1) * 2.4, 0.3, 5, 1, foam, M.Neon, { t = 0.35, solid = false, shadow = false, d = if j == 1 then 1 else 2 })
				Kit.move(k, base.Position, function(t) streak.CFrame = base * CFrame.new(-s * 0.5, 5.6 - (t * 13 + j * 4.3 + i * 2) % 11.4, (j - 1) * 2.4) end)
			end
			Kit.puff(k, Kit.spot(k, f, s * 33, Y + 1, o, 6), { a = foam, b = foam, size = 5, rate = 3, life = 1.4, speed = 3, clear = 0.55, spread = 40 })
			-- Columns with little roofs between the falls.
			Kit.pillar(k, f, s * 35, Y, o + 12, 1.7, 21, l.stone, M.Marble)
			Kit.ball(k, f, s * 35, Y + 22.6, o + 12, 2, C(210, 246, 255), M.Neon, { d = 2 })
		end
		for i = 0, 6 do
			local x, o = s * (22.5 + (i * 5) % 10), 116 + i * 10
			Kit.pillar(k, f, x, Y + 0.82, o, 1.5 + i % 3 * 0.4, 0.14, C(84, 164, 96), M.SmoothPlastic, { d = 2, shadow = false })
			if i % 2 == 0 then Kit.egg(k, f, x, Y + 1.4, o, 1.6, 1.1, 1.6, C(255, 178, 206), M.SmoothPlastic, { d = 2, solid = false }) end
		end
		for i = 0, 2 do Kit.curve(k, f, 4, function(t) return V(s * (44 + i * 3 + math.sin(t * 3 + i) * 1.6), -3 + t * (11 - i * 2), 104 + i * 4) end, 1.7, 0.7, coral, M.SmoothPlastic, { solid = false, d = 2 }) end
	end
	-- A pearl of water turning above the altar.
	local pearl = Kit.ball(k, f, 0, Y + 8.2, Layout.ALTAR.out, 2.3, C(120, 214, 244), M.Glass, { t = 0.15, shine = 0.3, solid = false })
	local at = pearl.CFrame
	Kit.move(k, at.Position, function(t) pearl.CFrame = at * CFrame.new(0, math.sin(t * 1.6) * 0.5, 0) end)
	Kit.ring(k, f, 0, Y + 8.2, Layout.ALTAR.out, 3.6, 12, 0.5, 0.5, foam, M.Neon, { solid = false, rz = 0 }, true)
	-- The roost: a half-moon of white columns around a round pool.
	Kit.pillar(k, f, 0, -8, 206, 25, 11, l.stone, M.Marble)
	Kit.pillar(k, f, 0, -7.6, 206, 22.6, 11, C(24, 104, 140), M.Glass, { shine = 0.2, shadow = false })
	for i = 0, 8 do
		local a = -0.35 + i * (math.pi + 0.7) / 8
		local x, o = math.cos(a) * 27, 208 + math.sin(a) * 23
		Kit.pillar(k, f, x, -10, o, 2, 34 + math.sin(math.max(0, a)) * 10, l.stone, M.Marble)
		Kit.pillar(k, f, x, 23.6 + math.sin(math.max(0, a)) * 10, o, 2.8, 1.4, GOLD, M.Metal, { solid = false })
		Kit.egg(k, f, x, 26 + math.sin(math.max(0, a)) * 10, o, 5, 5, 5, roof, M.Slate, { solid = false })
	end
	Guardians.leviathan(k, f * CFrame.new(0, 3, -206), awake)
end

---------------------------------------------------------------- Stonereach: cut into a canyon
local function stone(k: Kit.Kit, f: CFrame, awake: boolean)
	local l: Look = { floor = C(206, 150, 104), floorM = M.Sandstone, tile = C(168, 104, 70), tileM = M.Sandstone, stone = C(226, 176, 124), stoneM = M.Sandstone, dark = C(112, 74, 56) }
	local moss, jade = C(118, 158, 74), C(132, 214, 120)
	local bands = { C(196, 116, 74), C(222, 152, 98), C(180, 98, 64), C(230, 172, 116), C(202, 124, 78) }
	court(k, f, "Earth", l)
	local rng = Random.new(9)
	-- The canyon: walls of banded rock.
	for s = -1, 1, 2 do
		for j = 0, 3 do
			local o = 114 + j * 22
			local y = -4
			for i = 1, 5 do
				local h = rng:NextNumber(6, 10)
				Kit.box(k, f, s * (42 - (if i > 3 then -2 else 0) + rng:NextNumber(-1.4, 1.4)), y, o, 17 + rng:NextNumber(-2, 2), h, 22.6, bands[(i + j) % 5 + 1], M.Sandstone, { ry = rng:NextNumber(-0.05, 0.05) })
				y += h - 0.2
			end
			Kit.box(k, f, s * 42, y - 0.4, o, 14, 1.2, 20, moss, M.Grass, { ry = 0.1, solid = false, d = 2 })
			-- Niches with lit runes.
			Kit.box(k, f, s * 32.4, Y, o, 1.6, 15, 8, l.dark, M.Sandstone, { solid = false })
			Kit.box(k, f, s * 31.9, Y + 15, o, 2.6, 1.6, 10, l.stone, M.Sandstone, { solid = false })
			Kit.box(k, f, s * 31.4, Y + 6, o, 0.5, 2.4, 2.4, jade, M.Neon, { rx = math.pi / 4, solid = false })
			Kit.box(k, f, s * 31.4, Y + 1.6, o, 0.5, 1, 4, jade, M.Neon, { solid = false, d = 2 })
			Kit.pillar(k, f, s * 30, Y, o + 11, 1.9, 18, l.stone, M.Sandstone)
			Kit.box(k, f, s * 30, Y + 18, o + 11, 5, 1.6, 5, l.tile, M.Sandstone, { solid = false })
		end
	end
	-- The gate: four fat columns under a stepped lintel, and two stone faces.
	for s = -1, 1, 2 do
		for i, x in { 15.5, 27 } do
			Kit.box(k, f, s * x, Y - 5, 104, 8.4, 7, 8.4, l.dark, M.Sandstone)
			Kit.pillar(k, f, s * x, Y + 2, 104, 3.2, 17, l.stone, M.Sandstone)
			for j = 0, 2 do Kit.pillar(k, f, s * x, Y + 3 + j * 6.6, 104, 3.6, 1.1, if j == 1 then GOLD else l.tile, if j == 1 then M.Metal else M.Sandstone, { solid = false, d = if j == 1 then 1 else 2 }) end
			Kit.box(k, f, s * x, Y + 19, 104, 8, 2.2, 8, l.tile, M.Sandstone, { solid = false })
		end
		-- A giant's face beside the door.
		local x = s * 40
		Kit.box(k, f, x, -4, 104, 17, 33, 10, bands[2], M.Sandstone)
		Kit.box(k, f, x, 19, 98.6, 13, 3.4, 2.4, bands[1], M.Sandstone, { solid = false })
		Kit.box(k, f, x, 9.4, 98.6, 3, 10, 2.8, bands[4], M.Sandstone, { solid = false })
		for t = -1, 1, 2 do Kit.box(k, f, x + t * 3.8, 15.4, 98.8, 3.4, 1.7, 0.6, jade, M.Neon, { solid = false }) end
		Kit.box(k, f, x, 5.4, 98.8, 8, 1.6, 0.8, l.dark, M.Sandstone, { solid = false })
		Kit.box(k, f, x, 29, 104, 19, 3, 12, l.tile, M.Sandstone, { solid = false })
		Kit.box(k, f, x, 32, 104, 15, 1.4, 9, moss, M.Grass, { solid = false })
	end
	Kit.box(k, f, 0, Y + 21, 104, 66, 4.4, 9, l.stone, M.Sandstone, { solid = false })
	Kit.box(k, f, 0, Y + 25.4, 104, 52, 2.6, 8, l.tile, M.Sandstone, { solid = false })
	Kit.box(k, f, 0, Y + 25.2, 99.8, 57, 0.7, 0.8, GOLD, M.Metal, { solid = false })
	Kit.box(k, f, 0, Y + 23, 99.2, 5, 5, 0.9, jade, M.Neon, { rz = math.pi / 4, solid = false })
	for i = -3, 3 do if i ~= 0 then Kit.box(k, f, i * 7.4, Y + 22, 99.3, 3.2, 2.4, 0.5, l.dark, M.Sandstone, { solid = false, d = 2 }) end end
	for i = 1, 12 do -- vines
		local x = rng:NextNumber(-31, 31)
		if math.abs(x) > 9 then Kit.box(k, f, x, Y + 21 - i % 4 * 2, 99, 0.7, 5 + i % 4 * 2, 0.4, moss, M.Grass, { solid = false, d = 2, shadow = false }) end
	end
	-- Broken stones float above the altar.
	for i = 1, 5 do
		local rock = Kit.box(k, f, 0, 0, 0, 1.3 + i % 3 * 0.5, 1.2 + i % 2 * 0.6, 1.4, if i % 2 == 0 then jade else l.tile, if i % 2 == 0 then M.Neon else M.Slate, { solid = false })
		local mid = f * CFrame.new(0, Y + 7.8, -Layout.ALTAR.out)
		local function turn(t: number) rock.CFrame = mid * CFrame.Angles(0, t * 0.6 + i * 1.257, 0) * CFrame.new(2.4, math.sin(t + i * 2) * 0.7, 0) * CFrame.Angles(t * 0.4 + i, i, 0) end
		turn(0)
		Kit.move(k, mid.Position, turn)
	end
	Kit.box(k, f, 0, -4, 208, 46, 8, 46, bands[1], M.Sandstone)
	Guardians.colossus(k, f * CFrame.new(0, 4, -216), awake)
end

---------------------------------------------------------------- Skyhaven: gardens on floating rock
local function sky(k: Kit.Kit, f: CFrame, awake: boolean)
	local l: Look = { floor = C(238, 240, 244), floorM = M.Marble, tile = C(150, 204, 214), tileM = M.Marble, stone = C(250, 250, 252), stoneM = M.Marble, dark = C(92, 122, 148) }
	local teal, rock, grass, pink = C(86, 184, 196), C(142, 146, 164), C(134, 184, 98), C(248, 176, 204)
	court(k, f, "Air", l)
	-- The rock it floats on, narrowing into the clouds.
	for i = 0, 3 do Kit.box(k, f, 0, -8 - i * 5, 144, 74 - i * 14, 5.4, 88 - i * 17, rock:Lerp(C(110, 112, 132), i / 4), M.Slate, { ry = i * 0.06, solid = i == 0, d = if i == 3 then 2 else 1 }) end
	local rng = Random.new(21)
	for i = 1, 15 do
		local a = i / 15 * math.pi * 2
		local cloud = Kit.egg(k, f, math.cos(a) * rng:NextNumber(44, 66), rng:NextNumber(-15, -8), 150 + math.sin(a) * rng:NextNumber(52, 68), rng:NextNumber(26, 42), rng:NextNumber(8, 13), rng:NextNumber(22, 36), C(252, 253, 255), M.SmoothPlastic, { t = 0.12, solid = false, shadow = false, d = if i % 3 == 0 then 2 else 1 })
		local base = cloud.CFrame
		Kit.move(k, base.Position, function(t) cloud.CFrame = base * CFrame.new(math.sin(t * 0.12 + i) * 3, math.sin(t * 0.2 + i * 2) * 0.8, 0) end)
	end
	-- The gate: slender spires, rings that hang in the air, and nothing holding the lintel.
	for s = -1, 1, 2 do
		for i, x in { 15, 25, 34 } do
			local h = ({ 34, 26, 18 })[i]
			local o = 103 + i * 1.6
			Kit.box(k, f, s * x, Y - 5, o, 5.6 - i * 0.5, 6.4, 5.6 - i * 0.5, l.tile, M.Marble)
			Kit.pillar(k, f, s * x, Y + 1, o, 1.9 - i * 0.2, h * 0.62, l.stone, M.Marble)
			Kit.pillar(k, f, s * x, Y + h * 0.62, o, 2.6 - i * 0.2, 1, GOLD, M.Metal, { solid = false })
			Kit.pillar(k, f, s * x, Y + h * 0.65, o, 1.3 - i * 0.15, h * 0.35, l.stone, M.Marble, { solid = false })
			for j = 0, 3 do Kit.pillar(k, f, s * x, Y + h + j * 1.8, o, 1.7 - j * 0.42, 1.9, if j == 0 then GOLD else teal, if j == 0 then M.Metal else M.Slate, { solid = false }) end
		end
		-- Pennants
		for i = 0, 3 do
			local flag = Kit.box(k, f, s * 15, Y + 28 - i * 1.4, 103, 0.2, 2.6 - i * 0.4, 3, if i % 2 == 0 then teal else C(255, 255, 255), M.Fabric, { solid = false, d = 2 })
			local base = f * CFrame.new(s * 15, Y + 30, -104.6)
			local function wave(t: number) flag.CFrame = base * CFrame.new(math.sin(t * 3 - i * 0.8) * (0.3 + i * 0.35), -0.2 * i, 1.4 + i * 2.7) * CFrame.Angles(0, math.cos(t * 3 - i * 0.8) * 0.35, 0) end
			wave(0)
			Kit.move(k, base.Position, wave)
		end
	end
	for i, r in { 11.5, 8.4 } do
		Kit.ring(k, f, 0, Y + 21, 104.6, r, 20, if i == 1 then 1.5 else 0.8, 1.6, if i == 1 then l.stone else GOLD, if i == 1 then M.Marble else M.Metal, { solid = false })
	end
	Kit.ring(k, f, 0, Y + 21, 104.6, 9.9, 20, 0.5, 0.8, TINT.Air, M.Neon, { solid = false, d = 2 })
	for i = 0, 5 do
		local a = i * math.pi / 3
		Kit.box(k, f, math.cos(a) * 15.4, Y + 21 + math.sin(a) * 15.4 - 1.4, 104.6, 1.6, 2.8, 1.2, TINT.Air, M.Neon, { rz = a - math.pi / 2, solid = false })
	end
	-- Gardens
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 26.6, Y, 146, 18, 0.9, 70, l.stone, M.Marble, { shadow = false })
		Kit.box(k, f, s * 26.6, Y + 0.2, 146, 16.4, 1, 68.4, grass, M.Grass, { shadow = false })
		for i = 0, 2 do Kit.tree(k, f, s * (27 + i % 2 * 3), Y + 1, 122 + i * 24, 13 + i * 1.6, pink, C(255, 232, 240), 40 + i * 2 + s) end
		for i = 0, 9 do Kit.ball(k, f, s * (20 + (i * 7) % 13), Y + 1.5, 115 + i * 6.6, 0.6, if i % 3 == 0 then C(150, 214, 240) elseif i % 3 == 1 then C(255, 255, 255) else C(255, 214, 120), M.SmoothPlastic, { d = 3 }) end
		for i = 0, 5 do
			Kit.box(k, f, s * 35.4, Y, 112 + i * 14, 1.4, 5, 1.4, l.stone, M.Marble)
			Kit.ball(k, f, s * 35.4, Y + 5.8, 112 + i * 14, 0.9, GOLD, M.Metal, { d = 2 })
		end
		Kit.box(k, f, s * 35.4, Y + 3, 146, 0.7, 0.7, 72, GOLD, M.Metal, { shadow = false })
	end
	-- Islands drifting around it, each with its own tree and waterfall.
	for i, p in { { -58, 24, 150, 13 }, { 62, 34, 168, 15 }, { -70, 48, 200, 17 }, { 54, 58, 214, 12 }, { -44, 66, 236, 11 } } do
		local g = f * CFrame.new(p[1], p[2], -p[3])
		local r = p[4]
		Kit.pillar(k, g, 0, 0, 0, r, 2.4, grass, M.Grass, { solid = false, shadow = true })
		for j = 0, 3 do Kit.pillar(k, g, 0, -4.2 - j * 4, 0, r * (0.94 - j * 0.24), 4.4, rock:Lerp(C(116, 118, 138), j / 4), M.Slate, { solid = false, d = if j == 3 then 2 else 1 }) end
		Kit.tree(k, g, r * 0.2, 2, 0, 10, pink, C(255, 236, 244), i)
		if i % 2 == 1 then Kit.box(k, g, 0, -26, -r * 0.98, 3.4, 28, 0.6, C(196, 236, 248), M.Neon, { t = 0.45, solid = false, shadow = false }) end
	end
	-- Kites
	for i, c in { C(240, 110, 100), C(255, 206, 96), C(110, 190, 230) } do
		local kite = Kit.box(k, f, 0, 0, 0, 5.4, 5.4, 0.3, c, M.Fabric, { solid = false, shadow = false })
		local mid = f * CFrame.new((i - 2) * 30, 56 + i * 5, -(128 + i * 12))
		local function fly(t: number) kite.CFrame = mid * CFrame.new(math.sin(t * 0.5 + i) * 7, math.sin(t * 0.8 + i * 2) * 3, 0) * CFrame.Angles(0.5, 0, math.pi / 4 + math.sin(t * 0.7 + i) * 0.2) end
		fly(0)
		Kit.move(k, mid.Position, fly)
	end
	-- Rings of wind turn over the altar.
	for i = 1, 2 do
		for j = 0, 5 do
			local arc = Kit.box(k, f, 0, 0, 0, 0.35, 0.35, 2.2, TINT.Air, M.Neon, { solid = false, t = 0.15, d = i })
			local mid = f * CFrame.new(0, Y + 7.6, -Layout.ALTAR.out)
			local function turn(t: number) arc.CFrame = mid * CFrame.Angles(if i == 1 then 0.4 else -0.5, t * (if i == 1 then 1.4 else -1.8) + j * math.pi / 3, 0) * CFrame.new(3.4 - i * 0.7, 0, 0) end
			turn(0)
			Kit.move(k, mid.Position, turn)
		end
	end
	for i = 0, 2 do Kit.pillar(k, f, 0, -6 + i * 4.6, 206, 21 - i * 3, 4.8, if i == 1 then l.tile else l.stone, M.Marble) end
	Guardians.storm(k, f * CFrame.new(0, 44, -206), awake)
end

local BUILD: { [string]: (Kit.Kit, CFrame, boolean) -> () } = { Fire = ember, Water = tide, Earth = stone, Air = sky }
-- `awake`: this player has beaten the temple's Guardian in the story, so it rests here alive.
function Temples.build(k: Kit.Kit, element: string, awake: boolean)
	BUILD[element](k, Plaza.frame(Layout.Temples[element].way, 0, 0), awake)
end
return Temples
