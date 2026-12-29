--!strict
-- Inside the great furnace: nine iron plates for a floor, ribs like a whale's, coal banked along the walls.
return function(k: any, _chapter: any)
	k:court("hush", 84)
	-- Seams between the plates, with rivets.
	for _, e in { -18, 18 } do
		k:block("iron", e, 0.14, 0, 1.6, 0.3, 112, { solid = false }); k:block("iron", 0, 0.14, e, 112, 0.3, 1.6, { solid = false })
		for i = -5, 5 do k:ball("gold", e, 0, i * 10, 1, { solid = false }); k:ball("gold", i * 10, 0, e, 1, { solid = false }) end
	end
	for x = -1, 1 do for z = -1, 1 do
		k:pillar("iron", x * 36, 0, z * 36, 13, 0.1, { solid = false }); k:pillar("hush", x * 36, 0, z * 36, 11, 0.14, { solid = false })
		for i = 0, 2 do k:block("iron", x * 36, 0.2, z * 36, 1, 0.12, 11, { turn = i * 60, solid = false }) end
	end end
	-- Ribs leaning in, and brick between them.
	k:around(24, 68, function(x, z, turn, i)
		k:block("brick", x * 1.03, 40, z * 1.03, 19, 40, 4, { turn = turn })
		k:block("iron", x * 0.97, 30, z * 0.97, 2.6, 30, 3.4, { turn = turn })
		k:block("iron", x * 0.84, 47, z * 0.84, 2.4, 24, 3, { turn = turn, tilt = -42, solid = false })
		if i % 4 == 2 then -- a port that glows
			local a = math.rad(turn)
			k:pillar("gold", x * 0.955, 9, z * 0.955, 7, 1, { solid = false }); k:block("lava", x - math.sin(a) * 2.6, 20, z - math.cos(a) * 2.6, 6, 8, 0.6, { turn = turn, solid = false }); k:lamp(x * 0.9, 15, z * 0.9, Color3.fromRGB(255, 120, 50), 34)
		end
	end)
	k:pillar("iron", 0, 52, 0, 60, 3, { solid = false }); k:pillar("hush", 0, 50, 0, 34, 6, { solid = false })
	k:pillar("sand", 0, 51, 0, 20, 0.6, { solid = false, color = Color3.fromRGB(255, 190, 130) })
	-- Coal along the edge.
	k:around(28, 60, function(x, z, turn, i)
		k:ball("hush", x, -1.6, z, 7 + i * 5 % 4, { solid = false }); if i % 2 == 0 then k:ball("basalt", x * 0.96, -1, z * 0.96, 4, { solid = false }) end
		if i % 5 == 0 then k:ball("ember", x * 0.95, 1.8, z * 0.95, 1.8, { solid = false }) end
	end)
	-- The four hatches the guards come from.
	for _, o in { { -40, -58 }, { 40, -58 }, { -58, 20 }, { 58, 20 } } do
		local side = math.abs(o[1]) > 50
		k:block("iron", o[1], 13, o[2], if side then 3 else 13, 13, if side then 13 else 3); k:block("hush", o[1] * 0.975, 10, o[2] * 0.975, if side then 2.4 else 9, 10, if side then 9 else 2.4, { solid = false })
	end
end
