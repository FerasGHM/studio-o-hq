--!strict
-- The spirit koi of the Drowned Library: pale gold, lit from inside. Front is -z; its middle is y = 0.
local bones: any = { Back = { at = { 0, 0, 0.6 } }, Tail = { at = { 0, 0, 2.4 }, on = "Back" }, FinL = { at = { -0.8, -0.3, -0.8 } }, FinR = { at = { 0.8, -0.3, -0.8 } } }
local GOLD, MILK = { 255, 190, 92 }, { 255, 240, 214 }
return {
	creature = {
		bones = bones, scale = 1.35,
		parts = {
			{ "glow", 0, 0, -0.9, 1.7, 1.9, 2.6, color = MILK }, { "glow", 0, 0, -2.5, 1.3, 1.4, 1, color = GOLD }, { "glow", 0, 0.75, -0.8, 1.2, 0.7, 1.6, color = GOLD }, { "hush", -0.72, 0.2, -2.5, 0.12, 0.4, 0.4 }, { "hush", 0.72, 0.2, -2.5, 0.12, 0.4, 0.4 },
			{ "glow", -0.5, -0.5, -3, 0.12, 0.7, 0.12, color = GOLD, turn = { 30, 0, 0 } }, { "glow", 0.5, -0.5, -3, 0.12, 0.7, 0.12, color = GOLD, turn = { 30, 0, 0 } },
			{ "glow", 0, 0, 1.3, 1.3, 1.5, 2, on = "Back", color = GOLD }, { "glow", 0, 1.3, 0, 0.15, 1.2, 1.9, color = GOLD, clear = 0.3, turn = { -14, 0, 0 } },
			{ "glow", 0, 0.6, 3.6, 0.15, 1, 2.6, on = "Tail", color = MILK, clear = 0.3, turn = { 28, 0, 0 } }, { "glow", 0, -0.5, 3.6, 0.15, 1, 2.6, on = "Tail", color = GOLD, clear = 0.3, turn = { -28, 0, 0 } }, { "glow", 0, 0, 2.5, 0.8, 1, 1, on = "Tail", color = MILK },
			{ "glow", -1.5, -0.6, -0.5, 1.6, 0.12, 1.1, on = "FinL", color = MILK, clear = 0.3, turn = { 0, 24, 24 } }, { "glow", 1.5, -0.6, -0.5, 1.6, 0.12, 1.1, on = "FinR", color = MILK, clear = 0.3, turn = { 0, -24, -24 } },
		},
		-- Near a Hushed it stops, sinks and folds its fins.
		poses = { rest = {}, swim = {}, scared = { all = { 0, 0, 0, up = -0.7 }, Back = { 0, 34, 0 }, Tail = { 0, 38, 0 }, FinL = { 0, 0, 50 }, FinR = { 0, 0, -50 } } },
		sway = { Back = { 0, 14, 0, every = 1.1 }, Tail = { 0, 26, 0, every = 1.1 }, FinL = { 0, 0, 18, every = 1.4 }, FinR = { 0, 0, 18, every = 1.4 } },
	},
}
