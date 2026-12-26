--!strict
-- Chapter 7: the wreck of a bell ship on the sea floor, under the temple's ward that holds the water up. The
-- four bells are the chapter's devices; here is the ship around them, broken in two.
local WEED, LIGHT = Color3.fromRGB(46, 108, 84), Color3.fromRGB(150, 226, 255)
return function(k: any, chapter: any)
	k:court("sand", 130)
	-- The deck between the bells: planks with gaps, worn flat. Paint only, a hand above the floor.
	for i = -9, 9 do if i % 5 ~= 2 then k:block(if i % 2 == 0 then "wood" else "dark", i * 2.6, 0.12, (i * 7) % 5 - 2, 2.3, 0.2, 58 - math.abs(i) * 1.4, { solid = false, turn = (i % 3) * 0.6 }) end end
	-- Bell frames, thin and high over each bell.
	for i, d in chapter.devices do
		k:pillar("gold", d.x, 0, d.z, 9, 0.3, { solid = false })
		for _, s in { -1, 1 } do k:block("dark", d.x + s * 4.4, 14, d.z, 0.9, 14, 0.9, { roll = s * 4, solid = false }) end
		k:block("dark", d.x, 14.8, d.z, 11, 1, 1.4, { solid = false }); k:block("gold", d.x, 15.6, d.z, 3, 0.8, 1.8, { solid = false }); k:lamp(d.x + 5.2, 11, d.z, LIGHT, 22)
		for n = 0, 2 do k:block("grass", d.x - 4.4 + n * 0.5, 12 - n * 2, d.z + 0.6, 0.6, 5, 0.3, { color = WEED, roll = i * 3, solid = false }) end
	end
	-- The hull: ribs on both sides, planking that is still there, a bow to the north and a stern to the south.
	for _, s in { -1, 1 } do
		for i = 0, 10 do
			local z = -62 + i * 12.4
			local wide = 64 + math.sin(i / 10 * math.pi) * 10
			k:block("dark", s * wide, 26, z, 2.4, 28, 3, { roll = s * -13, solid = false }); k:block("dark", s * (wide + 6.4), 42 - (i * 5) % 9, z, 2, 18, 2.6, { roll = s * -2, solid = false })
			for n = 0, 5 do
				if (i * 3 + n * 5 + s) % 4 ~= 0 then k:block("wood", s * (wide + 2 + n * 1.1), 5 + n * 5, z + 6.2, 1, 4.4, 12.6, { roll = s * -13, turn = (n % 2) * 2 - 1, solid = false, color = if n % 2 == 0 then Color3.fromRGB(118, 88, 62) else Color3.fromRGB(96, 74, 56) }) end
			end
		end
		k:block("dark", s * 72, 33, 0, 3, 2, 130, { solid = false })
	end
	-- The bow, standing up out of the sand, with a heron of gold at its tip.
	for _, side in { -1, 1 } do
		for i = 0, 7 do
			-- Each plank runs from the hull to the stem; the higher ones reach further out.
			local long, turn = 58 + i * 1.5, 34 - i * 0.8
			local a = math.rad(turn)
			local z = -92 - i * 1.8
			k:block(if i % 2 == 0 then "wood" else "dark", side * math.cos(a) * long / 2, 7 + i * 6, z + math.sin(a) * long / 2, long, 5.8, 1.6, { turn = -side * turn, solid = false, color = if i % 2 == 0 then Color3.fromRGB(118, 88, 62) else Color3.fromRGB(88, 66, 50) })
		end
		k:block("gold", side * 26, 50.6, -89, 62, 1.6, 2.4, { turn = -side * 28, solid = false })
	end
	k:block("dark", 0, 62, -99, 4, 66, 5, { tilt = -16, solid = false }); k:block("gold", 0, 70, -110, 3, 9, 4, { tilt = -40, solid = false }); k:block("gold", 0, 73, -115, 1, 2, 7, { tilt = 14, solid = false })
	for _, s in { -1, 1 } do k:block("hush", s * 16, 27, -81, 5, 5, 3, { solid = false }); k:block("gold", s * 16, 28, -80, 7, 1, 3, { solid = false }); k:block("iron", s * 16, 21, -79, 1, 9, 1, { solid = false }) end
	-- The stern castle with its lit windows, leaning.
	k:block("wood", 0, 30, 84, 62, 30, 18, { roll = 5, solid = false, color = Color3.fromRGB(118, 88, 62) }); k:block("dark", 0, 35, 84, 68, 4, 22, { roll = 5, solid = false }); k:block("tile", 0, 41, 85, 56, 4, 18, { roll = 5, solid = false })
	for i = -2, 2 do k:block("crystal", i * 10, 22 - i * 0.9, 74.6, 5.4, 7, 0.8, { roll = 5, solid = false, clear = 0.2 }); k:block("gold", i * 10, 23 - i * 0.9, 74.4, 6.6, 0.8, 1, { roll = 5, solid = false }) end
	k:block("hush", 0, 10, 74.6, 12, 10, 1, { roll = 5, solid = false })
	-- The mast, fallen across behind the arena, with a torn sail and its rigging.
	k:block("dark", 34, 17, -66, 96, 3.4, 3.4, { roll = -10, turn = 8, solid = false }); k:block("dark", 60, 26, -64, 3, 34, 3, { roll = -10, tilt = 14, solid = false })
	for i = 0, 3 do k:block("cloth", 28 + i * 8, 19 - i * 1.4, -63, 7.4, 13 - (i * 5) % 7, 0.3, { roll = -10, tilt = 8, color = Color3.fromRGB(176, 188, 178), solid = false }) end
	-- Cargo that spilled: small bells, chests, an anchor.
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2 + 0.2
		local x, z = math.sin(a) * 61, math.cos(a) * 61
		if i % 3 == 0 then k:pillar("gold", x, 0, z, 3.4, 3, { solid = false }); k:ball("gold", x, 1.8, z, 2.6, { solid = false })
		elseif i % 3 == 1 then k:block("wood", x, 3, z, 4.6, 3, 3.4, { turn = i * 40, tilt = 6, solid = false }); k:block("iron", x, 3.1, z, 4.8, 0.5, 3.6, { turn = i * 40, tilt = 6, solid = false })
		else k:block("rock", x, 3.4, z, 7, 5, 6, { turn = i * 50, solid = false }) end
	end
	-- Weed that stands in the current, coral, and columns of air rising to the ward.
	for i = 0, 35 do
		local a, r = i * 2.4, 62 + (i * 13) % 40
		local x, z = math.sin(a) * r, math.cos(a) * r
		if math.abs(x) < 40 and math.abs(z) > 66 then continue end
		local h = 10 + (i * 7) % 16
		for n = 0, 2 do k:block("grass", x + math.sin(i + n * 1.2) * 1.2, h * (n + 1) / 3, z, 1.5 - n * 0.3, h / 3 + 0.8, 0.5, { turn = i * 33, roll = math.sin(i + n * 1.6) * 14, color = WEED, solid = false }) end
		if i % 3 == 0 then for n = 0, 2 do k:pillar("brick", x + 4 + n * 1.6, 0, z + 3 - n, 1.2, 4 + n * 1.7, { color = if i % 2 == 0 then Color3.fromRGB(216, 116, 104) else Color3.fromRGB(226, 170, 96), solid = false }) end end
	end
	-- The ward: twelve ribs of pale light far above.
	k:around(12, 58, function(x, z, turn) k:block("crystal", x, 92, z, 1, 1, 60, { turn = turn, tilt = -24, solid = false, clear = 0.55 }) end); k:pillar("crystal", 0, 104, 0, 12, 1, { solid = false, clear = 0.4 })
	k:peak("rock", -170, -4, -120, 120, 90); k:peak("rock", 180, -4, -90, 110, 76); k:peak("rock", 150, -4, 130, 120, 70)
end
