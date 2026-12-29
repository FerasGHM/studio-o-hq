--!strict
-- The bodies of the temples' ordinary enemies. Format: Creature.luau. The attack ids are the ones in
-- shared/story/Foes. Grey fighters (Brawler, Thrower, Warden, Dancer, Wind Dancer) are people, not creatures.
local Bodies: { [string]: any } = {}
local function legs(list: any, parts: { any }, look: string, x: number, y: number, z: number, w: number)
	for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
		for _, e in { { "F", -1 }, { "B", 1 } } :: { { any } } do
			local name = "Leg" .. e[1] .. s[1]
			list[name] = { at = { x * s[2], y, z * e[2] } }
			table.insert(parts, { look, x * s[2], y * 0.72, z * e[2], w, y * 0.62, w * 1.2, on = name })
			table.insert(parts, { look, x * s[2], y * 0.22, z * e[2] - w * 0.2, w * 0.75, y * 0.46, w * 0.75, on = name })
		end
	end
end
do -- Cinder Hound: lean, low, a burning spine
	local bones: any = { Head = { at = { 0, 3.9, -2.4 } }, Jaw = { at = { 0, 3.7, -3.4 }, on = "Head" }, Tail = { at = { 0, 3.8, 2.4 } } }
	local parts: { any } = {
		{ "basalt", 0, 3.4, -1.2, 2.3, 2.3, 3 }, { "basalt", 0, 3.4, 1.4, 1.8, 1.9, 2.8 },
		{ "ember", 0, 4.6, -1.6, 0.5, 0.9, 1.2 }, { "ember", 0, 4.5, -0.2, 0.4, 0.7, 1 }, { "ember", 0, 4.3, 1.1, 0.35, 0.6, 0.9 },
		{ "basalt", 0, 4.6, -3.4, 1.6, 1.5, 1.8, on = "Head" }, { "basalt", 0, 4.4, -4.7, 1, 0.8, 1.4, on = "Head" }, { "ember", 0, 3.9, -4.5, 0.8, 0.3, 1.3, on = "Jaw" },
		{ "ember", -0.55, 4.9, -4.25, 0.35, 0.3, 0.2, on = "Head" }, { "ember", 0.55, 4.9, -4.25, 0.35, 0.3, 0.2, on = "Head" },
		{ "basalt", -0.6, 5.7, -3, 0.5, 1.2, 0.7, on = "Head", shape = "Wedge" }, { "basalt", 0.6, 5.7, -3, 0.5, 1.2, 0.7, on = "Head", shape = "Wedge" },
		{ "basalt", 0, 4.2, 3.3, 0.5, 0.5, 2, on = "Tail", turn = { 20, 0, 0 } }, { "ember", 0, 4.7, 4.5, 0.7, 0.7, 1.1, on = "Tail", turn = { 20, 0, 0 } },
	}
	legs(bones, parts, "basalt", 0.8, 2.9, 1.7, 0.65)
	Bodies.Hound = {
		bones = bones, parts = parts, stride = 9,
		poses = { rest = {}, show = { all = { 12, 0, 0, up = -0.6, on = -0.8 }, Head = { -18, 0, 0 }, Jaw = { -26, 0, 0 } }, Pounce = { all = { 12, 0, 0, up = -0.6, on = -0.8 }, Head = { -18, 0, 0 }, Jaw = { -26, 0, 0 } }, open = { all = { 0, 0, 0, up = -0.7 }, Head = { 28, 0, 0 } }, dead = { all = { 0, 0, 86, up = 1 } } },
		sway = { Tail = { 0, 22, 0, every = 0.7 } }, walk = { LegFL = { 38, 0, 0 }, LegFR = { -38, 0, 0 }, LegBL = { -38, 0, 0 }, LegBR = { 38, 0, 0 } },
	}
end
Bodies.Wisp = { -- a grey flame round a coal
	bones = { Ring = { at = { 0, 0, 0 } }, Core = { at = { 0, 0, 0 } } }, hover = 4.2,
	parts = {
		{ "ember", 0, 0, 0, 1.6, 1.6, 1.6, on = "Core", shape = "Ball" }, { "grey", 0, 0, 0, 2.5, 2.5, 2.5, shape = "Ball", clear = 0.55 },
		{ "grey", 0, 1.7, 0.3, 1.3, 1.7, 1.3, turn = { 14, 40, 0 }, clear = 0.4 }, { "grey", 0, 2.7, 0.7, 0.7, 1.4, 0.7, turn = { 24, 20, 0 }, clear = 0.5 },
		{ "basalt", 2, 0, 0, 0.6, 0.6, 0.6, on = "Ring", turn = { 30, 20, 0 } }, { "basalt", -1.3, 0.4, 1.6, 0.5, 0.5, 0.5, on = "Ring", turn = { 0, 50, 20 } }, { "basalt", -0.8, -0.4, -1.8, 0.5, 0.6, 0.5, on = "Ring", turn = { 60, 0, 20 } },
	},
	poses = { rest = {}, dead = { Core = { 0, 0, 0, up = -2 } } }, sway = { all = { 0, 0, 6, every = 3, up = 0.5 }, Ring = { 0, 170, 0, every = 5 } },
}
Bodies.Crab = {
	bones = { ArmL = { at = { -2.8, 2.6, -1.2 } }, ArmR = { at = { 2.8, 2.6, -1.2 } }, NipL = { at = { -3.6, 2.6, -4.4 }, on = "ArmL" }, NipR = { at = { 3.6, 2.6, -4.4 }, on = "ArmR" }, FeetL = { at = { -2.4, 1.8, 0 } }, FeetR = { at = { 2.4, 1.8, 0 } } },
	parts = {
		{ "shell", 0, 2.6, 0, 6, 2, 4.6 }, { "shell", 0, 3.7, 0.3, 4.6, 1.3, 3.6 }, { "shell", 0, 4.5, 0.5, 2.8, 0.7, 2.4 }, { "stone", 0, 2, 0, 5, 1, 4 },
		{ "stone", -1.6, 4.5, -0.8, 0.6, 1, 0.6, shape = "Wedge" }, { "stone", 1.6, 4.5, -0.8, 0.6, 1, 0.6, shape = "Wedge" }, { "stone", 0, 5.2, 0.4, 0.6, 1, 0.6, shape = "Wedge" },
		{ "stone", -0.8, 3.7, -2.4, 0.25, 1.2, 0.25 }, { "stone", 0.8, 3.7, -2.4, 0.25, 1.2, 0.25 }, { "crystal", -0.8, 4.4, -2.4, 0.5, 0.5, 0.5, shape = "Ball" }, { "crystal", 0.8, 4.4, -2.4, 0.5, 0.5, 0.5, shape = "Ball" },
		{ "shell", -3.3, 2.6, -2.6, 1.1, 1.1, 2.6, on = "ArmL" }, { "shell", 3.3, 2.6, -2.6, 1.1, 1.1, 2.6, on = "ArmR" },
		{ "shell", -3.6, 2.4, -5, 2, 1.3, 2.8, on = "ArmL" }, { "shell", 3.6, 2.4, -5, 2, 1.3, 2.8, on = "ArmR" }, { "stone", -3.6, 3.4, -5.4, 1.4, 0.7, 2.4, on = "NipL" }, { "stone", 3.6, 3.4, -5.4, 1.4, 0.7, 2.4, on = "NipR" },
		{ "shell", -3.6, 1.1, -0.9, 0.6, 2.4, 0.6, on = "FeetL", turn = { 0, 0, -28 } }, { "shell", -3.6, 1.1, 0.5, 0.6, 2.4, 0.6, on = "FeetL", turn = { 0, 0, -28 } }, { "shell", -3.6, 1.1, 1.8, 0.6, 2.4, 0.6, on = "FeetL", turn = { 0, 0, -28 } },
		{ "shell", 3.6, 1.1, -0.9, 0.6, 2.4, 0.6, on = "FeetR", turn = { 0, 0, 28 } }, { "shell", 3.6, 1.1, 0.5, 0.6, 2.4, 0.6, on = "FeetR", turn = { 0, 0, 28 } }, { "shell", 3.6, 1.1, 1.8, 0.6, 2.4, 0.6, on = "FeetR", turn = { 0, 0, 28 } },
	},
	poses = { rest = {}, Pinch = { ArmL = { 24, -34, 0 }, ArmR = { 24, 34, 0 }, NipL = { 38, 0, 0 }, NipR = { 38, 0, 0 } }, open = { all = { 0, 0, 0, up = -0.7 }, ArmL = { -20, 12, 0 }, ArmR = { -20, -12, 0 } }, dead = { all = { 0, 0, 176, up = 5 } } },
	sway = { NipL = { 9, 0, 0, every = 1.6 }, NipR = { 9, 0, 0, every = 1.9 } }, walk = { FeetL = { 0, 24, 0 }, FeetR = { 0, 24, 0 } }, stride = 4,
}
Bodies.Eel = { -- rises out of the pool, half of it stays below
	bones = { Neck = { at = { 0, 1, 0 } }, Head = { at = { 0, 5.6, -0.4 }, on = "Neck" }, Jaw = { at = { 0, 5.8, -1.4 }, on = "Head" } },
	parts = {
		{ "shell", 0, 0.6, 1.2, 2.2, 2.4, 2.4, turn = { 24, 0, 0 } }, { "shell", 0, 2.6, 0.4, 1.9, 2.6, 1.9, on = "Neck", turn = { 10, 0, 0 } }, { "shell", 0, 4.8, -0.1, 1.7, 2.6, 1.7, on = "Neck", turn = { 4, 0, 0 } },
		{ "shell", 0, 6.4, -1, 1.8, 1.4, 2.8, on = "Head" }, { "ice", 0, 5.6, -1.6, 1.4, 0.4, 2.4, on = "Jaw", clear = 0 }, { "crystal", -0.75, 6.8, -1.7, 0.4, 0.4, 0.4, on = "Head", shape = "Ball" }, { "crystal", 0.75, 6.8, -1.7, 0.4, 0.4, 0.4, on = "Head", shape = "Ball" },
		{ "ice", 0, 7.6, 0, 0.25, 1.6, 2.6, on = "Head", shape = "Wedge" }, { "ice", 0, 4.6, 1.3, 0.25, 3, 1.2, on = "Neck" }, { "ice", -1.5, 6.2, 0.3, 1.4, 0.2, 1.2, on = "Head", turn = { 0, 0, -30 } }, { "ice", 1.5, 6.2, 0.3, 1.4, 0.2, 1.2, on = "Head", turn = { 0, 0, 30 } },
	},
	poses = { rest = {}, Leap = { Neck = { 16, 0, 0 }, Head = { -30, 0, 0 }, Jaw = { -34, 0, 0 } }, open = { Neck = { -26, 0, 14 }, Head = { -24, 0, 0 } }, dead = { Neck = { -84, 0, 0, up = -1 } } },
	sway = { Neck = { 0, 0, 7, every = 2.2 }, Head = { 0, 10, 0, every = 1.7 } },
}
Bodies.Sentinel = { -- a block of temple stone; the weak stone glows in its back
	bones = { Trunk = { at = { 0, 4, 0 } }, Head = { at = { 0, 8.6, -0.6 }, on = "Trunk" }, ArmL = { at = { -3.4, 7.6, 0 }, on = "Trunk" }, ArmR = { at = { 3.4, 7.6, 0 }, on = "Trunk" }, LegL = { at = { -1.4, 3.6, 0 } }, LegR = { at = { 1.4, 3.6, 0 } } },
	parts = {
		{ "stone", 0, 6.4, 0, 5.4, 4.4, 3.4, on = "Trunk" }, { "rock", 0, 4.1, 0, 3.8, 1, 2.8, on = "Trunk" }, { "slate", 0, 6.8, -1.9, 3.4, 2.4, 0.6, on = "Trunk" }, { "grass", 0, 8.7, 0.4, 5, 0.3, 2.6, on = "Trunk" },
		{ "ember", 0, 6.6, 1.8, 1.8, 1.8, 0.5, on = "Trunk", color = { 255, 196, 70 }, name = "Weak" }, { "stone", 0, 9.4, -0.7, 2, 1.6, 2, on = "Head" }, { "glow", 0, 9.5, -1.75, 1.4, 0.35, 0.2, on = "Head" },
		{ "stone", -4, 6.6, 0, 1.6, 3.2, 1.8, on = "ArmL" }, { "stone", 4, 6.6, 0, 1.6, 3.2, 1.8, on = "ArmR" }, { "rock", -4.1, 3.8, -0.2, 2.4, 2.8, 2.6, on = "ArmL" }, { "rock", 4.1, 3.8, -0.2, 2.4, 2.8, 2.6, on = "ArmR" },
		{ "stone", -1.4, 1.8, 0, 1.9, 3.6, 2.2, on = "LegL" }, { "stone", 1.4, 1.8, 0, 1.9, 3.6, 2.2, on = "LegR" },
	},
	poses = { rest = {}, Pound = { Trunk = { 14, 0, 0 }, ArmL = { 160, 0, 8 }, ArmR = { 160, 0, -8 } }, open = { Trunk = { -30, 0, 0 }, ArmL = { 20, 0, 0 }, ArmR = { 20, 0, 0 }, Head = { -20, 0, 0 } }, dead = { all = { -84, 0, 0, up = 1.6 } } },
	walk = { LegL = { 26, 0, 0 }, LegR = { -26, 0, 0 }, ArmL = { -16, 0, 0 }, ArmR = { 16, 0, 0 } }, stride = 7,
}
Bodies.Burrower = {
	bones = { Trunk = { at = { 0, 0.5, 0.6 } }, ArmL = { at = { -1.8, 3.6, -0.4 }, on = "Trunk" }, ArmR = { at = { 1.8, 3.6, -0.4 }, on = "Trunk" } },
	parts = {
		{ "fur", 0, 2.4, 0.6, 3.6, 4.4, 3.4, on = "Trunk", turn = { 8, 0, 0 } }, { "fur", 0, 4.9, -0.2, 2.8, 1.8, 2.8, on = "Trunk" }, { "sand", 0, 4.6, -1.9, 1.4, 1.1, 1.4, on = "Trunk" }, { "ember", 0, 4.8, -2.7, 0.6, 0.6, 0.4, on = "Trunk", shape = "Ball", color = { 255, 140, 120 } },
		{ "hush", -0.8, 5.3, -1.55, 0.35, 0.35, 0.2, on = "Trunk" }, { "hush", 0.8, 5.3, -1.55, 0.35, 0.35, 0.2, on = "Trunk" }, { "rock", 0, 4.2, 2.2, 2.6, 3.4, 0.8, on = "Trunk", turn = { 14, 0, 0 } }, { "rock", 0, 5.9, 1, 2, 0.6, 1.8, on = "Trunk", turn = { 24, 0, 0 } },
		{ "fur", -2.3, 3.2, -1.2, 1.1, 1.1, 2.4, on = "ArmL" }, { "fur", 2.3, 3.2, -1.2, 1.1, 1.1, 2.4, on = "ArmR" }, { "stone", -2.4, 3.1, -3, 2, 0.5, 1.8, on = "ArmL" }, { "stone", 2.4, 3.1, -3, 2, 0.5, 1.8, on = "ArmR" },
		{ "marble", -3, 3, -4.1, 0.35, 0.3, 0.9, on = "ArmL" }, { "marble", -2.4, 3, -4.2, 0.35, 0.3, 0.9, on = "ArmL" }, { "marble", -1.8, 3, -4.1, 0.35, 0.3, 0.9, on = "ArmL" }, { "marble", 3, 3, -4.1, 0.35, 0.3, 0.9, on = "ArmR" }, { "marble", 2.4, 3, -4.2, 0.35, 0.3, 0.9, on = "ArmR" }, { "marble", 1.8, 3, -4.1, 0.35, 0.3, 0.9, on = "ArmR" },
	},
	poses = { rest = {}, Surface = { ArmL = { 90, 0, 0 }, ArmR = { 90, 0, 0 } }, open = { Trunk = { 20, 0, 0 }, ArmL = { -34, 0, 0 }, ArmR = { -34, 0, 0 } }, dead = { all = { 80, 0, 0, up = 1 } } },
	sway = { Trunk = { 0, 0, 5, every = 1.3 } },
}
Bodies.Hawk = {
	bones = { WingL = { at = { -0.7, 4.2, 0 } }, WingR = { at = { 0.7, 4.2, 0 } }, TipL = { at = { -3.6, 4.2, 0 }, on = "WingL" }, TipR = { at = { 3.6, 4.2, 0 }, on = "WingR" }, Head = { at = { 0, 4.4, -1.6 } } },
	parts = {
		{ "marble", 0, 4, 0, 1.7, 1.5, 3.6 }, { "grey", 0, 3.7, 2.7, 1.8, 0.3, 2.4 }, { "marble", 0, 4.7, -2.3, 1.2, 1.2, 1.5, on = "Head" }, { "gold", 0, 4.5, -3.4, 0.5, 0.5, 0.9, on = "Head" }, { "storm", -0.55, 4.9, -2.7, 0.2, 0.25, 0.3, on = "Head" }, { "storm", 0.55, 4.9, -2.7, 0.2, 0.25, 0.3, on = "Head" },
		{ "marble", -2.2, 4.2, 0, 3, 0.35, 2.4, on = "WingL" }, { "marble", 2.2, 4.2, 0, 3, 0.35, 2.4, on = "WingR" }, { "grey", -5, 4.2, 0.4, 3, 0.25, 1.9, on = "TipL" }, { "grey", 5, 4.2, 0.4, 3, 0.25, 1.9, on = "TipR" }, { "storm", -3.4, 4.2, 1.4, 5.6, 0.12, 0.3, on = "WingL" }, { "storm", 3.4, 4.2, 1.4, 5.6, 0.12, 0.3, on = "WingR" },
		{ "gold", -0.5, 2.9, 0.4, 0.3, 1, 0.3 }, { "gold", 0.5, 2.9, 0.4, 0.3, 1, 0.3 },
	},
	poses = { rest = {}, Dive = { all = { -52, 0, 0 }, WingL = { 0, 34, -20 }, WingR = { 0, -34, 20 }, TipL = { 0, 24, 0 }, TipR = { 0, -24, 0 } }, open = { all = { 10, 0, 0, up = -2.4 }, WingL = { 0, 0, 26 }, WingR = { 0, 0, -26 }, Head = { -16, 0, 0 } }, dead = { all = { 0, 0, 170, up = 4 } } },
	sway = { WingL = { 0, 0, 24, every = 0.55 }, WingR = { 0, 0, -24, every = 0.55 }, TipL = { 0, 0, 20, every = 0.55, late = -0.8 }, TipR = { 0, 0, -20, every = 0.55, late = -0.8 } },
}
return Bodies
