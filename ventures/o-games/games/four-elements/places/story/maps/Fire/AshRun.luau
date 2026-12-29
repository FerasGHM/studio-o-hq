--!strict
-- The burning terraces below Emberhold: grain, a barn, vineyards, then the roofs under the temple door.
-- Everything is placed along the chapter's own course.
local BURNT, SOIL, STUBBLE = Color3.fromRGB(70, 50, 40), Color3.fromRGB(92, 62, 46), Color3.fromRGB(196, 146, 70)
return function(k: any, chapter: any)
	local solids, sc = chapter.solids, chapter.scene
	-- What holds each slab up.
	for i, s in solids do
		if s.w < 2 or s.d < 2 then continue end
		local h = s.h or 3
		if s.move then -- hangs from a rail
			local m = s.move
			for _, e in { -1, 1 } do k:block("dark", s.x + (m.x or 0) / 2 + (if m.z then e * 6 else 0), s.y + 17, s.z + (m.z or 0) / 2 + (if m.z then 0 else e * 6), if m.z then 1 else math.abs(m.x or 0) + 14, 1, if m.z then math.abs(m.z) + 14 else 1, { solid = false }) end
			continue
		end
		if s.look == "dark" or s.look == "wood" or s.look == "roof" then
			for _, a in { -1, 1 } do for _, b in { -1, 1 } do k:block("dark", s.x + a * (s.w / 2 - 1), s.y - h, s.z + b * (s.d / 2 - 1), 1.2, 20, 1.2, { solid = false }) end end
			if s.look == "roof" then k:block("roof", s.x, s.y - 0.6, s.z, s.w + 2, 1, s.d + 2, { solid = false }) end
		else
			k:block("basalt", s.x, s.y - h, s.z, s.w - 1.5, 20, s.d - 1.5, { solid = false })
			k:block("rock", s.x, s.y - h - 5, s.z, s.w + 2, 15, s.d + 2, { turn = i * 17 % 9 - 4, solid = false })
		end
	end
	-- The terraces: burning fields a little below the way, each higher than the last.
	local last = nil
	for _, st in chapter.steps do
		if not st.route then continue end
		for n = 1, #st.route do
			local p = st.route[n]
			if last and (p.x - last.x) ^ 2 + (p.z - last.z) ^ 2 < 62 ^ 2 then continue end
			last = p
			local y = p.y - 15
			k:block("sand", p.x, y, p.z, 170, 12, 86, { color = SOIL, solid = false })
			k:block("rock", p.x, y - 2, p.z + 42, 176, 14, 6, { solid = false }) -- the terrace wall
			for r = -7, 7 do
				if r % 2 ~= 0 then
					k:block("grass", p.x + r * 11, y + 2.4, p.z, 3.4, 2.4, 78, { color = if (r + n) % 3 == 0 then BURNT else STUBBLE, solid = false })
				else k:block("ember", p.x + r * 11, y + 0.5, p.z + (r * 13) % 30 - 15, 2.4, 0.6, 38, { solid = false }) end
			end
			for e = -1, 1, 2 do
				k:fire(p.x + e * 26, y + 1, p.z + e * 14, 9)
				k:fire(p.x - e * 52, y + 1, p.z + e * 22, 13)
				-- a burnt tree
				local tx, tz = p.x + e * 38, p.z - e * 20
				k:block("dark", tx, y + 17, tz, 2, 18, 2, { roll = e * 6, solid = false, color = BURNT })
				k:block("dark", tx + e * 3, y + 17, tz, 1.1, 9, 1.1, { roll = e * -38, solid = false, color = BURNT })
				k:block("dark", tx - e * 2, y + 14, tz + 1, 0.9, 7, 0.9, { roll = e * 42, tilt = 18, solid = false, color = BURNT })
			end
		end
	end
	-- Lanterns on the safe stones.
	for _, st in chapter.steps do
		for _, p in st.spots or {} do
			for _, e in { -1, 1 } do
				local x, z = p.x + e * (p.r - 0.8), p.z + (p.r - 0.8)
				k:block("dark", x, p.y + 5, z, 0.5, 5, 0.5, { solid = false })
				k:lamp(x, p.y + 5, z)
			end
		end
	end
	-- The barn's frame, over the middle of its stretch.
	for n, p in chapter.steps[3].route do
		if n % 3 ~= 0 or p.y > 71 then continue end
		for _, e in { -1, 1 } do k:block("dark", p.x + e * 18, p.y + 26, p.z, 2, 44, 2, { solid = false }); k:block("dark", p.x + e * 9.5, p.y + 33, p.z, 22, 1.6, 1.8, { roll = e * -34, solid = false }) end
		k:block("dark", p.x, p.y + 25, p.z, 38, 1.6, 1.8, { solid = false })
		k:block("roof", p.x + (if n % 2 == 0 then 12 else -12), p.y + 32, p.z + 4, 17, 0.8, 12, { roll = if n % 2 == 0 then -34 else 34, solid = false, color = Color3.fromRGB(104, 46, 38) })
		if n % 2 == 0 then k:fire(p.x + 17, p.y + 24, p.z, 6) end
	end
	-- Iron grates where the vents blow.
	for _, list in sc.vents do
		for _, v in list do k:block("iron", v.x + v.fx * 7, v.y + 0.12, v.z + v.fz * 7, if v.fx == 0 then 4.4 else 12.4, 0.3, if v.fx == 0 then 12.4 else 4.4, { solid = false }) end
	end
	-- The gate of the court, and the temple door at the top.
	local c, d = sc.court, sc.door
	k:gate("cloth", c.x, c.z - 22, 20, 17, 0, c.y)
	for _, e in { -1, 1 } do
		k:block("basalt", c.x + e * 18, c.y + 7, c.z - 23.4, 12, 7, 1.6)
		for n = 0, 3 do k:pillar("stone", d.x + e * 15, d.y, d.z + 12 - n * 9, 2.4, 13); k:block("cloth", d.x + e * 13.6, d.y + 11, d.z + 12 - n * 9, 0.3, 7, 3, { solid = false }) end
		k:pillar("basalt", d.x + e * 11, d.y, d.z - 15, 3, 3); k:fire(d.x + e * 11, d.y + 3, d.z - 15, 3)
	end
	local tz = d.z - 40
	k:block("basalt", d.x, d.y + 30, tz, 92, 44, 38)
	k:block("dark", d.x, d.y + 16, tz + 19, 18, 16, 2) -- the door
	k:block("gold", d.x, d.y + 17.5, tz + 19.4, 21, 1.6, 2.6)
	for _, e in { -1, 1 } do k:block("gold", d.x + e * 9.8, d.y + 16, tz + 19.4, 1.6, 16, 2.6); k:block("glow", d.x + e * 26, d.y + 19, tz + 19.2, 8, 9, 0.6, { solid = false, color = Color3.fromRGB(84, 62, 58) }) end
	for i = 0, 5 do k:block("roof", d.x, d.y + 34 + i * 5, tz, 112 - i * 17, 3.4, 58 - i * 8, { solid = false }) ; k:block("dark", d.x, d.y + 31.4 + i * 5, tz, 88 - i * 15, 2.6, 40 - i * 6, { solid = false }) end
	k:ball("gold", d.x, d.y + 61, tz, 6, { solid = false })
	-- The mountain.
	k:peak("basalt", d.x - 40, 20, d.z - 300, 460, 380, "basalt")
	for i = 0, 4 do k:block("lava", d.x - 70 + i * 24, 250 - i * 22, d.z - 176 + i * 9, 9, 120, 5, { tilt = -28, roll = i * 9 - 20, solid = false }) end
	for i, a in { { -330, -200 }, { 300, -150 }, { -420, -560 }, { 260, -520 }, { 300, -860 }, { -390, -900 } } do k:peak("rock", a[1], -30, a[2], 190 + i * 13, 150 + i * 23) end
end
