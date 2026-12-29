--!strict
-- The kiln hall: a long brick hall gone dark, four kilns with a sign each, and the signs again over the door.
local OCHRE = Color3.fromRGB(244, 178, 84)
-- A sign drawn from a few bars, at a place and turned about the vertical.
local function sign(k: any, what: string, x: number, y: number, z: number, turn: number, s: number)
	local a = math.rad(turn)
	local function bar(u: number, v: number, w: number, h: number, roll: number, shape: string?)
		k:block("glow", x + math.cos(a) * u * s, y + v * s + h * s / 2, z - math.sin(a) * u * s, w * s, h * s, 0.35, { turn = turn, roll = roll, solid = false, color = OCHRE, shape = shape })
	end
	if what == "sun" then
		k:ball("glow", x, y, z, s * 1.8, { solid = false, color = OCHRE })
		for i = 0, 7 do local r = i * math.pi / 4; bar(math.cos(r) * 1.55, math.sin(r) * 1.55, 0.7, 0.24, math.deg(r)) end
	elseif what == "wave" then
		for row = -1, 1 do for i = -2, 1 do bar(i * 0.9 + 0.45, row * 0.8, 1.1, 0.26, if i % 2 == 0 then 32 else -32) end end
	elseif what == "peak" then
		for _, e in { -1, 1 } do bar(e * 0.95, 0, 2.7, 0.3, e * -52); bar(e * 0.42, -0.35, 1.3, 0.26, e * -52) end
		bar(0, -1.15, 3.6, 0.3, 0)
	else
		for i = 0, 2 do bar(0, 0, 3.6, 0.4, i * 60 + 90) end
	end
end
return function(k: any, _chapter: any)
	k:court("basalt", 74)
	-- Walls with buttresses, a gallery and high windows.
	for _, e in { -1, 1 } do
		k:block("brick", e * 61, 34, 0, 4, 34, 126)
		for z = -48, 48, 16 do
			k:block("basalt", e * 58.4, 30, z, 3, 30, 4)
			k:block("dark", e * 46, 33, z, 26, 1.6, 1.8, { solid = false }); k:block("dark", e * 52, 28, z, 14, 1.2, 1.4, { roll = e * 40, solid = false })
			k:block("glow", e * 58.8, 26, z + 8, 0.4, 7, 4, { solid = false, color = Color3.fromRGB(112, 78, 74) })
		end
		k:block("iron", e * 57, 13, 0, 5, 0.8, 116, { solid = false })
	end
	k:block("brick", 0, 34, 61, 126, 34, 4)
	k:block("brick", 0, 36, -53, 126, 20, 4) -- above the door wall
	k:block("dark", 0, 36, 0, 3, 2.4, 122, { solid = false })
	for z = -48, 48, 16 do k:block("dark", 0, 34, z, 74, 1.8, 2, { solid = false }) end
	for _, e in { -1, 1 } do for z = -52, 52, 26 do k:block("roof", e * 40, 42, z, 48, 1, 22, { roll = e * -14, solid = false }) end end
	-- The frieze: the order, from left to right.
	k:block("basalt", 0, 25.4, -50.8, 58, 8, 1)
	for i, what in { "sun", "wave", "peak", "star" } do
		local x = (i - 2.5) * 13.5
		k:block("dark", x, 24.6, -50.2, 9, 6.6, 0.6, { solid = false })
		sign(k, what, x, 21.3, -49.6, 0, 1.3)
	end
	-- The kilns, each with its sign on the brow.
	for _, s in { { "sun", 40, 14, 90 }, { "wave", -40, 14, -90 }, { "peak", -34, -30, -45 }, { "star", 34, -30, 45 } } :: { { any } } do
		local away = math.rad(s[4])
		local x, z = s[2] + math.sin(away) * 10, s[3] - math.cos(away) * (if s[4] % 90 == 0 then 0 else 10)
		if x > 48 then x = 50 elseif x < -48 then x = -50 end
		k:pillar("brick", x, 0, z, 13, 9)
		k:ball("brick", x, 8.4, z, 12.6)
		k:pillar("brick", x, 13, z, 5, 20, { solid = false })
		local fx, fz = s[2] - x, s[3] - z
		local d = math.sqrt(fx * fx + fz * fz)
		fx, fz = fx / d, fz / d
		local turn = math.deg(math.atan2(fx, fz))
		k:block("hush", x + fx * 6.2, 5, z + fz * 6.2, 5, 5, 1.4, { turn = turn, solid = false })
		k:block("basalt", x + fx * 6.3, 6.2, z + fz * 6.3, 7, 1.2, 1.8, { turn = turn, solid = false })
		sign(k, s[1], x + fx * 6.9, 9.2, z + fz * 6.9, turn, 1.15)
	end
	-- Rims of the two gutters, pots and stacked wood.
	for _, e in { -1, 1 } do
		for _, o in { -2.3, 2.3 } do k:block("stone", e * 18 + o, 0.35, 0, 0.6, 0.6, 68, { solid = false }) end
		for i = 0, 4 do
			k:pillar("roof", e * (44 + i % 2 * 4), 0, 36 + i * 4, 3, 3.4, { solid = false }); k:pillar("roof", e * (44 + i % 2 * 4), 3.4, 36 + i * 4, 2, 0.8, { solid = false })
			k:block("wood", e * 48, 2 + i % 3 * 2, 42 - i * 14 - 38, 5, 2, 8, { solid = false })
		end
	end
	for _, d in { { -16, 12 }, { 16, -6 }, { 0, -30 } } do k:pillar("basalt", d[1], 0, d[2], 3.4, 0.4, { solid = false }) end
end
