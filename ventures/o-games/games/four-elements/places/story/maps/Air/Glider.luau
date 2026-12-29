--!strict
-- 7 The Glider: a long flight down between islands. The way itself is empty; what passes left and right
-- and underneath gives the speed.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
local Course = require(game:GetService("ReplicatedStorage").Shared.story.Course)
return function(k: any, chapter: any)
	S.hang(k, chapter)
	local isles = chapter.isles
	for i, p in isles do
		S.isle(k, p.x, p.y - 5, p.z, 64)
		-- A launching ramp on the way out, a windsock, a few trees.
		if i < #isles then
			for _, s in { -1, 1 } do k:block("wood", p.x + s * 4.5, p.y + 0.5, p.z - 13, 1, 0.6, 9, { solid = false, tilt = 6 }) end
			k:gate("cloth", p.x, p.z - 16, 13, 11, 0, p.y)
		end
		S.streamer(k, p.x + 14, p.y, p.z + 8, 14, i, 80); S.tree(k, p.x - 15, p.y, p.z + 9, 9, i % 2 == 0); S.tree(k, p.x + 15, p.y, p.z - 7, 7, i % 2 == 1)
	end
	-- Wren's workshop at the start: kites on the wall and in the sky.
	local h = isles[1]
	S.hall(k, h.x, h.y - 5, h.z + 38, 30, 2); for i = 1, 4 do S.kite(k, h.x - 34 + i * 15, h.y + 24 + i % 2 * 9, h.z + 20, 9, i, i * 14) end
	S.kite(k, h.x - 9, h.y + 3, h.z + 10, 7, 2, 30)
	-- The garden gate at the end.
	local e = isles[#isles]
	S.isle(k, e.x, e.y - 4, e.z - 74, 110, "hall"); k:gate("gold", e.x, e.z - 18, 14, 15, 0, e.y)
	k:block("marble", e.x, e.y, e.z - 28, 14, 4, 16, { solid = false })
	-- Along each flight: rocks close by, islands further off, arches to fly past, cloud below.
	local n = 0
	for _, st in chapter.steps do
		if not st.ride then continue end
		local long = Course.length(st.route)
		for s = 90, long - 90, 62 do
			n += 1
			local p, dx, dz = Course.point(st.route, s)
			local side = if n % 2 == 0 then 1 else -1
			local off = side * (30 + S.noise(n, 1) * 26)
			local x, z = p.x - dz * off, p.z + dx * off
			if n % 3 == 0 then
				S.isle(k, p.x - dz * side * (84 + S.noise(n, 2) * 40), p.y - 22 + S.noise(n, 3) * 30, p.z + dx * side * (84 + S.noise(n, 2) * 40), 44 + S.noise(n, 4) * 40, ({ "tree", "mill", "hall" })[n // 3 % 3 + 1])
			else
				local size = 7 + S.noise(n, 5) * 10
				k:block("grass", x, p.y - 4 + S.noise(n, 6) * 16, z, size, 1.6, size * 0.9, { solid = false, turn = n * 37 })
				S.under(k, x, p.y - 4 + S.noise(n, 6) * 16, z, size, size, 1.4, size * 1.3)
				if n % 4 == 1 then S.streamer(k, x, p.y - 4 + S.noise(n, 6) * 16, z, 9, n, n * 40) end
			end
			-- Wisps of cloud to fly through.
			if n % 2 == 0 then k:block("cloud", p.x + dz * off * 0.7, p.y + 5, p.z - dx * off * 0.7, 20, 2, 10, { solid = false, clear = 0.45, turn = n * 20, shade = false }) end
			if n % 2 == 1 then k:pillar("cloud", p.x + (S.noise(n, 8) - 0.5) * 120, p.y - 74, p.z, 130 + S.noise(n, 9) * 60, 8, { solid = false, shade = false }); k:pillar("cloud", p.x + (S.noise(n, 7) - 0.5) * 220, p.y - 66, p.z + 40, 80, 7, { solid = false, shade = false }) end
		end
	end
end
