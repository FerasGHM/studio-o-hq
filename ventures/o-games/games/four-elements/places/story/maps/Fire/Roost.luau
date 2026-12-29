--!strict
-- The Firebird's roost: a nest of black stone and gold on the summit, with the whole mountain below it.
return function(k: any, _chapter: any)
	k:court("basalt", 66, 57)
	-- The sun in the floor, gone grey.
	k:pillar("slate", 0, -0.02, 0, 62, 0.1, { solid = false }); k:pillar("basalt", 0, 0, 0, 56, 0.12, { solid = false }); k:pillar("gold", 0, 0.02, 0, 16, 0.14, { solid = false })
	k:around(12, 19, function(x, z, turn, i) k:block("gold", x, 0.18, z, if i % 2 == 0 then 2.4 else 1.2, 0.14, 14, { turn = turn, solid = false }) end)
	-- The nest: woven branches of black stone round the rim, some tipped with gold.
	k:around(36, 65, function(x, z, turn, i)
		k:block("rock", x, 4 + i * 7 % 4, z, 14, 9, 6, { turn = turn + i * 13 % 24 - 12, roll = i * 17 % 20 - 10 })
		k:block("dark", x * 1.02, 10 + i * 5 % 6, z * 1.02, 2, 2, 30, { turn = turn + 70 + i * 23 % 40, tilt = i * 11 % 34 - 17, solid = false })
		if i % 3 == 0 then k:block("dark", x * 1.05, 26 + i % 4 * 3, z * 1.05, 2.2, 26, 2.8, { turn = turn, tilt = -20, roll = i * 7 % 16 - 8, solid = false }); k:block("gold", x * 0.98, 31 + i % 4 * 3, z * 0.98, 1.2, 7, 1.4, { turn = turn, tilt = -34, solid = false }) end
	end)
	-- Four cold bowls and fallen feathers.
	k:around(4, 58, function(x, z, turn)
		k:pillar("basalt", x, 0, z, 6, 6); k:pillar("gold", x, 6, z, 9, 1.4); k:pillar("hush", x, 7.4, z, 7, 0.2, { solid = false })
	end, 45)
	for i = 1, 14 do
		local a, d = i * 2.4, 24 + i * 7 % 28
		k:block(if i % 3 == 0 then "gold" else "grey", math.cos(a) * d, 0.24, math.sin(a) * d, 1.4, 0.16, 7, { turn = i * 53, solid = false }); k:block("dark", math.cos(a) * d, 0.3, math.sin(a) * d, 0.3, 0.16, 8.4, { turn = i * 53, solid = false })
	end
	-- The summit under it, the lava lake's glow, and the terraces far down.
	k:peak("basalt", 0, -190, 0, 300, 176)
	k:around(10, 96, function(x, z, turn, i) k:block("basalt", x, -8 - i * 9 % 14, z, 44, 60, 34, { turn = turn + i * 9, tilt = 16, solid = false }); if i % 3 == 0 then k:block("lava", x * 1.2, -12, z * 1.2, 4, 64, 3, { turn = turn, tilt = 22, solid = false }) end end)
	k:around(14, 190, function(x, z, _, i) k:ball("cloud", x, -96 - i * 11 % 26, z, 74 + i * 7 % 30, { solid = false, clear = 0.3, color = Color3.fromRGB(236, 190, 168) }) end)
	k:around(9, 330, function(x, z, _, i) k:peak("rock", x, -170, z, 150 + i * 23 % 60, 130 + i * 47 % 110, if i % 3 == 0 then "snow" else nil) end, 14)
end
