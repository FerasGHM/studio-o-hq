--!strict
-- A frozen mountain lake under a waterfall that froze in mid-air. Two holes near the shore are still open water.
local ICE, DEEP = Color3.fromRGB(176, 216, 236), Color3.fromRGB(120, 178, 214)
return function(k: any, chapter: any)
	k:court("snow", 130)
	-- The ice, laid over the floor in strips so the holes stay open.
	local z = 1
	while z <= 30 do
		local function open(row: number): boolean
			for x = 1, 30 do if chapter.ground(x, row) == "Pool" then return true end end
			return false
		end
		if open(z) then
			local from = 1
			for x = 1, 31 do
				if x == 31 or chapter.ground(x, z) == "Pool" then
					if x > from then k:block("ice", ((from + x - 1) / 2 + 0.5 - 15.5) * 4 - 0, 0.12, (z - 15.5) * 4, (x - from) * 4, 0.2, 4, { solid = false, clear = 0.08, color = ICE, shade = false }) end
					from = x + 1
				end
			end
			z += 1
		else
			local last = z
			while last < 30 and not open(last + 1) do last += 1 end
			k:block("ice", 0, 0.12, ((z + last) / 2 - 15.5) * 4, 120, 0.2, (last - z + 1) * 4, { solid = false, clear = 0.08, color = ICE, shade = false })
			z = last + 1
		end
	end
	-- Old cracks and blown snow on it.
	for i = 0, 25 do
		local a, r = i * 2.399, 8 + math.sqrt(i / 25) * 44
		k:block("ice", math.sin(a) * r, 0.16, math.cos(a) * r, 7 + (i * 5) % 9, 0.1, 0.22, { turn = i * 53, solid = false, clear = 0, color = DEEP, shade = false })
		if i % 2 == 0 then k:pillar("snow", math.sin(a + 1) * r, 0.02, math.cos(a + 1) * r, 5 + (i * 3) % 6, 0.18, { solid = false, shade = false }) end
	end
	-- Slabs of ice pushed up along the shore, and drifts behind them.
	k:around(38, 63, function(x, zz, turn, i)
		local h = 2.5 + (i * 7) % 5
		k:block("ice", x, h, zz, 9, h + 3, 2.4, { turn = turn + (i * 17) % 23 - 11, tilt = (i * 11) % 17 - 8, roll = (i * 5) % 21 - 10, color = if i % 2 == 0 then ICE else DEEP })
	end)
	k:around(24, 74, function(x, zz, _, i) k:ball("snow", x, -6 - i % 3, zz, 20 + (i * 5) % 6, { solid = false }) end, 7)
	-- The frozen fall between two cliffs.
	for _, s in { -1, 1 } do
		for i = 0, 4 do k:block("slate", s * (34 + i * 9), 52 - i * 6 + (i * 5) % 4, -96 + i * 3, 16, 62, 26, { turn = s * i * 9, roll = s * 3 }) end
		for i = 0, 4 do k:block("snow", s * (34 + i * 9), 54 - i * 6 + (i * 5) % 4, -96 + i * 3, 17, 2.4, 27, { turn = s * i * 9, roll = s * 3, solid = false }) end
	end
	k:block("slate", 0, 46, -106, 54, 54, 14)
	for i = -6, 6 do
		local h = 42 + (i * i * 7) % 9
		k:pillar("ice", i * 3.9, 48 - h, -96 + (i * i) % 4, 5.4, h, { solid = false, color = if i % 2 == 0 then ICE else Color3.fromRGB(206, 234, 246), clear = 0.05 })
		k:block("ice", i * 3.9, 8 + (i * i) % 5, -90 + (i * 3) % 3, 4, 10, 4, { turn = 45, tilt = 12, solid = false, color = DEEP })
	end
	k:block("snow", 0, 50, -98, 54, 4, 18, { solid = false })
	-- Snowy pines.
	k:around(30, 96, function(x, zz, _, i)
		if zz < -58 and math.abs(x) < 74 then return end
		local f = 0.84 + (i * 7) % 9 * 0.05
		x, zz = x * f, zz * f
		local h = 1 + (i * 3) % 4 * 0.16
		k:pillar("dark", x, 0, zz, 2, 5 * h)
		for n = 0, 3 do
			local w = (12 - n * 2.7) * h
			k:block("grass", x, (8 + n * 4.4) * h, zz, w, 3.6 * h, w, { turn = i * 31 + n * 45, solid = false, color = Color3.fromRGB(46, 86, 82) })
			k:block("snow", x, (8.7 + n * 4.4) * h, zz, w * 0.8, 0.8, w * 0.8, { turn = i * 31 + n * 45, solid = false })
		end
	end)
	-- Two shed antlers stand as a gate opposite the fall.
	for _, s in { -1, 1 } do
		local x, y = s * 12, 0
		for n = 0, 4 do
			local lean = 8 + n * 9
			k:block("skin", x, y + 7, 72, 2.4 - n * 0.3, 8.4, 2.4 - n * 0.3, { roll = -s * lean, color = Color3.fromRGB(206, 214, 214) })
			if n > 0 then k:block("skin", x - s * 3, y + 6, 72, 1.1, 7, 1.1, { roll = s * 48, solid = false, color = Color3.fromRGB(206, 214, 214) }) end
			x += s * math.sin(math.rad(lean)) * 6.6
			y += math.cos(math.rad(lean)) * 6.6
		end
	end
	k:around(9, 230, function(x, zz, _, i) k:peak("slate", x, -10, zz, 120, 100 + (i * 43) % 70, "snow") end, 20)
	k:around(4, 58.4, function(x, zz) k:lamp(x, 4, zz, Color3.fromRGB(150, 226, 255), 26) end, 45)
end
