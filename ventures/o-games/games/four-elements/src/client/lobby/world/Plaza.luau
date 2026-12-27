--!strict
-- The round plaza: the Great Bell, the stage in front of it, the battle pads and the wall. The Story Gate and
-- the Guardian Gate stand only while their switch is on. Where things stand is in shared/lobby/Layout.
local Shared = game:GetService("ReplicatedStorage").Shared
local Flags = require(Shared.content.Flags)
local Layout = require(Shared.lobby.Layout)
local Kit = require(script.Parent.Kit)
local Plaza = {}
local M, C = Enum.Material, Color3.fromRGB
local V = Vector3.new
local PALE, STONE, GOLD, WOOD = C(230, 212, 182), C(190, 168, 140), C(232, 178, 82), C(126, 84, 58)
local TINT: { [string]: Color3 } = { Fire = C(255, 118, 52), Water = C(62, 178, 236), Earth = C(134, 186, 84), Air = C(214, 240, 250) }
Plaza.TINT, Plaza.GOLD = TINT, GOLD
local ORDER = { "Fire", "Air", "Water", "Earth" }

-- A frame standing on the floor, looking outward along a way.
function Plaza.frame(w: Layout.Way, side: number, out: number, y: number?): CFrame
	local x, z = Layout.at(w, side, out)
	local at = V(x, y or 0, z)
	return CFrame.lookAt(at, at + V(w.x, 0, w.z))
end
-- The top of stand n on the stage, looking at the players who arrive.
function Plaza.stand(n: number): CFrame
	local x, z = Layout.stand(n)
	local at = V(x, Layout.STAGE.stand, z)
	return CFrame.lookAt(at, at + V(-x * 0.012, 0, 1))
end
function Plaza.arrive(userId: number): CFrame
	local x, z = Layout.arrive(userId)
	return CFrame.lookAt(V(x, 3.4, z), V(x, 3.4, z - 1))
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

-- Lamps, trees and benches between the stations.
local function furnish(k: Kit.Kit)
	for _, e in ORDER do
		if e == "Water" then continue end -- the path between the pads stays open
		local f = Plaza.frame(Layout.Temples[e].way, 0, 0)
		for i = 0, 1 do for s = -1, 1, 2 do
			local o = 48 + i * 30
			Kit.box(k, f, s * 10, 0.4, o, 1.6, 1, 1.6, STONE, M.Marble)
			Kit.box(k, f, s * 10, 1.4, o, 0.4, 7.4, 0.4, C(84, 66, 62), M.Metal)
			Kit.box(k, f, s * 10, 8.8, o, 1.1, 1.5, 1.1, TINT[e]:Lerp(C(255, 240, 200), 0.35), M.Neon, { solid = false })
			Kit.box(k, f, s * 10, 10.3, o, 1.6, 0.4, 1.6, GOLD, M.Metal, { solid = false })
			Kit.box(k, f, s * 10, 10.7, o, 0.7, 0.5, 0.7, GOLD, M.Metal, { solid = false, d = 2 })
		end end
	end
	-- Only in the half behind the Bell; the other half belongs to the pads.
	for i, a in { 28, 62, 298, 332 } do
		local r = 60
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

-- The low wall round the plaza, open at the temples.
local function wall(k: Kit.Kit)
	local n = 72
	for i = 1, n do
		local a = i / n * 360
		local gap = false
		for _, open in { 0, 90, 180, 270, 360 } do if math.abs(a - open) < 21.5 then gap = true end end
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

local MODE: { [string]: Color3 } = { duel = C(236, 74, 66), ["2v2"] = C(58, 132, 240), ["3v3"] = C(76, 186, 92), brawl = C(255, 158, 44) }
Plaza.MODE = MODE
local NIGHT = C(58, 48, 70)

-- The pads: a carpet in the colour of each way to fight, its pads on it, and one tall frame for its sign.
local function battle(k: Kit.Kit)
	local f = Plaza.frame(Layout.Ways.battle, 0, 0)
	for _, g in Layout.Groups do
		local tint = MODE[g.mode]
		Kit.box(k, f, g.side, 0, g.out, g.wide + 1.4, 0.66, g.deep + 1.4, GOLD, M.Metal, { shadow = false })
		Kit.box(k, f, g.side, 0, g.out, g.wide, 0.72, g.deep, tint:Lerp(NIGHT, 0.62), M.Fabric, { shadow = false })
		-- The frame stands behind its pads, seen from where players arrive.
		local back, half = g.out - g.deep / 2 - 1.6, 7.4
		for s = -1, 1, 2 do
			Kit.box(k, f, g.side + s * half, 0, back, 1.7, 13, 1.7, tint, M.Wood)
			Kit.box(k, f, g.side + s * half, 0, back, 2.6, 1.4, 2.6, STONE, M.Marble)
		end
		Kit.box(k, f, g.side, 11.4, back, half * 2 + 6, 1.1, 2, tint, M.Wood, { solid = false })
		Kit.box(k, f, g.side, 13, back, half * 2 + 9, 1.3, 2.6, NIGHT, M.Wood, { solid = false })
		Kit.box(k, f, g.side, 14.3, back, half * 2 + 9.4, 0.4, 3, GOLD, M.Metal, { solid = false, shadow = false })
		Kit.box(k, f, g.side, 3.4, back, 13, 7.4, 0.6, NIGHT, M.SmoothPlastic, { shadow = false, solid = false, name = "Board_" .. g.mode })
	end
	for _, p in Layout.Pads do
		local tint = MODE[p.mode]
		Kit.box(k, f, p.side, 0, p.out, p.wide, 0.86, p.deep, C(250, 244, 232), M.Marble, { shadow = false })
		if p.sides == 2 then
			for s = -1, 1, 2 do
				Kit.box(k, f, p.side + s * p.wide / 4, 0, p.out, p.wide / 2 - 0.9, 0.98, p.deep - 0.9, tint, M.Neon, { shadow = false, name = p.id .. (if s < 0 then "1" else "2") })
			end
		else
			Kit.box(k, f, p.side, 0, p.out, p.wide - 0.9, 0.98, p.deep - 0.9, tint, M.Neon, { shadow = false, name = p.id .. "1" })
		end
		-- One stone for each fighter, so the size of the fight is seen before it is read.
		if p.sides == 2 then
			local each = p.places / 2
			for i = 1, p.places do
				local s, n = if i <= each then -1 else 1, (i - 1) % each
				local ahead = if each == 3 and n == 1 then 1.5 else 0
				Kit.pillar(k, f, p.side + s * (p.wide / 4 + ahead - (if each == 3 then 0.7 else 0)), 0, p.out + (n - (each - 1) / 2) * 3.1, 1.15, 1.1, C(250, 244, 232), M.Marble, { shadow = false })
			end
		end
		Kit.spot(k, f, p.side, 8, p.out).Name = "Pad_" .. p.id
	end
end

-- The stage: a half-round floor against the Bell's steps, and a great open fan behind the figures so that they
-- stand out from everything else. What stands on it comes from client/lobby/Stage.
local function stage(k: Kit.Kit)
	local S = Layout.STAGE
	local f = CFrame.new(0, 0, S.z)
	local red, plum = C(150, 34, 48), C(106, 26, 46)
	for i = 0, 2 do
		Kit.pillar(k, f, 0, 0, 0, S.wide + 3 - i * 1.5, S.floor - 1.4 + i * 0.7, if i == 1 then GOLD else PALE, if i == 1 then M.Metal else M.Marble, { shadow = false })
	end
	Kit.pillar(k, f, 0, 0, 0, S.wide - 0.8, S.floor + 0.04, C(74, 34, 52), M.Fabric, { shadow = false })
	-- The fan: ribs from one point, closed by a gold rim.
	local ribs, hub = 13, 1.6
	for i = 1, ribs do
		local a = (i - (ribs + 1) / 2) / ribs * math.pi * 0.98
		local rib = f * CFrame.new(0, S.floor + hub, -4.6 - (i % 2) * 0.25) * CFrame.Angles(0, 0, a)
		Kit.box(k, rib, 0, 1.5, 0, 3.75, 14, 0.3, if i % 2 == 0 then plum else red, M.Fabric, { solid = false })
		Kit.box(k, rib, 0, 0, -0.3, 0.35, 16.2, 0.3, GOLD, M.Metal, { solid = false, d = 2, shadow = false })
		Kit.box(k, rib, 0, 15.3, 0, 4, 0.7, 0.8, GOLD, M.Metal, { solid = false })
	end
	-- One stand for each thing on show; client/lobby/Stage takes as many as it needs.
	for n = 1, Layout.STANDS do
		local at = Plaza.stand(n)
		Kit.pillar(k, at, 0, S.floor - S.stand, 0, S.across / 2 + 0.3, S.stand - S.floor - 0.3, STONE, M.Marble)
		Kit.pillar(k, at, 0, -0.5, 0, S.across / 2, 0.5, GOLD, M.Metal)
		Kit.pillar(k, at, 0, -0.1, 0, S.across / 2 - 0.5, 0.12, C(255, 226, 160), M.Neon, { shadow = false })
		-- Turned gold by client/lobby/Stage while something limited stands there.
		Kit.ring(k, at, 0, 0.2, 0, S.across / 2 + 0.5, 20, 0.5, 0.4, C(196, 176, 150), M.Neon, { solid = false, shadow = false, name = "Ring_show" .. n }, true)
		Kit.spot(k, at, 0, 7.6, 0).Name = "Sign_show" .. n
	end
	-- Lamps at both ends.
	for s = -1, 1, 2 do
		Kit.box(k, f, s * (S.wide - 0.4), S.floor, 1, 0.7, 7, 0.7, WOOD, M.Wood, { solid = false })
		local lamp = Kit.ball(k, f, s * (S.wide - 0.4), S.floor + 8, 1, 1.5, C(255, 206, 120), M.Neon, { solid = false })
		Kit.light(k, lamp, C(255, 214, 150), 26, 1.4)
	end
	Kit.spot(k, f, 0, S.floor + 21, 3).Name = "Sign_stage"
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

-- The big open book by the arrival point. It stays low, so the boards behind it are seen over it.
local function book(k: Kit.Kit)
	local B = Layout.BOOK
	local f = Plaza.frame(Layout.Ways.battle, B.side, B.out)
	Kit.box(k, f, 0, 0, 0, 5, 0.9, 3.6, STONE, M.Marble)
	Kit.box(k, f, 0, 0.9, 0, 1.6, 1.7, 1.4, WOOD, M.Wood)
	-- Everything on the desk leans towards the reader, who stands outward of it.
	local desk = f * CFrame.new(0, 3.3, 0) * CFrame.Angles(math.rad(-34), 0, 0)
	local function leaf(x: number, y: number, z: number, w: number, h: number, l: number, turn: number, color: Color3, material: Enum.Material, d: number?)
		Kit.put(k, V(w, h, l), desk * CFrame.new(x, y, z) * CFrame.Angles(0, 0, turn), color, material, { d = d, solid = false, shadow = false })
	end
	leaf(0, 0, 0, 6.4, 0.35, 4, 0, C(150, 44, 40), M.Fabric)
	for s = -1, 1, 2 do
		leaf(s * 1.52, 0.42, 0, 2.95, 0.42, 3.6, s * 0.07, C(252, 244, 224), M.SmoothPlastic)
		for i = 1, 5 do leaf(s * 1.52, 0.66, 1.35 - i * 0.45, if i == 5 then 1.4 else 2.2, 0.03, 0.13, s * 0.07, C(120, 96, 84), M.SmoothPlastic, 2) end
		leaf(s * 3.05, 0.2, 0, 0.3, 0.5, 4.2, 0, GOLD, M.Metal, 2)
	end
	leaf(0.2, 0.7, -1.2, 0.34, 0.05, 2.6, 0, C(214, 58, 48), M.Fabric, 2)
	Kit.spot(k, f, 0, 5.8, 0).Name = "Sign_book"
end

function Plaza.build(k: Kit.Kit)
	floor(k); bell(k); stage(k); book(k); furnish(k); wall(k); battle(k)
	if Flags.modes.story then story(k) end
	if Flags.modes.guardian then guardians(k) end
end
return Plaza
