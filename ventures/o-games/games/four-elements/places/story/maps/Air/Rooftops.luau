--!strict
-- 2 The Rooftops: three roofs of the upper town and its bell tower, with the streets far below in the cloud.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, chapter: any)
	local Y = 40
	local WALL = Color3.fromRGB(226, 218, 204)
	-- The houses under the roofs: walls, windows, a gold line under the eaves.
	local function house(x: number, Y: number, z: number, w: number, d: number)
		k:block("marble", x, Y - 5, z, w - 4, 46, d - 4, { solid = false, color = WALL })
		k:block("gold", x, Y - 4.6, z, w + 0.8, 0.7, d + 0.8, { solid = false })
		for i = -1, 1 do
			for _, s in { -1, 1 } do
				k:block("glow", x + s * (w / 2 - 2), Y - 11, z + i * d * 0.28, 0.4, 4.5, 3, { solid = false })
				k:block("dark", x + s * (w / 2 - 2), Y - 20, z + i * d * 0.28, 0.5, 5, 3.4, { solid = false })
			end
		end
	end
	for i, s in chapter.solids do
		if s.look == "roof" or s.look == "tile" then
			house(s.x, s.y, s.z, s.w, s.d)
			-- The ridge along the middle of a roof and rows of tiles, flat enough to fight on.
			local long = s.d > s.w
			for n = -3, 3 do
				local o = n / 3.3
				if long then k:block(if n == 0 then "gold" else s.look, s.x + o * s.w / 2, s.y + 0.12, s.z, if n == 0 then 0.8 else 0.35, 0.24, s.d, { solid = false, color = if n == 0 then nil else Color3.fromRGB(38, 88, 104) })
				else k:block(if n == 0 then "gold" else s.look, s.x, s.y + 0.12, s.z + o * s.d / 2, s.w, 0.24, if n == 0 then 0.8 else 0.35, { solid = false, color = if n == 0 then nil else Color3.fromRGB(38, 88, 104) }) end
			end
			-- Turned-up corners.
			for _, a in { -1, 1 } do for _, b in { -1, 1 } do k:block("gold", s.x + a * (s.w / 2 + 0.6), s.y + 1.6, s.z + b * (s.d / 2 + 0.6), 1, 2.6, 1, { solid = false, turn = 45, tilt = b * 14, roll = -a * 14 }) end end
		elseif i > 1 and s.look ~= "marble" then
			k:block("dark", s.x, s.y - (s.h or 4), s.z, s.w - 1, 1, s.d - 1, { solid = false })
		end
	end
	-- The bell frame over the crossed roof: its bell is grey and still.
	local cz = -172
	for _, a in { -1, 1 } do for _, b in { -1, 1 } do k:pillar("dark", a * 12, Y, cz + b * 12, 1.6, 20) end end
	k:block("tile", 0, Y + 21.6, cz, 34, 1.6, 34, { solid = false }); k:block("tile", 0, Y + 24, cz, 23, 2.4, 23, { solid = false }); k:block("tile", 0, Y + 26.6, cz, 12, 2.6, 12, { solid = false })
	k:block("gold", 0, Y + 20.2, cz, 35, 0.5, 35, { solid = false }); k:pillar("gold", 0, Y + 26, cz, 1.6, 6, { solid = false })
	k:pillar("grey", 0, Y + 12.5, cz, 6, 5, { solid = false }); k:ball("grey", 0, Y + 15, cz, 6, { solid = false }); k:pillar("grey", 0, Y + 11.8, cz, 7, 1, { solid = false })
	for i, t in { { -9.5, 34, 1 }, { 9.5, -30, 2 }, { -22, -56, 3 }, { 22, -108, 4 }, { -31, cz + 6, 2 }, { 31, cz - 6, 1 } } do S.streamer(k, t[1] * 0.92, Y, t[2], 11, t[3], i * 25) end
	-- Washing lines and little flags between the houses.
	for i, z in { -20, 10, -66, -98 } do
		for n = -4, 4 do k:block("cloth", n * 5.4, Y + 15 + (n * n) * 0.22, z, 2.2, 2.6, 0.2, { solid = false, color = S.SAIL[(n + i) % 4 + 1], roll = n * 4 }) end
		for _, s in { -1, 1 } do k:pillar("dark", s * 24, Y - 20, z, 1.2, 40, { solid = false }) end
	end
	-- The town around: other roofs, lower and higher, and the mills on the hill.
	for i = 0, 33 do
		local side = if i % 2 == 0 then -1 else 1
		local z = 50 - math.floor(i / 2) * 25
		local x = side * (54 + S.noise(i, 3) * 26)
		local w, h = 20 + S.noise(i, 1) * 10, 12 + S.noise(i, 2) * 30
		k:block("marble", x, h, z, w, 40, 18, { solid = false, color = WALL })
		k:block(if i % 3 == 0 then "roof" else "tile", x, h + 2, z, w + 6, 2, 24, { solid = false }); k:block(if i % 3 == 0 then "roof" else "tile", x, h + 4.4, z, w - 3, 2.6, 14, { solid = false })
		k:block("gold", x, h + 0.2, z, w + 6.4, 0.4, 24.4, { solid = false })
		for n = -1, 1 do k:block("glow", x - side * (w / 2), h - 5, z + n * 5.5, 0.4, 4, 2.4, { solid = false }) end
	end
	for i, t in { { -118, 30, -60, 62 }, { 124, 40, -140, 70 }, { -112, 36, -230, 60 } } do S.isle(k, t[1], t[2], t[3], t[4], if i == 2 then "hall" else "mill") end
	-- The top of the tower: posts at the corners and a grey bell on a beam behind the roof.
	for _, a in { -1, 1 } do k:pillar("dark", a * 11, Y + 20, -320.5, 1.6, 20, { solid = false }); S.streamer(k, a * 12, Y + 20, -294.5, 10, 2 + a, a * 40) end
	k:block("tile", 0, Y + 41.4, -320.5, 30, 1.4, 8, { solid = false }); k:block("tile", 0, Y + 43, -320.5, 20, 1.6, 5, { solid = false }); k:pillar("grey", 0, Y + 31, -320.5, 5, 6, { solid = false }); k:ball("grey", 0, Y + 34, -320.5, 5, { solid = false })
	S.hall(k, 0, 4, -400, 54, 4); S.clouds(k, -170, -440, 170, 120, 0, 84)
	for i, t in { { -46, 78, -30 }, { 58, 92, -100 }, { -60, 96, -170 }, { 20, 104, -240 } } do S.kite(k, t[1], t[2], t[3], 12, i, i * 30) end
end
