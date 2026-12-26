--!strict
-- Chapter 3: four shafts of stairs inside the temple's rock, with a hall on top of each. The stairs, halls,
-- floes and ice plugs are the chapter's solids; here are the walls, the falling water and the light.
local Parts = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.WaterParts)
local COLD = Color3.fromRGB(150, 226, 255)
return function(k: any, _chapter: any)
	local _, _, ways = Parts.stairs()
	for n, way in ways do
		local s, hall = way.shaft, way.hall
		local low, high = 0, hall.y + 30 -- down to the ground, for whoever falls all the way
		local tall = high - low
		-- The shaft's walls, 60 across, in courses of stone that step a little in and out.
		for i = 0, 3 do
			local h = tall / 4
			local top, out = low + h * (i + 1), 29 + (i % 2) * 0.8
			local look = if i % 2 == 0 then "slate" else "rock"
			for _, side in { -1, 1 } do k:block(look, side * (out + 3), top, s.z, 6, h, 66, { solid = false }) end
		end
		-- North: open into the hall. South: open to the hall below; the first shaft is closed.
		local function face(z: number, floor: number)
			k:block("rock", 0, floor - 4, z, 64, floor - 4 - low, 6, { solid = false })
			k:block("slate", 0, high, z, 64, high - floor - 20, 6, { solid = false }); k:block("marble", 0, floor + 21.4, z, 60, 2, 7.6, { solid = false }); k:block("tile", 0, floor + 22.4, z, 60, 1, 8.4, { solid = false })
		end
		face(s.z - 32, hall.y)
		if n == 1 then k:block("rock", 0, high, s.z + 32, 64, tall, 6, { solid = false }) else face(s.z + 32, s.y) end
		k:wall(-29, high, s.z, 2, tall, 62); k:wall(29, high, s.z, 2, tall, 62)
		if n == 1 then k:wall(0, high, s.z + 29, 60, tall, 2) end
		k:wall(0, hall.y - 4, s.z - 29, 60, hall.y - 4 - low, 2)
		-- A pillar of light in the middle, and water that falls down it.
		k:pillar("marble", 0, low, s.z, 7, tall - 6, { solid = false }); k:pillar("marble", 0, high - 8, s.z, 13, 3, { solid = false })
		for i = 0, 4 do
			local y = s.y + i * 9.5
			k:pillar("tile", 0, y, s.z, 7.6, 1.2, { solid = false }); k:pillar("gold", 0, y + 1.2, s.z, 7.3, 0.4, { solid = false })
		end
		for _, p in { { -26.5, -8 }, { 26.5, 8 } } do
			k:block("water", p[1], hall.y + 14, s.z + p[2], 1.4, hall.y + 14 - low, 6, { solid = false, color = Color3.fromRGB(120, 196, 226), clear = 0.45 })
			k:block("gold", p[1], hall.y + 17, s.z + p[2], 3.4, 4, 8, { solid = false })
		end
		-- Windows of blue light, one on each side at every turn.
		for i = 1, #s.flights do
			local y, side = s.y + i * 9 - 1, if i % 2 == 0 then -1 else 1
			k:block("marble", side * 28.6, y + 9, s.z, 1.2, 10, 7, { solid = false }); k:block("crystal", side * 28, y + 8, s.z, 0.8, 8, 4.6, { solid = false, clear = 0.25 })
			if i % 2 == 1 then k:lamp(side * 25, y + 6, s.z - side * 23, COLD, 30) end
		end
		-- Icicles under the top.
		for i = 0, 8 do k:block("ice", ((i * 17) % 46) - 23, high - 4, s.z + ((i * 29) % 44) - 22, 1.6, 6 + (i * 5) % 7, 1.6, { turn = i * 30, roll = 2, solid = false }) end
		-- The hall: pillars, a roof, the runner of blue tiles, a dry basin on each side.
		local y, z = hall.y, hall.z
		k:block("tile", 0, y + 0.1, z, 10, 0.2, 47, { solid = false }); for _, side in { -1, 1 } do k:block("gold", side * 5.4, y + 0.12, z, 0.6, 0.24, 47, { solid = false }) end
		for _, side in { -1, 1 } do
			k:block("rock", side * 34, high, z, 9, high - low, 52, { solid = false })
			for i = -1, 1 do
				k:pillar("marble", side * 24, y, z + i * 16, 3.4, 26, { solid = false }); k:pillar("tile", side * 24, y + 24, z + i * 16, 5, 1.4, { solid = false }); k:pillar("tile", side * 24, y, z + i * 16, 4.6, 1.2, { solid = false })
				k:lamp(side * 21.6, y + 12, z + i * 16, if n == 4 then Color3.fromRGB(255, 214, 150) else COLD, 26)
				if i < 1 then
					k:block("tile", side * 26.2, y + 12, z + i * 16 + 8, 0.5, 7, 9, { solid = false })
					for w = 0, 2 do k:block("shell", side * 25.8, y + 6.6 + w * 2.2, z + i * 16 + 8, 0.4, 0.7, 7 - w, { solid = false, color = Color3.fromRGB(110, 190, 214), tilt = (w % 2) * 8 - 4 }) end
				end
			end
		end
		k:block("slate", 0, high + 3, z, 78, 3, 54, { solid = false }); for i = -1, 1 do k:block("marble", 0, high - 1, z + i * 16, 62, 2.6, 3, { solid = false }) end
		if n < 4 then k:block("slate", 0, high + 3, s.z, 78, 3, 70, { solid = false }) end
	end
	-- Out at the top: the last hall opens on the evening over the bay.
	local last = ways[#ways].hall
	k:gate("marble", 0, last.z - 26, 20, 20, 0, last.y); k:wall(0, last.y + 30, last.z - 25, 60, 34, 2)
	k:block("glow", 0, last.y + 21, last.z - 34, 26, 24, 1, { solid = false, color = Color3.fromRGB(190, 226, 240), clear = 0.2 })
	-- At the bottom: the flooded floor the climb starts above, and a wrecked raft.
	for _, w in ways do k:block("hush", 0, 1.8, w.shaft.z, 64, 2, 64, { solid = false, color = Color3.fromRGB(26, 62, 84) }) end
	k:block("wood", -10, 6, 4, 9, 0.8, 6, { turn = 24, tilt = 8, solid = false }); k:block("wood", 6, 5.4, -8, 7, 0.8, 5, { turn = -40, roll = 9, solid = false })
end
