--!strict
-- The hall of the bellows: three rooms of water channels and stone stands, and the great forge at the end.
return function(k: any, chapter: any)
	k:court("basalt", 74)
	for _, e in { -1, 1 } do
		k:block("brick", e * 61, 30, 0, 4, 30, 126)
		for z = -54, 54, 12 do k:block("dark", e * 58.6, 28, z, 2, 28, 2.4) end
		-- The long wind pipe, with a branch to every bellows.
		k:block("iron", e * 57, 24, 0, 4, 4, 118, { solid = false }); k:block("gold", e * 57, 22, 0, 4.6, 0.6, 118, { solid = false })
	end
	k:block("brick", 0, 30, 61, 126, 30, 4)
	for z = -48, 48, 16 do
		k:block("dark", 0, 32, z, 120, 1.8, 2.2, { solid = false })
		for _, e in { -1, 1 } do k:block("roof", e * 32, 38, z, 66, 1, 13, { roll = e * -13, solid = false }) end
	end
	-- Rims of the channels.
	for _, z in { -48, -40, -36, -28, -4, 4, 28, 36 } do k:block("stone", 0, 0.3, z, 118, 0.5, 0.8, { solid = false }) end
	for _, d in chapter.devices do
		if d.kind == "brazier" then
			k:pillar("stone", d.x, 0, d.z, 5.6, 0.5, { solid = false })
			if d.id == "a4" or d.id == "b7" or d.id == "c9" then k:pillar("gold", d.x, 0, d.z, 7.4, 0.3, { solid = false }) end
			continue
		end
		-- A pair of boards with a leather bag between them, the nozzle the way it blows.
		local way = chapter.scene.bellows[d.id]
		local dx, dz = if way == "east" then 1 elseif way == "west" then -1 else 0, if way == "south" then 1 elseif way == "north" then -1 else 0
		local turn = math.deg(math.atan2(-dx, -dz))
		local x, z = d.x - dx * 4, d.z - dz * 4
		if dz ~= 0 then x, z = d.x + 5, d.z end
		k:block("cloth", x, 5.4, z, 4, 3, 5, { turn = turn, solid = false, color = Color3.fromRGB(132, 74, 48) })
		k:block("wood", x, 6.6, z, 5, 0.6, 6, { turn = turn, tilt = 12, solid = false }); k:block("wood", x, 2.4, z, 5, 0.6, 6, { turn = turn, solid = false })
		k:block("iron", x + dx * 4, 4.4, z + dz * 4, 1.2, 1.2, 3, { turn = turn, solid = false })
		-- An arrow on the floor.
		k:block("glow", d.x + dx * 5, 0.12, d.z + dz * 5, 0.7, 0.2, 5, { turn = turn, solid = false }); for _, e in { -1, 1 } do k:block("glow", d.x + dx * 7 + dz * e * 0.8, 0.12, d.z + dz * 7 + dx * e * 0.8, 0.7, 0.2, 2.4, { turn = turn + e * 45, solid = false }) end
	end
	-- The great forge: a mountain of brick with a mouth, cold until the end.
	k:block("brick", 0, 44, -66, 126, 44, 10)
	k:block("basalt", 24, 26, -60.4, 30, 26, 3); k:block("hush", 24, 15, -58.8, 17, 13, 1.2, { solid = false }); k:block("gold", 24, 17.4, -58.6, 21, 2, 1.8, { solid = false })
	for _, e in { -1, 1 } do k:block("gold", 24 + e * 9.6, 16, -58.6, 1.8, 14, 1.8, { solid = false }) end
	k:block("basalt", 24, 44, -60, 16, 18, 8); k:block("iron", 24, 27.4, -59.6, 34, 1.6, 6, { solid = false })
	for i = -4, 4 do k:block("iron", i * 6, 32, 40, 0.4, 7 + i % 2 * 2, 0.4, { solid = false }); k:block("iron", i * 6, 25.4 - i % 2 * 2, 40, 1.6, 1.6, 1.6, { solid = false }) end
	for _, p in { { -52, 50 }, { 52, 40 }, { 46, 22 }, { -52, -30 }, { 50, -26 } } do k:lamp(p[1], 12, p[2]) end
end
