--!strict
-- The Sand Wyrm: the part that rises from the sand, and the islands it swallows. Format: client/story/Creature.
-- Owner: Guardian Fights (stream 10). Its attacks: shared/content/Guardians/SandWyrm.
local PLATE, BELLY, MAW = { 176, 132, 84 }, { 226, 200, 150 }, { 120, 44, 40 }
local bones: any = { Jaws = { at = { 0, 22, -5 }, on = "S6" } }
local parts: { any } = {}
-- Seven rings of the body, each on the one below, thinner toward the head.
for n = 1, 7 do
	local y = (n - 1) * 3.4
	local wide = 7.4 - n * 0.38
	local z = ({ 0, 0.6, 1.2, 1.2, 0.4, -1.2, -3 })[n]
	bones["S" .. n] = { at = { 0, y, z }, on = if n > 1 then "S" .. (n - 1) else nil }
	local on = "S" .. n
	table.insert(parts, { "sand", 0, y + 1.5, z, 3.9, wide, wide, on = on, shape = "Cylinder", turn = { 0, 0, 90 }, color = PLATE })
	table.insert(parts, { "sand", 0, y + 1.5, z - wide * 0.3, wide * 0.62, 3.5, wide * 0.5, on = on, color = BELLY })
	table.insert(parts, { "rock", 0, y + 2.6, z + wide * 0.42, wide * 0.7, 2.3, 1.7, on = on, turn = { 24, 0, 0 } })
	for _, s in { -1, 1 } do
		table.insert(parts, { "rock", s * wide * 0.44, y + 2.4, z + 0.4, 1.4, 2.2, wide * 0.55, on = on, turn = { 0, 0, -22 * s } })
		if n > 2 then table.insert(parts, { "marble", s * wide * 0.55, y + 3.1, z + 1, 0.6, 2, 0.8, on = on, turn = { 20, 0, -48 * s } }) end
	end
end
-- The head: a blunt plated wedge with four jaws that open like a flower.
table.insert(parts, { "rock", 0, 24.2, -4.4, 5.2, 3.8, 5, on = "Jaws", turn = { -20, 0, 0 } })
table.insert(parts, { "rock", 0, 26.1, -3.4, 3.4, 1.4, 4, on = "Jaws", turn = { -20, 0, 0 } })
table.insert(parts, { "ember", 0, 23.6, -7, 2.4, 2.4, 0.8, on = "Jaws", shape = "Ball", color = { 255, 150, 60 } })
for _, s in { -1, 1 } do
	table.insert(parts, { "ember", 2.3 * s, 25.2, -5.9, 0.5, 0.6, 1, on = "Jaws", color = { 255, 206, 90 }, turn = { -20, 0, 16 * s } })
	table.insert(parts, { "ember", 2.5 * s, 24.1, -5.2, 0.4, 0.45, 0.7, on = "Jaws", color = { 255, 206, 90 }, turn = { -20, 0, 16 * s } })
end
for name, j in { JawT = { 0, 25.2, 1, 0 }, JawB = { 0, 22, -1, 0 }, JawL = { -1.9, 23.6, 0, -1 }, JawR = { 1.9, 23.6, 0, 1 } } :: { [string]: { number } } do
	bones[name] = { at = { j[1], j[2], -6.4 }, on = "Jaws" }
	local flat = j[4] ~= 0
	table.insert(parts, { "rock", j[1], j[2], -8.2, if flat then 1.2 else 3.2, if flat then 3 else 1.2, 4, on = name })
	table.insert(parts, { "sand", j[1] - j[4] * 0.6, j[2] - j[3] * 0.6, -8.1, if flat then 0.3 else 2.6, if flat then 2.4 else 0.3, 3.6, on = name, color = MAW })
	for t = -1, 1, 2 do
		table.insert(parts, { "marble", j[1] - j[4] * 0.6 + (if flat then 0 else t), j[2] - j[3] * 0.6 + (if flat then t * 0.9 else 0), -10.1, 0.45, 0.45, 1.6, on = name, turn = { -28 * j[3], 28 * j[4], 0 } })
	end
end
local function bend(a: number, more: any?): any -- every ring turns a little
	local out: any = {}
	for n = 2, 7 do out["S" .. n] = { a, 0, 0 } end
	for k, v in more or {} do out[k] = v end
	return out
end
local wide = { JawT = { 40, 0, 0 }, JawB = { -40, 0, 0 }, JawL = { 0, 40, 0 }, JawR = { 0, -40, 0 } }
local function gape(p: any): any
	for k, v in wide do p[k] = v end
	return p
end
local burst, back, side = gape(bend(3, { Jaws = { 58, 0, 0 } })), gape(bend(6, { Jaws = { -20, 0, 0 } })), bend(-3, {})
for n = 2, 7 do side["S" .. n] = { -4, 0, 11 } end
local coil = bend(-7, { Jaws = { 10, 0, 0 } })

return {
	creature = {
		bones = bones, parts = parts,
		poses = {
			rest = {}, show = bend(-4), open = bend(-13, { Jaws = { -14, 0, 14 }, JawB = { -26, 0, 0 } }), shift = gape(bend(5, { Jaws = { 30, 0, 0 } })), dead = bend(-16, { Jaws = { -10, 0, 40 } }),
			Erupt = burst, FalseRipple = burst, Swallow = burst, Furrow = burst, FurrowTheFar = burst, SandTide = burst, Quicksand = burst,
			SandSpit = back, SandRain = back, TailLash = side, Backlash = side, LongCoil = side, Ripple = coil,
		},
		sway = { S3 = { 0, 0, 3, every = 3.2 }, S5 = { 2, 0, 4, every = 3.2, late = -0.8 }, S7 = { 2, 0, 5, every = 3.2, late = -1.6 }, JawL = { 0, 5, 0, every = 1.6 }, JawR = { 0, -5, 0, every = 1.6 }, JawT = { 5, 0, 0, every = 1.6 }, JawB = { -5, 0, 0, every = 1.6 } },
	},
	on = {
		-- The island tips and goes down in a ring of dust.
		island = function(info: any, scene: any)
			scene.shake(1)
			scene.sound("Quake", info.x, info.z)
			for n = 0, 5 do
				local a = n * math.pi / 3
				scene.burst(info.x + math.cos(a) * info.radius, 1, info.z + math.sin(a) * info.radius, "Earth", 8)
			end
			scene.sink("Island" .. info.n)
		end,
	},
}
