--!strict
-- A dry meadow at the end of summer, inside an old ring of standing stones. The Ember Fox's den is the split
-- tree at the back. Everything in the meadow itself can be walked through.
local GOLD, STRAW, CHAR = Color3.fromRGB(186, 148, 70), Color3.fromRGB(214, 180, 98), Color3.fromRGB(58, 46, 42)
return function(k: any, _chapter: any)
	k:court("grass", 130)
	-- The ring: tall stones, some fallen, joined by a low wall.
	k:around(28, 64, function(x, z, turn, i)
		if i % 7 == 3 then
			k:block("rock", x, 2.6, z, 5, 3.4, 13, { turn = turn + 70, roll = 7 })
		else
			local h = 9 + (i * 5) % 8
			k:block("stone", x, h, z, 6, h + 3, 4, { turn = turn + (i * 13) % 11 - 5, roll = (i * 7) % 9 - 4 })
			if i % 4 == 0 then k:block("glow", x * 0.965, h * 0.72, z * 0.965, 1.6, 2.6, 0.5, { turn = turn, solid = false, color = Color3.fromRGB(255, 150, 70) }) end
		end
	end)
	k:around(28, 65, function(x, z, turn, i) k:block("rock", x, 2.2, z, 13, 4, 2.4, { turn = turn + (i % 3 - 1) * 3 }) end, 6.4)
	-- Straw, thicker toward the edge.
	for i = 0, 119 do
		local a, r = i * 2.399, 12 + math.sqrt(i / 119) * 45
		local x, z = math.sin(a) * r, math.cos(a) * r
		local h = 1.1 + (i * 7) % 5 * 0.3
		k:block("cloth", x, h, z, 0.2, h, 0.6, { turn = i * 47, roll = 12, solid = false, color = if i % 3 == 0 then GOLD else STRAW })
		if i % 2 == 0 then k:block("cloth", x + 0.5, h * 0.8, z + 0.4, 0.55, h * 0.8, 0.2, { turn = i * 31, tilt = -14, solid = false, color = STRAW }) end
	end
	-- The den: a huge dead tree split by lightning, still glowing inside.
	k:block("dark", -9, 34, -80, 9, 38, 9, { roll = 13, tilt = 4, color = CHAR })
	k:block("dark", 9, 28, -80, 8, 32, 9, { roll = -16, tilt = -3, color = CHAR })
	k:block("dark", 0, 24, -82, 12, 6, 8, { roll = 5, color = CHAR })
	k:block("ember", 0, 15, -82, 9, 15, 2, { solid = false })
	k:fire(0, 0, -76, 6)
	for i, b in { { -23, 36, -79, 24, -24 }, { 22, 31, -81, 22, 28 }, { -18, 26, -82, 18, -20 }, { 17, 22, -79, 14, 34 } } do
		k:block("dark", b[1], b[2], b[3], b[4], 2.6, 2.6, { roll = b[5], solid = false, color = CHAR })
	end
	for _, r in { { -20, -72, 34 }, { 19, -71, -30 }, { -12, -68, 74 }, { 13, -68, -68 } } do
		k:block("dark", r[1], 3, r[2], 18, 3.4, 3.4, { turn = r[3], roll = if r[1] < 0 then 12 else -12, color = CHAR })
	end
	-- Golden hills, and trees in autumn colours.
	for i = 0, 10 do
		local a = math.rad(i * 360 / 11 + 8)
		local w = 90 + (i * 37) % 60
		k:ball("grass", math.sin(a) * 142, -w * 0.3, math.cos(a) * 142, w, { solid = false, color = if i % 2 == 0 then GOLD else Color3.fromRGB(150, 138, 62) })
	end
	local leaf = { Color3.fromRGB(206, 96, 36), Color3.fromRGB(222, 150, 50), Color3.fromRGB(176, 62, 34) }
	k:around(26, 92, function(x, z, _, i)
		if z < -60 and math.abs(x) < 42 then return end
		local far = 0.86 + (i * 5) % 7 * 0.055
		x, z = x * far, z * far
		local h = 10 + (i * 3) % 6
		k:pillar("dark", x, 0, z, 2, h)
		k:ball("cloth", x, h - 3, z, 13, { solid = false, color = leaf[i % 3 + 1] })
		k:ball("cloth", x + 4, h + 2, z - 2, 9, { solid = false, color = leaf[(i + 1) % 3 + 1] })
		k:ball("cloth", x - 3, h + 4, z + 3, 8, { solid = false, color = leaf[i % 3 + 1] })
	end)
	k:around(4, 58.6, function(x, z) k:pillar("rock", x, 0, z, 4, 3); k:fire(x, 3, z, 3) end, 45)
end
