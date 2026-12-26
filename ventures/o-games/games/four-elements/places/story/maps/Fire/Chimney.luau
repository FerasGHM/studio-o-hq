--!strict
-- The throat of the volcano: walls all round, a lake of lava at the bottom, a circle of sky at the top.
return function(k: any, chapter: any)
	local lo, hi, lx, hx, lz, hz = math.huge, 0, math.huge, -math.huge, math.huge, -math.huge
	for _, s in chapter.solids do lo, hi, lx, hx, lz, hz = math.min(lo, s.y), math.max(hi, s.y), math.min(lx, s.x), math.max(hx, s.x), math.min(lz, s.z), math.max(hz, s.z) end
	local cx, cz = (lx + hx) / 2, (lz + hz) / 2
	local r = math.max(hx - lx, hz - lz) / 2 + 46
	k:pillar("lava", cx, 8, cz, r * 2 + 40, 4, { solid = false })
	k:lamp(cx, 14, cz, Color3.fromRGB(255, 120, 50), 60)
	-- The wall, in courses that lean and twist a little.
	local rows = math.ceil((hi - 4) / 34)
	for row = 0, rows do
		k:around(16, r + row % 2 * 5, function(x, z, turn, i)
			local y = 40 + row * 34
			k:block(if (i + row) % 3 == 0 then "rock" else "basalt", cx + x, y, cz + z, r * 0.46, 40, 16, { turn = turn + (i * 7 + row * 5) % 13 - 6, tilt = (i * 11 + row * 3) % 11 - 5, solid = false })
			if (i * 5 + row * 3) % 8 == 0 then k:block("lava", cx + x * 0.9, y - 4, cz + z * 0.9, 2, 30, 1.4, { turn = turn, roll = (i * 17) % 40 - 20, solid = false }) end
		end, row * 9)
	end
	-- The crater's edge and the sky.
	k:around(15, r + 8, function(x, z, turn, i) k:block("basalt", cx + x, hi + 18 + i * 13 % 17, cz + z, r * 0.5, 40, 22, { turn = turn, tilt = -14, roll = i * 7 % 15 - 7, solid = false }) end)
	-- What holds the ledges: brackets toward the nearest wall; chains for what hangs.
	for i, s in chapter.solids do
		if s.w < 2 or s.d < 2 then continue end
		if s.move then
			for _, a in { -1, 1 } do for _, b in { -1, 1 } do k:block("iron", s.x + (s.move.x or 0) / 2 + a * 3.4, s.y + 44, s.z + (s.move.z or 0) / 2 + b * 3.4, 0.4, 34, 0.4, { solid = false }) end end
			continue
		end
		local dx, dz = s.x - cx, s.z - cz
		local out = if math.abs(dx) > math.abs(dz) then { math.sign(dx), 0 } else { 0, math.sign(dz) }
		k:block("rock", s.x + out[1] * 3, s.y - (s.h or 3), s.z + out[2] * 3, s.w * 0.8, 5, s.d * 0.8, { turn = i * 19 % 20 - 10, solid = false })
		if not s.crumble then k:block("dark", s.x + out[1] * (s.w / 2 + 14), s.y - 5, s.z + out[2] * (s.d / 2 + 14), if out[1] ~= 0 then 40 else 2, 2, if out[1] ~= 0 then 2 else 40, { solid = false, roll = out[1] * -12, tilt = out[2] * 12 }) end
	end
	-- Updrafts: a glowing grate and thin rising streaks.
	for _, st in chapter.steps do
		for _, l in st.lifts or {} do
			k:pillar("ember", l.x, l.from, l.z, 7, 0.16, { solid = false })
			k:pillar("glass", l.x, l.from, l.z, 7.6, l.to - l.from, { solid = false, clear = 0.86, color = Color3.fromRGB(255, 220, 180) })
			for i = 0, 5 do k:block("glow", l.x + math.sin(i) * 2.8, l.from + 4 + i * (l.to - l.from) / 7, l.z + math.cos(i) * 2.8, 0.25, 5, 0.25, { solid = false, clear = 0.4 }) end
		end
		for _, p in st.spots or {} do for _, e in { -1, 1 } do k:block("dark", p.x + e * (p.r - 1), p.y + 4, p.z - p.r + 1, 0.5, 4, 0.5, { solid = false }); k:lamp(p.x + e * (p.r - 1), p.y + 4, p.z - p.r + 1) end end
	end
end
