--!strict
-- 9 The Storm Eye: one floating platform in the middle of the storm. The platform is the chapter's solids;
-- here is all that goes round it.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, _chapter: any)
	local DARK, LIGHT = Color3.fromRGB(78, 80, 108), Color3.fromRGB(172, 178, 206)
	-- The funnel: slow rings of cloud, wide above, narrow and dark below.
	for ring = 0, 6 do
		k:around(16, 84 + ring * 17, function(x, z, turn, i)
			local n = S.noise(i, ring + 20)
			k:block("cloud", x, -10 + ring * 30 + i * 1.9 + n * 6, z, 40 + ring * 7, 26, 12 + n * 8, { solid = false, turn = turn + 16, roll = 9, color = DARK:Lerp(LIGHT, ring / 6 * 0.75 + n * 0.25), shade = false })
		end, ring * 17)
	end
	for ring = 0, 2 do k:around(14, 60 - ring * 22, function(x, z, turn, i) k:block("cloud", x, -26 - ring * 13 + S.noise(i, ring) * 7, z, 34, 9, 22, { solid = false, turn = turn + 20, roll = 8, color = DARK:Lerp(LIGHT, 0.12 + S.noise(ring, i) * 0.16), shade = false }) end, ring * 20) end
	-- Light in the seams.
	k:around(12, 80, function(x, z, turn, i) k:block("storm", x, 26 + S.noise(i, 3) * 80, z, 24, 0.7, 0.7, { solid = false, turn = turn + 16, roll = 9, shade = false }) end, 7)
	for i = 0, 4 do -- bolts frozen between the clouds
		local a = i * 1.26 + 0.4
		local x, z = math.sin(a) * 92, math.cos(a) * 92
		for n = 0, 4 do k:block("storm", x + (n % 2) * 5, 108 - n * 15, z, 0.9, 17, 0.9, { solid = false, roll = if n % 2 == 0 then 20 else -20, turn = math.deg(a), shade = false }) end
	end
	-- What the storm has carried off: pieces of the roost, mill sails, trees, kites.
	k:around(30, 62, function(x, z, turn, i)
		local n, y = S.noise(i, 8), 16 + S.noise(i, 5) * 76
		local f = 0.95 + n * 0.4
		k:block(({ "tile", "marble", "wood", "rock", "gold" })[i % 5 + 1], x * f, y, z * f, 2.5 + n * 6, 1.6 + n * 3, 2.5 + n * 4, { solid = false, turn = turn + i * 13, tilt = n * 80, roll = i * 27, shade = false })
	end)
	for i = 1, 6 do
		local a = i * 1.05
		if i % 2 == 0 then S.kite(k, math.sin(a) * 74, 54 + i * 7, math.cos(a) * 74, 9, i, math.deg(a)) else S.isle(k, math.sin(a) * 96, 34 + i * 5, math.cos(a) * 96, 26) end
	end
	-- Four broken pillars of the old roost stand on rocks of their own beside the corners.
	for i, c in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		local x, z = c[1] * 52, c[2] * 52
		S.isle(k, x, 40, z, 17); k:pillar("marble", x, 40, z, 6, 16 + i * 4); k:block("gold", x, 41, z, 8, 1, 8, { solid = false, turn = 45 })
		k:block("tile", x, 42 + 16 + i * 4, z, 9, 1.8, 9, { solid = false, roll = i * 7 - 14, tilt = 8 })
	end
end
