--!strict
-- The kennel yard: a sunken court on the mountain's side, stone kennels all round, water troughs between.
return function(k: any, chapter: any)
	k:court("basalt", 96)
	-- Kennels: low arches with straw and a dark mouth.
	k:around(18, 65, function(x, z, turn, i)
		if i == 0 then return end
		local a = math.rad(turn)
		local fx, fz = -math.sin(a), -math.cos(a)
		k:block("stone", x, 9, z, 19, 9, 9, { turn = turn })
		k:block("hush", x + fx * 4.6, 5.4, z + fz * 4.6, 9, 5.4, 0.6, { turn = turn, solid = false })
		k:block("rock", x + fx * 4.8, 7, z + fz * 4.8, 12, 1.6, 1.2, { turn = turn, solid = false })
		k:block("roof", x, 11, z, 21, 2, 13, { turn = turn, tilt = 7, solid = false })
		k:block("sand", x + fx * 7, 0.25, z + fz * 7, 8, 0.3, 5, { turn = turn + i * 13 % 20 - 10, solid = false, color = Color3.fromRGB(206, 172, 96) })
		if i % 3 == 0 then k:ball("ember", x + fx * 5 - fz * 1.2, 2.2, z + fz * 5 + fx * 1.2, 0.7, { solid = false }); k:ball("ember", x + fx * 5 + fz * 1.2, 2.2, z + fz * 5 - fx * 1.2, 0.7, { solid = false }) end
	end)
	-- The biggest kennel, broken open from inside.
	k:block("stone", -16, 26, -66, 12, 26, 14, { roll = 4 }); k:block("stone", 16, 24, -66, 12, 24, 14, { roll = -7 })
	k:block("rock", -3, 31, -66, 30, 6, 14, { roll = -8 })
	k:block("hush", 0, 22, -70, 22, 22, 1)
	for i = 0, 6 do k:block("rock", -20 + i * 7, 2 + i % 3, -54 + i % 2 * 3, 4 + i % 3, 3 + i % 3, 4, { turn = i * 40, tilt = i * 9, solid = false }) end
	for i = -2, 2 do k:block("iron", i * 4.4, 15 - math.abs(i) * 3, -60, 0.8, 13, 0.8, { roll = i * 17, solid = false }) end
	-- Water marks where the troughs spill, and the pipe that fills them.
	for _, d in chapter.devices do
		k:pillar("slate", d.x * 0.68, -0.05, d.z * 0.68, 22, 0.16, { solid = false })
		k:block("iron", d.x * 1.16, 5, d.z * 1.16, 1, 5, 1, { solid = false })
		k:block("iron", d.x * 1.08, 5, d.z * 1.08, 1, 1, 6, { turn = math.deg(math.atan2(d.x, d.z)), solid = false })
	end
	-- Posts with chains, bones, torches.
	k:around(6, 50, function(x, z, turn, i)
		k:block("dark", x, 9, z, 1.4, 9, 1.4, { roll = i * 23 % 9 - 4 }); k:fire(x, 9, z, 2.4)
		k:block("marble", x * 0.9 + 4, 0.7, z * 0.9, 3.6, 0.6, 0.6, { turn = i * 50, solid = false }); k:ball("marble", x * 0.9 + 5.6, 0, z * 0.9 + 1.4, 1.1, { solid = false })
	end)
	k:gate("cloth", 0, 63, 22, 18)
	-- Cliffs behind, with a glow in their cracks.
	k:around(13, 104, function(x, z, turn, i)
		k:block("basalt", x, 30 + i * 29 % 26, z, 56, 44 + i * 29 % 26, 26, { turn = turn + i * 7 % 13 - 6, roll = i * 5 % 9 - 4, solid = false })
		if i % 3 == 1 then k:block("lava", x * 0.87, 30, z * 0.87, 2.4, 28, 1, { turn = turn, roll = i * 11 % 30 - 15, solid = false }) end
	end)
	k:peak("basalt", -60, 0, -270, 260, 210)
end
