--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 3. The Mine Cart: three rides down through the mountain, with halts of old timber between them.
local AMBER = Color3.fromRGB(255, 178, 88)
return function(k: any, chapter: any)
	local s = Scene.new(k, Color3)
	s.dim = 0.62
	local wall = Color3.fromRGB(92, 72, 62)
	-- The track: a bed and two rails under every piece of the way, on trestles, inside a cave of rock.
	for r, st in chapter.steps do
		if not st.ride then continue end
		local route = st.route
		for i = 2, #route do
			local a, b = route[i - 1], route[i]
			local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
			local long = math.sqrt(dx * dx + dy * dy + dz * dz)
			local yaw = math.asin(math.clamp(-dx / long, -1, 1))
			local turn, tilt = math.deg(yaw), math.deg(math.asin(math.clamp(dy / long / math.cos(yaw), -1, 1)))
			local x, y, z = (a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2
			local sx, sz = math.cos(yaw), -math.sin(yaw)
			k:block("dark", x, y - 0.6, z, 13, 0.8, long + 1.4, { turn = turn, tilt = tilt, solid = false, color = if i % 2 == 0 then Color3.fromRGB(96, 70, 50) else Color3.fromRGB(84, 60, 44) })
			for _, side in { -1, 1 } do k:block("iron", x + sx * 2.1 * side, y - 0.15, z + sz * 2.1 * side, 0.5, 0.5, long + 0.8, { turn = turn, tilt = tilt, solid = false }) end
			if i % 2 == 0 then
				local side = if i % 4 == 0 then 1 else -1
				-- A trestle, a rock face on one side and a hanging tooth of rock on the other.
				k:block("dark", x, y - 1.2, z, 11, 44, 2.4, { turn = turn, solid = false })
				k:block("rock", x + sx * 30 * side, y + 34 + (i * 7) % 18, z + sz * 30 * side, 20, 74, 46, { turn = turn + (i * 13) % 24 - 12, roll = side * 6, color = Color3.fromRGB(92 + i % 5 * 7, 70 + i % 5 * 5, 60), solid = false })
				k:block("rock", x - sx * 26 * side, y + 6 + (i * 5) % 12, z - sz * 26 * side, 16, 42, 34, { turn = turn - (i * 11) % 20, roll = side * -8, color = wall, solid = false })
				if i % 4 == 0 then k:block("rock", x + sx * 8, y + 48, z, 9, 24, 9, { turn = i * 31, tilt = 6, solid = false, color = wall }) end
				if i % 6 == 0 then s:amber(x - sx * 14 * side, y - 1, z - sz * 14 * side, 3 + r % 3, i % 12 == 0) end
			elseif i % 8 == 3 then
				-- Timber frames over the track.
				for _, side in { -1, 1 } do k:block("dark", x + sx * 9 * side, y + 14, z + sz * 9 * side, 1.6, 18, 1.6, { turn = turn, solid = false }) end
				k:block("dark", x, y + 15.4, z, 22, 1.8, 2, { turn = turn, solid = false })
				k:lamp(x + sx * 7, y + 11.5, z + sz * 7, AMBER, 24)
			end
		end
	end
	-- The four halts.
	for i, h in chapter.solids do
		local y, z = h.y, h.z
		for _, side in { -1, 1 } do
			k:wall(side * 26.5, y + 30, z, 1, 30, 60)
			s:cliff(side * 42, y - 30, z, 30, 72, 78, 0, 0)
			for n = -1, 1 do
				k:block("dark", side * 24.6, y + 15, z + n * 24, 1.8, 15, 1.8, { solid = false })
				k:block("dark", side * 22, y + 11.5, z + n * 24, 1.2, 7, 1.2, { roll = side * -45, solid = false })
			end
			k:lamp(side * 23, y + 10, z + 10, AMBER, 26); k:lamp(side * 23, y + 10, z - 16, AMBER, 26)
			k:block("dark", side * 25.4, y + 3.4, z, 0.6, 0.7, 58, { solid = false })
			s:amber(side * 29, y - 2, z + 22 - i * 4, 3.4)
			for n = 0, 1 do k:block("dark", side * 21, y + 3 - n * 0.4, z + 23 - n * 4, 3.6, 3 - n * 0.4, 3.6, { turn = 12 + n * 30, solid = false }) end
		end
		for n = -1, 1 do k:block("dark", 0, y + 17, z + n * 24, 52, 1.8, 2.2, { solid = false }) end
		k:block("dark", 0, y - 8, z, 46, 26, 52, { solid = false, color = Color3.fromRGB(58, 42, 34) })
		k:block("iron", 2.1, y + 0.2, z - 16, 0.5, 0.4, 28, { solid = false }); k:block("iron", -2.1, y + 0.2, z - 16, 0.5, 0.4, 28, { solid = false })
		if i > 1 then k:block("iron", 2.1, y + 0.2, z + 20, 0.5, 0.4, 20, { solid = false }); k:block("iron", -2.1, y + 0.2, z + 20, 0.5, 0.4, 20, { solid = false }) end
		if i == 1 or i == #chapter.solids then s:cliff(0, y - 30, z + (if i == 1 then 46 else -46), 80, 70, 24, 0, 0) end
	end
	-- The lift at the third halt: a winding tower and its chain.
	local h = chapter.solids[3]
	for _, side in { -1, 1 } do k:block("dark", side * 9, h.y + 30, h.z - 27, 2, 34, 2, { solid = false }) end
	k:block("dark", 0, h.y + 31, h.z - 27, 24, 2.4, 3, { solid = false })
	k:pillar("iron", 0, h.y + 26, h.z - 27, 6, 1.4, { solid = false })
	for _, side in { -1, 1 } do k:block("iron", side * 3, h.y + 28, h.z - 27, 0.5, 26, 0.5, { solid = false }) end
	-- The end of the line: the gate of the maze.
	local e = chapter.solids[#chapter.solids]
	s.dim = 1
	s:face(0, e.y + 2, e.z - 34, 18, 0)
	for _, side in { -1, 1 } do s:column(side * 16, e.y, e.z - 28, 4, 22) end
end
