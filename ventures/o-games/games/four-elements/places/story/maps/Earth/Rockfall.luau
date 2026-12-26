--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 1. Rockfall: a narrow canyon on the way to Stonereach. The cliff hangs full of loose rock.
return function(k: any, _chapter: any)
	local s = Scene.new(k, Color3)
	k:court("sand", 96, 54)
	-- Both walls, close on the sides, with a gap of sky between them.
	for _, side in { -1, 1 } do
		for i = 0, 5 do
			local z = 95 - i * 38
			s:cliff(side * (74 + math.sin(i * 2.2 + side) * 4), -4, z, 24, 58 + (i * 23 + side * 7) % 26, 42, 0, 0.05)
			s:cliff(side * 104, 20, z + 14, 38, 74 + (i * 31) % 30, 46, 0, 0.1)
		end
		-- Ledges with boulders that wait to fall.
		for i = 0, 4 do
			local z, y = 70 - i * 32, 24 + (i * 13) % 18
			k:block("rock", side * 61, y, z, 10, 3, 17, { turn = i * 9 - 18, color = s:band(5), solid = false })
			k:ball("rock", side * 60, y, z + 3, 6 + i % 3, { solid = false, color = s:band(2) })
			k:ball("rock", side * 61, y, z - 4, 4 + i % 2, { solid = false, color = s:band(4) })
			if i % 2 == 0 then s:bush(side * 60, y, z - 7, 2.4) end
		end
		for i = 0, 6 do s:rubble(side * 58, 0, 52 - i * 17, 3 + i % 3) end
		s:tree(side * 57.5, 0, 26 - side * 14, 1.3)
	end
	-- Ahead the canyon closes to a gate: a carved arch, and Stonereach behind it.
	for _, side in { -1, 1 } do
		s:cliff(side * 46, -2, -74, 52, 52, 24, 0, 0.06)
		s:column(side * 15, 0, -63, 5, 28)
		k:fire(side * 15, 28, -63, 3)
	end
	k:block("stone", 0, 34, -64, 42, 6, 9, { solid = false })
	k:block("gold", 0, 32.4, -59.3, 30, 1.2, 0.6, { solid = false })
	s:face(0, 36, -66, 18)
	k:block("sand", 0, 0.05, -90, 28, 1, 60, { solid = false })
	for i = 0, 3 do s:mesa(-60 + i * 44, -10, -190 - (i * 37) % 60, 44, 74 + (i * 29) % 40) end
	-- Behind: the way you came.
	for _, side in { -1, 1 } do s:cliff(side * 52, -2, 84, 56, 40, 26, side * 8) end
	for i = 0, 2 do s:mesa(-70 + i * 66, -10, 180 + i * 14, 40, 60 + i * 12) end
	-- What has fallen before, half sunk in the sand. Low enough to step over.
	for i, p in { { -30, 14 }, { 34, 24 }, { -38, -26 }, { 28, -30 }, { -8, 44 }, { 40, -4 } } do k:block("rock", p[1], 0.35, p[2], 5 + i % 3, 1, 4, { turn = i * 33, color = s:band(i), solid = false }) end
end
