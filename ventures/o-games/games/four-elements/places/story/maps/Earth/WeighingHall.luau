--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 6. The Weighing Hall: three rooms of a great stone hall, open to the light at the top, and the old balance.
return function(k: any, chapter: any)
	local s = Scene.new(k, Color3)
	k:court("slate", 76, 57)
	local warm, cool = Color3.fromRGB(178, 154, 120), Color3.fromRGB(150, 126, 98)
	-- The outer walls, with half columns and tall windows of amber.
	for _, side in { -1, 1 } do
		for i = -3, 3 do
			k:block("stone", side * 62, 38, i * 17, 6, 40, 17, { color = if i % 2 == 0 then warm else cool })
			if i % 2 == 0 then
				s:column(side * 58.4, 0, i * 17, 3.4, 34)
			else
				k:block("glow", side * 58.7, 27, i * 17, 0.6, 13, 5, { solid = false, color = Color3.fromRGB(255, 190, 104), clear = 0.15 })
				k:block("gold", side * 58.8, 28.4, i * 17, 1, 1, 7, { solid = false })
				k:lamp(side * 55.6, 11, i * 17, Color3.fromRGB(255, 196, 120), 26)
			end
		end
		k:block("gold", side * 58.8, 35.4, 0, 1, 1.2, 118, { solid = false })
		k:block("stone", side * 60, 40, 0, 12, 3, 122, { solid = false })
		k:block("stone", 0, 38, side * 62, 118, 40, 6, { color = cool })
		k:block("gold", 0, 35.4, side * 58.8, 116, 1.2, 1, { solid = false })
	end
	-- Bands on the walls between the rooms, and a frame round each door with its number of weights.
	for i, z in { 20, -20, -57.5 } do
		for _, side in { -1, 1 } do
			k:block("stone", side * 8.4, 17.6, z, 2.6, 17.6, 3.6, { solid = false, color = warm })
			if i < 3 then
				k:block("gold", side * 34, 15.2, z, 50, 0.8, 2.6, { solid = false })
				k:block("slate", side * 34, 1.6, z, 50, 1.6, 2.8, { solid = false })
			end
		end
		k:block("stone", 0, 20.6, z, 21, 3.4, 4, { solid = false, color = warm })
		for n = 1, i do k:ball("gold", (n - (i + 1) / 2) * 3.4, 17.8, z + 2, 2, { solid = false }) end
	end
	-- Which scale wants which boulder: a golden round of the boulder's own size on the floor beside it.
	for _, d in chapter.devices do
		if (d.y or 0) < 0 then continue end -- comes up later
		if d.kind == "scale" then
			local r = if d.weight == "big" then 3.2 else 2.2
			local z = d.z + (if d.z > 0 or d.id == "scale4" then -1 else 1) * 7.6
			if d.id == "scale3" then z = d.z - 7.6 end
			k:pillar("gold", d.x, -0.42, z, r * 2 + 0.7, 0.5, { solid = false })
			k:pillar("slate", d.x, -0.38, z, r * 2 - 0.2, 0.5, { solid = false })
			k:ball("rock", d.x, 0.1 - r * 1.5, z, r * 2, { solid = false })
		elseif d.kind == "ball" then
			k:pillar("slate", d.x, -0.42, d.z, d.radius * 2 + 2.4, 0.5, { solid = false, color = Color3.fromRGB(92, 86, 84) })
		end
	end
	-- The rail of the swinging pan, and rings where the great scales come up.
	k:block("slate", 24, 0.12, 32, 40, 0.3, 1.4, { solid = false })
	for _, side in { -1, 1 } do k:block("gold", 24 + side * 20.5, 1, 32, 1.4, 1, 3, { solid = false }) end
	for _, p in { { 18, -9 }, { -39, -40 }, { 44, -40 } } do k:pillar("gold", p[1], -0.44, p[2], 12, 0.5, { solid = false }); k:pillar("slate", p[1], -0.41, p[2], 10.8, 0.5, { solid = false }) end
	-- The great balance over the far wall, and the one who weighs.
	s:face(0, 40, -66, 30, 0, true)
	k:block("gold", 0, 44, -58, 84, 1.8, 2, { solid = false })
	for _, side in { -1, 1 } do
		for n = -1, 1, 2 do k:block("iron", side * 38 + n * 3, 44, -58, 0.4, 13, 0.4, { roll = n * 14, solid = false }) end
		k:pillar("gold", side * 38, 30, -58, 12, 1.4, { solid = false })
		k:ball("rock", side * 38, 31, -58, if side > 0 then 8 else 6, { solid = false })
	end
	-- Beams across the top, and rock above them.
	for i = -1, 1 do k:block("dark", 0, 44, i * 34 + 6, 128, 3, 3.4, { solid = false }) end
	s.dim = 0.7
	for _, side in { -1, 1 } do for i = -1, 1 do s:cliff(side * 92, -6, i * 54, 44, 78 + i * 9, 56, 0, 0.05, false) end end
	s:cliff(0, -6, -96, 150, 84, 40, 0, 0.05, false)
	for i, p in { { -52, 54 }, { 52, 26 }, { 53, -16 }, { -53, 14 }, { 53, -54 }, { -53, -55 } } do s:amber(p[1], -0.4, p[2], 1.6 + i % 2 * 0.5) end
end
