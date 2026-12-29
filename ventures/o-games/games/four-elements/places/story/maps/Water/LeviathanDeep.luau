--!strict
-- Chapter 9: the heart of Tidewatch, open to the storm. Five pools, four raised stones (the chapter's solids),
-- a broken ring of pillars, and the sea standing round it like a wall.
local Bosses = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.WaterBosses)
local DEEP, COLD = Color3.fromRGB(26, 74, 104), Color3.fromRGB(150, 226, 255)
return function(k: any, _chapter: any)
	-- The platform ends a little behind the walls; the Leviathan needs the room behind the north edge.
	k:court("slate", 66)
	-- Rims of the pools: marble in the floor, a line of light inside.
	for i, p in Bosses.POOLS do
		local n = if i == 1 then 18 else 14
		k:around(n, p.r + 0.9, function(x, z, turn, c)
			k:block(if c % 2 == 0 then "marble" else "tile", p.x + x, 0.2, p.z + z, (p.r + 1) * 6.4 / n, 0.5, 1.8, { turn = turn, solid = false })
			if c % 2 == 0 then k:block("crystal", p.x + x * 0.93, 0.16, p.z + z * 0.93, 1.6, 0.4, 0.3, { turn = turn, solid = false }) end
		end)
	end
	-- Channels of light from the middle pool to the outer ones.
	for i, p in Bosses.POOLS do
		if i == 1 then continue end
		local d = math.sqrt(p.x * p.x + p.z * p.z)
		local from, to = 13, d - p.r - 2
		local mid, turn = (from + to) / 2, math.deg(math.atan2(p.x, p.z))
		k:block("tile", p.x / d * mid, 0.1, p.z / d * mid, 2.4, 0.2, to - from, { turn = turn, solid = false }); k:block("crystal", p.x / d * mid, 0.14, p.z / d * mid, 0.6, 0.24, to - from, { turn = turn, solid = false, clear = 0.3 })
	end
	-- The four high stones: steps painted at their feet, a wave on each side.
	for _, p in Bosses.HIGH do
		for _, a in { 0, 90, 180, 270 } do
			local r = math.rad(a)
			for n = -1, 1 do k:block("shell", p.x + math.sin(r) * 7.1 + math.cos(r) * n * 4, 1.9 + (n % 2) * 0.3, p.z + math.cos(r) * 7.1 - math.sin(r) * n * 4, 3.4, 0.7, 0.3, { turn = a, roll = n * 18, color = Color3.fromRGB(70, 150, 190), solid = false }) end
		end
	end
	-- The ring: pillars, some whole with their beam, some broken. Open to the north.
	k:around(24, 63, function(x, z, turn, i)
		if z < -44 then return end
		local broken = i % 5 == 1 or i % 7 == 3
		local h = if broken then 7 + (i * 5) % 9 else 30
		k:pillar("marble", x, 0, z, 4.2, h, { solid = false }); k:pillar("tile", x, 0, z, 6, 2, { solid = false }); k:pillar("tile", x, 6, z, 4.7, 0.8, { solid = false })
		if broken then k:block("marble", x * 1.03, 2.6, z * 0.94, 3.6, 3.6, 10, { turn = turn + 60, solid = false })
		else
			k:pillar("tile", x, 29, z, 6, 2, { solid = false }); k:pillar("gold", x, 31, z, 3, 1.4, { solid = false }); k:lamp(x, 32.4, z, COLD, 34)
			local a = math.rad(turn) + math.pi / 24
			if (i + 1) % 5 ~= 1 and (i + 1) % 7 ~= 3 then k:block("marble", math.sin(a) * 63, 34.6, math.cos(a) * 63, 17, 2.6, 4, { turn = math.deg(a), solid = false }) end
		end
	end)
	-- Two herons of stone watch the north edge.
	for _, s in { -1, 1 } do
		local x, z = s * 40, -60
		k:pillar("stone", x, 0, z, 11, 9, { solid = false }); k:pillar("tile", x, 9, z, 9, 1, { solid = false })
		for _, e in { -1, 1 } do k:block("marble", x + e * 1.1, 21, z, 0.7, 11, 0.7, { solid = false }) end
		k:block("marble", x, 28, z, 5, 7.6, 10, { tilt = -16, solid = false }); for _, e in { -1, 1 } do k:block("marble", x + e * 5.6, 33, z + 1, 9, 1.2, 9, { roll = e * 34, solid = false }) end
		k:block("marble", x, 38, z + 4.6, 1.8, 12, 1.8, { tilt = 12, solid = false }); k:block("marble", x, 40, z + 6.4, 2.6, 2.8, 4, { solid = false }); k:block("gold", x, 39, z + 10.6, 0.9, 0.9, 6, { solid = false }); k:block("crystal", x + 1.35, 39.4, z + 6.8, 0.2, 0.7, 0.7, { solid = false }); k:block("crystal", x - 1.35, 39.4, z + 6.8, 0.2, 0.7, 0.7, { solid = false })
	end
	-- The sea outside: dark, lower than the floor, and walls of water where the ward holds it back.
	for _, s in { -1, 1 } do k:block("water", s * 266, -6, 0, 400, 4, 940, { color = DEEP, clear = 0, solid = false }); k:block("water", 0, -6, s * 268, 132, 4, 404, { color = DEEP, clear = 0, solid = false }) end
	k:around(26, 150, function(x, z, turn, i)
		local h = 34 + (i * 13) % 30
		k:block("water", x, h - 8, z, 40, h, 14, { turn = turn + (i % 3) * 5 - 5, tilt = -14, color = Color3.fromRGB(32, 92, 126), clear = 0.12, solid = false }); k:block("snow", x * 0.985, h - 6, z * 0.985, 36, 3, 8, { turn = turn + (i % 3) * 5 - 5, tilt = -14, solid = false, color = Color3.fromRGB(206, 230, 238) })
	end)
	for i = 0, 23 do local a, r = i * 2.4, 84 + (i * 17) % 52; k:block("snow", math.sin(a) * r, -5.4, math.cos(a) * r, 14 + i % 7, 0.6, 2, { turn = math.deg(a) + 90 + i % 9, color = Color3.fromRGB(206, 230, 238), clear = 0.2, solid = false }) end
	-- Roofs of the temple still above the waves.
	for i, p in { { -112, 70 }, { 116, 52 }, { -96, -96 }, { 104, -100 } } do
		local w = 26 + i * 2
		k:block("marble", p[1], 16, p[2], w, 26, w, { roll = i * 3 - 7, turn = i * 20, solid = false }); k:block("tile", p[1], 19, p[2], w * 1.4, 3, w * 1.4, { roll = i * 3 - 7, turn = i * 20, solid = false }); k:block("tile", p[1], 23, p[2], w, 4, w, { roll = i * 3 - 7, turn = i * 20, solid = false }); k:pillar("gold", p[1], 23, p[2], 1.6, 9, { solid = false })
	end
end
