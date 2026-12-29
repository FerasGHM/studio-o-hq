--!strict
-- The top of a mountain inside a storm. The Thunder Roc's nest hangs over the back edge, and iron rods drawn
-- from old ships hold its lightning.
local COAL, MURK = Color3.fromRGB(74, 78, 92), Color3.fromRGB(86, 88, 106)
return function(k: any, _chapter: any)
	k:court("slate", 74)
	-- A broken rim, then nothing.
	k:around(26, 68, function(x, z, turn, i)
		local h = 2.5 + (i * 7) % 9
		k:block("slate", x, h, z, 17, h + 7, 7, { turn = turn + (i * 11) % 13 - 6, roll = (i * 17) % 13 - 6, tilt = (i * 5) % 9 - 4, color = if i % 2 == 0 then COAL else nil })
	end)
	-- The mountain under it.
	k:around(10, 58, function(x, z, turn, i) k:block("slate", x, -5, z, 40, 70, 34, { turn = turn, tilt = 14, color = if i % 2 == 0 then COAL else nil, solid = false }) end)
	-- Lightning rods, leaning, each with a charge at its tip.
	k:around(8, 63.5, function(x, z, _, i)
		local h = 22 + (i * 5) % 9
		local lean = (i * 7) % 13 - 6
		k:pillar("iron", x, 0, z, 1.6, h, { roll = lean })
		for n = 0, 2 do k:block("iron", x, h * (0.5 + n * 0.17), z, 4.4 - n, 0.7, 4.4 - n, { turn = i * 20, roll = lean, solid = false }) end
		k:lamp(x - math.sin(math.rad(lean)) * h / 2, h, z, Color3.fromRGB(190, 170, 255), 30)
	end, 22.5)
	-- Scorch marks from old strikes, with a little charge left in the cracks.
	for i = 0, 15 do
		local a, r = i * 2.399, 10 + math.sqrt(i / 15) * 42
		local x, z = math.sin(a) * r, math.cos(a) * r
		k:pillar("basalt", x, 0.02, z, 5 + i % 3 * 1.5, 0.12, { solid = false, shade = false })
		for n = 0, 2 do k:block("basalt", x + math.sin(n * 2.1 + i) * 3.4, 0.16, z + math.cos(n * 2.1 + i) * 3.4, 0.35, 0.12, 5, { turn = math.deg(n * 2.1 + i), solid = false, shade = false }) end
	end
	-- The nest: whole trees woven into a ring over the edge.
	for i = 0, 45 do
		local a = i / 46 * math.pi * 2
		local row = i % 3
		k:block("dark", math.sin(a) * (25 + row * 2), 10 + row * 4.5, -92 + math.cos(a) * (19 + row * 1.6), 24, 2.6, 2.6, { turn = math.deg(a) + (i * 13) % 31 - 15, roll = (i * 11) % 23 - 11, solid = false, color = if i % 2 == 0 then Color3.fromRGB(92, 74, 64) else nil })
	end
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2 + 0.3
		k:block("dark", math.sin(a) * 31, 25, -92 + math.cos(a) * 24, 1.8, 20, 1.8, { roll = -math.sin(a) * 24, tilt = math.cos(a) * 24, solid = false })
	end
	for _, e in { { -7, -94 }, { 6, -90 }, { 0, -100 } } do k:ball("marble", e[1], 12, e[2], 10, { solid = false, color = Color3.fromRGB(196, 190, 220) }) end
	k:block("slate", 0, 8, -92, 46, 40, 34, { color = COAL })
	-- Fallen feathers as tall as a person.
	for i, f in { { -40, -48, 20 }, { 46, -36, -30 }, { 50, 28, 14 }, { -51, 22, -18 } } do
		k:block("skin", f[1], 7, f[2], 2, 9, 0.3, { roll = f[3], turn = i * 40, solid = false, color = Color3.fromRGB(48, 50, 76) })
		k:block("storm", f[1], 7.4, f[2], 0.3, 9.6, 0.5, { roll = f[3], turn = i * 40, solid = false })
	end
	-- The storm: cloud below, a dark wall of it around, other peaks between.
	k:around(20, 112, function(x, z, _, i) k:ball("cloud", x, -58 - (i * 7) % 16, z, 58, { solid = false, clear = 0.25, color = Color3.fromRGB(120, 122, 142) }) end)
	k:around(26, 190, function(x, z, _, i) k:ball("cloud", x, -30 + (i * 29) % 44, z, 80 + (i * 13) % 24, { solid = false, clear = 0.1, color = MURK }) end, 9)
	k:around(34, 205, function(x, z, _, i) k:ball("cloud", x, 50 + (i * 17) % 34, z, 70 + (i * 23) % 40, { solid = false, clear = 0.15, color = COAL }) end, 4)
	k:around(7, 165, function(x, z, _, i) k:peak("slate", x, -110, z, 80, 120 + (i * 43) % 50) end, 26)
end
