--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 9. The Summit: the high floor where the Colossus stands guard, with its empty throne and the whole land below.
return function(k: any, _chapter: any)
	local s = Scene.new(k, Color3)
	k:court("rock", 74, 55)
	local pale = Color3.fromRGB(188, 166, 132)
	-- The rim: broken blocks and standing stones with a golden cap.
	k:around(28, 69, function(x, z, turn, i)
		local h = 3 + (i * 5) % 6
		k:block("rock", x, h, z, 16, h + 8, 9, { turn = turn + (i * 11) % 9 - 4, roll = (i * 17) % 9 - 4, color = s:band(1 + i % 4) })
	end)
	k:around(8, 64, function(x, z, turn, i)
		if i == 4 then return end
		k:block("stone", x, 26, z, 8, 26, 5, { turn = turn, roll = (i * 7) % 5 - 2, color = pale })
		k:block("gold", x, 27.4, z, 9, 1.6, 6, { turn = turn, solid = false })
		k:block("gold", x, 18, z, 8.6, 0.8, 5.6, { turn = turn, solid = false })
	end, 22.5)
	-- The throne it rose from, to the north: seat, back, arms, and steps that only a giant can climb.
	k:block("stone", 0, 18, -86, 46, 24, 30, { color = pale })
	k:block("stone", 0, 84, -104, 54, 90, 12, { color = Color3.fromRGB(166, 142, 112) })
	k:block("gold", 0, 86, -104, 60, 4, 15, { solid = false })
	for _, side in { -1, 1 } do
		k:block("stone", side * 29, 34, -88, 12, 40, 34, { color = pale }); k:block("gold", side * 29, 35.6, -88, 13.4, 1.8, 35.4, { solid = false })
		k:fire(side * 29, 35.6, -78, 7)
		k:block("stone", side * 24, 98, -104, 9, 30, 13, { roll = side * -8, solid = false, color = pale })
	end
	k:block("glow", 0, 60, -97.8, 20, 20, 0.6, { roll = 45, solid = false, color = Color3.fromRGB(255, 190, 92) })
	k:block("stone", 0, 56.4, -97.4, 13, 13, 0.8, { roll = 45, solid = false, color = Color3.fromRGB(120, 98, 78) })
	-- Golden lines on the floor from the four sockets of the pillars to the middle.
	for _, p in { { -27, -20 }, { 27, -20 }, { -27, 20 }, { 27, 20 } } do
		k:pillar("gold", p[1], -0.44, p[2], 10.6, 0.5, { solid = false }); k:pillar("slate", p[1], -0.41, p[2], 9.4, 0.5, { solid = false })
		local d = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
		k:block("gold", p[1] * 0.58, 0.06, p[2] * 0.58, 1, 0.3, d * 0.44, { turn = math.deg(math.atan2(p[1], p[2])), solid = false })
	end
	-- The mountain falls away under the floor.
	for i, p in { { -6, 40, 150, 1 }, { -44, 40, 178, 3 }, { -82, 50, 214, 2 } } do for n = 0, 1 do k:block("rock", 0, p[1], 0, p[3], p[2], p[3] * 0.86, { turn = n * 45 + i * 7, solid = false, color = s:band(p[4]) }) end end
	k:around(12, 250, function(x, z, _, i) s:mesa(x * (1 + i % 3 * 0.22), -150, z * (1 + i % 3 * 0.22), 80, 110 + (i * 43) % 70, true) end, 9)
	k:around(20, 170, function(x, z, _, i) k:pillar("cloud", x * (1 + i % 3 * 0.2), -70 + (i * 7) % 18, z * (1 + i % 3 * 0.2), 90 + i % 4 * 16, 7, { solid = false, clear = 0.25, shade = false }) end)
end
