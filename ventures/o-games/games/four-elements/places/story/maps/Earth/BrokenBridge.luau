--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 2. The Broken Bridge: rock tables over a gorge, the stumps of the old bridge, and pictures in gold.
local TOP = 40
return function(k: any, chapter: any)
	local s = Scene.new(k, Color3)
	-- Under each table the rock goes on down to the river.
	for _, t in { { 126, 48, 44 }, { 41, 48, 40 }, { -57, 48, 40 }, { -120, 36, 28 }, { -193, 48, 36 } } do
		for i = 0, 2 do k:block("rock", 0, 12 - i * 13 + 0.5, t[1], t[2] * (0.94 + i * 0.1), 14, t[3] * (0.92 + i * 0.12), { turn = i * 3 - 3, color = s:band(4 - i), solid = false }) end
		for _, side in { -1, 1 } do
			k:block("rock", side * (t[2] / 2 + 0.4), TOP - 5, t[1], 2, 5, t[3] * 0.92, { color = s:band(5), solid = false })
			k:block("rock", side * (t[2] / 2 + 0.8), TOP - 15, t[1], 2.6, 6, t[3] * 0.8, { color = s:band(1), solid = false })
			for i = -1, 1, 2 do k:block("stone", side * (t[2] / 2 - 1), TOP + 5, t[1] + i * (t[3] / 2 - 1.5), 3, 5, 3, { solid = false }) end
		end
		-- Paving, worn.
		for i = 0, 4 do k:block("slate", math.sin(i * 2.4 + t[1]) * t[2] * 0.3, TOP + 0.06, t[1] + math.cos(i * 1.7) * t[3] * 0.32, 6, 0.4, 5, { turn = i * 20, solid = false, color = Color3.fromRGB(150, 140, 122) }) end
	end
	-- Trees outside the walls.
	for i, p in { { -27, 134 }, { 27, 118 }, { 27, 50 }, { -27, 32 }, { -27, -66 }, { 27, -48 }, { 27, -200 }, { -27, -186 } } do k:block("rock", p[1], TOP - 1, p[2], 9, 10, 10, { color = s:band(i), solid = false }); s:tree(p[1] + (if p[1] > 0 then 1 else -1), TOP - 1, p[2], 1.1 + i % 3 * 0.15) end
	-- The old bridge: broken stumps to the left and right of every gap, their arches fallen into the water.
	for _, g in { { 104, 1 }, { 61, -1 }, { 21, 1 }, { -37, -1 }, { -77, 1 }, { -173, -1 } } do
		for _, side in { -1, 1 } do
			k:block("stone", side * 15, TOP - 0.4, g[1] - g[2] * 4, 7, 5, 9, { tilt = g[2] * -7, solid = false })
			k:block("stone", side * 15, TOP - 5, g[1] - g[2] * 2, 6, 7, 6, { tilt = g[2] * -30, solid = false })
			k:block("stone", side * 18.5, TOP + 3, g[1] - g[2] * 3, 1.4, 4, 7, { tilt = g[2] * -7, solid = false })
		end
	end
	-- The river.
	k:block("water", 0, 3, -30, 150, 2, 520, { solid = false })
	for i = 0, 8 do k:block("rock", math.sin(i * 2.7) * 34, 5, 190 - i * 56, 12, 9, 10, { turn = i * 40, tilt = 8, color = s:band(i), solid = false }) end
	-- The walls of the gorge.
	for _, side in { -1, 1 } do
		for i = 0, 8 do
			local z = 205 - i * 58
			s:cliff(side * (84 + math.sin(i * 1.9 + side) * 9), -8, z, 38, 72 + (i * 29 + side * 11) % 34, 62, 0)
			if i % 2 == 0 then s:mesa(side * 150, -8, z + 20, 60, 120 + (i * 17) % 40) end
		end
		-- A waterfall on each side.
		k:block("water", side * 63, 74, side * 46 - 20, 3, 74, 12, { solid = false }); k:block("cloud", side * 60, 5, side * 46 - 20, 9, 3, 18, { solid = false, clear = 0.4 })
	end
	-- What each plate shows, beside it on the ground.
	for _, d in chapter.devices do
		k:pillar("stone", d.x, TOP - 0.7, d.z + 5, 5.4, 0.85, { solid = false, color = Color3.fromRGB(96, 84, 74) })
		s:mark(d.mark, d.x, TOP, d.z + 5, 4, true)
	end
	-- The order of the pictures, carved on an arch over the far side of the gap.
	local function arch(z: number, list: { string }, half: number)
		for _, side in { -1, 1 } do s:column(side * half, TOP, z, 3.4, 17) end
		k:block("stone", 0, TOP + 24, z, half * 2 + 8, 8, 3.6, { solid = false, color = Color3.fromRGB(104, 90, 78) })
		k:block("gold", 0, TOP + 25, z, half * 2 + 10, 1.1, 4.4, { solid = false })
		for i, what in list do s:mark(what, (i - (#list + 1) / 2) * 8, TOP + 20, z + 2.1, 5, false) end
	end
	arch(-39.5, { "sun", "leaf", "wave", "peak" }, 20.5)
	arch(-177.5, { "wave", "peak", "sun" }, 20.5)
	-- The gate of Stonereach behind the last table.
	s:face(0, TOP - 4, -222, 34)
	for _, side in { -1, 1 } do s:column(side * 26, TOP - 12, -216, 7, 46); k:fire(side * 12, TOP, -207, 3) end
	k:block("rock", 0, TOP - 0.2, -220, 70, 40, 20, { color = s:band(2), solid = false })
	s:cliff(0, 30, -244, 130, 74, 30, 0)
	s:cliff(0, -6, 172, 150, 60, 30, 0)
end
