--!strict
-- The Burrower Queen: plated like the rock she digs in, a mouth of four jaws, two digging claws and a crown.
-- Half of her stays in the sand. Rules: shared/content/Chapters/EarthBosses.
local SHELL, RIDGE, SOFT, BONE = { 122, 78, 62 }, { 168, 112, 78 }, { 222, 168, 116 }, { 236, 218, 186 }
local AMBER = { 255, 170, 70 }
local bones: any = {
	Low = { at = { 0, -2, 2 } }, Mid = { at = { 0, 4, 1.6 }, on = "Low" }, Neck = { at = { 0, 8.4, 0.8 }, on = "Mid" }, Head = { at = { 0, 11.6, 0 }, on = "Neck" },
	JawU = { at = { 0, 14, -1.4 }, on = "Head" }, JawD = { at = { 0, 11.2, -1.4 }, on = "Head" }, JawL = { at = { -1.8, 12.6, -1.4 }, on = "Head" }, JawR = { at = { 1.8, 12.6, -1.4 }, on = "Head" },
	ClawL = { at = { -3.2, 6.6, 0 }, on = "Mid" }, ClawR = { at = { 3.2, 6.6, 0 }, on = "Mid" }, HookL = { at = { -7.4, 7.6, -1.4 }, on = "ClawL" }, HookR = { at = { 7.4, 7.6, -1.4 }, on = "ClawR" },
}
local parts: { any } = {}
local function add(p: any) table.insert(parts, p) end
-- Rings of the body: a dark plate, a lighter ridge that stands out, a soft belly in front.
for i, r in { { "Low", -3, 2, 8.4 }, { "Low", 0.4, 1.9, 7.8 }, { "Mid", 3.8, 1.6, 7 }, { "Mid", 6.8, 1.2, 6.2 }, { "Neck", 9.4, 0.7, 5.2 } } :: { { any } } do
	local w = r[4]
	add({ "rock", 0, r[2], r[3], w, 3.6, w * 0.82, on = r[1], color = SHELL })
	add({ "rock", 0, r[2] + 1.2, r[3] + 0.3, w + 0.9, 1, w * 0.82 + 0.9, on = r[1], color = RIDGE })
	add({ "sand", 0, r[2] - 0.2, r[3] - w * 0.4, w * 0.62, 2.5, 0.8, on = r[1], color = SOFT })
	add({ "marble", 0, r[2] + 1.6, r[3] + w * 0.5, 0.9, 2.2 - i * 0.15, 1.6, on = r[1], turn = { 28, 0, 0 }, color = BONE })
	for _, x in { -1, 1 } do
		add({ "crystal", x * w * 0.52, r[2] - 0.4, r[3], 0.3, 0.9, 1.3, on = r[1], color = AMBER })
		add({ "marble", x * (w * 0.5 + 0.4), r[2] + 1.5, r[3] + 1.4, 0.7, 1.6, 0.7, on = r[1], turn = { 20, 0, x * -40 }, color = BONE })
	end
end
-- Head and throat.
add({ "rock", 0, 12.6, 0.4, 4.8, 4, 4, on = "Head", color = SHELL })
add({ "rock", 0, 14, 0.9, 5.2, 1.4, 3.6, on = "Head", color = RIDGE })
add({ "ember", 0, 12.6, -1.75, 2.8, 2.6, 0.4, on = "Head", color = { 232, 96, 40 } })
for _, x in { -1, 1 } do
	add({ "ember", x * 2.45, 13.4, -0.5, 0.35, 0.7, 1.1, on = "Head", color = { 255, 214, 110 } }); add({ "ember", x * 2.45, 12.3, -0.3, 0.35, 0.5, 0.7, on = "Head", color = { 255, 214, 110 } })
end
-- The crown: five long horns.
for i = -2, 2 do
	add({ "marble", i * 1.15, 16.4 - math.abs(i) * 0.55, 1.4, 0.75, 4.4 - math.abs(i) * 0.7, 0.8, on = "Head", turn = { 24, 0, i * -13 }, color = BONE })
	add({ "gold", i * 1.05, 14.9, 1, 1, 0.5, 1.1, on = "Head", turn = { 24, 0, i * -13 } })
end
-- Four jaws that close to a point.
for _, j in { { "JawU", 0, 14, 0 }, { "JawD", 0, 11.2, 180 }, { "JawL", -1.8, 12.6, 90 }, { "JawR", 1.8, 12.6, -90 } } :: { { any } } do
	local a = math.rad(j[4])
	local up, side = math.cos(a), -math.sin(a)
	add({ "rock", j[2], j[3], -2.8, 2.8, 1.1, 3, on = j[1], turn = { 0, 0, j[4] }, color = RIDGE })
	add({ "rock", j[2] - side * 0.4, j[3] - up * 0.4, -4.6, 1.8, 0.9, 1.8, on = j[1], turn = { 0, 0, j[4] }, color = SHELL })
	add({ "marble", j[2] - side * 0.9, j[3] - up * 0.9, -5.7, 0.7, 1.5, 0.8, on = j[1], turn = { 0, 0, j[4] }, color = BONE })
	add({ "marble", j[2] - side * 0.7, j[3] - up * 0.7, -3.4, 0.5, 1, 0.5, on = j[1], turn = { 0, 0, j[4] }, color = BONE })
end
-- Claws for digging.
for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
	local x, c, h = s[2], "Claw" .. s[1], "Hook" .. s[1]
	add({ "rock", x * 5.2, 7.1, -0.7, 4.6, 1.7, 1.8, on = c, turn = { 0, x * 14, x * 10 }, color = SHELL }); add({ "rock", x * 7.3, 7.6, -1.4, 2.3, 2.3, 2.3, on = c, color = RIDGE })
	add({ "rock", x * 7.8, 5.6, -3.2, 1.8, 1.8, 4.8, on = h, turn = { -34, 0, 0 }, color = SHELL })
	for n = -1, 1 do add({ "marble", x * 7.8 + n * 0.75, 3.2, -5.6, 0.55, 0.9, 3.4, on = h, turn = { -52, 0, 0 }, color = BONE }) end
end
local WIDE = { JawU = { 46, 0, 0 }, JawD = { -46, 0, 0 }, JawL = { 0, 46, 0 }, JawR = { 0, -46, 0 } }
local function jaws(more: any, share: number?): any
	local out = table.clone(more)
	for k, v in WIDE do out[k] = { v[1] * (share or 1), v[2] * (share or 1), 0 } end
	return out
end
return {
	creature = {
		bones = bones, parts = parts,
		poses = {
			rest = jaws({}, 0.2), show = jaws({ Neck = { 14, 0, 0 } }, 0.6),
			Burst = jaws({ Neck = { 34, 0, 0 }, Head = { 38, 0, 0 }, ClawL = { 0, 0, -44 }, ClawR = { 0, 0, 44 } }), Hunt = jaws({ Neck = { 30, 0, 0 }, Head = { 34, 0, 0 }, ClawL = { 60, 0, -20 }, ClawR = { 60, 0, 20 } }, 0.7),
			-- Only horns and claws cut through the sand.
			Ridge = jaws({ Low = { -30, 0, 0 }, Mid = { -40, 0, 0 }, Neck = { 30, 0, 0 }, Head = { 40, 0, 0 }, ClawL = { 80, 0, -30 }, ClawR = { 80, 0, 30 } }, 0.2),
			Swallow = jaws({ Neck = { 42, 0, 0 }, Head = { 44, 0, 0 }, ClawL = { 0, 30, -20 }, ClawR = { 0, -30, 20 } }, 1.4),
			Spit = jaws({ Mid = { 12, 0, 0 }, Neck = { 20, 0, 0 }, Head = { -18, 0, 0 }, ClawL = { 20, 0, -30 }, ClawR = { 20, 0, 30 } }, 1.1),
			SpitHit = jaws({ Mid = { -14, 0, 0 }, Neck = { -20, 0, 0 }, Head = { 10, 0, 0 }, ClawL = { -10, 0, -30 }, ClawR = { -10, 0, 30 } }, 1.4),
			-- Tired: she hangs forward over the sand, head low, in reach of every strike.
			open = jaws({ Low = { -10, 0, 0, up = -1 }, Mid = { -36, 0, 0 }, Neck = { -34, 0, 0 }, Head = { 32, 0, 8 }, ClawL = { 30, 0, 14 }, ClawR = { 30, 0, -14 } }, 0.5),
			shift = jaws({ Neck = { 40, 0, 0 }, Head = { 20, 0, 0 }, ClawL = { 0, 0, -60 }, ClawR = { 0, 0, 60 } }),
			dead = jaws({ Low = { 0, 0, 34, up = -2 }, Mid = { 0, 0, 40 }, Neck = { 0, 0, 26 }, ClawL = { 30, 0, 40 }, ClawR = { 30, 0, -40 } }, 0.3),
		},
		sway = { Mid = { 0, 0, 3, every = 2.6 }, Neck = { 0, 6, 3, every = 2.1 }, HookL = { 10, 0, 0, every = 1.5 }, HookR = { 10, 0, 0, every = 1.8 } },
	},
}
