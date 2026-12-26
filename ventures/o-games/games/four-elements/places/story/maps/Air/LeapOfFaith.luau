--!strict
-- 1 Leap of Faith: the drifting road from the gate rock up to Skyhaven, islands far and near, cloud below.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, chapter: any)
	local p = chapter.places
	local far = p.door.z
	S.hang(k, chapter)
	S.clouds(k, -190, far - 120, 210, 130, 6, 100)
	-- The gate rock where the bridge used to begin.
	local g = p.gate
	k:gate("marble", g.x, g.z - 10, 14, 13, 0, g.y)
	k:block("tile", g.x, g.y + 16.2, g.z - 10, 25, 1.4, 5, { solid = false })
	for _, s in { -1, 1 } do
		S.streamer(k, g.x + s * 13, g.y, g.z + 6, 12, if s < 0 then 1 else 3, 20)
		k:block("wood", g.x + s * 3, g.y + 0.4, g.z - 13.4, 1, 0.6, 3, { solid = false, tilt = 18, turn = s * 8 })
		k:lamp(g.x + s * 5, g.y + 7.5, g.z - 10)
	end
	-- Three islands: a grove, a camp of kite poles, an eyrie.
	local a, b, c = p.isles[1], p.isles[2], p.isles[3]
	for _, t in { { -15, 13, 9 }, { 15, 14, 11 }, { -16, -14, 8 }, { 16, -13, 7 } } do S.tree(k, a.x + t[1], a.y, a.z + t[2], t[3], t[3] > 9) end
	for _, t in { { -17, 15, 1 }, { 17, 15, 2 }, { -17, -15, 3 }, { 17, -15, 4 } } do S.streamer(k, b.x + t[1], b.y, b.z + t[2], 13, t[3], 90 + t[3] * 8) end
	S.tree(k, b.x + 18, b.y, b.z, 9)
	for i, t in { { -18, 0, 16 }, { 18, -4, 20 }, { -17, -16, 22 } } do
		k:pillar("rock", c.x + t[1], c.y, c.z + t[2], 5, t[3])
		k:pillar("wood", c.x + t[1], c.y + t[3], c.z + t[2], 8, 1.4, { solid = false })
		k:pillar("dark", c.x + t[1], c.y + t[3] + 1, c.z + t[2], 6.4, 0.8, { solid = false })
		S.streamer(k, c.x + t[1], c.y + t[3] + 1, c.z + t[2], 5, i, 40)
	end
	-- A garden for the last island with Hushed, and two shrubs where the hawks' road begins.
	local e, f = p.isles[4], p.isles[5]
	for i, t in { { -17, 14, 10 }, { 17, 13, 12 }, { -18, -14, 9 }, { 18, -13, 10 } } do S.tree(k, e.x + t[1], e.y, e.z + t[2], t[3], i % 2 == 0) end
	for _, s in { -1, 1 } do S.tree(k, f.x + s * 15, f.y, f.z + 6, 7, true); S.streamer(k, f.x + s * 16, f.y, f.z - 8, 13, 2 + s, 120) end
	-- White resting stones carry a small lamp.
	for i, s in chapter.solids do
		if s.look == "marble" and s.w < 14 and not s.move and i % 2 == 0 then k:lamp(s.x + s.w / 2 - 1, s.y, s.z + s.d / 2 - 1) end
	end
	-- Skyhaven's door.
	local d = p.door
	S.hall(k, d.x, d.y, d.z - 26, 34, 3)
	S.isle(k, d.x, d.y, d.z - 30, 78)
	k:gate("gold", d.x, d.z - 9, 13, 14, 0, d.y)
	for _, s in { -1, 1 } do S.streamer(k, d.x + s * 17, d.y, d.z - 8, 15, if s < 0 then 2 else 1, 10); S.tree(k, d.x + s * 27, d.y, d.z - 16, 13, s > 0) end
	-- The rest of the sky.
	for i, t in { { -120, 30, -90, 60, "tree" }, { 135, 60, -190, 74, "mill" }, { -140, 70, -330, 80, "hall" }, { 130, 40, -400, 54, "tree" }, { 170, 100, -560, 84, "mill" }, { -110, 60, -540, 56, "tree" }, { -150, 110, -720, 92, "mill" }, { 150, 90, -800, 70, "hall" }, { -140, 130, -900, 66, "tree" }, { 140, 150, -980, 80, "mill" }, { -150, 170, -1080, 84, "hall" }, { 150, 170, -1160, 60, "tree" }, { -130, 190, -1240, 72, "mill" } } do
		S.isle(k, t[1], t[2], t[3], t[4], t[5])
		S.kite(k, t[1] * 0.62, t[2] + 52, t[3] + 40, 11 + i % 3 * 3, i, i * 24)
	end
end
