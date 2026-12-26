--!strict
-- The Crab King's body: a harbour wreck for a shell, a crown of coral, one claw far bigger than the other.
-- Front is -z. Format: ../Creature.luau. Owner: the water temple's agent.
local RED, DEEP, PALE = { 178, 66, 50 }, { 120, 40, 36 }, { 236, 206, 170 }
local bones: any = {
	Shell = { at = { 0, 4, 0 } }, ArmL = { at = { -5.6, 4.2, -3 } }, ArmR = { at = { 5.6, 4.2, -3 } }, NipL = { at = { -7.4, 5.4, -8 }, on = "ArmL" }, NipR = { at = { 7.6, 6, -8.6 }, on = "ArmR" },
	EyeL = { at = { -1.6, 5.4, -4.6 }, on = "Shell" }, EyeR = { at = { 1.6, 5.4, -4.6 }, on = "Shell" }, LegsL = { at = { -5, 3.4, 0 } }, LegsR = { at = { 5, 3.4, 0 } },
}
local parts: { any } = {
	-- the body under the shell
	{ "shell", 0, 3.6, 0, 11, 2.6, 8.6, on = "Shell", color = RED }, { "shell", 0, 2.4, 0, 9, 1.4, 7, on = "Shell", color = PALE }, { "shell", 0, 4, -4, 7, 2, 1.6, on = "Shell", color = DEEP },
	{ "hush", 0, 3.1, -4.6, 2.6, 0.7, 0.8, on = "Shell" },
	-- the shell: three rough tiers
	{ "shell", 0, 5.6, 0.6, 12.4, 2.4, 9.4, on = "Shell", color = RED }, { "shell", 0, 7.4, 0.9, 10, 2, 7.6, on = "Shell", color = DEEP }, { "shell", 0, 8.8, 1.1, 7, 1.4, 5.4, on = "Shell", color = RED },
	{ "marble", 0, 5, -3.9, 11.6, 0.7, 1, on = "Shell", color = PALE },
	-- a ship's rib and a plank caught in it
	{ "dark", -2.6, 9.6, 2.6, 0.8, 5.4, 0.8, on = "Shell", turn = { 24, 0, 18 } }, { "dark", 1.4, 9.4, 3.2, 0.8, 4.6, 0.8, on = "Shell", turn = { 30, 0, -10 } }, { "wood", -0.6, 10.4, 3.2, 5.6, 0.9, 0.4, on = "Shell", turn = { 20, 0, 9 } },
	-- eyes on stalks
	{ "shell", -1.6, 6.6, -4.9, 0.6, 2.8, 0.6, on = "EyeL", color = DEEP }, { "shell", 1.6, 6.6, -4.9, 0.6, 2.8, 0.6, on = "EyeR", color = DEEP }, { "glow", -1.6, 8.2, -4.9, 1.3, 1.3, 1.3, on = "EyeL", shape = "Ball" }, { "glow", 1.6, 8.2, -4.9, 1.3, 1.3, 1.3, on = "EyeR", shape = "Ball" },
	{ "hush", -1.6, 8.2, -5.5, 0.5, 0.9, 0.3, on = "EyeL" }, { "hush", 1.6, 8.2, -5.5, 0.5, 0.9, 0.3, on = "EyeR" },
	-- the small claw
	{ "shell", -6.6, 4.4, -4.6, 1.9, 1.9, 3.8, on = "ArmL", color = DEEP, turn = { 0, 14, 0 } }, { "shell", -7.3, 4.2, -8.6, 3, 2, 4.6, on = "ArmL", color = RED }, { "marble", -7.3, 4.6, -11.4, 1.6, 1.2, 2, on = "ArmL", color = PALE }, { "shell", -7.3, 5.8, -9.4, 2, 1.1, 4.6, on = "NipL", color = RED }, { "marble", -7.3, 5.6, -12, 1.2, 0.8, 1.4, on = "NipL", color = PALE },
	-- the great claw
	{ "shell", 6.8, 4.4, -4.8, 2.6, 2.6, 4, on = "ArmR", color = DEEP, turn = { 0, -14, 0 } }, { "shell", 7.8, 4.4, -9.6, 5.4, 3.4, 6.6, on = "ArmR", color = RED }, { "shell", 7.8, 4.2, -9.4, 5.8, 1.4, 5, on = "ArmR", color = DEEP }, { "marble", 7.8, 4.6, -13.8, 3, 1.8, 3, on = "ArmR", color = PALE },
	{ "shell", 7.8, 7, -10.6, 3.8, 1.8, 6.6, on = "NipR", color = RED }, { "marble", 7.8, 6.5, -14.4, 2.2, 1.1, 2, on = "NipR", color = PALE }, { "rock", 9.8, 7.6, -8.8, 1.3, 1.1, 1.3, on = "ArmR" },
}
-- the crown: spikes of coral round a gold band
table.insert(parts, { "gold", 0, 9.7, -0.6, 5, 0.7, 4.4, on = "Shell" })
for i, x in { -2.2, -1.1, 0, 1.1, 2.2 } do
	local h = 2.6 - math.abs(x) * 0.45
	table.insert(parts, { "gold", x, 10 + h / 2, -2.3 + math.abs(x) * 0.3, 0.7, h, 0.6, on = "Shell", turn = { 10, 0, -x * 6 } })
	table.insert(parts, { "crystal", x, 10.2 + h, -2.4 + math.abs(x) * 0.3, 0.6, 0.6, 0.6, on = "Shell", shape = "Ball", color = if i % 2 == 0 then { 255, 170, 120 } else nil })
end
-- barnacles and weed
for _, b in { { -4.6, 7, 3 }, { 4.8, 7, 2.6 }, { -5, 6.9, -1.4 }, { 4.2, 8.4, -0.8 }, { 3.4, 9.2, 2.6 } } do table.insert(parts, { "rock", b[1], b[2], b[3], 1.3, 1.1, 1.3, on = "Shell", turn = { 0, b[1] * 20, 0 } }) end
for _, b in { { -5.8, 5, 3.4 }, { 5.9, 5, 3 }, { -3, 5, 5.2 }, { 2, 5, 5.3 } } do table.insert(parts, { "grass", b[1], b[2], b[3], 0.8, 2.8, 0.4, on = "Shell", color = { 58, 104, 72 } }) end
-- six legs
for _, s in { -1, 1 } do
	local on = if s < 0 then "LegsL" else "LegsR"
	for i, z in { -2.2, 1.2, 4.6 } do
		table.insert(parts, { "shell", s * 7.4, 4.4, z, 5, 1.7, 1.8, on = on, color = DEEP, turn = { 0, s * (i - 2) * -14, s * 24 } })
		table.insert(parts, { "shell", s * 10.2, 2.6, z + (i - 2) * 0.9, 1.4, 5.6, 1.4, on = on, color = RED, turn = { 0, 0, s * 16 } })
		table.insert(parts, { "marble", s * 11, 0.5, z + (i - 2) * 0.9, 0.8, 1.2, 0.8, on = on, color = PALE, turn = { 0, 0, s * 16 } })
	end
end
local up, crossed = { ArmL = { 60, 10, 0 }, ArmR = { 66, -10, 0 }, NipL = { 30, 0, 0 }, NipR = { 34, 0, 0 } }, { all = { -5, 0, 0, up = -0.4 }, ArmL = { 6, -26, 0 }, ArmR = { 6, 26, 0 } }
return {
	creature = {
		bones = bones, parts = parts, stride = 7,
		poses = {
			rest = {}, show = up, Snap = { Shell = { 0, 14, 0 }, ArmR = { 26, -22, 0, on = -2 }, NipR = { 44, 0, 0 }, ArmL = { 0, 14, 0 } },
			Charge = crossed, Spin = { all = { 0, 0, 0, up = 0.6 }, ArmL = { 10, 66, 0 }, ArmR = { 10, -66, 0 }, NipL = { 30, 0, 0 }, NipR = { 36, 0, 0 } },
			-- dug in: only the shell and the claws above the sand
			Wave = { all = { 0, 0, 0, up = -3 }, ArmL = { 72, 0, 0 }, ArmR = { 78, 0, 0 }, NipL = { 30, 0, 0 }, NipR = { 34, 0, 0 } }, Breakers = { all = { 0, 0, 0, up = -3 }, ArmL = { 30, 30, 0 }, ArmR = { 34, -30, 0 } },
			open = { all = { -4, 0, 0, up = -1 }, ArmL = { -12, 16, 0 }, ArmR = { -12, -16, 0 } },
			flipped = { all = { 0, 0, 176, up = 10.6 }, LegsL = { 0, 0, -24 }, LegsR = { 0, 0, 24 }, ArmL = { 24, 40, 0 }, ArmR = { 24, -40, 0 } },
			dead = { all = { 0, 0, 176, up = 10.6 }, LegsL = { 0, 0, 40 }, LegsR = { 0, 0, -40 }, ArmL = { -20, -20, 0 }, ArmR = { -20, 20, 0 } },
		},
		sway = { NipL = { 8, 0, 0, every = 1.5 }, NipR = { 8, 0, 0, every = 2.1 }, EyeL = { 0, 0, 9, every = 2.3 }, EyeR = { 0, 0, 9, every = 1.9 } }, walk = { LegsL = { 0, 18, 6 }, LegsR = { 0, 18, 6 } },
	},
	on = {
		-- A charge met a post: he is on his back and his belly is bare.
		flip = function(info: any, scene: any)
			if not info.on then return end
			scene.creature:pose({ "flipped" }, 0.35)
			scene.shake(1)
			scene.sound("crumble", info.x, info.z)
			scene.burst(info.x, 7, info.z, "Earth", 7)
			local at = scene.at()
			scene.later(0.35, function() scene.ring(at.x, at.z, 14, "Water"); scene.burst(at.x, 2, at.z, "Water", 6) end)
		end,
		dig = function(info: any, scene: any)
			scene.ring(info.x, info.z, 10, "Earth")
			for i = 0, 5 do local a = i * math.pi / 3; scene.burst(info.x + math.cos(a) * 6, 1, info.z + math.sin(a) * 6, "Earth", 3) end
			scene.shake(0.3)
		end,
	},
}
