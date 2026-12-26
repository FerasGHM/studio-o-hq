--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 7. The Nest: a bowl of sand under old bones, full of holes. Rock islands are the only firm ground.
return function(k: any, _chapter: any)
	local s = Scene.new(k, Color3)
	k:court("sand", 100, 56)
	-- Dunes rising to the rim, then the cliffs of the bowl.
	k:around(16, 74, function(x, z, turn, i)
		k:block("sand", x, 5 + i % 3 * 2, z, 34, 14, 26, { turn = turn, tilt = 14, solid = false, color = Color3.fromRGB(206 + i % 3 * 8, 168 + i % 3 * 8, 112) })
	end)
	k:around(18, 112, function(x, z, turn, i) s:cliff(x, -4, z, 44, 34 + (i * 29) % 30, 26, turn, 0.1) end, 6)
	-- The ribs of something that came here before.
	for i = 0, 4 do
		local z = -48 + i * 24
		for _, side in { -1, 1 } do
			local tall = 1 - math.abs(i - 2) * 0.12
			k:block("marble", side * 62, 20 * tall, z, 3.2, 24 * tall, 3.4, { roll = side * 10, solid = false, color = Color3.fromRGB(236, 222, 194) })
			k:block("marble", side * 55 * (0.9 + 0.1 * tall), 38 * tall, z, 2.8, 22 * tall, 3, { roll = side * 38, solid = false, color = Color3.fromRGB(230, 214, 184) })
			k:block("marble", side * 41, 47 * tall, z, 2.2, 17 * tall, 2.4, { roll = side * 66, solid = false, color = Color3.fromRGB(224, 206, 174) })
		end
	end
	-- Her holes, and the eggs round them.
	for i, p in { { -66, 30 }, { 66, -30 }, { -64, -44 }, { 60, 48 }, { 0, -70 } } do
		k:pillar("hush", p[1], 5.6, p[2], 13, 1, { solid = false, color = Color3.fromRGB(44, 32, 28) })
		for n = 0, 6 do
			local a = n / 7 * math.pi * 2
			k:block("sand", p[1] + math.sin(a) * 8, 8 + n % 2, p[2] + math.cos(a) * 8, 7, 5, 5, { turn = math.deg(a), tilt = 16, solid = false, color = Color3.fromRGB(186, 146, 96) })
		end
		for n = 0, 2 do k:ball("shell", p[1] * 0.86 + math.sin(n * 2.2 + i) * 4, 1 + n % 2, p[2] * 0.86 + math.cos(n * 2.2 + i) * 4, 4 - n * 0.6, { solid = false, color = Color3.fromRGB(232, 196, 140), clear = 0.05 }) end
	end
	k:around(10, 57, function(x, z, _, i) if i % 2 == 0 then s:rubble(x, 0, z, 3.4) else s:amber(x, -0.6, z, 2.2, i % 4 == 1) end end, 22)
	-- Ripples of the wind.
	for i = 0, 20 do
		local x, z = math.sin(i * 2.4) * (12 + i * 2), math.cos(i * 2.4) * (12 + i * 2)
		k:block("sand", x, 0.1, z, 13, 0.3, 0.8, { turn = i * 9 % 30 - 15, solid = false, color = Color3.fromRGB(224, 200, 152) })
	end
	for i = 0, 5 do s:mesa(math.sin(i * 1.05) * 230, -20, math.cos(i * 1.05) * 230, 56, 96 + (i * 31) % 50) end
end
