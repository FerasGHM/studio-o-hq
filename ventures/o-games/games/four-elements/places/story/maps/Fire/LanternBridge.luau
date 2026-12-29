--!strict
-- A stone bridge over the lava river, between the outer court and the inner temple.
return function(k: any, chapter: any)
	-- Arches and piers under the deck.
	for z = -60, 60, 40 do
		k:block("basalt", 0, 35, z, 30, 60, 10)
		k:block("rock", 0, 6, z, 36, 30, 16)
		for _, e in { -1, 1 } do
			k:block("stone", 0, 34, z + e * 10, 33, 3, 14, { tilt = e * 26, solid = false })
			k:block("stone", e * 17.4, 45, z, 3, 8, 4); k:block("slate", e * 17.4, 46, z, 4, 1, 5)
		end
	end
	for z = -70, 70, 10 do for _, e in { -1, 1 } do k:block("slate", e * 17.4, 43.5, z, 2, 0.6, 7, { solid = false }) end end
	-- Paving in the middle, and a ring under each lantern.
	for z = -70, 70, 7 do k:block("slate", (z * 3) % 5 - 2, 40.08, z, 12, 0.14, 5.6, { solid = false, turn = (z * 7) % 5 - 2 }) end
	for _, d in chapter.devices do k:pillar("brick", d.x, 40, d.z, 9, 0.2, { solid = false }); k:pillar("gold", d.x, 40, d.z, 5, 0.3, { solid = false }) end
	-- A gatehouse at each end.
	for _, s in { -1, 1 } do
		local z = s * 84
		k:block("stone", 0, 40, s * 96, 90, 40, 42)
		for _, e in { -1, 1 } do
			k:block("basalt", e * 20, 66, z, 14, 30, 16)
			for i = 0, 2 do k:block("roof", e * 20, 69 + i * 3, z, 21 - i * 6, 2.4, 23 - i * 6, { solid = false }) end
			k:block("glow", e * 20, 58, z - s * 8.2, 3, 5, 0.4, { solid = false })
			k:block("cloth", e * 20, 54, z - s * 8.3, 6, 10, 0.3, { solid = false })
			k:lamp(e * 12, 50, z - s * 7, nil, 24)
		end
		k:block("dark", 0, 62, z, 30, 3, 10); k:block("roof", 0, 65, z, 34, 2.4, 16, { solid = false })
		k:block("dark", 0, 58, s * 90, 28, 18, 1)
	end
	-- The inner temple behind the far gate.
	k:block("basalt", 0, 82, -140, 100, 60, 44)
	for i = 0, 4 do k:block("roof", 0, 86 + i * 6, -140, 122 - i * 22, 4, 62 - i * 11, { solid = false }) end
	for i = -3, 3 do k:block("glow", i * 13, 72, -117.6, 5, 9, 0.6, { solid = false, color = Color3.fromRGB(120, 84, 74) }) end
	-- The gorge: walls and the river of lava below.
	k:block("lava", 0, 4, 0, 420, 4, 110, { solid = false })
	for i = -5, 5 do
		for _, s in { -1, 1 } do k:block("basalt", i * 42 + (i * 13) % 9, 30 + (i * 31 + s * 7) % 22, s * (92 + (i * 17) % 12), 48, 60, 40, { turn = (i * 23) % 17 - 8, tilt = s * -8, solid = false }) end
		k:block("rock", i * 38 + 12, 8, (i * 29) % 70 - 35, 11, 9, 13, { turn = i * 31, solid = false })
	end
	for i, a in { { -230, -150 }, { 240, -170 }, { -260, 130 }, { 250, 140 } } do k:peak("basalt", a[1], -10, a[2], 150, 150 + i * 17) end
	k:peak("basalt", 20, 20, -340, 300, 300)
end
