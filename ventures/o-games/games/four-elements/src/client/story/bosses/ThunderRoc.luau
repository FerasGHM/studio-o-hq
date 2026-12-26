--!strict
-- The Thunder Roc: body and poses. Lightning, charged ground and warnings are drawn by the framework.
-- Format: client/story/Creature. Owner: Guardian Fights (stream 10). Its attacks: shared/content/Guardians/ThunderRoc.
local SLATE, PALE, NIGHT = { 78, 88, 124 }, { 206, 214, 234 }, { 44, 48, 74 }
local bones: any = {
	Neck = { at = { 0, 7.6, -3.4 } }, Head = { at = { 0, 9.4, -5.6 }, on = "Neck" }, Beak = { at = { 0, 9, -6.8 }, on = "Head" }, Tail = { at = { 0, 6.4, 4 } },
}
local parts: { any } = {
	{ "fur", 0, 6.6, -1, 4.6, 4.2, 6, color = SLATE }, { "fur", 0, 6.4, 2.8, 3.6, 3.2, 3.6, color = SLATE }, { "fur", 0, 5.3, -1.6, 3.6, 2.4, 5, color = PALE },
	{ "fur", 0, 8.3, -4.3, 2.9, 3.4, 2.9, on = "Neck", color = SLATE, turn = { -34, 0, 0 } }, { "fur", 0, 7.2, -5, 2.5, 2.4, 1.6, on = "Neck", color = PALE, turn = { -34, 0, 0 } },
	{ "fur", 0, 9.9, -6.2, 2.6, 2.4, 2.8, on = "Head", color = PALE }, { "gold", 0, 9.9, -8.2, 1.3, 1.1, 1.8, on = "Head" }, { "gold", 0, 9.4, -9.2, 0.9, 1.4, 0.8, on = "Head", turn = { -16, 0, 0 } }, { "gold", 0, 9.1, -7.9, 1, 0.45, 1.5, on = "Beak" },
	{ "storm", -1.2, 10.3, -7.2, 0.3, 0.45, 0.8, on = "Head", turn = { 0, 0, -18 } }, { "storm", 1.2, 10.3, -7.2, 0.3, 0.45, 0.8, on = "Head", turn = { 0, 0, 18 } }, { "fur", 0, 10.9, -7.1, 2.8, 0.5, 1.4, on = "Head", color = NIGHT, turn = { -12, 0, 0 } },
}
for n = -1, 1 do -- crest and tail feathers
	table.insert(parts, { "storm", n * 0.7, 11.9, -4.5 + math.abs(n) * 0.3, 0.3, 0.5, 2.8, on = "Head", turn = { 34, n * 12, 0 } })
	table.insert(parts, { "fur", n * 1.7, 6.2, 7, 1.7, 0.35, 6.4, on = "Tail", color = if n == 0 then SLATE else NIGHT, turn = { 4, n * 15, 0 } })
	table.insert(parts, { "storm", n * 2.35, 6.4, 9.9, 0.7, 0.2, 1.4, on = "Tail", turn = { 4, n * 15, 0 } })
end
for _, s in { -1, 1 } do
	local side = if s < 0 then "L" else "R"
	local w1, w2, w3, leg = "Wing" .. side, "Mid" .. side, "Tip" .. side, "Leg" .. side
	bones[w1] = { at = { 2 * s, 7.8, -1.6 } }
	bones[w2] = { at = { 7.4 * s, 7.8, -2 }, on = w1 }
	bones[w3] = { at = { 13 * s, 7.8, -1.4 }, on = w2 }
	bones[leg] = { at = { 1.3 * s, 4.8, 1.6 } }
	table.insert(parts, { "fur", 4.7 * s, 7.9, -1.9, 5.8, 1.3, 2.6, on = w1, color = SLATE })
	table.insert(parts, { "fur", 10.3 * s, 7.9, -1.9, 6, 1, 2.2, on = w2, color = SLATE, turn = { 0, -5 * s, 0 } })
	table.insert(parts, { "fur", 15 * s, 7.9, -1, 4.6, 0.8, 1.8, on = w3, color = SLATE, turn = { 0, -16 * s, 0 } })
	table.insert(parts, { "storm", 7.6 * s, 8.5, -2.7, 10.4, 0.25, 0.35, on = w1 })
	for n = 0, 3 do table.insert(parts, { "fur", (3 + n * 1.55) * s, 7.6, 1.6, 1.45, 0.3, 5 + n * 0.3, on = w1, color = if n % 2 == 0 then NIGHT else SLATE, turn = { -3, 3 * n * s, 0 } }) end
	for n = 0, 3 do table.insert(parts, { "fur", (8.6 + n * 1.45) * s, 7.6, 1.6 + n * 0.1, 1.35, 0.28, 5.8, on = w2, color = if n % 2 == 0 then NIGHT else SLATE, turn = { -3, (8 + 5 * n) * s, 0 } }) end
	for n = 0, 4 do
		table.insert(parts, { "fur", (14.2 + n * 1.05) * s, 7.7, 1.5 - n * 0.55, 1.1, 0.25, 6.6 - n * 0.5, on = w3, color = if n % 2 == 0 then NIGHT else SLATE, turn = { -2, (28 + 12 * n) * s, 0 } })
		table.insert(parts, { "storm", (15.7 + n * 1.45) * s, 7.75, 4.1 - n * 1.05, 0.6, 0.18, 1, on = w3, turn = { -2, (28 + 12 * n) * s, 0 } })
	end
	table.insert(parts, { "fur", 1.3 * s, 3.9, 1.6, 1.4, 2.4, 1.6, on = leg, color = PALE })
	table.insert(parts, { "gold", 1.3 * s, 2, 1.4, 0.6, 2, 0.6, on = leg })
	for t = -1, 1 do table.insert(parts, { "gold", (1.3 + t * 0.5) * s, 0.8, 0.6, 0.4, 0.5, 1.9, on = leg, turn = { -22, -t * 18 * s, 0 } }) end
	table.insert(parts, { "gold", 1.3 * s, 0.8, 2.2, 0.4, 0.5, 1.2, on = leg, turn = { 22, 0, 0 } })
end
-- a: whole wing, b: from the middle, c: the tip; up is positive on both sides. back: swept toward the tail.
local function wings(a: number, b: number, c: number, back: number, more: any?): any
	local out: any = { WingL = { 0, back, -a }, WingR = { 0, -back, a }, MidL = { 0, back, -b }, MidR = { 0, -back, b }, TipL = { 0, back * 0.6, -c }, TipR = { 0, -back * 0.6, c } }
	for k, v in more or {} do out[k] = v end
	return out
end
local dive = wings(24, -10, -12, 34, { all = { -40, 0, 0 }, Neck = { 22, 0, 0 }, Beak = { -26, 0, 0 }, LegL = { -50, 0, 0 }, LegR = { -50, 0, 0 } })
local spread = wings(38, 12, 14, -8, { all = { 26, 0, 0 }, Neck = { 10, 0, 0 }, Beak = { -34, 0, 0 }, LegL = { 30, 0, 0 }, LegR = { 30, 0, 0 } })
local talons = wings(52, 14, 8, 6, { all = { 40, 0, 0 }, Neck = { -34, 0, 0 }, LegL = { 40, 0, 0 }, LegR = { 40, 0, 0 }, Tail = { -26, 0, 0 } })
local down = wings(-20, -22, -10, 4, { all = { 0, 0, 0, up = -3.2 }, Neck = { -34, 0, 10 }, Head = { -14, 0, 8 }, Beak = { -22, 0, 0 }, LegL = { 70, 0, 0 }, LegR = { 70, 0, 0 } })
local tilt = wings(20, 6, 4, 0, { all = { 0, 0, 34 }, Neck = { 0, -20, 0 } })

return {
	creature = {
		bones = bones, parts = parts, scale = 1.15,
		poses = {
			rest = {}, show = spread, open = down, shift = spread, dead = wings(-18, -16, -8, 0, { all = { 0, 0, 176, up = 8 } }),
			Lightning = spread, ChainLightning = spread, StormFront = spread, ForkedBolt = spread, EyeOfTheStorm = spread, ThunderRing = spread,
			Dive = dive, DiveTheFar = dive, TalonDrop = talons, TwinTalons = talons, WingGust = wings(-30, -14, -8, -22, { all = { 34, 0, 0 } }), Downburst = wings(-30, -14, -8, -22, { all = { 34, 0, 0 } }), WingSweep = tilt,
		},
		sway = { WingL = { 0, 0, 17, every = 1.5 }, WingR = { 0, 0, -17, every = 1.5 }, MidL = { 0, 0, 13, every = 1.5, late = -0.7 }, MidR = { 0, 0, -13, every = 1.5, late = -0.7 }, TipL = { 0, 0, 12, every = 1.5, late = -1.3 }, TipR = { 0, 0, -12, every = 1.5, late = -1.3 }, all = { 0, 0, 0, every = 1.5, late = 1.6, up = 0.6 }, Tail = { 5, 0, 0, every = 1.5 } },
	},
}
