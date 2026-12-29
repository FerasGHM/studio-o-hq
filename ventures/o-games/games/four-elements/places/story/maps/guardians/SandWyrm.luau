--!strict
-- Open dunes with four stone islands, each under the ruin of an old watch post. Each island is one model,
-- Island1 to Island4, so the screens can pull it under when the Sand Wyrm swallows it.
local WARM, PALE = Color3.fromRGB(196, 150, 104), Color3.fromRGB(222, 200, 154)
return function(k: any, chapter: any)
	k:court("sand", 130)
	for _, i in chapter.islands do
		local model = Instance.new("Model")
		model.Name, model.Parent = "Island" .. i.n, k.model
		local function put(look: string, x: number, y: number, z: number, w: number, h: number, d: number, o: any)
			o.parent, o.solid = model, false
			k:block(look, i.x + x, y, i.z + z, w, h, d, o)
		end
		-- The flat top is exactly the safe circle. Nothing on it blocks anyone.
		put("stone", 0, 0.24, 0, i.radius * 2, 3, i.radius * 2, { shape = "Cylinder", color = WARM })
		put("slate", 0, 0.32, 0, i.radius * 1.5, 0.2, i.radius * 1.5, { shape = "Cylinder", color = PALE })
		put("stone", 0, 0.4, 0, i.radius * 0.7, 0.2, i.radius * 0.7, { shape = "Cylinder", color = WARM })
		for n = 0, 11 do
			local a = n / 12 * math.pi * 2 + i.n
			put("rock", math.sin(a) * i.radius, 0.7 + n * 5 % 3 * 0.35, math.cos(a) * i.radius, 3.6, 2.4, 1.8, { turn = math.deg(a) + n * 7 % 13 - 6, roll = n * 5 % 9 - 4, color = WARM })
		end
		-- A broken post on the outer side, away from the fight.
		local ox, oz = math.sign(i.x) * i.radius * 0.72, math.sign(i.z) * i.radius * 0.72
		put("stone", ox, 7 + i.n, oz, 2, 8 + i.n, 2, { shape = "Cylinder", color = PALE })
		put("stone", ox, 7.6 + i.n, oz, 3, 0.8, 3, { turn = 20, roll = 6, color = WARM })
	end
	-- Ripples in the sand.
	for n = 0, 33 do
		local a, r = n * 2.399, 6 + math.sqrt(n / 33) * 48
		k:block("sand", math.sin(a) * r, 0.14, math.cos(a) * r, 9 + n * 5 % 8, 0.3, 0.5, { turn = 24 + n * 7 % 19 - 9, solid = false, color = PALE, shade = false })
	end
	-- Dunes all round.
	k:around(20, 76, function(x, z, _, i) local w = 34 + (i * 7) % 5 * 4; k:ball("sand", x, -w * 0.3, z, w, { solid = false, color = if i % 2 == 0 then PALE else nil }) end)
	k:around(13, 128, function(x, z, _, i) local w = 90 + (i * 37) % 50; k:ball("sand", x, -w * 0.3, z, w, { solid = false, color = if i % 3 == 0 then WARM else PALE }) end, 9)
	-- What is left of an even larger one: ribs over the back of the arena.
	for n = 0, 7 do
		local z, tall = -64 - n * 9, 30 - math.abs(n - 3) * 4
		for _, s in { -1, 1 } do
			k:block("marble", s * 17, tall * 0.62, z, 2.6, tall * 0.68, 3, { roll = s * -14, solid = false, color = PALE })
			k:block("marble", s * 11.6, tall * 0.98, z, 2.2, tall * 0.46, 2.6, { roll = s * 38, solid = false, color = PALE })
		end
		k:block("marble", 0, tall * 1.06, z, 9, 3.4, 5.4, { solid = false, color = PALE })
	end
	-- Rock towers and a natural arch.
	for n, t in { { -92, -20, 54 }, { -84, 46, 38 }, { 96, 10, 62 }, { 82, -58, 44 }, { 40, 96, 48 }, { -36, 104, 58 } } do
		for i = 0, 5 do
			local w = 24 - i * 2 + (i * 5 + n) % 4 * 2
			k:block("rock", t[1] + math.sin(n + i) * 1.5, t[3] * (i + 1) / 6, t[2] + math.cos(n + i) * 1.5, w, t[3] / 6 + 1, w * 0.8, { turn = n * 40 + i * 13, color = if i % 2 == 0 then WARM else Color3.fromRGB(170, 112, 80) })
		end
	end
	for n = 0, 8 do
		local a = math.rad(n * 22.5)
		k:block("rock", 74, 4 + math.sin(a) * 30, 62 + math.cos(a) * 22, 10, 14, 13, { tilt = math.deg(a), color = if n % 2 == 0 then WARM else Color3.fromRGB(170, 112, 80) })
	end
	-- Half-buried columns by the wall.
	k:around(14, 65, function(x, z, _, i)
		if z < -50 and math.abs(x) < 26 then return end
		local h = 5 + (i * 5) % 9
		k:pillar("stone", x, -1, z, 3.6, h, { roll = (i * 7) % 19 - 9, color = PALE })
	end, 12)
	k:around(4, 58.4, function(x, z) k:lamp(x, 5, z, nil, 24); k:pillar("rock", x, 0, z, 1.6, 5) end)
end
