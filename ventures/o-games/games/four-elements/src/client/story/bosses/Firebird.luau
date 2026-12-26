--!strict
-- The Firebird, Guardian of Emberhold. It comes to the fight grey, with fire only in its seams; every phase
-- gives some of its colour back. Wings of long blades, a crown, three tail plumes.
local bones: any = {
	Body = { at = { 0, 6, 0 } }, Neck = { at = { 0, 7.4, -3 }, on = "Body" }, Head = { at = { 0, 11.4, -5 }, on = "Neck" }, Beak = { at = { 0, 11.2, -6.4 }, on = "Head" },
	WingL = { at = { -1.9, 8, -0.6 }, on = "Body" }, WingR = { at = { 1.9, 8, -0.6 }, on = "Body" }, TipL = { at = { -9.4, 8, -1 }, on = "WingL" }, TipR = { at = { 9.4, 8, -1 }, on = "WingR" },
	Tail = { at = { 0, 5.8, 4 }, on = "Body" }, PlumeL = { at = { -0.8, 5.8, 6 }, on = "Tail" }, PlumeM = { at = { 0, 5.8, 6 }, on = "Tail" }, PlumeR = { at = { 0.8, 5.8, 6 }, on = "Tail" },
	LegL = { at = { -1.3, 4, 0.8 }, on = "Body" }, LegR = { at = { 1.3, 4, 0.8 }, on = "Body" },
}
-- Coat parts are named Coat1 to Coat3: the phase in which each turns from grey to fire.
local ASH, RED, ORANGE, GOLD = { 116, 112, 116 }, { 196, 52, 34 }, { 236, 106, 40 }, { 255, 190, 84 }
local parts: { any } = {
	{ "fur", 0, 6, -0.6, 4.2, 4.2, 6.4, on = "Body", shape = "Ball", color = ASH, name = "Coat1" }, { "fur", 0, 6.2, -1.8, 3.8, 3.8, 3.6, on = "Body", color = ASH, name = "Coat1", turn = { 14, 0, 0 } }, { "fur", 0, 5.8, 2.6, 2.8, 2.6, 4, on = "Body", color = ASH, name = "Coat1", turn = { -8, 0, 0 } },
	{ "ember", 0, 5.2, -3.4, 1.7, 2.6, 1, on = "Body", turn = { 20, 0, 0 } }, { "glow", 0, 5.4, -3.8, 0.8, 1.6, 0.8, on = "Body", turn = { 20, 0, 0 } },
	{ "fur", 0, 9, -3.6, 1.9, 4.2, 2, on = "Neck", color = ASH, name = "Coat2", turn = { 22, 0, 0 } }, { "gold", 0, 10.4, -4.2, 2.1, 0.5, 2.2, on = "Neck", turn = { 22, 0, 0 } },
	{ "fur", 0, 12, -5.4, 1.9, 1.9, 2.5, on = "Head", color = ASH, name = "Coat2" }, { "gold", 0, 11.9, -7.4, 0.9, 0.8, 2, on = "Head", shape = "Wedge", turn = { 0, 180, 0 } }, { "gold", 0, 11.2, -7, 0.8, 0.4, 1.4, on = "Beak" },
	{ "glow", -0.98, 12.3, -5.9, 0.15, 0.45, 0.7, on = "Head" }, { "glow", 0.98, 12.3, -5.9, 0.15, 0.45, 0.7, on = "Head" },
	{ "ember", 0, 14, -4.4, 0.35, 3, 0.9, on = "Head", turn = { -28, 0, 0 } }, { "ember", -0.6, 13.6, -4.2, 0.3, 2.4, 0.8, on = "Head", turn = { -36, 0, 16 } }, { "ember", 0.6, 13.6, -4.2, 0.3, 2.4, 0.8, on = "Head", turn = { -36, 0, -16 } }, { "glow", 0, 15.5, -3.5, 0.7, 0.7, 0.7, on = "Head", shape = "Ball" },
}
for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
	local e: number = s[2]
	local wing, tip, leg = "Wing" .. s[1], "Tip" .. s[1], "Leg" .. s[1]
	table.insert(parts, { "fur", e * 5.4, 8.2, -1.2, 7.8, 1.1, 1.8, on = wing, color = ASH, name = "Coat1" }); table.insert(parts, { "gold", e * 5.4, 8.3, -2.2, 7.8, 0.6, 0.5, on = wing })
	table.insert(parts, { "fur", e * 12.8, 8.2, -1, 7.2, 0.8, 1.4, on = tip, color = ASH, name = "Coat2" }); table.insert(parts, { "gold", e * 12.8, 8.3, -1.8, 7.2, 0.5, 0.4, on = tip })
	-- Three layers of feathers: grey down, coloured blades, burning ends.
	for i = 0, 5 do
		local x, long = e * (2.9 + i * 1.3), 5 + i * 0.5
		table.insert(parts, { "fur", x, 8, 1.6 + i * 0.1, 1.25, 0.35, long, on = wing, color = ASH, name = "Coat" .. i % 2 + 2, turn = { 0, e * (4 + i * 3), 0 } })
		table.insert(parts, { "ember", x + e * (0.3 + i * 0.12), 7.85, 1.6 + long * 0.62, 0.9, 0.3, 2.4, on = wing, turn = { 0, e * (4 + i * 3), 0 } })
	end
	for i = 0, 6 do
		local x, long = e * (10 + i * 1.05), 7.6 - i * 0.35
		table.insert(parts, { "fur", x + e * i * 0.2, 8, 2 - i * 0.18, 1.1, 0.3, long, on = tip, color = ASH, name = "Coat" .. i % 3 + 1, turn = { 0, e * (16 + i * 9), 0 } })
		table.insert(parts, { "ember", x + e * (1.2 + i * 0.75), 7.9, 5.4 - i * 0.75, 0.75, 0.28, 2.6, on = tip, turn = { 0, e * (16 + i * 9), 0 } })
	end
	table.insert(parts, { "fur", e * 1.3, 3.4, 0.6, 1.4, 2.4, 1.5, on = leg, color = ASH, name = "Coat3" }); table.insert(parts, { "gold", e * 1.3, 1.5, 0.4, 0.5, 2.6, 0.5, on = leg })
	for c = -1, 1 do table.insert(parts, { "gold", e * 1.3 + c * 0.45, 0.25, -0.5, 0.35, 0.45, 1.8, on = leg, turn = { 0, c * -22, 0 } }) end
	table.insert(parts, { "gold", e * 1.3, 0.25, 1.1, 0.35, 0.4, 1, on = leg })
end
for n, p in { { "PlumeL", -1 }, { "PlumeM", 0 }, { "PlumeR", 1 } } :: { { any } } do
	local x = p[2]
	for i = 0, 3 do table.insert(parts, { if i == 3 then "ember" else "fur", x * (1 + i * 1.1), 5.7 - i * 0.25, 6.6 + i * 3, 1.5 - i * 0.12, 0.35, 3.4, on = p[1], color = if i == 3 then nil else ASH, name = if i == 3 then "Fire" else "Coat" .. n, turn = { -4, x * 20, 0 } }) end
	table.insert(parts, { "ember", x * 5.4, 4.6, 18.6, 1.9, 0.5, 1.9, on = p[1], shape = "Ball" }); table.insert(parts, { "glow", x * 5.4, 4.75, 18.6, 1, 0.5, 1, on = p[1], shape = "Ball" })
end
local HUE = { RED, ORANGE, GOLD }
local fold = { Body = { -46, 0, 0 }, WingL = { 0, -46, 6 }, WingR = { 0, 46, -6 }, TipL = { 0, -28, 0 }, TipR = { 0, 28, 0 }, Neck = { 26, 0, 0 }, Tail = { 20, 0, 0 }, LegL = { -50, 0, 0 }, LegR = { -50, 0, 0 } }
return {
	creature = {
		bones = bones, parts = parts, hover = 0,
		poses = {
			rest = { Body = { 6, 0, 0 }, LegL = { -40, 0, 0 }, LegR = { -40, 0, 0 } },
			show = { Body = { 22, 0, 0 }, LegL = { -30, 0, 0 }, LegR = { -30, 0, 0 } },
			Dive = fold, LongDive = { Body = { -30, 0, 0 }, WingL = { 0, -14, -30 }, WingR = { 0, 14, 30 }, TipL = { 0, -10, -24 }, TipR = { 0, 10, 24 }, Neck = { 14, 0, 0 }, Beak = { -34, 0, 0 }, LegL = { -50, 0, 0 }, LegR = { -50, 0, 0 } },
			Feathers = { Body = { 44, 0, 0 }, WingL = { 0, 24, -34 }, WingR = { 0, -24, 34 }, TipL = { 0, 18, -26 }, TipR = { 0, -18, 26 }, Neck = { -34, 0, 0 }, Tail = { -30, 0, 0 } },
			Wings = { Body = { 30, 0, 0 }, WingL = { 0, 10, 38 }, WingR = { 0, -10, -38 }, TipL = { 0, 0, 30 }, TipR = { 0, 0, -30 }, Neck = { -22, 0, 0 } },
			Embers = { Body = { 16, 0, 0 }, Neck = { 24, 0, 0 }, Beak = { -40, 0, 0 }, WingL = { 0, 0, -20 }, WingR = { 0, 0, 20 }, LegL = { -36, 0, 0 }, LegR = { -36, 0, 0 } },
			-- Down on the ground, wings spread and hanging, getting its breath back.
			open = { Body = { 4, 0, 0, up = -0.6 }, WingL = { 0, -12, 24 }, WingR = { 0, 12, -24 }, TipL = { 0, -20, 8 }, TipR = { 0, 20, -8 }, Neck = { -44, 0, 0 }, Head = { 24, 0, 0 }, Beak = { -24, 0, 0 }, Tail = { 6, 0, 0 } },
			shift = { Body = { 60, 0, 0, up = 2 }, WingL = { 0, 0, -52 }, WingR = { 0, 0, 52 }, TipL = { 0, 0, -30 }, TipR = { 0, 0, 30 }, Neck = { -20, 0, 0 }, Head = { -8, 0, 0 }, Beak = { -44, 0, 0 } },
			dead = { Body = { 0, 0, 0, up = -2.2 }, WingL = { 0, -60, 14 }, WingR = { 0, 60, -14 }, TipL = { 0, -70, 0 }, TipR = { 0, 70, 0 }, Neck = { 6, 0, 0 }, Head = { -6, 0, 0 }, LegL = { 30, 0, 0 }, LegR = { 30, 0, 0 } }, -- awake, wings folded, looking down at you
		},
		sway = {
			WingL = { 0, 0, 17, every = 1.5 }, WingR = { 0, 0, -17, every = 1.5 }, TipL = { 0, 0, 14, every = 1.5, late = -0.9 }, TipR = { 0, 0, -14, every = 1.5, late = -0.9 }, Body = { 0, 0, 0, up = -0.5, every = 1.5 },
			PlumeL = { 6, 9, 0, every = 2.6 }, PlumeM = { 8, 0, 0, every = 2.6, late = 0.8 }, PlumeR = { 6, -9, 0, every = 2.6, late = 0.4 },
		},
	},
	on = {
		-- Every phase gives some of its colour back; beaten, it is all there again: awake.
		boss = function(info: any, scene: any)
			local phase = if info.mode == "dead" then 4 else info.phase
			if phase == scene.data.coloured then return end
			scene.data.coloured = phase
			for _, p in scene.creature.parts do
				local n = tonumber(string.match(p.Name, "^Coat(%d)$"))
				if n and n < phase then p.Color = Color3.fromRGB(HUE[n][1], HUE[n][2], HUE[n][3]) end
			end
			if phase > 1 then local at = scene.at(); scene.burst(at.X, at.Y + 6, at.Z, "Fire", 14); scene.shake(0.8) end
		end,
	},
}
