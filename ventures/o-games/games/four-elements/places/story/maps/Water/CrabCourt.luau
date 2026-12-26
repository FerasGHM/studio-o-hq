--!strict
-- Chapter 4: the court of the tide stairs, where the Crab King made his nest. The four posts he runs into
-- are the chapter's solids.
local WEED = Color3.fromRGB(58, 104, 72)
return function(k: any, _chapter: any)
	k:court("stone", 84)
	-- Rings of steps go up round the court like a theatre.
	for i, r in { 64, 71, 78 } do
		k:around(20, r, function(x, z, turn, n)
			if z < -56 and math.abs(x) < 12 then return end
			local h = i * 3.2
			k:block(if (n + i) % 2 == 0 then "stone" else "marble", x, h, z, r * 0.33, h + 2, 7.4, { turn = turn, solid = false })
			if (n * 3 + i) % 7 == 0 then k:block("grass", x, h + 0.3, z, r * 0.2, 0.5, 6, { turn = turn, color = WEED, solid = false }) end
		end)
	end
	-- An arcade on the top step, broken here and there.
	k:around(20, 85, function(x, z, turn, n)
		if z < -70 and math.abs(x) < 16 then return end
		local broken = n % 7 == 3
		local h = if broken then 9 else 20
		k:pillar("marble", x, 9.6, z, 3.4, h, { solid = false }); k:pillar("tile", x, 9.6, z, 4.6, 1.4, { solid = false })
		if not broken then
			k:pillar("tile", x, 28.6, z, 5, 1.6, { solid = false })
			if n % 7 ~= 2 then
				local a = math.rad(turn) + math.pi / 20
				local bx, bz = math.sin(a) * 85, math.cos(a) * 85
				k:block("marble", bx, 33, bz, 28, 3, 4, { turn = math.deg(a), solid = false }); k:block("tile", bx, 36, bz, 29, 3, 8, { turn = math.deg(a), solid = false })
			end
		else k:block("marble", x * 0.93, 11.6, z * 0.93, 3.4, 3.4, 12, { turn = turn + 34, solid = false }) end
	end)
	-- The four posts: bands of gold, and a bowl of light on top.
	for _, p in { { -21, -18 }, { 21, -18 }, { -21, 18 }, { 21, 18 } } do
		k:block("tile", p[1], 1.6, p[2], 7, 1.6, 7, { solid = false }); k:block("gold", p[1], 10.4, p[2], 5.6, 0.8, 5.6, { solid = false }); k:block("tile", p[1], 14.4, p[2], 7, 1.4, 7, { solid = false }); k:pillar("gold", p[1], 14.4, p[2], 4, 1.2, { solid = false })
		k:lamp(p[1], 15.6, p[2], Color3.fromRGB(150, 226, 255), 26)
		for i = 0, 2 do k:block("rock", p[1] + math.sin(i * 2.2) * 3.4, 1.4, p[2] + math.cos(i * 2.2) * 3.4, 1.6, 1.4, 1.6, { turn = i * 40, solid = false }) end
	end
	-- His nest under the north gate: ribs of ships, chests, coins, nets.
	k:gate("stone", 0, -66, 30, 26)
	k:block("hush", 0, 22, -80, 26, 24, 2, { solid = false }); k:block("rock", 0, 40, -88, 60, 42, 14, { solid = false })
	for i = 0, 5 do
		for _, s in { -1, 1 } do k:block("dark", s * (10 + i * 0.6), 15 - i, -62 - i * 3.4, 1.4, 16 - i, 1.6, { roll = s * -20, solid = false }) end
	end
	k:block("dark", 0, 1.4, -70, 3, 1.4, 24, { solid = false })
	for i = 0, 7 do k:pillar("gold", ((i * 13) % 20) - 10, 0, -62 - (i * 7) % 10, 2.4, 0.5 + (i % 3) * 0.6, { solid = false }) end
	for _, c in { { -14, -62, 20 }, { 15, -63, -28 }, { 6, -66, 8 } } do
		k:block("wood", c[1], 3, c[2], 5, 3, 3.4, { turn = c[3], solid = false }); k:block("gold", c[1], 3.1, c[2], 5.2, 0.5, 3.6, { turn = c[3], solid = false }); k:block("wood", c[1], 5.4, c[2] - 1.6, 5, 0.7, 3.2, { turn = c[3], tilt = 62, solid = false }); k:block("glow", c[1], 3.3, c[2], 4, 0.3, 2.6, { turn = c[3], solid = false })
	end
	-- Shells of those before him, eggs, pools in the corners.
	for i, p in { { -52, 40 }, { 50, 44 }, { -50, -44 }, { 52, -36 } } do
		k:pillar("water", p[1], -0.4, p[2], 11, 0.6, { solid = false, color = Color3.fromRGB(62, 150, 176) })
		k:ball("shell", p[1] + 3, -1.4, p[2] - 4, 5, { solid = false, color = Color3.fromRGB(178, 66, 50) })
		for n = 0, 4 do k:ball("skin", p[1] - 4 + n * 1.2, -0.3, p[2] + 5 - (n % 2) * 1.4, 1.5, { solid = false, color = Color3.fromRGB(236, 206, 170) }) end
		k:block("grass", p[1], 0.3, p[2] + 8, 7, 0.4, 2, { turn = i * 40, color = WEED, solid = false })
	end
	-- The sea beyond, and the temple's towers over it.
	for _, s in { -1, 1 } do
		k:block("water", s * 249, -0.6, 0, 330, 1, 640, { solid = false, color = Color3.fromRGB(38, 116, 158) }); k:block("water", 0, -0.6, s * 234, 168, 1, 300, { solid = false, color = Color3.fromRGB(38, 116, 158) })
		k:pillar("marble", s * 74, 8, -92, 22, 50, { solid = false }); k:block("tile", s * 74, 61, -92, 32, 3, 32, { turn = 45, solid = false }); k:block("tile", s * 74, 65, -92, 20, 4, 20, { turn = 45, solid = false }); k:pillar("gold", s * 74, 65, -92, 1.6, 9, { solid = false }); k:block("glow", s * 70, 50, -81, 5, 9, 1, { turn = s * -20, solid = false })
	end
	k:peak("rock", -190, 0, -150, 110, 90); k:peak("rock", 200, 0, -120, 120, 76)
end
