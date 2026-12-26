--!strict
-- Chapter 8: a tunnel of glass over the drowned lower city. Floors, glass walls, hatches and the air pockets
-- are the chapter's solids; here are the brass ribs, the city below, and what swims past.
local Parts = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.WaterParts)
local LIGHT, WEED = Color3.fromRGB(255, 214, 150), Color3.fromRGB(46, 108, 84)
local FLOOR = 6 -- of the sea
return function(k: any, _chapter: any)
	local _, _, runs = Parts.tunnel()
	local spots: { any } = {}
	for n, run in runs do
		-- Air pockets: rings of brass, a roof, a lamp, benches of tile.
		local p = run.pocket
		k:pillar("gold", p.x, p.y + 15, p.z, 36, 1.2, { solid = false }); k:pillar("tile", p.x, p.y + 16.2, p.z, 30, 2, { solid = false }); k:pillar("glass", p.x, p.y + 18, p.z, 18, 4, { solid = false }); k:pillar("gold", p.x, p.y + 22, p.z, 7, 1.4, { solid = false })
		k:pillar("gold", p.x, p.y + 0.02, p.z, 22, 0.1, { solid = false }); k:pillar("tile", p.x, p.y + 0.06, p.z, 20.6, 0.1, { solid = false }); k:pillar("marble", p.x, p.y + 0.1, p.z, 8, 0.1, { solid = false })
		k:lamp(p.x, p.y + 12, p.z, LIGHT, 44)
		for _, s in { -1, 1 } do
			for _, e in { -1, 1 } do k:pillar("gold", p.x + s * 17, p.y, p.z + e * 16.6, 1.8, 15, { solid = false }) end
			k:lamp(p.x + s * 15.6, p.y + 7, p.z, LIGHT, 20)
		end
		k:pillar("marble", p.x, FLOOR, p.z, 15, p.y - 3 - FLOOR, { solid = false }); k:pillar("tile", p.x, p.y - 7, p.z, 22, 4, { solid = false }); k:pillar("tile", p.x, FLOOR, p.z, 24, 4, { solid = false })
		table.insert(spots, { x = p.x, z = p.z, big = true })
		if not run.route then continue end
		-- A rib of brass every few studs along the way: two posts, a beam and a pane of roof.
		local route = run.route
		for i = 2, #route - 1 do
			local a, b = route[i], route[i + 1]
			local dx, dz = b.x - a.x, b.z - a.z
			local d = math.sqrt(dx * dx + dz * dz)
			if d < 2 then continue end
			dx /= d; dz /= d
			local count = math.max(1, math.floor(d / 12 + 0.5))
			for c = 0, count - 1 do
				local x, z = a.x + dx * d * (c + 0.5) / count, a.z + dz * d * (c + 0.5) / count
				local turn = if math.abs(dx) > 0.5 then 90 else 0
				if math.abs(dx) > 0.2 and math.abs(dz) > 0.2 then continue end
				for _, s in { -1, 1 } do k:block("gold", x + dz * s * 7.2, a.y + 13, z + dx * s * 7.2, 1.2, 15, 1.2, { solid = false }) end
				k:block("gold", x, a.y + 14, z, 15.6, 1.1, 1.2, { turn = turn, solid = false }); k:block("glass", x, a.y + 13.6, z, 14, 0.4, d / count, { turn = turn, solid = false })
				if (i + c) % 3 == 0 then k:lamp(x + dz * 6, a.y + 11, z + dx * 6, LIGHT, 22) end
			end
			if i % 6 == 0 then table.insert(spots, { x = a.x, z = a.z, big = false }) end
		end
	end
	-- The sea floor under the whole way, in wide uneven slabs.
	local x0, x1, z0, z1 = math.huge, -math.huge, math.huge, -math.huge
	for _, s in spots do x0, x1, z0, z1 = math.min(x0, s.x), math.max(x1, s.x), math.min(z0, s.z), math.max(z1, s.z) end
	for x = x0 - 130, x1 + 130, 130 do
		for z = z0 - 130, z1 + 130, 130 do k:block("sand", x, FLOOR + math.sin(x * 0.02 + z * 0.013) * 2, z, 134, 8, 134, { turn = 0, tilt = math.sin(x + z) * 1.5, solid = false, color = Color3.fromRGB(112, 128, 118) }) end
	end
	-- The drowned lower city: houses, some with a light still on, columns, weed as high as towers.
	for i, s in spots do
		for n = 0, 2 do
			local a, r = i * 2.1 + n * 2.2, 34 + (i * 17 + n * 29) % 46
			local x, z = s.x + math.sin(a) * r, s.z + math.cos(a) * r
			local h, w, turn = 14 + (i * 7 + n * 5) % 18, 18 + (i * 3 + n) % 9, i * 37 + n * 50
			k:block("stone", x, FLOOR + h, z, w, h, w * 0.8, { turn = turn, roll = (i % 3) * 3 - 3, solid = false, color = Color3.fromRGB(120, 134, 134) })
			k:block("tile", x, FLOOR + h + 2.4, z, w * 1.3, 2.4, w * 1.1, { turn = turn, roll = (i % 3) * 3 - 3, solid = false }); k:block("tile", x, FLOOR + h + 5, z, w * 0.9, 2.8, w * 0.7, { turn = turn, roll = (i % 3) * 3 - 3, solid = false })
			if (i + n) % 2 == 0 then k:block("crystal", x, FLOOR + h * 0.7, z, w * 1.02, 3, w * 0.24, { turn = turn, solid = false, color = Color3.fromRGB(120, 210, 220) }) end
		end
		local a = i * 1.7 + 1
		local x, z = s.x + math.sin(a) * 24, s.z + math.cos(a) * 24
		local tall = 34 + (i * 11) % 34
		for n = 0, 3 do k:block("grass", x + math.sin(i + n) * 2, FLOOR + tall * (n + 1) / 4, z + math.cos(n * 2) * 1.4, 3 - n * 0.5, tall / 4 + 1.4, 0.8, { turn = i * 40 + n * 20, roll = math.sin(i + n * 1.5) * 12, color = WEED, solid = false }) end
		-- A shoal, turning together.
		local sx, sz, sy = s.x - math.sin(a) * 26, s.z - math.cos(a) * 26, 58 + (i * 13) % 26
		for n = 0, 4 do k:block("crystal", sx + math.sin(n * 2.3) * 5, sy + (n * 5) % 7, sz + math.cos(n * 1.7) * 6, 0.4, 0.9, 2.2, { turn = i * 60 + n * 6, solid = false, color = if i % 2 == 0 then Color3.fromRGB(255, 196, 110) else Color3.fromRGB(190, 230, 240) }) end
	end
	-- Two whales, far off, and the shadow of something longer below the last stretches.
	for i, at in { { runs[2].pocket, 90, 34, 1 }, { runs[5].pocket, -100, 44, -1 } } :: { any } do
		local p = at[1]
		local x, y, z, s = p.x + at[2], p.y + at[3], p.z, at[4]
		local hide = Color3.fromRGB(58, 86, 110)
		k:block("shell", x, y + 9, z, 18, 18, 46, { turn = 14 * s, color = hide, solid = false }); k:block("shell", x + 5 * s, y + 6, z - 28, 14, 12, 20, { turn = 14 * s, color = hide, solid = false }); k:block("shell", x - 9 * s, y + 7, z + 34, 9, 8, 28, { turn = 18 * s, color = hide, solid = false }); k:block("shell", x - 14 * s, y + 6, z + 50, 26, 2, 10, { turn = 18 * s, color = hide, solid = false })
		k:block("marble", x + 2 * s, y - 6, z - 8, 13, 4, 40, { turn = 14 * s, color = Color3.fromRGB(150, 170, 176), solid = false }); for _, e in { -1, 1 } do k:block("shell", x + e * 15, y - 2, z - 10, 16, 2, 8, { turn = 14 * s, roll = e * -20, color = hide, solid = false }) end
		if i == 2 then break end
	end
	local far = runs[#runs].pocket
	for i = 0, 9 do k:block("shell", far.x - 60 + i * 15, 34 + math.sin(i * 1.3) * 9, far.z + 90 + math.cos(i * 0.8) * 16, 17, 11, 11, { roll = math.cos(i * 1.3) * 26, solid = false, color = Color3.fromRGB(26, 62, 84) }) end
	-- The gate to the deep at the end.
	k:gate("marble", far.x, far.z - 24, 22, 20, 0, far.y); k:block("hush", far.x, far.y + 18, far.z - 26, 21, 18, 1, { solid = false }); k:wall(far.x, far.y + 16, far.z - 19, 36, 20, 2)
	local first = runs[0].pocket
	k:wall(first.x, first.y + 16, first.z + 19, 36, 20, 2); k:block("tile", first.x, first.y + 14, first.z + 19.5, 16, 14, 1, { solid = false }); k:block("gold", first.x, first.y + 8, first.z + 18.8, 4, 4, 0.6, { roll = 45, solid = false })
end
