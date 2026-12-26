--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 8. The Colossus's arm: the giant sleeps with one hand on the plain and its head in the clouds. The ledges are
-- what the years have broken loose of its stone skin; on both sides runs the arm itself.
return function(k: any, chapter: any)
	local s = Scene.new(k, Color3)
	local skin, deep = Color3.fromRGB(150, 128, 104), Color3.fromRGB(112, 92, 76)
	local solids = chapter.solids
	-- The plates of the arm, left and right of the way, as wide apart as that part of the arm is thick.
	local list = {}
	for _, c in solids do if (c.h or 4) < 4.5 and c.look ~= "stone" then table.insert(list, c) end end
	local shoulder = nil
	for _, c in list do if c.w > 50 then shoulder = c end end
	local last = 1e9
	for i, c in list do
		if c.z > 60 or c.z < shoulder.z + 6 or last - c.z < 17 then continue end
		last = c.z
		local n = math.floor(-c.z / 18)
		local half = 21 + math.clamp((60 - c.z) / 60, 0, 9) + (if c.z < -400 and c.z > -650 then 7 else 0)
		for _, side in { -1, 1 } do
			k:block("rock", c.x + side * (half + 10), c.y + 3 + math.sin(n * 1.7 + side) * 3, c.z, 24, 26, 21, { turn = math.sin(n + side) * 7, roll = side * 14, tilt = 9, solid = false, color = if (n + side) % 3 == 0 then deep else skin })
			k:block("rock", c.x + side * (half + 6), c.y - 18, c.z, 22, 26, 20, { roll = side * -22, tilt = 9, solid = false, color = deep })
			if n % 5 == 0 then k:block("crystal", c.x + side * (half - 1.4), c.y + 2, c.z, 0.8, 14, 1.6, { roll = side * 14, tilt = 30, solid = false, color = Color3.fromRGB(255, 184, 84) }) end
			if n % 7 == 2 then s:bush(c.x + side * (half + 6), c.y + 4, c.z, 5) end
		end
		if n % 4 == 1 then k:block("dark", c.x, c.y - 26, c.z, half * 2, 5, 7, { solid = false, tilt = 9, color = Color3.fromRGB(82, 66, 56) }) end
		-- Bracelets of gold: at the wrist, below the elbow, on the upper arm.
	end
	local function ring(c: any, half: number)
		for _, side in { -1, 1 } do
			k:block("gold", c.x + side * (half + 11), c.y + 6, c.z, 27, 30, 7, { roll = side * 14, solid = false })
			k:block("crystal", c.x + side * (half - 1), c.y + 8, c.z, 1.4, 6, 4, { roll = side * 14, solid = false, color = Color3.fromRGB(255, 190, 90) })
		end
	end
	for _, z in { -60, -385, -700 } do
		for _, c in list do if math.abs(c.z - z) < 8 then ring(c, 22 + math.clamp((60 - z) / 60, 0, 9)); break end end
	end
	-- The hand: a palm like a hill, five fingers curling up round the start.
	k:block("rock", 0, 14, 118, 74, 18, 100, { solid = false, color = skin, tilt = 4 })
	for i = -2, 2 do
		local x = i * 21
		local z = 176 - math.abs(i) * 11
		k:block("rock", x, 24, z, 15, 20, 34, { turn = i * -5, solid = false, color = if i % 2 == 0 then skin else deep })
		k:block("rock", x * 1.05, 44, z + 17, 13.5, 30, 14, { turn = i * -5, tilt = -14, solid = false, color = skin })
		k:block("rock", x * 1.02, 60, z + 13, 12, 20, 12, { turn = i * -5, tilt = 24, solid = false, color = deep })
		k:block("rock", x * 1.02, 63, z + 8, 9, 9, 3, { turn = i * -5, tilt = 32, solid = false, color = Color3.fromRGB(196, 178, 148) })
	end
	-- The shoulder and the neck; the head waits above.
	k:block("rock", shoulder.x, shoulder.y - 4.2, shoulder.z, 92, 34, 78, { solid = false, color = deep })
	k:block("rock", shoulder.x - 74, shoulder.y + 14, shoulder.z - 30, 80, 60, 120, { roll = 10, solid = false, color = skin })
	k:block("rock", shoulder.x + 60, shoulder.y + 4, shoulder.z - 10, 46, 50, 80, { roll = -12, solid = false, color = skin })
	local top = list[#list]
	-- The neck stands behind the spiral.
	local nx, nz = shoulder.x - 4, top.z + 18
	for i = 0, 5 do k:pillar("rock", nx, shoulder.y - 6 + i * 26, nz, 17 - i % 2 * 1.6, 26.4, { solid = false, color = if i % 2 == 0 then skin else deep }) end
	-- The chest between shoulder and neck: the chain hangs across it. Then the far shoulder.
	local base = shoulder.z - 60
	local long = base - nz
	for i = 0, 3 do
		local z = base - long * (i + 0.5) / 4
		for _, side in { -1, 1 } do k:block("rock", nx + side * 42 + i * 3, shoulder.y - 12 + i * 5 - (i % 2) * 3, z, 88, 110, long / 4 + 14, { roll = side * -7, turn = i * 3 - 4, solid = false, color = if (i + side) % 4 == 1 then deep else skin }) end
	end
	k:block("rock", nx, shoulder.y + 12, nz, 74, 80, 60, { turn = 12, solid = false, color = deep })
	k:block("rock", nx - 20, shoulder.y + 18, nz - 70, 170, 120, 90, { turn = 8, roll = 4, solid = false, color = skin })
	for _, side in { -1, 1 } do k:block("gold", nx + side * 40, shoulder.y + 2, base - long * 0.8, 70, 6, 9, { roll = side * -7, solid = false }) end
	s:face(top.x, top.y + 8, top.z - 40, 62, 0, false)
	k:block("rock", top.x, top.y - 4.2, top.z - 24, 74, 20, 46, { solid = false, color = deep })
	for _, side in { -1, 1 } do s:amber(top.x + side * 9, top.y, top.z - 5, 1.8, true) end
	-- Below: cloud, and tops of the land far down.
	for i = 0, 30 do k:pillar("cloud", math.sin(i * 2.4) * 150, -14 + (i * 7) % 12, 200 - i * 56, 110 + (i * 13) % 40, 7, { solid = false, clear = 0.15, shade = false }) end
	for i = 0, 11 do s:mesa((if i % 2 == 0 then -1 else 1) * (190 + (i * 41) % 60), -60, 150 - i * 140, 70, 130 + (i * 37) % 90 + i * 14, true) end
	-- Clouds that drift past higher up.
	for i = 0, 15 do k:pillar("cloud", (if i % 2 == 0 then -1 else 1) * (92 + (i * 17) % 40), 60 + i * 19, -60 - i * 86, 44 + (i * 11) % 22, 4, { solid = false, clear = 0.35, shade = false }) end
end
