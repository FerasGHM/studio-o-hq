--!strict
-- The twins' forge: a round hall under a huge smoke hood, anvils and glowing gutters along the edge.
return function(k: any, _chapter: any)
	k:court("basalt", 92)
	k:around(20, 67, function(x, z, turn, i)
		k:block("brick", x, 34, z, 22, 34, 5, { turn = turn })
		local a = math.rad(turn)
		k:block("basalt", x - math.sin(a) * 3 + math.cos(a) * 10.5, 34, z - math.cos(a) * 3 - math.sin(a) * 10.5, 3, 34, 4, { turn = turn })
		if i % 2 == 0 then k:block("glow", x - math.sin(a) * 2.8, 24, z - math.cos(a) * 2.8, 7, 9, 0.5, { turn = turn, solid = false, color = Color3.fromRGB(255, 156, 84) })
		else -- a rack of tools
			k:block("dark", x - math.sin(a) * 3, 12, z - math.cos(a) * 3, 12, 0.8, 1, { turn = turn, solid = false })
			for t = -2, 2 do k:block("iron", x - math.sin(a) * 3.4 + math.cos(a) * t * 2.4, 11.6, z - math.cos(a) * 3.4 - math.sin(a) * t * 2.4, 0.4, 5 + t % 2, 0.4, { turn = turn, solid = false }); k:block("iron", x - math.sin(a) * 3.4 + math.cos(a) * t * 2.4, 6.6 - t % 2, z - math.cos(a) * 3.4 - math.sin(a) * t * 2.4, 1.6, 1, 0.8, { turn = turn, solid = false }) end
		end
		k:block("dark", x * 0.62, 40, z * 0.62, 2, 1.8, 52, { turn = turn, tilt = 13, solid = false })
	end)
	-- The hood over the middle, on chains.
	for i = 0, 3 do k:pillar("iron", 0, 34 + i * 5, 0, 40 - i * 9, 5, { solid = false }) end
	k:pillar("gold", 0, 33, 0, 42, 1.2, { solid = false })
	k:pillar("lava", 0, 33.6, 0, 26, 0.6, { solid = false })
	k:around(8, 19, function(x, z) k:block("iron", x, 66, z, 0.7, 32, 0.7, { solid = false }) end)
	-- The emblem in the floor: two hammers in a ring.
	k:pillar("brick", 0, -0.02, 0, 44, 0.1, { solid = false }); k:pillar("basalt", 0, 0, 0, 40, 0.12, { solid = false })
	for _, e in { -1, 1 } do k:block("gold", 0, 0.2, 0, 2, 0.14, 28, { turn = e * 45, solid = false }); k:block("gold", e * 9.6, 0.24, -9.6, 11, 0.14, 5, { turn = e * -45, solid = false }) end
	-- Gutters of melted metal, anvils, quenching tubs, coal.
	k:around(4, 57.5, function(x, z, turn, i)
		k:block("stone", x, 1.6, z, 36, 1.6, 5, { turn = turn }); k:block("lava", x, 1.8, z, 34, 0.4, 3, { turn = turn, solid = false })
		k:lamp(x, 2, z, Color3.fromRGB(255, 130, 60), 30)
	end, 45)
	k:around(4, 52, function(x, z, turn, i)
		k:pillar("dark", x, 0, z, 4, 2.2); k:block("iron", x, 4.2, z, 6, 2, 2.6, { turn = turn + 25 }); k:block("iron", x, 4, z, 2, 1, 5, { turn = turn + 25, solid = false })
		k:pillar("wood", x * 1.02 + z * 0.14, 0, z * 1.02 - x * 0.14, 4.4, 3); k:pillar("water", x * 1.02 + z * 0.14, 3, z * 1.02 - x * 0.14, 3.8, 0.1, { solid = false })
		for n = 0, 4 do k:ball("hush", x * 1.03 - z * 0.13 + n % 3 * 1.6, 0.8 + n // 3 * 1.4, z * 1.03 + x * 0.13 + n % 2 * 1.8, 2.4, { solid = false }) end
	end)
	k:gate("cloth", 0, 63.5, 18, 17)
	k:peak("basalt", 0, -20, -260, 260, 190)
end
