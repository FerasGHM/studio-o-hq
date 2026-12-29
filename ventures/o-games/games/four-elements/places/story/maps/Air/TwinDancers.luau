--!strict
-- 8 The Twin Dancers: a round garden with a dancing floor, wind harps and blossom, dusk behind it.
local S = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirScenery)(Color3)
return function(k: any, _chapter: any)
	k:court("grass", 84, 57)
	-- The dancing floor: rings of tile and two half moons, one for each twin.
	for i, r in { 19, 18, 9.4, 8.6 } do k:pillar(if i % 2 == 1 then "tile" else "marble", 0, i * 0.05 - 0.06, 0, r * 2, 0.14, { solid = false, shade = false }) end
	for i = 0, 7 do
		local a = math.rad(i * 45)
		k:block(if i % 2 == 0 then "gold" else "storm", math.sin(a) * 13.6, 0.24, math.cos(a) * 13.6, 1, 0.12, 5, { solid = false, turn = math.deg(a) })
	end
	k:ball("storm", -3.2, -2.6, 0, 5.6, { solid = false }); k:ball("gold", 3.2, -2.6, 0, 5.6, { solid = false })
	-- An open gallery of blue posts, each bay with a wind harp or a hanging cloth.
	k:around(20, 62, function(x, z, turn, i)
		k:pillar("tile", x, 0, z, 2.2, 15); k:block("gold", x, 15.8, z, 3.2, 0.9, 3.2, { solid = false, turn = turn })
		local a = math.rad(turn + 9)
		local mx, mz = math.sin(a) * 62, math.cos(a) * 62
		if i % 5 == 0 then return end -- the ways in
		k:block("dark", mx, 16.8, mz, 20, 1, 2.2, { solid = false, turn = turn + 9 }); k:block("tile", mx, 18.2, mz, 21.6, 1.2, 5.6, { solid = false, turn = turn + 9 })
		k:block("marble", mx, 2.4, mz, 17, 2.4, 1.6, { turn = turn + 9 })
		if i % 2 == 0 then
			for s = -3, 3 do k:block("glow", mx + math.cos(a) * s * 1.6, 15.6, mz - math.sin(a) * s * 1.6, 0.16, 11 - math.abs(s) * 1.4, 0.16, { solid = false, color = Color3.fromRGB(214, 236, 250), shade = false }) end
		else
			for s = -1, 1 do k:block("cloth", mx + math.cos(a) * s * 5, 15.4, mz - math.sin(a) * s * 5, 3.4, 8 + s * 1.2, 0.2, { solid = false, turn = turn + 9, color = if i % 4 == 1 then Color3.fromRGB(196, 176, 236) else Color3.fromRGB(240, 206, 128) }) end
		end
	end)
	for i, t in { { -42, -42 }, { 42, -42 }, { -42, 42 }, { 42, 42 }, { -50, 6 }, { 50, -6 } } do
		S.tree(k, t[1], 0, t[2], 12 + i % 2 * 3, true)
		for n = 0, 4 do k:block("cloth", t[1] + (S.noise(i, n) - 0.5) * 16, 0.12, t[2] + (S.noise(n, i) - 0.5) * 16, 0.8, 0.1, 0.8, { solid = false, turn = n * 50, color = Color3.fromRGB(240, 176, 190), shade = false }) end
		k:lamp(t[1] * 0.8, 2.4, t[2] * 0.8, if i % 2 == 0 then Color3.fromRGB(206, 186, 255) else nil)
		k:block("stone", t[1] * 0.8, 2.4, t[2] * 0.8, 1.4, 2.4, 1.4, { solid = false })
	end
	S.isle(k, 0, 6, -170, 120, "hall")
	for i, t in { { -160, 20, -60, 84, "mill" }, { 160, 10, -50, 90, "tree" }, { -120, 30, 120, 64, "tree" }, { 130, 24, 110, 70, "mill" } } do S.isle(k, t[1], t[2], t[3], t[4], t[5]); S.kite(k, t[1] * 0.7, t[2] + 60, t[3], 12, i, i * 40) end
	S.under(k, 0, -5, 0, 168, 168, 1, 80); S.clouds(k, -230, -230, 230, 230, -46, 115)
end
