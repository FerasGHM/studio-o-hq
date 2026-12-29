--!strict
-- The Kennel Master: a Cinder Hound the size of a cart, a mane of burning stone, the chain it broke still
-- on its neck. Its seams glow while its coat is hot.
local bones: any = {
	Chest = { at = { 0, 8, -1 } }, Neck = { at = { 0, 9.4, -4.4 }, on = "Chest" }, Head = { at = { 0, 10.6, -6.6 }, on = "Neck" }, Jaw = { at = { 0, 9.2, -8 }, on = "Head" },
	Tail = { at = { 0, 9, 6 } }, Tip = { at = { 0, 10.6, 9.4 }, on = "Tail" }, Chain = { at = { 0, 7.6, -5 }, on = "Neck" },
}
local parts: { any } = {
	{ "basalt", 0, 8, -2.4, 7, 6.4, 6.4, on = "Chest" }, { "basalt", 0, 8.2, 2, 5.6, 5, 5.6 }, { "basalt", 0, 7.8, 5, 5, 4.6, 3 }, { "hush", 0, 5.6, 0.6, 4.4, 1.6, 8 },
	-- seams in the coat
	{ "ember", -3.56, 8.4, -2.6, 0.2, 0.5, 5, on = "Chest", turn = { 24, 0, 0 } }, { "ember", 3.56, 8.4, -2.6, 0.2, 0.5, 5, on = "Chest", turn = { -24, 0, 0 } }, { "ember", -2.86, 8, 2.4, 0.2, 0.4, 4.4, turn = { -30, 0, 0 } }, { "ember", 2.86, 8, 2.4, 0.2, 0.4, 4.4, turn = { 30, 0, 0 } },
	-- neck and collar
	{ "basalt", 0, 9.8, -5.2, 4.8, 4.8, 3.6, on = "Neck", turn = { 24, 0, 0 } }, { "iron", 0, 9.4, -5.6, 5.4, 5.4, 1, on = "Neck", turn = { 24, 0, 0 } },
	{ "gold", 0, 6.6, -6.6, 1.4, 1.4, 0.5, on = "Neck", turn = { 24, 0, 0 } },
	{ "iron", 2.2, 6.4, -5.4, 0.5, 1.5, 0.9, on = "Chain" }, { "iron", 2.2, 5.2, -5.4, 0.9, 1.5, 0.5, on = "Chain" }, { "iron", 2.2, 4, -5.4, 0.5, 1.5, 0.9, on = "Chain" }, { "iron", 2.2, 2.9, -5.4, 0.9, 1.3, 0.5, on = "Chain", turn = { 0, 0, 20 } },
	-- head
	{ "basalt", 0, 11.4, -8, 4.2, 3.6, 3.8, on = "Head" }, { "basalt", 0, 10.7, -10.8, 2.8, 2, 3, on = "Head" }, { "hush", 0, 11.3, -12.2, 1.4, 0.9, 0.6, on = "Head" }, { "rock", 0, 12.9, -9.2, 3.4, 0.9, 1.8, on = "Head", turn = { -14, 0, 0 } },
	{ "basalt", 0, 9.1, -10, 2.4, 0.8, 3.8, on = "Jaw" }, { "ember", 0, 9.7, -9.8, 1.8, 0.5, 3, on = "Jaw" },
	{ "ember", -1.35, 12, -9.95, 0.8, 0.5, 0.3, on = "Head", turn = { 0, 0, -18 } }, { "ember", 1.35, 12, -9.95, 0.8, 0.5, 0.3, on = "Head", turn = { 0, 0, 18 } },
	{ "basalt", -1.7, 13.9, -7.2, 1.1, 2.6, 1.6, on = "Head", shape = "Wedge", turn = { 0, 0, 12 } }, { "basalt", 1.7, 13.2, -7.2, 1.1, 1.4, 1.6, on = "Head", shape = "Wedge", turn = { 0, 0, -12 } }, -- one ear is torn
	-- tail
	{ "basalt", 0, 9.8, 7.6, 1.5, 1.5, 4.4, on = "Tail", turn = { 24, 0, 0 } }, { "ember", 0, 11.6, 10.6, 1.7, 1.7, 2.8, on = "Tip", turn = { 30, 0, 0 } }, { "glow", 0, 12.7, 12.2, 0.9, 0.9, 1.8, on = "Tip", turn = { 40, 0, 0 } },
}
for _, e in { -1, 1 } do for i = 0, 1 do table.insert(parts, { "marble", e * 0.95, 9.75, -11.6 + i * 1.3, 0.4, 0.9, 0.4, on = "Head", shape = "Wedge" }); table.insert(parts, { "marble", e * 0.75, 9.8, -11.3 + i * 1.3, 0.35, 0.7, 0.35, on = "Jaw", shape = "Wedge" }) end end
-- The mane: rows of stone spikes, burning between them.
for row = 0, 5 do
	local z, y = -6.6 + row * 2.1, 13 - math.abs(row - 1) * 0.45
	local on = if row < 2 then "Neck" elseif row < 4 then "Chest" else nil
	table.insert(parts, { "ember", 0, y - 0.6, z, 1.1, 2.4 - row * 0.2, 1.3, on = on, turn = { -26, 0, 0 } })
	if row < 4 then for _, e in { -1, 1 } do table.insert(parts, { "rock", e * (2 + row * 0.2), y - 1.4, z + 0.4, 0.9, 3.2 - row * 0.4, 1.2, on = on, turn = { -30, 0, e * -28 } }) end end
end
for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
	for _, e in { { "F", -3.4, 2.5 }, { "B", 4.6, 2.1 } } :: { { any } } do
		local name, x = "Leg" .. e[1] .. s[1], s[2] * 2.7
		bones[name] = { at = { x, 7, e[2] } }
		table.insert(parts, { "basalt", x, 5.6, e[2], e[3], 4.6, e[3] * 1.3, on = name })
		table.insert(parts, { "basalt", x, 2.4, e[2] + 0.3, e[3] * 0.7, 3.8, e[3] * 0.8, on = name })
		table.insert(parts, { "rock", x, 0.7, e[2] - 0.5, e[3] * 1.15, 1.4, e[3] * 1.6, on = name })
		table.insert(parts, { "ember", x, 1.5, e[2] - 0.4, e[3] * 1.2, 0.25, e[3] * 1.3, on = name })
		for c = -1, 1 do table.insert(parts, { "marble", x + c * 0.8, 0.4, e[2] - 0.6 - e[3] * 0.85, 0.35, 0.5, 0.8, on = name, shape = "Wedge" }) end
	end
end
local crouch = { all = { -5, 0, 0, up = -1.4, on = -1.6 }, Head = { 14, 0, 0 }, Neck = { -20, 0, 0 }, Jaw = { -26, 0, 0 }, LegFL = { 34, 0, 0 }, LegFR = { 34, 0, 0 }, LegBL = { 24, 0, 0 }, LegBR = { 24, 0, 0 } }
return {
	creature = {
		bones = bones, parts = parts, stride = 17,
		poses = {
			rest = { Neck = { -8, 0, 0 } }, show = crouch, Charge = crouch,
			Bite = { all = { 8, 0, 0, on = -1.2 }, Neck = { 34, 0, 0 }, Head = { 16, 0, 0 }, Jaw = { -44, 0, 0 } },
			Howl = { all = { 14, 0, 0, up = 0.4 }, Neck = { 40, 0, 0 }, Head = { 34, 0, 0 }, Jaw = { -34, 0, 0 }, Tail = { -30, 0, 0 } },
			Shake = { all = { 0, 0, 14 }, Chest = { 0, 0, -26 }, Neck = { 0, 0, 34 }, Head = { 0, 0, 24 } },
			open = { all = { 0, 0, 0, up = -1.2 }, Neck = { -26, 0, 0 }, Head = { 20, 0, 0 }, Jaw = { -26, 0, 0 }, LegFL = { 18, 0, -10 }, LegFR = { 18, 0, 10 }, LegBL = { -16, 0, -10 }, LegBR = { -16, 0, 10 }, Tail = { 34, 0, 0 } },
			shift = { all = { 20, 0, 0, up = 1.4 }, Neck = { 30, 0, 0 }, Head = { 20, 0, 0 }, Jaw = { -46, 0, 0 }, LegFL = { 60, 0, 0 }, LegFR = { 44, 0, 0 } },
			dead = { all = { 0, 0, 0, up = -4.6 }, Neck = { -34, 0, 0 }, Head = { 28, 20, 0 }, LegFL = { 80, 0, 0 }, LegFR = { 80, 0, 0 }, LegBL = { 74, 0, 0 }, LegBR = { 74, 0, 0 }, Tail = { 40, 30, 0 } }, -- it lies down
		},
		sway = { Tail = { 0, 18, 0, every = 1.6 }, Tip = { 0, 22, 0, every = 1.6, late = -0.8 }, Chest = { 1.5, 0, 0, every = 2.6 }, Chain = { 14, 0, 9, every = 1.4 } },
		walk = { LegFL = { 34, 0, 0 }, LegFR = { -34, 0, 0 }, LegBL = { -34, 0, 0 }, LegBR = { 34, 0, 0 }, Neck = { 6, 0, 0 } },
	},
	-- Steam where its hot coat stands on wet ground; the framework's blows do the rest.
	on = { steam = function(info: any, scene: any) scene.burst(info.x, 3, info.z, "Water", 7) end },
}
