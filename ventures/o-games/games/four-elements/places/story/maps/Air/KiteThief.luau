--!strict
-- 4 The Kite Thief: a chase over the lower town's roofs at evening, down into a walled kite yard.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, chapter: any)
	local WALL = Color3.fromRGB(230, 214, 190)
	local quay = chapter.quay
	for _, s in chapter.solids do
		if s.look == "roof" or s.look == "tile" then
			k:block("marble", s.x, s.y - 5, s.z, s.w - 3, s.y + 4, s.d - 3, { solid = false, color = WALL })
			k:block("gold", s.x, s.y - 4.7, s.z, s.w + 0.8, 0.5, s.d + 0.8, { solid = false })
			for _, e in { -1, 1 } do k:block("glow", s.x + e * (s.w / 2 - 1.5), s.y - 10, s.z, 0.4, 3.6, 2.4, { solid = false }) end
			for _, a in { -1, 1 } do k:block("gold", s.x + a * (s.w / 2 + 0.3), s.y + 0.6, s.z - s.d / 2, 0.8, 1.6, 0.8, { solid = false, turn = 45 }) end
		elseif s.look == "stone" and s.crumble then -- a worn chimney under it
			k:block("brick", s.x, s.y - 5.4, s.z, s.w - 5, s.y + 6, s.d - 5, { solid = false })
		elseif s.move then continue
		elseif s.look == "wood" then k:block("dark", s.x, s.y - 4.6, s.z, s.w - 2, 1.4, s.d - 2, { solid = false }) end
	end
	-- The quay where kites are launched: ramps, reels, streamers.
	S.under(k, quay.x, quay.y, quay.z, 44, 40, 5, 30)
	for i, s in { -1, 1 } do
		S.streamer(k, quay.x + s * 19, quay.y, quay.z + 16, 14, i, s * 20); S.streamer(k, quay.x + s * 19, quay.y, quay.z - 16, 14, i + 2, s * 30)
		k:pillar("wood", quay.x + s * 16, quay.y + 1.2, quay.z + 4, 4, 2.4); k:block("dark", quay.x + s * 16, quay.y + 5, quay.z + 4, 1, 5, 1)
	end
	-- Each line of the great kite comes down beside its post.
	for n, l in chapter.lines3 do
		k:block("dark", l.x, l.y + 0.3, l.z, 4, 0.3, 4, { solid = false, turn = 45 })
		k:lamp(l.x + 8, l.y, l.z + (if n == 3 then 6 else 8))
		S.streamer(k, l.x - 9, l.y, l.z - 7, 10, n, 160)
	end
	-- The yard: racks of drying sailcloth along the wall, a workshop, a round of paving.
	for _, x in { -30, -15, 0, 15, 30 } do
		for _, s in { -1, 1 } do
			if s == 1 and x == 0 then continue end
			k:block("tile", x, 48.4, s * 39, 15.4, 1.4, 4.4, { solid = false })
			k:block("tile", s * 39, 48.4, x, 4.4, 1.4, 15.4, { solid = false })
			k:block("cloth", s * 37.2, 46.4, x, 0.3, 4.6, 6, { solid = false, color = S.SAIL[math.abs(x // 15) % 4 + 1] })
			if s == -1 then k:block("cloth", x, 46.4, s * 37.2, 6, 4.6, 0.3, { solid = false, color = S.SAIL[(math.abs(x // 15) + 1) % 4 + 1] }) end
		end
	end
	for i, r in { 30, 28.4, 13, 11.6 } do k:pillar(if i % 2 == 1 then "tile" else "stone", 0, 39.8 + i * 0.07, 0, r * 2, 0.2, { solid = false, shade = false }) end
	k:block("gold", 0, 40.2, 0, 8, 0.12, 8, { solid = false, turn = 45 })
	S.under(k, 0, 40, 0, 76, 76, 8, 46)
	S.hall(k, 0, 30, -66, 46, 4); for _, s in { -1, 1 } do S.mill(k, s * 64, 20, -34, 52, -s * 90); S.tree(k, s * 33, 40, -33, 9, true); S.tree(k, s * 33, 40, 33, 8, s > 0) end
	k:gate("gold", 0, 40, 13, 14, 0, 40)
	-- The town on both sides of the chase.
	for i = 0, 61 do
		local side = if i % 2 == 0 then -1 else 1
		local z = quay.z + 10 - math.floor(i / 2) * 27
		if z < 60 then break end
		local x = side * (62 + S.noise(i, 3) * 30) - 8
		local w, h = 20 + S.noise(i, 1) * 11, 16 + S.noise(i, 2) * 30
		k:block("marble", x, h, z, w, 44, 20, { solid = false, color = WALL })
		local top = if i % 3 == 0 then "tile" else "roof"
		k:block(top, x, h + 2, z, w + 6, 2, 26, { solid = false }); k:block(top, x, h + 4.4, z, w - 3, 2.6, 16, { solid = false })
		for n = -1, 1 do k:block("glow", x - side * (w / 2), h - 5, z + n * 6, 0.4, 4, 2.4, { solid = false }) end
	end
	for i, t in { { -150, 40, 420, 76, "mill" }, { 160, 50, 300, 84, "hall" }, { -160, 60, 190, 70, "tree" }, { 150, 40, 90, 74, "mill" }, { -140, 50, -20, 80, "tree" } } do S.isle(k, t[1], t[2], t[3], t[4], t[5]); S.kite(k, t[1] * 0.45, 96 + i * 5, t[3] - 30, 11, i, i * 28) end
	S.clouds(k, -220, -170, 220, quay.z + 110, 0, 100)
end
