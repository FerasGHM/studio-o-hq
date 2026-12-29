--!strict
-- What the places of Skyhaven are made of: floating rock, trees, halls with blue roofs, mills, kites, cloud.
-- Used by the maps in places/story/maps/Air through the map kit (k). They hand in Color3, so nothing here
-- needs Roblox: local S = require(...AirScenery)(Color3)
type Kit = any
return function(Color3: any): any
local Scenery = {}
local OUT = { solid = false }
local SAIL = { Color3.fromRGB(236, 178, 72), Color3.fromRGB(214, 92, 70), Color3.fromRGB(96, 170, 206), Color3.fromRGB(240, 238, 228) }
Scenery.SAIL = SAIL

-- Even but irregular numbers from 0 to 1, always the same for the same place.
local function noise(a: number, b: number): number
	local v = math.sin(a * 12.9898 + b * 78.233) * 43758.5453
	return v - math.floor(v)
end
Scenery.noise = noise

-- The rock a platform hangs on: slabs that get smaller toward the bottom. x, y, z = middle of its top face.
function Scenery.under(k: Kit, x: number, y: number, z: number, w: number, d: number, thick: number, deep: number?)
	local size = math.min(w, d)
	local n = if size > 28 then 4 elseif size > 11 then 3 else 2
	local depth = deep or size * 0.75
	local top = y - thick
	for i = 1, n do
		local s = 1 - i / (n + 0.6)
		local h = depth / n
		k:block(if i == 1 then "rock" else "slate", x + (noise(x + i, z) - 0.5) * size * 0.12, top + 0.4 - (i - 1) * h, z + (noise(z, x + i) - 0.5) * size * 0.12, w * (s + 0.12), h + 0.8, d * (s + 0.12), { solid = false, turn = (noise(x, z + i) - 0.5) * 30, shade = false })
	end
end
-- Rock under every solid that stays where it is, and a rim of lighter stone on the larger ones.
function Scenery.hang(k: Kit, chapter: any, from: number?, to: number?)
	for i = from or 1, to or #chapter.solids do
		local s = chapter.solids[i]
		if s.move or s.crumble or s.off or (s.h or 4) > 7 or s.w < 6 or s.d < 6 then continue end
		Scenery.under(k, s.x, s.y, s.z, s.w, s.d, s.h or 4)
	end
end
-- A layer of cloud far below: flat discs, some on top of others.
function Scenery.clouds(k: Kit, x0: number, z0: number, x1: number, z1: number, y: number, step: number?)
	local gap = step or 70
	local nx, nz = math.max(1, math.floor((x1 - x0) / gap + 0.5)), math.max(1, math.floor((z1 - z0) / gap + 0.5))
	for i = 0, nx do
		for j = 0, nz do
			local a, b = noise(i, j), noise(j + 7, i + 3)
			local x, z = x0 + i * gap + (a - 0.5) * gap * 0.7, z0 + j * gap + (b - 0.5) * gap * 0.7
			local wide = gap * (1.15 + a * 0.6)
			k:pillar("cloud", x, y - 8 + b * 5, z, wide, 7, { solid = false, shade = false })
			if a > 0.35 then k:pillar("cloud", x + gap * 0.18, y - 3 + b * 5, z - gap * 0.12, wide * 0.55, 6, { solid = false, shade = false }) end
		end
	end
end
function Scenery.tree(k: Kit, x: number, y: number, z: number, size: number, blossom: boolean?)
	local c = if blossom then Color3.fromRGB(240, 176, 190) else nil
	k:pillar("dark", x, y, z, size * 0.16, size * 0.7)
	k:ball("grass", x, y + size * 0.42, z, size * 0.85, { solid = false, color = c })
	k:ball("grass", x + size * 0.32, y + size * 0.62, z - size * 0.18, size * 0.6, { solid = false, color = c })
	k:ball("grass", x - size * 0.3, y + size * 0.56, z + size * 0.22, size * 0.55, { solid = false, color = c })
end
-- A pole with a long cloth in the wind.
function Scenery.streamer(k: Kit, x: number, y: number, z: number, high: number, n: number, turn: number?)
	local a = math.rad(turn or 0)
	k:pillar("marble", x, y, z, 0.7, high)
	k:ball("gold", x, y + high, z, 1.3, OUT)
	for i = 0, 3 do
		local out = 1.6 + i * 2.5
		k:block("cloth", x + math.cos(a) * out, y + high - 0.6 - i * 0.35, z - math.sin(a) * out, 2.7, 2.6 - i * 0.5, 0.15, { solid = false, color = SAIL[(n - 1) % 4 + 1], turn = (turn or 0) + (if i % 2 == 0 then 9 else -9), roll = -5 - i * 3 })
	end
end
-- A kite in the sky with its tail. wide = its width.
function Scenery.kite(k: Kit, x: number, y: number, z: number, wide: number, n: number, turn: number?)
	local t = turn or 0
	local a = math.rad(t)
	k:block("cloth", x, y + wide * 0.5, z, wide, wide, 0.3, { solid = false, turn = t, roll = 45, color = SAIL[(n - 1) % 4 + 1], shade = false })
	k:block("cloth", x, y + wide * 0.25, z, wide * 0.5, wide * 0.5, 0.5, { solid = false, turn = t, roll = 45, color = SAIL[n % 4 + 1], shade = false })
	for i = 1, 4 do
		local s = math.sin(i * 1.4) * wide * 0.16
		k:block("cloth", x + math.cos(a) * s, y - wide * (0.45 + i * 0.3), z - math.sin(a) * s, wide * 0.17, wide * 0.17, 0.3, { solid = false, turn = t, roll = 45, color = SAIL[(n + i) % 4 + 1], shade = false })
	end
end
-- A hall: white walls between dark posts, one blue roof over another, a gold top.
function Scenery.hall(k: Kit, x: number, y: number, z: number, w: number, levels: number, turn: number?)
	local base, size, t = y, w, turn or 0
	for n = 1, levels do
		local h = size * 0.42
		k:block("marble", x, base + h, z, size, h, size * 0.8, { turn = t })
		k:block("dark", x, base + h * 0.3, z, size * 1.03, 0.8, size * 0.83, { turn = t, solid = false })
		local a = math.rad(t)
		for _, s in { -1, 1 } do
			for _, q in { -1, 1 } do
				local lx, lz = s * size * 0.5, q * size * 0.4
				k:block("dark", x + lx * math.cos(a) + lz * math.sin(a), base + h, z - lx * math.sin(a) + lz * math.cos(a), size * 0.07, h, size * 0.07, { turn = t, solid = false })
			end
			k:block("glow", x + s * size * 0.22 * math.cos(a) + size * 0.405 * math.sin(a), base + h * 0.75, z - s * size * 0.22 * math.sin(a) + size * 0.405 * math.cos(a), size * 0.16, h * 0.42, 0.3, { turn = t, solid = false })
		end
		k:block("tile", x, base + h + size * 0.07, z, size * 1.36, size * 0.07, size * 1.14, { turn = t })
		k:block("tile", x, base + h + size * 0.14, z, size * 1.1, size * 0.08, size * 0.88, { turn = t })
		k:block("gold", x, base + h + 0.1, z, size * 1.4, 0.4, size * 1.18, { turn = t, solid = false })
		base += h + size * 0.13
		size *= 0.7
	end
	k:pillar("gold", x, base, z, size * 0.1, size * 0.5, OUT)
	k:ball("gold", x, base + size * 0.45, z, size * 0.2, OUT)
end
-- A windmill. The four sails look toward `turn`; still = without sailcloth on two of them.
function Scenery.mill(k: Kit, x: number, y: number, z: number, high: number, turn: number, sails: boolean?)
	local a = math.rad(turn)
	local fx, fz = math.sin(a), math.cos(a)
	k:pillar("stone", x, y, z, high * 0.46, high * 0.25)
	k:pillar("marble", x, y + high * 0.25, z, high * 0.38, high * 0.35)
	k:pillar("marble", x, y + high * 0.6, z, high * 0.31, high * 0.25)
	k:pillar("tile", x, y + high * 0.85, z, high * 0.4, high * 0.05, OUT)
	k:pillar("tile", x, y + high * 0.9, z, high * 0.26, high * 0.08, OUT)
	k:ball("gold", x, y + high * 0.97, z, high * 0.07, OUT)
	if sails == false then return end
	local cx, cz, cy = x + fx * high * 0.24, z + fz * high * 0.24, y + high * 0.72
	k:ball("gold", cx, cy - high * 0.05, cz, high * 0.1, OUT)
	for i = 0, 3 do
		local r = math.rad(20 + i * 90)
		local side, up = math.cos(r) * high * 0.27, math.sin(r) * high * 0.27
		k:block("dark", cx + fz * side, cy + up + high * 0.27, cz - fx * side, 0.5, high * 0.54, 0.5, { turn = turn, roll = math.deg(r) - 90, solid = false })
		k:block("cloth", cx + fz * side * 1.05, cy + up * 1.05 + high * 0.2, cz - fx * side * 1.05, high * 0.12, high * 0.4, 0.2, { turn = turn, roll = math.deg(r) - 90, solid = false, color = SAIL[i % 2 * 3 + 1] })
	end
end
-- A far island with something on it: "tree" | "hall" | "mill" | nil
function Scenery.isle(k: Kit, x: number, y: number, z: number, wide: number, with: string?)
	k:pillar("grass", x, y - wide * 0.1, z, wide, wide * 0.1, OUT)
	k:pillar("rock", x, y - wide * 0.32, z, wide * 0.84, wide * 0.23, OUT)
	k:pillar("slate", x + wide * 0.04, y - wide * 0.55, z, wide * 0.55, wide * 0.25, OUT)
	k:pillar("slate", x - wide * 0.03, y - wide * 0.78, z, wide * 0.27, wide * 0.25, OUT)
	if with == "tree" then
		for i = 0, 2 do Scenery.tree(k, x + math.sin(i * 2.1) * wide * 0.25, y, z + math.cos(i * 2.1) * wide * 0.25, wide * (0.2 + 0.06 * i), i == 1) end
	elseif with == "hall" then Scenery.hall(k, x, y, z, wide * 0.42, 3, noise(x, z) * 60 - 30)
	elseif with == "mill" then Scenery.mill(k, x, y, z, wide * 0.8, math.deg(math.atan2(-x, -z)))
	end
end
-- A low rail along one side of a platform: posts and a beam. Nobody is held by it.
function Scenery.rail(k: Kit, x0: number, z0: number, x1: number, z1: number, y: number)
	local dx, dz = x1 - x0, z1 - z0
	local l = math.sqrt(dx * dx + dz * dz)
	local n = math.max(1, math.floor(l / 7))
	for i = 0, n do k:block("dark", x0 + dx * i / n, y + 2.2, z0 + dz * i / n, 0.6, 2.2, 0.6, OUT) end
	k:block("dark", x0 + dx / 2, y + 2.1, z0 + dz / 2, l, 0.4, 0.4, { solid = false, turn = -math.deg(math.atan2(dz, dx)) })
end
return Scenery
end
