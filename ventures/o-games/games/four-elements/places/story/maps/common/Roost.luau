--!strict
-- The Guardian's roost above the player's own temple, with the colour gone: the last chapter. The four
-- standing stones carry the elements; the screens light one each time a colour returns.
local HUES = { Fire = Color3.fromRGB(255, 124, 48), Water = Color3.fromRGB(80, 180, 255), Earth = Color3.fromRGB(150, 200, 80), Air = Color3.fromRGB(232, 246, 255) }
return function(k: any, _chapter: any)
	k:court("grey", 72, 56)
	-- A broken rim, then nothing but cloud.
	k:around(20, 68, function(x, z, turn, i)
		local h = 3 + (i * 5) % 7
		k:block("grey", x, h, z, 19, h + 6, 6, { turn = turn + (i * 11) % 9 - 4, roll = (i * 17) % 11 - 5 })
	end)
	local n = 0
	for e, c in HUES do
		n += 1
		local a = math.rad(n * 90 - 45)
		local x, z = math.sin(a) * 62, math.cos(a) * 62
		k:block("hush", x, 26, z, 9, 26, 5, { turn = math.deg(a), roll = 3 })
		k:block("hush", x, 29, z, 11, 3, 6.5, { turn = math.deg(a), roll = 3 })
		local mark = k:block("glow", x - math.sin(a) * 2.8, 19, z - math.cos(a) * 2.8, 4, 8, 0.6, { turn = math.deg(a), color = Color3.fromRGB(96, 98, 106), solid = false })
		mark.Name = "Stone" .. e
		mark:SetAttribute("Hue", c)
	end
	-- The nest: great ribs leaning over the edge.
	k:around(12, 76, function(x, z, turn, i)
		if i % 3 == 0 then return end
		k:block("dark", x, 34, z, 3, 44, 4, { turn = turn, tilt = -18, solid = false, color = Color3.fromRGB(86, 86, 92) })
	end)
	-- Peaks in the cloud below.
	k:around(9, 210, function(x, z, _, i) k:peak("grey", x, -130, z, 100, 130 + (i * 43) % 70) end, 20)
	k:around(16, 120, function(x, z, _, i) k:ball("cloud", x, -44 - (i * 7) % 14, z, 60, { solid = false, clear = 0.35, color = Color3.fromRGB(150, 152, 160) }) end, 10)
end
