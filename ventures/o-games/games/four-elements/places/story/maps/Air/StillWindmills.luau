--!strict
-- 3 The Still Windmills: a walled yard on the mountain. The wind lanes are paved, the shutters hang over them.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, chapter: any)
	k:court("grass", 90, 57)
	local WALL = Color3.fromRGB(214, 206, 190)
	-- The wall round the yard, open where the wind comes in and where it leaks out.
	local function wall(x: number, z: number, w: number, d: number)
		k:block("stone", x, 13, z, w, 13, d, { color = WALL })
		k:block("tile", x, 14.2, z, w + 1.6, 1.2, d + 1.6, { solid = false })
	end
	for _, s in { -1, 1 } do wall(s * 33, -60, 50, 3); wall(s * 33, 60, 50, 3) end
	k:block("stone", 0, 13, 61, 18, 13, 3, { color = WALL })
	wall(-60, -28, 3, 56); wall(-60, 38, 3, 46) -- west: open at z = 6
	wall(60, -47, 3, 28); wall(60, 6, 3, 50); wall(60, 52, 3, 14) -- east: open at -26 and 38
	-- Frames of the gaps, with torn paper: the wind goes to waste here.
	for _, g in { { 60, -26, 90 }, { -60, 6, 90 }, { 60, 38, 90 } } do
		k:gate("cloth", g[1], g[2], 13, 14, g[3])
		for n = -1, 1 do k:block("cloth", g[1], 11 - n, g[2] + n * 3.4, 0.2, 5, 1.4, { solid = false, color = S.SAIL[4], roll = 12 * n + 8 }) end
	end
	k:gate("gold", 0, -59, 16, 18, 0)
	-- Paved lanes with a raised edge of tiles.
	for _, w in chapter.ways do
		local r = w.ribbon
		local along = r[3] > r[4]
		for _, s in { -1, 1 } do
			if along then k:block("tile", r[1], 0.15, r[2] + s * 6, r[3], 0.3, 0.8, { solid = false }) else k:block("tile", r[1] + s * 6, 0.15, r[2], 0.8, 0.3, r[4], { solid = false }) end
		end
	end
	-- Shutters: a tall frame over the lane; the panel itself is one of the chapter's solids.
	for _, s in chapter.shutters do
		for _, e in { -1, 1 } do
			local x, z = if s.side then s.x else s.x + e * 6.4, if s.side then s.z + e * 6.4 else s.z
			k:block("dark", x, 17, z, 1.2, 17, 1.2)
		end
		k:block("dark", s.x, 17.4, s.z, if s.side then 1.8 else 15, 1.2, if s.side then 15 else 1.8, { solid = false })
		k:block("dark", s.x, 6.6, s.z, if s.side then 1 else 13, 0.7, if s.side then 13 else 1, { solid = false })
		-- The worn one is patched and hangs a little crooked.
		if s.time then k:block("cloth", s.x, 18.6, s.z, 2, 1.6, 9, { solid = false, tilt = 8 }) else k:ball("gold", s.x, 17.4, s.z, 1.8, { solid = false }) end
	end
	-- The three mills, turned toward their lane.
	for n, m in chapter.mills do
		local out = if m.x < 0 then -1 else 1
		S.mill(k, m.x + out * 6, 0, m.z, 40, -out * 90, false)
		k:lamp(m.x - out * 3, 4, m.z + 8); k:lamp(m.x - out * 3, 4, m.z - 8)
		S.streamer(k, m.x - out * 1, 0, m.z + 11, 12, n, 90)
		k:block("dark", m.x * 0.5, 30, m.z - 24 * (if m.z > 0 then 1 else -0.4), 0.3, 0.3, 0.3, { solid = false })
	end
	-- The lift at the north end, and its cable to the terrace above.
	k:block("wood", 0, 0.5, -48, 13, 0.5, 13, { solid = false }); k:block("gold", 0, 0.62, -48, 9, 0.3, 9, { solid = false, turn = 45 })
	for _, a in { -1, 1 } do for _, b in { -1, 1 } do k:block("dark", a * 7.4, 34, -48 + b * 7.4, 1, 34, 1, { solid = false }) end end
	k:block("tile", 0, 36, -48, 20, 1.6, 20, { solid = false }); k:block("tile", 0, 38.4, -48, 12, 2.4, 12, { solid = false })
	S.isle(k, 0, 58, -128, 96, "hall")
	-- Gardens in the corners.
	for i, t in { { -36, 20 }, { 34, 22 }, { -30, -8 }, { 32, -8 }, { -38, -48 }, { 38, -48 }, { 28, 50 }, { -26, 52 } } do
		S.tree(k, t[1], 0, t[2], 8 + i % 3 * 2, i % 3 == 0)
		k:block("rock", t[1] + 5, 1.6, t[2] + 2, 3.4, 1.6, 2.6, { solid = false, turn = i * 40 })
	end
	for i, t in { { -130, 10, -70, 90, "mill" }, { 140, 20, 30, 84, "tree" }, { -120, 0, 90, 70, "tree" }, { 90, 40, -170, 70, "mill" } } do S.isle(k, t[1], t[2], t[3], t[4], t[5]); S.kite(k, t[1] * 0.7, t[2] + 64, t[3], 13, i, i * 33) end
	S.under(k, 0, -5, 0, 176, 176, 1, 80)
	S.clouds(k, -230, -230, 230, 230, -34, 115)
end
