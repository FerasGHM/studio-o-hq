--!strict
-- Shapes that several places of Stonereach share: layered cliffs, mesas, trees, amber, carvings.
-- Owner: the Earth temple's agent (stream 9). Used only by places/story/maps/Earth.
--   local s = Scene.new(k, Color3)      k = the map kit
local Scene = {}
Scene.__index = Scene
export type Scene = any
-- The layers of the rock, from the bottom up.
local BANDS = { { 138, 78, 58 }, { 176, 104, 70 }, { 204, 140, 88 }, { 184, 112, 74 }, { 222, 178, 124 }, { 196, 126, 82 }, { 160, 92, 66 } }

function Scene.new(k: any, color: any): Scene
	local function rgb(c: { number }): any return color.fromRGB(c[1], c[2], c[3]) end
	return setmetatable({ k = k, rgb = rgb, dim = 1 }, Scene)
end
function Scene.band(self: Scene, i: number): any
	local c, d = BANDS[(i - 1) % #BANDS + 1], self.dim
	return self.rgb({ c[1] * d, c[2] * d, c[3] * d })
end
-- A wall of rock in layers. x, z = its middle, base = its foot. The layers have the same heights everywhere, so
-- the bands run on from one piece to the next. back = how much smaller the top is; solid = false for far away.
local TALL = { 9, 5, 12, 6, 9, 4, 13, 7 }
function Scene.cliff(self: Scene, x: number, base: number, z: number, w: number, h: number, d: number, turn: number?, back: number?, solid: boolean?)
	local a = math.rad(turn or 0)
	local seed = x * 0.31 + z * 0.17
	local y, i = base, 1
	while y < base + h do
		local tall = TALL[(i - 1) % #TALL + 1] * (if h > 80 then 1.6 else 1)
		if base + h - y - tall < 4 then tall = base + h - y end
		local soft = tall < 8 -- the thin layers are soft and worn back
		local s = 1 - (y - base) / h * (back or 0.12) - (if soft then 0.05 else 0)
		local out = math.sin(seed * 1.7 + i * 1.9) * d * 0.05
		self.k:block("rock", x + math.sin(a) * out, y + tall, z + math.cos(a) * out, w * s * (1 + math.sin(seed + i) * 0.03), tall + 0.4, d * s, { turn = (turn or 0) + math.sin(seed + i * 1.3) * 2.5, color = self:band(i), solid = solid ~= false })
		y += tall
		i += 1
	end
end
-- A free-standing table of rock, far away or beside the way: a worn foot, straight walls, a flat cap.
function Scene.mesa(self: Scene, x: number, base: number, z: number, wide: number, h: number, small: boolean?)
	local seed = x * 0.37 + z * 0.21
	local parts = if small then { { 0, 0.2, 1.4, 1 }, { 0.2, 0.6, 1, 2 }, { 0.6, 0.72, 0.92, 5 }, { 0.72, 1, 1, 3 } } else { { 0, 0.12, 1.6, 7 }, { 0.12, 0.25, 1.3, 1 }, { 0.25, 0.5, 1, 2 }, { 0.5, 0.58, 0.92, 5 }, { 0.58, 0.82, 0.98, 3 }, { 0.82, 0.88, 0.88, 5 }, { 0.88, 1, 0.95, 2 } }
	for i, p in parts do
		local s = wide * p[3] * (1 + math.sin(seed + i * 2.1) * 0.03)
		-- Two crossed blocks give eight sides.
		for n = 0, 1 do
			self.k:block("rock", x, base + h * p[2] - n * 0.3, z, s * (0.98 - n * 0.12), h * (p[2] - p[1]) + 0.6, s * (0.72 + n * 0.12), { turn = seed * 30 + n * 45 + math.sin(seed + i) * 3, color = self:band(p[4]), solid = false })
		end
	end
end
function Scene.rubble(self: Scene, x: number, y: number, z: number, size: number)
	local seed = x * 0.7 + z * 1.3
	for i = 1, 3 do
		local s = size * (1.2 - i * 0.25)
		self.k:block("rock", x + math.sin(seed + i * 2) * size * 0.7, y + s * 0.6, z + math.cos(seed + i * 2.4) * size * 0.7, s, s * 0.8, s * 0.9, { turn = seed * 50 + i * 40, tilt = i * 9, roll = math.sin(seed + i) * 16, color = self:band(i + 2), solid = false })
	end
end
-- A flat-topped tree of the dry lands.
function Scene.tree(self: Scene, x: number, y: number, z: number, s: number)
	local k, lean = self.k, math.sin(x + z) * 9
	k:block("dark", x, y + 7 * s, z, 1.1 * s, 7 * s, 1.1 * s, { roll = lean, solid = false })
	for i, c in { { -2.2, 7.2, 0.6, 8 }, { 2, 8.4, -0.8, 7 }, { -0.2, 9.6, 0, 5 } } do
		k:pillar("grass", x + c[1] * s, y + c[2] * s, z + c[3] * s, c[4] * s, 1.3 * s, { solid = false, color = self.rgb({ 96 + i * 12, 128 + i * 10, 56 + i * 4 }) })
	end
end
function Scene.bush(self: Scene, x: number, y: number, z: number, s: number)
	for i = 0, 1 do self.k:ball("grass", x + i * s * 0.7, y - s * 0.3, z + i * s * 0.4, s * (1.4 - i * 0.4), { solid = false, color = self.rgb({ 116 + i * 14, 138 + i * 8, 62 }) }) end
end
-- Amber that grows out of the rock.
function Scene.amber(self: Scene, x: number, y: number, z: number, s: number, light: boolean?)
	local seed = x * 0.9 + z * 0.4
	for i = 1, 3 do
		self.k:block("crystal", x + math.sin(seed + i * 2.1) * s * 0.5, y + s * (2.6 - i * 0.6), z + math.cos(seed + i * 2.1) * s * 0.5, s * 0.55, s * (3 - i * 0.6), s * 0.55, { turn = seed * 40 + i * 30, tilt = math.sin(seed + i) * 24, roll = math.cos(seed + i * 1.7) * 24, solid = false, color = self.rgb({ 255, 176 - i * 18, 70 }), clear = 0.1 })
	end
	if light then self.k:lamp(x, y + s, z, self.rgb({ 255, 180, 90 }), 22) end
end
-- A column with golden rings.
function Scene.column(self: Scene, x: number, y: number, z: number, across: number, h: number)
	local k = self.k
	k:block("stone", x, y + 2, z, across * 1.5, 2, across * 1.5, { solid = false })
	k:pillar("stone", x, y + 2, z, across, h - 4, { solid = false })
	k:pillar("gold", x, y + h * 0.3, z, across * 1.12, 0.8, { solid = false })
	k:pillar("gold", x, y + h * 0.75, z, across * 1.12, 0.8, { solid = false })
	k:block("stone", x, y + h, z, across * 1.6, 2, across * 1.6, { solid = false })
end
-- A great carved face, `s` studs wide, looking toward +z when turn = 0. y = its chin.
function Scene.face(self: Scene, x: number, y: number, z: number, s: number, turn: number?, awake: boolean?)
	local a = math.rad(turn or 0)
	local function piece(look: string, px: number, py: number, pz: number, w: number, h: number, d: number, color: any?, roll: number?)
		self.k:block(look, x + (px * math.cos(a) + pz * math.sin(a)) * s, y + py * s, z + (-px * math.sin(a) + pz * math.cos(a)) * s, w * s, h * s, d * s, { turn = turn, roll = roll, color = color, solid = false })
	end
	local light, deep = self.rgb({ 200, 174, 134 }), self.rgb({ 120, 92, 74 })
	piece("rock", 0, 1.3, 0, 1, 1.3, 0.4, self.rgb({ 172, 140, 106 }))
	piece("rock", 0, 1.08, 0.22, 0.94, 0.16, 0.2, light) -- brow
	piece("rock", 0, 0.94, 0.25, 0.17, 0.42, 0.22, light) -- nose
	piece("rock", -0.36, 0.72, 0.18, 0.22, 0.2, 0.14, light); piece("rock", 0.36, 0.72, 0.18, 0.22, 0.2, 0.14, light)
	piece("rock", 0, 0.38, 0.2, 0.5, 0.06, 0.08, deep); piece("rock", 0, 0.3, 0.22, 0.42, 0.1, 0.1, light); piece("rock", 0, 0.14, 0.2, 0.34, 0.14, 0.16, light)
	for _, e in { -0.26, 0.26 } do piece(if awake then "ember" else "rock", e, 0.88, 0.19, 0.2, if awake then 0.08 else 0.04, 0.06, if awake then self.rgb({ 255, 190, 80 }) else deep) end
	piece("gold", 0, 1.38, 0.05, 0.5, 0.1, 0.44); piece("gold", 0, 1.56, 0.05, 0.16, 0.2, 0.44)
end
-- The marks of the plates: "1", "2", "3" as notches, or a picture. flat = lying on the ground, seen from +z; else upright, looking at +z.
function Scene.mark(self: Scene, what: string, x: number, y: number, z: number, s: number, flat: boolean)
	local k = self.k
	local gold = self.rgb({ 255, 204, 96 })
	local function bit(px: number, py: number, w: number, h: number, roll: number?, shape: string?)
		if flat then
			if shape == "Ball" then k:pillar("glow", x + px * s, y + 0.16, z - py * s, w * s, 0.16, { solid = false, color = gold })
			else k:block("glow", x + px * s, y + 0.32, z - py * s, w * s, 0.16, h * s, { turn = roll, solid = false, color = gold }) end
		elseif shape == "Ball" then k:ball("glow", x + px * s, y + (py - w / 2) * s, z, w * s, { solid = false, color = gold })
		else k:block("glow", x + px * s, y + (py + h / 2) * s, z, w * s, h * s, 0.5, { roll = roll, solid = false, color = gold }) end
	end
	if what == "sun" then
		bit(0, 0, 0.42, 0.42, 0, "Ball")
		for i = 0, 3 do bit(0, 0, 0.09, 1, i * 45) end
	elseif what == "leaf" then
		bit(0, 0, 0.09, 1, 0)
		for _, side in { -1, 1 } do for i = 0, 2 do bit(side * 0.17, -0.12 + i * 0.22, 0.11, 0.42 - i * 0.07, side * -48) end end
	elseif what == "wave" then
		for r = -1, 1 do for i = 0, 3 do bit(-0.37 + i * 0.25, r * 0.3, 0.32, 0.09, if i % 2 == 0 then 35 else -35) end end
	elseif what == "peak" then
		bit(-0.19, 0, 0.1, 0.78, -28); bit(0.17, 0, 0.1, 0.78, 28); bit(0.02, -0.36, 0.95, 0.1, 0)
	else
		local n = tonumber(what) or 1
		for i = 1, n do bit((i - (n + 1) / 2) * 0.3, 0, 0.13, 0.8, 0) end
	end
end
return Scene
