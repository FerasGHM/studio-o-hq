--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 5. King of the Mesa: one table of rock above a wide dry land in the evening sun.
return function(k: any, chapter: any)
	local s = Scene.new(k, Color3)
	-- The mesa under the top: layers down to the plain. The core stands in, so the rim can break away.
	for i, p in { { 24, 40, 36, 3 }, { 10, 14, 44, 5 }, { -2, 16, 52, 2 }, { -16, 14, 66, 1 }, { -28, 14, 88, 7 } } do
		for n = 0, 1 do k:block("rock", 0, p[1] + (if i == 1 then -0.5 else 0) - n * 0.4, 0, p[3] * (1 - n * 0.06), p[2] + 1, p[3] * (0.8 + n * 0.14), { turn = n * 45 + i * 4, color = s:band(p[4]), solid = false }) end
	end
	-- Golden signs on the top: the ring to hold, and the King's seat worn into the stone.
	k:around(24, 13, function(x, z, turn, _) k:block("gold", x, 64.14, z, 2.6, 0.3, 0.5, { turn = turn, solid = false }) end)
	for i = 0, 3 do k:block("rock", 0, 64.1 + i * 0.01, 0, 9, 0.3, 9, { turn = i * 22.5, solid = false, color = s:band(5) }) end
	for i, p in { { -16, -16 }, { 16, -16 }, { -16, 16 }, { 16, 16 } } do k:block("rock", p[1], 64.3, p[2], 3.4, 0.8, 3.4, { turn = i * 23, solid = false, color = s:band(1) }) end
	-- Every ledge of the climb stands on its own needle of rock.
	for i, c in chapter.solids do
		if not c.id or string.sub(c.id, 1, 5) ~= "climb" then continue end
		local h = c.y + 24
		for n = 0, 2 do k:block("rock", c.x + math.sin(i + n) * 1.4, c.y - 3.6 - h * n / 3, c.z + math.cos(i * 2 + n), c.w * (0.62 + n * 0.22), h / 3 + 0.6, c.d * (0.62 + n * 0.22), { turn = i * 17 + n * 19, color = s:band(i + n), solid = false }) end
		s:bush(c.x + c.w * 0.38, c.y, c.z - c.d * 0.36, 1.3)
	end
	-- The plain, a dry river, and other tables out to the horizon.
	k:block("sand", 0, -26, 0, 900, 6, 900, { solid = false, color = Color3.fromRGB(206, 158, 108) })
	for i = 0, 7 do k:block("sand", -160 + i * 48, -25.6, -90 + math.sin(i * 1.3) * 40, 56, 1, 20, { turn = math.cos(i * 1.3) * 34, solid = false, color = Color3.fromRGB(232, 196, 146) }) end
	k:around(11, 200, function(x, z, _, i) s:mesa(x * (1 + (i * 37 % 10) / 14), -26, z * (1 + (i * 37 % 10) / 14), 44 + (i * 29) % 40, 60 + (i * 53) % 62) end, 14)
	k:around(18, 88, function(x, z, _, i) if i % 3 ~= 0 then s:tree(x * (1 + i % 4 * 0.12), -26, z * (1 + i % 4 * 0.12), 1.2 + i % 3 * 0.3) else s:rubble(x, -26, z, 9) end end)
	-- Birds of stone at the foot of the way up: the gate to the climb.
	for _, side in { -1, 1 } do s:column(side * 12, 4, 118, 3.4, 30); k:fire(side * 12, 34, 118, 2.4) end
	k:block("rock", 0, 19.4, 113, 30, 30, 26, { solid = false, color = s:band(2) })
end
