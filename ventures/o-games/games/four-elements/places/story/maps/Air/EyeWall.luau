--!strict
-- 5 Eye Wall: a bare round shelf with the wall of the storm turning about it.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, _chapter: any)
	k:court("slate", 74, 57)
	local DARK, MID = Color3.fromRGB(104, 110, 132), Color3.fromRGB(150, 158, 180)
	-- The wall: rings of cloud leaning inward, darker below, with light in the seams.
	for ring = 0, 5 do
		k:around(18, 104 + ring * 9 + (ring % 2) * 6, function(x, z, turn, i)
			local n = S.noise(i, ring)
			k:block("cloud", x, -6 + ring * 27 + n * 12, z, 46, 30, 14 + n * 8, { solid = false, turn = turn + 14, roll = 7 + n * 8, color = DARK:Lerp(MID, ring / 5 * 0.7 + n * 0.3), shade = false })
		end, ring * 13)
	end
	k:around(9, 97, function(x, z, turn, i) k:block("storm", x, 30 + S.noise(i, 9) * 60, z, 26, 0.8, 0.8, { solid = false, turn = turn + 14, roll = 12, shade = false }) end, 9)
	-- Broken pillars around the shelf, bent the way the wind turns; torn streamers on them.
	k:around(12, 65, function(x, z, turn, i)
		local h = 9 + S.noise(i, 2) * 14
		k:pillar("marble", x, 0, z, 5, h)
		k:block("marble", x, h + 1.4, z, 6.6, 1.4, 6.6, { turn = turn, roll = (S.noise(i, 5) - 0.5) * 24, solid = false })
		if i % 2 == 0 then S.streamer(k, x * 0.97, h + 1, z * 0.97, 7, i / 2 + 1, turn + 180) end
	end)
	-- Rocks and pieces of roof carried round by the storm.
	k:around(26, 84, function(x, z, turn, i)
		local n, y = S.noise(i, 4), 12 + S.noise(i, 6) * 70
		k:block(if i % 4 == 0 then "tile" elseif i % 4 == 1 then "wood" else "rock", x * (0.95 + n * 0.15), y, z * (0.95 + n * 0.15), 3 + n * 6, 2 + n * 4, 3 + n * 4, { solid = false, turn = turn, tilt = n * 90, roll = i * 31, shade = false })
	end)
	-- A compass in the floor: the wind walks around it.
	for i = 0, 11 do
		local a = i * math.pi / 6
		k:block(if i % 3 == 0 then "gold" else "tile", math.sin(a) * 31, 0.12, math.cos(a) * 31, 1.6, 0.24, if i % 3 == 0 then 6 else 3.4, { solid = false, turn = math.deg(a) })
	end
	k:block("gold", 0, 0.14, 0, 7, 0.2, 7, { solid = false, turn = 45 }); k:block("tile", 0, 0.12, 0, 7, 0.2, 7, { solid = false })
	S.under(k, 0, -5, 0, 148, 148, 1, 70)
end
