--!strict
-- Chapter 6: three long pools in a cave of ice, the bells that freeze them and the mirrors that thaw them.
-- The ice sheets, the two walls and the icefalls are the chapter's solids.
local Parts = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.WaterParts)
local COLD, SUN = Color3.fromRGB(150, 226, 255), Color3.fromRGB(255, 214, 130)
return function(k: any, chapter: any)
	k:court("slate", 86)
	-- The cave: rough walls of rock and ice that lean in, and a vault with a hole for the sun.
	k:around(28, 74, function(x, z, turn, i)
		local h = 34 + (i * 11) % 14
		k:block(if i % 3 == 0 then "ice" else "rock", x, h, z, 20, h, 14, { turn = turn + (i % 5) * 4 - 8, tilt = -6, solid = false, clear = 0 })
		k:block("slate", x * 0.95, 9 + (i * 5) % 7, z * 0.95, 15, 9 + (i * 5) % 7, 9, { turn = turn + i * 13, solid = false })
		k:block("rock", x * 0.8, 66, z * 0.8, 24, 24, 20, { turn = turn, tilt = -48, solid = false })
	end)
	k:around(12, 40, function(x, z, turn, i) if z > -6 or math.abs(x) > 24 then k:block("slate", x, 76, z, 26, 10, 26, { turn = turn + i * 9, solid = false }) end end)
	-- Hanging ice.
	for i = 0, 33 do
		local x, z = ((i * 37) % 112) - 56, ((i * 61) % 112) - 56
		local h = 8 + (i * 7) % 12
		k:block("ice", x, 60, z, 2.6, h, 2.6, { turn = i * 25, solid = false }); k:block("ice", x, 60 - h, z, 1.3, h * 0.5, 1.3, { turn = i * 25 + 40, solid = false })
	end
	-- Edges of the pools, and light under the water.
	for _, c in Parts.CHANNELS do
		for i, z in { c[1], c[2] } do
			local out = if i == 1 then -0.5 else 0.5
			k:block("marble", 0, 0.16, z + out, 118, 0.4, 1.2, { solid = false })
			for n = 0, 9 do if n ~= 4 and n ~= 5 then k:block("ice", -52 + n * 11.6 + (n % 3) * 2, 0.5, z - out * 1.6, 5 + n % 4, 0.6, 1.8, { turn = (n % 5) * 6 - 12, solid = false }) end end
		end
		for n = -3, 3 do if n ~= 0 then k:lamp(n * 16, 0.4, (c[1] + c[2]) / 2, COLD, 24) end end
	end
	-- Lilies of frost, away from where one walks.
	for i = 0, 15 do
		local c = Parts.CHANNELS[i % 3 + 1]
		local x = (if i % 2 == 0 then 1 else -1) * (16 + (i * 13) % 38)
		k:pillar("ice", x, 0, c[1] + 4 + (i * 5) % (c[2] - c[1] - 7), 4 + i % 3, 0.3, { solid = false }); k:ball("crystal", x, 0.3, c[1] + 4 + (i * 5) % (c[2] - c[1] - 7), 1, { solid = false })
	end
	k:pillar("marble", Parts.ISLET.x, -0.4, Parts.ISLET.z, 13, 0.6, { solid = false }); k:pillar("tile", Parts.ISLET.x, 0.1, Parts.ISLET.z, 11, 0.15, { solid = false })
	-- The two walls: blue friezes and a gate of marble round each icefall.
	for _, s in chapter.solids do
		if s.look ~= "marble" then continue end
		k:block("tile", s.x, 15.4, s.z, s.w + 1, 1.6, 4, { solid = false }); k:block("tile", s.x, 10, s.z, s.w, 2.4, 2.8, { solid = false }); k:block("gold", s.x, 7.4, s.z, s.w, 0.4, 2.8, { solid = false })
		for i = -2, 2 do k:pillar("marble", s.x + i * 11, 0, s.z, 3.4, 15, { solid = false }) end
	end
	for _, z in { -14.5, -47 } do
		for _, side in { -1, 1 } do k:block("marble", side * 8.4, 20, z, 3.6, 20, 5, { solid = false }); k:block("gold", side * 8.4, 16, z, 3.9, 0.8, 5.3, { solid = false }); k:lamp(side * 8.4, 20, z, COLD, 24) end
		k:block("marble", 0, 23, z, 24, 3.4, 5.4, { solid = false }); k:block("tile", 0, 25.4, z, 28, 2.4, 8, { solid = false })
	end
	-- Shafts of sun: one on each mirror, through the hole in the vault.
	for _, d in chapter.devices do
		if d.kind == "mirror" then
			k:pillar("glow", d.x, 0.1, d.z, 7, 0.1, { solid = false, color = SUN, clear = 0.4 }); k:block("glow", d.x + 5, 62, d.z - 4, 4, 62, 4, { roll = -9, tilt = -7, solid = false, color = SUN, clear = 0.86, shade = false })
		else
			k:pillar("ice", d.x, 0, d.z, 7.4, 0.24, { solid = false })
			for i = 0, 5 do local a = i * math.pi / 3; k:block("ice", d.x + math.sin(a) * 4.2, 1.8, d.z + math.cos(a) * 4.2, 0.8, 2, 0.8, { turn = i * 60, roll = 12, solid = false }) end
		end
	end
	-- The way in and the way out.
	k:gate("marble", 0, 59, 16, 16); k:block("hush", 0, 15, 62, 15, 15, 1, { solid = false })
	k:gate("marble", 0, -59, 16, 16); k:block("glow", 0, 15, -62, 15, 15, 1, { solid = false, color = Color3.fromRGB(190, 226, 240) })
end
