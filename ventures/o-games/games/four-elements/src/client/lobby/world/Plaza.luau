--!strict
-- The round plaza: the Great Bell, the floor, the Set Table, the three gates, the Market, the wall
-- and the Event Ground. Where things stand is in shared/lobby/Layout.
local Layout = require(game:GetService("ReplicatedStorage").Shared.lobby.Layout)
local Kit = require(script.Parent.Kit)
local Plaza = {}
local M, C = Enum.Material, Color3.fromRGB
local V = Vector3.new
local PALE, STONE, DARK, GOLD, WOOD = C(230, 212, 182), C(190, 168, 140), C(150, 134, 118), C(232, 178, 82), C(126, 84, 58)
local TINT: { [string]: Color3 } = { Fire = C(255, 118, 52), Water = C(62, 178, 236), Earth = C(134, 186, 84), Air = C(214, 240, 250) }
Plaza.TINT, Plaza.GOLD = TINT, GOLD
local ORDER = { "Fire", "Air", "Water", "Earth" }

-- A frame standing on the floor, looking outward along a way.
function Plaza.frame(w: Layout.Way, side: number, out: number, y: number?): CFrame
	local x, z = Layout.at(w, side, out)
	local at = V(x, y or 0, z)
	return CFrame.lookAt(at, at + V(w.x, 0, w.z))
end
local ORIGIN = CFrame.new()

local function floor(k: Kit.Kit)
	-- Thin discs, each a little higher and smaller than the last, make the pattern of rings.
	for i, d in {
		{ 101, C(166, 142, 118), M.Limestone }, { 97, C(140, 116, 98), M.Pavement }, { 90.5, GOLD, M.Metal }, { 89.6, C(200, 176, 144), M.Limestone },
		{ 62, C(150, 126, 106), M.Pavement }, { 58, GOLD, M.Metal }, { 57.2, C(188, 164, 134), M.Limestone }, { 34, GOLD, M.Metal }, { 33, C(134, 110, 96), M.Pavement }, { 26, C(212, 190, 158), M.Limestone },
	} :: { { any } } do
		Kit.pillar(k, ORIGIN, 0, -3 + i * 0.05, 0, d[1], 3, d[2], d[3], { shadow = false })
	end
	-- One avenue to each temple, edged in its element's light.
	for _, e in ORDER do
		local f = Plaza.frame(Layout.Temples[e].way, 0, 0)
		local base = if e == "Fire" then C(108, 84, 82) elseif e == "Water" then C(150, 196, 208) elseif e == "Earth" then C(206, 160, 108) else C(244, 244, 248)
		Kit.box(k, f, 0, 0, 59, 14, 0.62, 78, base, if e == "Fire" then M.Basalt elseif e == "Earth" then M.Sandstone else M.Marble, { shadow = false })
		for s = -1, 1, 2 do
			Kit.box(k, f, s * 7.4, 0, 59, 0.9, 0.7, 78, GOLD, M.Metal, { shadow = false })
			Kit.box(k, f, s * 5.9, 0, 59, 0.35, 0.68, 76, TINT[e], M.Neon, { shadow = false })
		end
		for i = 0, 5 do
			Kit.box(k, f, 0, 0, 27 + i * 13, 4.4, 0.69, 4.4, TINT[e]:Lerp(base, 0.35), M.Marble, { ry = math.pi / 4, d = 2, shadow = false })
			Kit.box(k, f, 0, 0, 27 + i * 13, 1.8, 0.74, 1.8, GOLD, M.Metal, { ry = math.pi / 4, d = 2, shadow = false })
		end
	end
	-- Rays between the avenues.
	for i = 0, 15 do
		if i % 4 ~= 0 then
			local a = i * math.pi / 8
			Kit.box(k, CFrame.Angles(0, a, 0), 0, 0, 47, 1.3, 0.48, 22, C(160, 136, 112), M.Marble, { d = 2, shadow = false })
		end
	end
end

local function bell(k: Kit.Kit)
	for i, r in { 20, 17.4, 15 } do
		Kit.pillar(k, ORIGIN, 0, i * 0.7 - 0.7, 0, r, 0.72, if i == 2 then STONE else PALE, M.Marble)
		Kit.pillar(k, ORIGIN, 0, i * 0.7 - 0.5, 0, r + 0.12, 0.22, GOLD, M.Metal, { solid = false, shadow = false })
	end
	Kit.pillar(k, ORIGIN, 0, 1.45, 0, 6, 0.72, GOLD, M.Metal, { shadow = false })
	Kit.pillar(k, ORIGIN, 0, 1.45, 0, 5.4, 0.76, C(92, 78, 92), M.Marble, { shadow = false })
	-- Four pillars, one per element, whose ribs meet above the bell.
	for i, e in ORDER do
		local f = CFrame.Angles(0, -(i - 1) * math.pi / 2 - math.pi / 4, 0)
		Kit.box(k, f, 0, 2.1, 12.4, 5, 2, 5, STONE, M.Marble)
		Kit.box(k, f, 0, 4.1, 12.4, 4.2, 0.6, 4.2, GOLD, M.Metal)
		Kit.box(k, f, 0, 4.7, 12.4, 3, 11, 3, PALE, M.Marble)
		for s = -1, 1, 2 do Kit.box(k, f, s * 1.55, 5.6, 12.4, 0.25, 9, 0.8, TINT[e], M.Neon, { solid = false, d = 2 }) end
		Kit.box(k, f, 0, 5.6, 10.8, 0.8, 9, 0.25, TINT[e], M.Neon, { solid = false })
		Kit.box(k, f, 0, 15.7, 12.4, 4.4, 1, 4.4, GOLD, M.Metal)
		Kit.curve(k, f, 7, function(t) return V(0, 16.4 + 17.6 * math.sin(t * math.pi / 2), 12.4 * math.cos(t * math.pi / 2) + 0.8) end, 2.6, 1.8, PALE, M.Marble, { solid = false })
		Kit.curve(k, f, 7, function(t) return V(0, 17.8 + 17.9 * math.sin(t * math.pi / 2), 13.7 * math.cos(t * math.pi / 2) + 0.8) end, 0.8, 0.7, GOLD, M.Metal, { solid = false, d = 2 })
		-- Its element, floating above the pillar.
		local gem = Kit.box(k, f, 0, 21, 15.4, 2.2, 2.2, 2.2, TINT[e], M.Neon, { solid = false })
		local base = f * CFrame.new(0, 21.5, -15.4)
		gem.CFrame = base * CFrame.Angles(math.pi / 4, 0, math.pi / 4)
		Kit.light(k, gem, TINT[e], 26, 1.2)
		Kit.move(k, base.Position, function(t) gem.CFrame = base * CFrame.new(0, math.sin(t * 1.3 + i) * 0.7, 0) * CFrame.Angles(0, t * 0.8, 0) * CFrame.Angles(math.pi / 4, 0, math.pi / 4) end)
	end
	Kit.pillar(k, ORIGIN, 0, 33, 0, 3.2, 2.2, GOLD, M.Metal, { solid = false })
	Kit.ball(k, ORIGIN, 0, 37.6, 0, 2.6, C(255, 226, 150), M.Neon, { solid = false })
	Kit.ring(k, ORIGIN, 0, 37.6, 0, 4.4, 14, 0.5, 0.5, GOLD, M.Metal, { solid = false, d = 2 })
	-- The bell itself: discs whose radius follows its outline.
	local bronze, dark = C(214, 142, 62), C(150, 88, 44)
	local parts: { BasePart } = {}
	local function disc(y: number, r: number, h: number, c: Color3) table.insert(parts, Kit.pillar(k, ORIGIN, 0, y, 0, r, h, c, M.Metal, { solid = false, shine = 0.12 })) end
	disc(14.4, 6.2, 0.9, GOLD); disc(15.2, 5.7, 1.5, bronze); disc(16.6, 5.15, 1.6, bronze); disc(18.1, 4.75, 0.6, GOLD); disc(18.6, 4.6, 2.6, bronze)
	disc(21.1, 4.35, 0.5, GOLD); disc(21.5, 4.1, 2, bronze); disc(23.4, 3.5, 1.1, bronze); disc(24.4, 2.6, 0.8, dark); disc(25.1, 1, 2, GOLD)
	table.insert(parts, Kit.ball(k, ORIGIN, 0, 14.2, 0, 1.5, dark, M.Metal, { solid = false }))
	table.insert(parts, Kit.box(k, ORIGIN, 0, 26.4, 0, 0.8, 7, 0.8, dark, M.Metal, { solid = false }))
	local rest = {}
	for i, p in parts do rest[i] = p.CFrame end
	local hook = CFrame.new(0, 33, 0)
	local rung = -100
	Kit.move(k, V(0, 20, 0), function(t)
		local since = t - rung
		local sway = math.sin(t * 0.9) * 0.012 + (if since < 14 then math.sin(since * 3.1) * 0.3 * math.exp(-since * 0.22) else 0)
		for i, p in parts do p.CFrame = hook * CFrame.Angles(sway, 0, sway * 0.4) * hook:Inverse() * rest[i] end
	end)
	k.folder:SetAttribute("Rung", rung)
	k.folder:GetAttributeChangedSignal("Rung"):Connect(function() rung = os.clock() end)
end

local function set_table(k: Kit.Kit)
	local f = Plaza.frame(Layout.Ways.east, 14, 30)
	Kit.pillar(k, f, 0, 0.3, 0, 6.4, 0.6, STONE, M.Marble)
	Kit.pillar(k, f, 0, 0.9, 0, 1.6, 2.2, DARK, M.Marble)
	Kit.pillar(k, f, 0, 3.1, 0, 4, 0.6, WOOD, M.Wood)
	Kit.pillar(k, f, 0, 3.0, 0, 4.2, 0.35, GOLD, M.Metal, { solid = false })
	-- Two sets lie on it: three stones and a crown each.
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 1.9, 3.7, 0, 2.9, 0.12, 4, if s < 0 then C(120, 40, 44) else C(38, 74, 120), M.Fabric, { solid = false })
		for i = -1, 1 do
			local tint = TINT[ORDER[(i + 1 + (if s > 0 then 2 else 0)) % 4 + 1]]
			local gem = Kit.box(k, f, s * 1.9, 4.2, i * 1.2, 0.7, 0.7, 0.7, tint, M.Neon, { solid = false, d = 2 })
			local base = gem.CFrame
			Kit.move(k, base.Position, function(t) gem.CFrame = base * CFrame.new(0, math.sin(t * 2 + i + s) * 0.15, 0) * CFrame.Angles(t, math.pi / 4, 0) end)
		end
	end
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 5.4, 0.9, 1.6, 0.6, 7.4, 0.6, WOOD, M.Wood)
		Kit.box(k, f, s * 5.4, 7, 0.6, 1.3, 1.8, 1.3, C(255, 214, 130), M.Neon, { solid = false })
		Kit.box(k, f, s * 5.4, 8.7, 0.8, 1.7, 0.4, 1.7, GOLD, M.Metal, { solid = false })
	end
end

-- Lamps, trees and benches between the stations.
local function furnish(k: Kit.Kit)
	for _, e in ORDER do
		local f = Plaza.frame(Layout.Temples[e].way, 0, 0)
		for i = 0, 2 do for s = -1, 1, 2 do
			local o = 40 + i * 22
			Kit.box(k, f, s * 10, 0.4, o, 1.6, 1, 1.6, STONE, M.Marble)
			Kit.box(k, f, s * 10, 1.4, o, 0.4, 7.4, 0.4, C(84, 66, 62), M.Metal)
			Kit.box(k, f, s * 10, 8.8, o, 1.1, 1.5, 1.1, TINT[e]:Lerp(C(255, 240, 200), 0.35), M.Neon, { solid = false })
			Kit.box(k, f, s * 10, 10.3, o, 1.6, 0.4, 1.6, GOLD, M.Metal, { solid = false })
			Kit.box(k, f, s * 10, 10.7, o, 0.7, 0.5, 0.7, GOLD, M.Metal, { solid = false, d = 2 })
		end end
	end
	-- None in the battle quarter (0 to 90 degrees), whose ground stays open.
	for i, a in { 112, 158, 202, 248, 292, 338 } do
		local r = 45
		local f = CFrame.Angles(0, -math.rad(a), 0) * CFrame.new(0, 0, -r)
		Kit.pillar(k, f, 0, 0, 0, 5.4, 1.5, STONE, M.Marble)
		Kit.pillar(k, f, 0, 0.1, 0, 5.7, 0.5, GOLD, M.Metal, { solid = false, d = 2 })
		Kit.pillar(k, f, 0, 0.2, 0, 4.7, 1.5, C(98, 146, 74), M.Grass, { shadow = false })
		local pink = i % 2 == 0
		Kit.tree(k, f, 0, 1.6, 0, 12 + i % 3, if pink then C(238, 150, 180) else C(104, 164, 78), if pink then C(255, 214, 226) else C(196, 214, 96), i)
		for j = 0, 5 do
			local b = j * math.pi / 3
			Kit.ball(k, f, math.cos(b) * 3.6, 2, math.sin(b) * 3.6, 0.55, if j % 2 == 0 then C(255, 224, 120) else C(255, 252, 244), M.SmoothPlastic, { d = 3 })
		end
	end
end

-- The low wall round the plaza, open at the temples and towards the Event Ground.
local function wall(k: Kit.Kit)
	local n = 72
	for i = 1, n do
		local a = i / n * 360
		local gap = false
		for _, open in { 0, 90, 180, 270, 360 } do if math.abs(a - open) < 21.5 then gap = true end end
		if math.abs(a - 225) < 8.5 then gap = true end
		if gap then continue end
		local f = CFrame.Angles(0, -math.rad(a), 0) * CFrame.new(0, 0, -100)
		Kit.box(k, f, 0, -2, 0, 8.9, 6.4, 2.4, PALE:Lerp(STONE, (i % 3) / 3), M.Limestone)
		Kit.box(k, f, 0, 4.4, 0, 9.1, 0.7, 3.2, GOLD, M.Metal, { solid = false, shadow = false })
		if i % 3 == 0 then
			Kit.box(k, f, 4.4, -2, 0, 3.4, 9, 3.6, STONE, M.Limestone)
			Kit.box(k, f, 4.4, 7, 0, 4, 0.7, 4.2, GOLD, M.Metal, { solid = false })
			Kit.ball(k, f, 4.4, 8.9, 0, 1.3, C(255, 226, 160), M.Neon, { d = 2 })
		end
	end
end

-- NE. A tall war gate with a pad for each way into a battle in front of it.
local function battle(k: Kit.Kit)
	local w = Layout.Ways.battle
	local f = Plaza.frame(w, 0, 0)
	local red, night, green = C(196, 58, 52), C(70, 60, 82), C(76, 224, 120)
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 17, 0, 92, 9, 3, 9, STONE, M.Marble)
		Kit.box(k, f, s * 17, 3, 92, 7, 24, 7, night, M.Slate)
		for i = 0, 2 do Kit.box(k, f, s * 17, 8 + i * 8, 92, 7.6, 0.8, 7.6, GOLD, M.Metal, { solid = false, d = if i == 1 then 2 else 1 }) end
		Kit.roof(k, f, s * 17, 28, 92, 11, 11, 6, red, GOLD)
		Kit.box(k, f, s * 17, 9, 88.2, 4.4, 14, 0.3, red, M.Fabric, { solid = false })
		Kit.box(k, f, s * 17, 13, 88, 2, 2, 0.3, GOLD, M.Metal, { rz = math.pi / 4, solid = false })
		-- Two huge swords crossed over the gate.
		local a, b = V(-s * 13, 19, 88), V(s * 13, 43, 88)
		Kit.bar(k, f, a, b, 0.7, 3, C(214, 222, 236), M.Metal, { shine = 0.2, solid = false })
		Kit.bar(k, f, a, b, 0.85, 0.5, GOLD, M.Metal, { solid = false, d = 2 })
		local dir = (b - a).Unit
		Kit.bar(k, f, a - dir * 1.4 + V(-dir.Y, dir.X, 0) * 3.4, a - dir * 1.4 - V(-dir.Y, dir.X, 0) * 3.4, 1.2, 1.2, GOLD, M.Metal, { solid = false })
		Kit.bar(k, f, a - dir * 1.4, a - dir * 7, 1.2, 1.2, C(96, 48, 40), M.Wood, { solid = false })
		Kit.ball(k, f, (a - dir * 7.6).X, (a - dir * 7.6).Y, 88, 1.2, GOLD, M.Metal, { solid = false })
	end
	Kit.box(k, f, 0, 23, 92, 27, 4, 5, night, M.Slate, { solid = false })
	Kit.box(k, f, 0, 22.4, 92, 27.4, 0.8, 5.6, GOLD, M.Metal, { solid = false })
	local veil = Kit.box(k, f, 0, 0.3, 93, 27, 22, 0.5, C(120, 255, 170), M.Neon, { t = 0.72, shadow = false })
	Kit.move(k, veil.Position, function(t) veil.Transparency = 0.72 + math.sin(t * 1.6) * 0.07 end)
	Kit.pillar(k, f, 0, 28.6, 86.4, 4.2, 1, GOLD, M.Metal, { rx = math.pi / 2, solid = false })
	Kit.pillar(k, f, 0, 28.6, 86, 3.3, 1, green, M.Neon, { rx = math.pi / 2, solid = false })
	for _, p in Layout.Pads do
		local tint = if p.mode == "quick" then green elseif p.mode == "pc" then C(150, 162, 190) elseif p.mode == "brawl" then C(255, 150, 60) else C(240, 90, 84)
		Kit.box(k, f, p.side, 0, p.out, p.wide + 1.6, 0.7, p.deep + 1.6, GOLD, M.Metal, { shadow = false })
		Kit.box(k, f, p.side, 0, p.out, p.wide + 0.6, 0.85, p.deep + 0.6, night, M.Slate, { shadow = false })
		if p.sides == 2 then
			for s = -1, 1, 2 do
				Kit.box(k, f, p.side + s * p.wide / 4, 0, p.out, p.wide / 2 - 0.9, 0.98, p.deep - 0.8, if s < 0 then C(70, 140, 240) else C(240, 84, 76), M.Neon, { t = 0.25, shadow = false, name = p.id .. (if s < 0 then "1" else "2") })
			end
			Kit.box(k, f, p.side, 0, p.out, 0.6, 1.1, p.deep + 0.6, GOLD, M.Metal, { shadow = false })
		else
			Kit.box(k, f, p.side, 0, p.out, p.wide - 0.8, 0.98, p.deep - 0.8, tint, M.Neon, { t = 0.25, shadow = false, name = p.id .. "1" })
		end
		-- One round stone per place.
		for i = 1, p.places do
			local each = p.places / p.sides
			local s = if p.sides == 2 then (if i <= each then -1 else 1) else 0
			local n = (i - 1) % each
			local row, col = n // 4, n % 4
			local cols = math.min(4, each)
			local x = if p.sides == 2 then p.side + s * p.wide / 4 + (if each == 3 then (n - 1) * 0.2 else 0) else p.side + (col - (cols - 1) / 2) * 3.8
			local o = if p.sides == 2 then p.out + (n - (each - 1) / 2) * 3.8 else p.out + (row - (math.ceil(each / 4) - 1) / 2) * 3.8
			Kit.pillar(k, f, x, 0, o, 1.35, 1.12, C(250, 244, 232), M.Marble, { shadow = false })
		end
		for sx = -1, 1, 2 do
			Kit.box(k, f, p.side + sx * (p.wide / 2 + 0.4), 0.7, p.out + p.deep / 2 + 0.4, 0.8, 3.4, 0.8, GOLD, M.Metal, { d = 2 })
			Kit.ball(k, f, p.side + sx * (p.wide / 2 + 0.4), 4.5, p.out + p.deep / 2 + 0.4, 0.5, tint, M.Neon, { d = 2 })
		end
		Kit.spot(k, f, p.side, 6 + (p.out - 39) * 0.09, p.out).Name = "Pad_" .. p.id
	end
	Kit.spot(k, f, 0, 48, 90).Name = "Sign_battle"
end

-- NW. A round moon gate; the four temples' emblems sit on its ring.
local function story(k: Kit.Kit)
	local f = Plaza.frame(Layout.Ways.story, 0, 86)
	local deep, violet = C(64, 62, 104), C(124, 92, 240)
	for i = 0, 2 do Kit.box(k, f, 0, 0, 2 - i * 0.2, 34 - i * 4, 0.8 * (i + 1), 16 - i * 3.6, if i % 2 == 0 then PALE else STONE, M.Marble) end
	Kit.ring(k, f, 0, 17.6, 0, 14.4, 24, 3, 4, deep, M.Slate, { solid = false })
	Kit.ring(k, f, 0, 17.6, 0, 12.9, 24, 0.8, 4.8, GOLD, M.Metal, { solid = false })
	Kit.ring(k, f, 0, 17.6, 0, 16.6, 24, 0.8, 4.8, GOLD, M.Metal, { solid = false })
	local disc = Kit.pillar(k, f, 0, 17.4, 0, 13, 0.4, violet, M.Neon, { rx = math.pi / 2, t = 0.28, solid = false, shadow = false })
	Kit.move(k, disc.Position, function(t) disc.Transparency = 0.28 + math.sin(t * 1.1) * 0.08 end)
	-- Arms of light turning slowly inside.
	for i = 0, 11 do
		local arm = Kit.box(k, f, 0, 0, 0, 0.5, 4.6, 0.3, C(226, 218, 255), M.Neon, { solid = false, t = 0.2, d = if i % 2 == 0 then 1 else 2 })
		local a, r = i * math.pi / 6 * 2 + i // 6 * 0.5, 3 + (i % 6) * 1.6
		local base = f * CFrame.new(0, 17.6, 0.5)
		local function turn(t: number) arm.CFrame = base * CFrame.Angles(0, 0, a + r * 0.25 + t * (1.2 / r)) * CFrame.new(r, 0, 0) * CFrame.Angles(0, 0, -0.5) end
		turn(0)
		Kit.move(k, base.Position, turn)
	end
	for i, e in ORDER do
		local a = math.pi / 2 - (i - 1) * math.pi / 2
		local x, y = math.cos(a) * 14.6, 17.6 + math.sin(a) * 14.6
		Kit.pillar(k, f, x, y - 0.5, -2.4, 2.6, 1, GOLD, M.Metal, { rx = math.pi / 2, solid = false })
		Kit.pillar(k, f, x, y - 0.5, -2.8, 2, 1, TINT[e], M.Neon, { rx = math.pi / 2, solid = false })
	end
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 15.5, 0, -2, 4, 5, 4, STONE, M.Marble)
		-- An open book on each side.
		for t = -1, 1, 2 do Kit.box(k, f, s * 15.5 + t * 1.1, 5.4, -2, 2.3, 0.5, 3, PALE, M.SmoothPlastic, { rz = t * 0.3, solid = false, d = 2 }) end
	end
	Kit.light(k, disc, violet, 34, 1.2)
	Kit.spot(k, f, 0, 38, 0).Name = "Sign_story"
end

-- SE. Six great claws closing over a dark door.
local function guardians(k: Kit.Kit)
	local f = Plaza.frame(Layout.Ways.guardian, 0, 86)
	local night, bone, red = C(58, 50, 68), C(236, 220, 192), C(255, 74, 62)
	Kit.pillar(k, f, 0, 0, 0, 17, 0.9, night, M.Slate)
	Kit.pillar(k, f, 0, 0, 0, 15, 1.7, C(84, 74, 96), M.Slate)
	for s = -1, 1, 2 do
		for i = 0, 2 do
			local o, wide, tall = 5 - i * 4.4, 13.5 + i * 0.6, 27 - i * 5
			Kit.curve(k, f, 7, function(t) return V(s * (wide * math.cos(t * 1.35) - (if i == 0 then 0 else t * 0.6)), 1 + tall * math.sin(t * 1.35), o - t * 3) end, 4.2 - i * 0.5, 0.7, if i == 1 then C(196, 172, 148) else bone, M.Marble, { solid = false })
			Kit.box(k, f, s * wide, 0.8, o, 5.4 - i * 0.5, 3.4, 4.4, night, M.Slate)
			Kit.box(k, f, s * wide, 4.2, o, 5.8 - i * 0.5, 0.7, 4.8, GOLD, M.Metal, { solid = false })
		end
	end
	local door = Kit.box(k, f, 0, 1.6, 5.4, 21, 21, 0.6, red, M.Neon, { t = 0.5, shadow = false })
	Kit.move(k, door.Position, function(t) door.Transparency = 0.5 + math.sin(t * 2.1) * 0.1 end)
	Kit.box(k, f, 0, 1.6, 6.2, 22, 22, 0.6, C(40, 24, 40), M.Slate)
	-- A great eye above the door, always watching.
	Kit.egg(k, f, 0, 14.5, 4.6, 12, 6.6, 1.2, C(255, 206, 96), M.Neon, { solid = false })
	local pupil = Kit.egg(k, f, 0, 14.5, 4, 1.7, 6, 1, C(34, 18, 30), M.SmoothPlastic, { solid = false })
	local base = pupil.CFrame
	Kit.move(k, base.Position, function(t) pupil.CFrame = base * CFrame.new(math.sin(t * 0.7) * 2.6, 0, 0) end)
	-- The board of fastest times.
	Kit.box(k, f, 20, 0, -7, 13, 1, 3, STONE, M.Marble)
	Kit.box(k, f, 20, 1, -6.6, 12, 10, 1, night, M.Slate, { name = "Times" })
	Kit.box(k, f, 20, 11, -6.6, 13, 0.9, 1.8, GOLD, M.Metal, { solid = false })
	for s = -1, 1, 2 do Kit.box(k, f, 20 + s * 6.2, 1, -6.6, 0.9, 10, 1.6, GOLD, M.Metal, { solid = false }) end
	Kit.light(k, door, red, 30, 1.2)
	Kit.spot(k, f, 0, 34, 0).Name = "Sign_guardian"
end

local function stall(k: Kit.Kit, f: CFrame, wide: number, a: Color3, b: Color3)
	for sx = -1, 1, 2 do for so = -1, 1, 2 do Kit.box(k, f, sx * wide / 2, 0.4, so * 3.2, 0.7, if so > 0 then 10 else 8.4, 0.7, WOOD, M.Wood) end end
	Kit.box(k, f, 0, 0.4, -2.4, wide - 0.6, 3, 2, C(150, 102, 68), M.WoodPlanks)
	Kit.box(k, f, 0, 3.4, -2.4, wide, 0.4, 2.8, WOOD, M.Wood)
	Kit.box(k, f, 0, 0.4, 3, wide - 0.6, 9, 0.5, C(150, 102, 68), M.WoodPlanks)
	local n = math.floor(wide / 2)
	local each = (wide + 1.6) / n
	for i = 1, n do
		local x = -(wide + 1.6) / 2 + (i - 0.5) * each
		local c = if i % 2 == 0 then a else b
		Kit.bar(k, f, V(x, 10.9, 4.2), V(x, 8.8, -4.6), each, 0.35, c, M.Fabric, { solid = false })
		Kit.box(k, f, x, 7.5, -4.8, each, 1.4, 0.25, c, M.Fabric, { solid = false, d = 2 })
	end
end
-- SW. Stalls on both sides of the way to the Event Ground.
local function market(k: Kit.Kit)
	local w = Layout.Ways.event
	local cream = C(250, 238, 214)
	local f = Plaza.frame(w, -22, 68) * CFrame.Angles(0, math.pi / 2 - 0.12, 0)
	stall(k, f * CFrame.new(-8.6, 0, 0), 14, C(224, 92, 84), cream)
	stall(k, f * CFrame.new(8.6, 0, 0), 14, C(70, 160, 190), cream)
	-- Goods on the counters: small treasures in every colour.
	for i = 0, 7 do
		local tint = TINT[ORDER[i % 4 + 1]]
		local at = f * CFrame.new(-14 + i * 3.4 + (if i > 3 then 4 else 0), 0, 0)
		Kit.pillar(k, at, 0, 3.8, -2.4, 0.6, 0.8, GOLD, M.Metal, { solid = false, d = 2 })
		Kit.ball(k, at, 0, 5.3, -2.4, 0.75, tint, M.Neon, { d = 2 })
	end
	Kit.spot(k, f, 0, 15, 0).Name = "Sign_market"
	-- The mirror.
	f = Plaza.frame(w, 20, 60) * CFrame.Angles(0, -math.pi / 2 + 0.1, 0)
	Kit.pillar(k, f, 0, 0.2, -3, 5, 0.7, PALE, M.Marble)
	Kit.box(k, f, 0, 0.4, 2, 8.4, 1.4, 3, STONE, M.Marble)
	Kit.egg(k, f, 0, 8, 2, 8.4, 13.4, 0.9, GOLD, M.Metal, { solid = false })
	Kit.egg(k, f, 0, 8, 1.7, 7.1, 11.9, 0.9, C(196, 224, 240), M.Glass, { shine = 0.55, solid = false })
	Kit.ball(k, f, 0, 15.2, 2, 1, C(255, 226, 150), M.Neon, { solid = false })
	Kit.spot(k, f, 0, 17.4, 0).Name = "Sign_mirror"
	-- The pedestal of limited items.
	f = Plaza.frame(w, 26, 75) * CFrame.Angles(0, -math.pi / 2, 0)
	Kit.pillar(k, f, 0, 0, 0, 4.4, 1, STONE, M.Marble)
	Kit.pillar(k, f, 0, 1, 0, 2.6, 3, PALE, M.Marble)
	Kit.pillar(k, f, 0, 4, 0, 3.1, 0.6, GOLD, M.Metal)
	for i = 0, 1 do
		local star = Kit.box(k, f, 0, 7, 0, 2.6, 2.6, 0.7, C(255, 196, 120), M.Neon, { solid = false })
		local base = f * CFrame.new(0, 7.6, 0)
		Kit.move(k, base.Position, function(t) star.CFrame = base * CFrame.new(0, math.sin(t * 1.4) * 0.4, 0) * CFrame.Angles(0, t * 0.9, i * math.pi / 4) end)
	end
	Kit.spot(k, f, 0, 11.4, 0).Name = "Sign_limited"
	-- The VIP chest.
	f = Plaza.frame(w, 39, 73) * CFrame.Angles(0, -math.pi / 2 - 0.3, 0)
	Kit.box(k, f, 0, 0, 0, 9, 0.9, 7, C(104, 40, 70), M.Fabric)
	Kit.box(k, f, 0, 0.9, 0, 6, 2.8, 4, C(150, 60, 84), M.Wood)
	Kit.pillar(k, f, 0, 0.7, 0, 2, 6, C(170, 70, 94), M.Wood, { rz = math.pi / 2, solid = false })
	for _, x in { -2.6, 0, 2.6 } do Kit.box(k, f, x, 0.9, 0, 0.7, 4.2, 4.3, GOLD, M.Metal, { solid = false }) end
	Kit.box(k, f, 0, 2.6, -2.2, 1.4, 1.6, 0.5, C(255, 226, 140), M.Neon, { solid = false })
	Kit.spot(k, f, 0, 8, 0).Name = "Sign_vip"
end

-- SW. Nothing but grass and a ring of standing stones.
local function event(k: Kit.Kit)
	local w = Layout.Ways.event
	local f = Plaza.frame(w, 0, 0)
	for s = -1, 1, 2 do
		Kit.box(k, f, s * 13, -1, 100, 5, 14, 5, PALE, M.Limestone)
		Kit.box(k, f, s * 13, 13, 100, 6, 1, 6, GOLD, M.Metal, { solid = false })
		Kit.ball(k, f, s * 13, 15.8, 100, 2, C(255, 226, 160), M.Neon, { solid = false })
	end
	for i = 0, 9 do Kit.box(k, f, (i % 2 - 0.5) * 2.4, -0.6, 99 + i * 4.6, 8, 1.2, 3.6, STONE:Lerp(DARK, (i % 3) / 4), M.Slate, { ry = (i % 3 - 1) * 0.14, shadow = false }) end
	local e = Layout.EVENT
	for i = 1, e.stones do
		local a = i / e.stones * math.pi * 2 + math.pi / 12
		local g = Plaza.frame(w, 0, e.out) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(e.radius - 8))
		local h = 13 + (i * 7) % 5 * 1.6
		Kit.box(k, g, 0, -2, 0, 5.4, h, 3.4, C(150, 148, 146), M.Rock, { ry = (i % 3 - 1) * 0.16, rz = (i % 4 - 1.5) * 0.04 })
		Kit.box(k, g, 0, h - 5.5, -1.75, 0.7, 2.6, 0.3, TINT[ORDER[i % 4 + 1]], M.Neon, { solid = false, d = 2 })
		if i % 3 == 0 then Kit.box(k, g, 5.8, h - 2.4, 0, 14, 2.6, 3.8, C(164, 160, 154), M.Rock, { rz = 0.02 }) end
		if i % 3 == 0 then Kit.box(k, g, 11.6, -2, 0.6, 5, h, 3.2, C(142, 140, 138), M.Rock) end
	end
end

function Plaza.build(k: Kit.Kit)
	floor(k); bell(k); set_table(k); furnish(k); wall(k)
	battle(k); story(k); guardians(k); market(k); event(k)
end
return Plaza
