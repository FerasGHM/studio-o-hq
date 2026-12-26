--!strict
-- The Maze Keeper: a guard of cut stone behind a shield as large as itself. Its front is all shield and horn;
-- the amber that moves it sits open in its back. Rules: shared/content/Chapters/EarthBosses.
local bones: any = {
	Torso = { at = { 0, 4, 0.4 } }, Head = { at = { 0, 8.6, -0.6 }, on = "Torso" },
	ArmL = { at = { -3.4, 7.8, 0 }, on = "Torso" }, ArmR = { at = { 3.4, 7.8, 0 }, on = "Torso" }, ForeR = { at = { 4.2, 5, -0.4 }, on = "ArmR" },
	LegL = { at = { -1.6, 3.8, 0.4 } }, LegR = { at = { 1.6, 3.8, 0.4 } },
}
local TAN, PALE, DEEP = { 176, 152, 116 }, { 204, 182, 144 }, { 104, 84, 70 }
local AMBER = { 255, 178, 74 }
local parts: { any } = {
	-- Body
	{ "stone", 0, 4.4, 0.4, 4.2, 1.8, 3, on = "Torso", color = DEEP }, { "stone", 0, 6.6, 0.3, 6, 3.4, 3.4, on = "Torso", color = TAN }, { "stone", 0, 8.3, 0.4, 6.8, 1.2, 3.8, on = "Torso", color = PALE },
	{ "gold", 0, 5.3, 0.4, 5, 0.5, 3.3, on = "Torso" },
	-- The amber in its back, held by three clasps
	{ "crystal", 0, 6.7, 2.3, 2.6, 2.6, 0.9, on = "Torso", turn = { 0, 0, 45 }, color = AMBER, name = "Core" }, { "crystal", 0, 4.6, 2.1, 0.7, 1.2, 0.5, on = "Torso", color = AMBER },
	{ "gold", 0, 8.4, 2.4, 1, 1, 0.8, on = "Torso" }, { "gold", -2, 6.4, 2.2, 0.8, 0.8, 0.7, on = "Torso" }, { "gold", 2, 6.4, 2.2, 0.8, 0.8, 0.7, on = "Torso" },
	-- Head: a helmet with horns
	{ "stone", 0, 9.9, -0.6, 2.6, 2.2, 2.6, on = "Head", color = TAN }, { "stone", 0, 10.9, -0.7, 3, 0.7, 3, on = "Head", color = PALE }, { "slate", 0, 9.8, -2, 2, 0.5, 0.3, on = "Head", color = { 40, 34, 32 } },
	{ "ember", -0.5, 9.8, -2.12, 0.55, 0.28, 0.2, on = "Head", color = { 255, 210, 110 } }, { "ember", 0.5, 9.8, -2.12, 0.55, 0.28, 0.2, on = "Head", color = { 255, 210, 110 } },
	{ "gold", 0, 9.3, -2.1, 0.4, 1.7, 0.4, on = "Head" },
	-- Shield arm: the shield fills its front
	{ "stone", -4.2, 6.6, -0.6, 1.5, 3.2, 1.7, on = "ArmL", color = DEEP }, { "stone", -3.6, 5.4, -1.8, 1.5, 1.5, 2.6, on = "ArmL", color = TAN },
	{ "stone", -1.1, 5, -3.2, 6.8, 7.8, 0.9, on = "ArmL", color = PALE }, { "stone", -1.1, 5, -3.5, 5.6, 6.6, 0.7, on = "ArmL", color = TAN },
	{ "gold", -1.1, 5, -3.8, 0.7, 6.8, 0.5, on = "ArmL" }, { "gold", -1.1, 6, -3.8, 5.8, 0.7, 0.5, on = "ArmL" }, { "gold", -1.1, 6, -4, 1.9, 1.9, 0.6, on = "ArmL", turn = { 0, 0, 45 } }, { "slate", -1.1, 6, -4.25, 1, 1, 0.4, on = "ArmL", turn = { 0, 0, 45 } },
	-- Hammer arm
	{ "stone", 4.3, 6.4, 0, 1.6, 3.4, 1.8, on = "ArmR", color = DEEP }, { "stone", 4.3, 4.2, -0.7, 1.7, 2.4, 1.9, on = "ForeR", color = TAN }, { "gold", 4.3, 4.6, -0.7, 1.9, 0.5, 2.1, on = "ForeR" },
	{ "dark", 4.3, 3, -2.4, 0.7, 0.7, 5.6, on = "ForeR" }, { "stone", 4.3, 3, -5, 2.2, 3.4, 2.4, on = "ForeR", color = PALE }, { "gold", 4.3, 3, -5, 2.4, 0.6, 2.6, on = "ForeR" },
}
for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
	local x = s[2]
	table.insert(parts, { "stone", x * 3.9, 8.7, 0.1, 2.4, 1.8, 2.8, on = "Torso", color = PALE })
	table.insert(parts, { "gold", x * 3.9, 9.7, 0.1, 1.5, 0.4, 1.9, on = "Torso" })
	table.insert(parts, { "marble", x * 1.8, 11.4, -0.8, 1.6, 0.8, 0.8, on = "Head", turn = { 0, 0, x * 30 } })
	table.insert(parts, { "marble", x * 2.6, 12.4, -1, 0.6, 1.7, 0.6, on = "Head", turn = { -12, 0, x * -12 } })
	table.insert(parts, { "stone", x * 1.6, 2.9, 0.4, 1.8, 2, 2, on = "Leg" .. s[1], color = DEEP })
	table.insert(parts, { "stone", x * 1.6, 1.1, 0.2, 2.2, 2.2, 2.7, on = "Leg" .. s[1], color = TAN })
	table.insert(parts, { "gold", x * 1.6, 2.1, 0.2, 2.35, 0.4, 2.85, on = "Leg" .. s[1] })
end
return {
	creature = {
		bones = bones, parts = parts, stride = 7,
		poses = {
			rest = {},
			show = { Torso = { 8, 0, 0 } },
			-- Before the run it leans in behind the shield; in the run it is all shield and horns.
			Charge = { all = { -14, 0, 0, up = -0.4 }, Torso = { -12, -18, 0 }, ArmL = { 34, 0, 0 }, ArmR = { -34, 0, 14 }, Head = { 18, 14, 0 }, LegL = { 34, 0, 0 }, LegR = { -34, 0, 0 } },
			ChargeHit = { all = { -26, 0, 0 }, Torso = { -14, 0, 0 }, ArmL = { 50, 0, 0 }, ArmR = { -56, 0, 20 }, Head = { 30, 0, 0 }, LegL = { -40, 0, 0 }, LegR = { 44, 0, 0 } },
			Slam = { Torso = { 14, 24, 0 }, ArmR = { 150, 0, -8 }, ForeR = { 34, 0, 0 }, Head = { -8, -16, 0 } },
			Whirl = { Torso = { 0, -58, 0 }, ArmR = { 74, -60, 0 }, ArmL = { 20, 40, 0 }, Head = { 0, 40, 0 } },
			Quake = { all = { -10, 0, 0, up = 1.6 }, LegR = { 58, 0, 0 }, ArmR = { 110, 0, 30 }, ArmL = { 0, 0, -26 } },
			SlamHit = { Torso = { -30, -10, 0 }, ArmR = { 58, 0, 0 }, ForeR = { 8, 0, 0 }, Head = { 16, 0, 0 } }, WhirlHit = { Torso = { 0, 70, 0 }, ArmR = { 70, -40, 0 }, ArmL = { 0, 20, 0 } }, QuakeHit = { all = { 6, 0, 0, up = -0.5 }, Torso = { -16, 0, 0 }, ArmR = { 30, 0, 20 } },
			open = { Torso = { -34, 0, 0, up = -0.7 }, Head = { -22, 0, 0 }, ArmR = { 48, 0, 10 }, ArmL = { 26, 0, 0 }, LegL = { 12, 0, 0 }, LegR = { -12, 0, 0 } },
			shift = { all = { 0, 0, 0, up = -1.2 }, Torso = { 20, 0, 0 }, Head = { -30, 0, 0 }, ArmR = { 0, 0, 80 }, ArmL = { 0, 0, -40 } },
			dead = { all = { -84, 0, 0, up = 1.6 }, ArmR = { 0, 0, 70 }, ArmL = { 0, 0, -50 } },
		},
		walk = { LegL = { 26, 0, 0 }, LegR = { -26, 0, 0 }, Torso = { 0, 5, 2 } }, sway = { Head = { 0, 7, 0, every = 4 } },
	},
	on = {
		-- It ran into a wall, and the wall comes down on it.
		wallfall = function(info: any, scene: any)
			for i = 0, 3 do scene.later(i * 0.08, function() scene.burst(info.x, 11 - i * 3, info.z, "Earth", 7) end) end
			scene.ring(info.x, info.z, 12, "Earth")
			scene.shake(0.8)
		end,
	},
}
