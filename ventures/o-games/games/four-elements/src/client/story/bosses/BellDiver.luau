--!strict
-- The Bell Diver's body: an old diving suit that nobody is in, with a ship's bell for a helmet's twin and an
-- anchor on a chain. Front is -z. Format: ../Creature.luau. Owner: the water temple's agent.
local BRASS, SUIT, SEAM = { 196, 146, 72 }, { 74, 88, 92 }, { 52, 62, 68 }
local bones: any = {
	Trunk = { at = { 0, 5, 0 } }, Head = { at = { 0, 9.6, -0.4 }, on = "Trunk" }, ArmL = { at = { -2.7, 8.6, 0 }, on = "Trunk" }, ArmR = { at = { 2.7, 8.6, 0 }, on = "Trunk" }, FistL = { at = { -3.3, 5.8, -0.4 }, on = "ArmL" }, FistR = { at = { 3.3, 5.8, -0.4 }, on = "ArmR" },
	Chain = { at = { 3.4, 4.2, -0.8 }, on = "FistR" }, Bell = { at = { 0, 8.4, 2.6 }, on = "Trunk" }, LegL = { at = { -1.4, 4.8, 0 } }, LegR = { at = { 1.4, 4.8, 0 } },
}
local parts: { any } = {
	{ "cloth", 0, 7, 0, 5, 4.4, 3.6, on = "Trunk", color = SUIT }, { "cloth", 0, 5, 0, 4.2, 1.4, 3.2, on = "Trunk", color = SEAM }, { "gold", 0, 9, 0, 5.4, 0.9, 4.2, on = "Trunk", color = BRASS }, { "dark", 0, 5.7, 0, 4.9, 0.7, 3.8, on = "Trunk" }, { "gold", 0, 5.7, -1.9, 1.3, 1, 0.4, on = "Trunk", color = BRASS },
	{ "iron", -1.2, 7.4, -1.95, 1.4, 1.8, 0.5, on = "Trunk" }, { "iron", 1.2, 7.4, -1.95, 1.4, 1.8, 0.5, on = "Trunk" },
	-- the helmet, four windows, a cold light inside
	{ "gold", 0, 11.4, -0.4, 4, 3.8, 4, on = "Head", shape = "Ball", color = BRASS }, { "gold", 0, 9.8, -0.4, 3.6, 0.8, 3.6, on = "Head", color = BRASS }, { "gold", 0, 13.2, -0.4, 1, 0.8, 1, on = "Head", color = BRASS },
	{ "gold", 0, 11.4, -2.1, 2.3, 2.3, 0.7, on = "Head", color = { 150, 106, 52 } }, { "crystal", 0, 11.4, -2.4, 1.7, 1.7, 0.4, on = "Head", name = "Window" }, { "gold", 0, 11.4, -2.66, 0.25, 1.9, 0.2, on = "Head", color = BRASS }, { "gold", 0, 11.4, -2.66, 1.9, 0.25, 0.2, on = "Head", color = BRASS },
	{ "crystal", -1.95, 11.5, -0.6, 0.35, 1.1, 1.1, on = "Head" }, { "crystal", 1.95, 11.5, -0.6, 0.35, 1.1, 1.1, on = "Head" }, { "iron", -1.6, 10.3, 1.5, 0.7, 0.7, 2.4, on = "Head" }, { "iron", 1.6, 10.3, 1.5, 0.7, 0.7, 2.4, on = "Head" },
	-- the bell he carries on his back
	{ "gold", 0, 7.4, 3.4, 3.6, 2.6, 3, on = "Bell", color = { 168, 124, 58 } }, { "gold", 0, 8.9, 3.4, 2.4, 1, 2, on = "Bell", color = BRASS }, { "gold", 0, 6, 3.4, 4.4, 0.6, 3.6, on = "Bell", color = BRASS }, { "iron", 0, 5.5, 3.4, 0.8, 1, 0.8, on = "Bell" },
	-- arms
	{ "cloth", -3.4, 7.3, -0.1, 1.9, 3.4, 2, on = "ArmL", color = SUIT }, { "cloth", 3.4, 7.3, -0.1, 1.9, 3.4, 2, on = "ArmR", color = SUIT }, { "gold", -2.9, 9, 0, 2, 1.2, 2.6, on = "ArmL", color = BRASS }, { "gold", 2.9, 9, 0, 2, 1.2, 2.6, on = "ArmR", color = BRASS },
	{ "gold", -3.4, 5.6, -0.4, 2.2, 0.6, 2.2, on = "FistL", color = BRASS }, { "gold", 3.4, 5.6, -0.4, 2.2, 0.6, 2.2, on = "FistR", color = BRASS }, { "dark", -3.4, 4.6, -0.5, 2, 1.7, 2.1, on = "FistL" }, { "dark", 3.4, 4.6, -0.5, 2, 1.7, 2.1, on = "FistR" },
	-- the anchor on its chain
	{ "iron", 3.4, 3.4, -1, 0.4, 1.6, 0.4, on = "Chain" }, { "iron", 3.4, 1.8, -1, 0.7, 4, 0.7, on = "Chain" }, { "iron", 3.4, 3, -1, 2, 0.5, 0.5, on = "Chain" }, { "iron", 2.6, 0.3, -1, 1.8, 0.7, 0.7, on = "Chain", turn = { 0, 0, -32 } }, { "iron", 4.2, 0.3, -1, 1.8, 0.7, 0.7, on = "Chain", turn = { 0, 0, 32 } },
}
for _, s in { { "LegL", -1.4 }, { "LegR", 1.4 } } :: { { any } } do
	table.insert(parts, { "cloth", s[2], 3.2, 0, 2.1, 3.6, 2.3, on = s[1], color = SUIT })
	table.insert(parts, { "gold", s[2], 2.9, -1.1, 1.5, 1.2, 0.5, on = s[1], color = BRASS })
	table.insert(parts, { "iron", s[2], 0.7, -0.4, 2.5, 1.4, 3.6, on = s[1] })
	table.insert(parts, { "gold", s[2], 1, -2, 2.2, 0.9, 0.8, on = s[1], color = BRASS })
end
-- weed and barnacles
for _, b in { { -2, 9.6, 1.4, 0.8, 0.9 }, { 2.2, 6.4, 1.8, 0.9, 0.9 }, { -3.8, 8.9, -0.9, 0.7, 0.7 } } do table.insert(parts, { "rock", b[1], b[2], b[3], b[4], b[5], b[4], on = "Trunk" }) end
for _, b in { { -1.8, 4.2, 1.7 }, { 1.2, 4, 1.8 }, { 2.3, 4.4, -1.4 } } do table.insert(parts, { "grass", b[1], b[2], b[3], 0.5, 2.6, 0.25, on = "Trunk", color = { 58, 104, 72 } }) end
return {
	creature = {
		bones = bones, parts = parts, stride = 9,
		poses = {
			rest = { Trunk = { -8, 0, 0 }, ArmL = { 12, 0, -8 }, ArmR = { 18, 0, 8 } }, show = { Trunk = { 10, 0, 0 }, ArmL = { 80, 0, 0 }, ArmR = { 80, 0, 0 } },
			-- the anchor drawn back behind the shoulder, then it flies
			Hook = { Trunk = { 6, -32, 0 }, ArmR = { -70, 0, 20 }, FistR = { -30, 0, 0 }, ArmL = { 74, 0, 0 }, LegL = { 18, 0, 0 }, LegR = { -20, 0, 0 } },
			Bombs = { Trunk = { 12, 0, 0 }, ArmL = { 158, 0, 14 }, ArmR = { 158, 0, -14 }, Head = { 16, 0, 0 } },
			Stomp = { all = { 0, 0, 0, up = 0.4 }, Trunk = { 8, 0, 0 }, LegR = { 74, 0, 0, up = 1.2 }, ArmL = { 30, 0, -50 }, ArmR = { 30, 0, 50 } },
			Dive = { Trunk = { -20, 0, 0 }, ArmL = { 170, 0, 0 }, ArmR = { 170, 0, 0 }, Head = { 20, 0, 0 } },
			Toll = { Trunk = { -44, 0, 0 }, Bell = { 40, 0, 0 }, ArmL = { 40, 0, -20 }, ArmR = { 40, 0, 20 }, Head = { 24, 0, 0 } },
			open = { all = { 0, 0, 0, up = -0.5 }, Trunk = { -26, 0, 0 }, Head = { -18, 0, 8 }, ArmL = { 20, 0, 0 }, ArmR = { 20, 0, 0 } },
			-- all four bells rang: on his knees, hands at the helmet
			stunned = { all = { 0, 0, 0, up = -2.2 }, Trunk = { -30, 0, 0 }, Head = { -20, 0, 10 }, ArmL = { 140, 0, 26 }, ArmR = { 140, 0, -26 }, LegL = { -62, 0, 0 }, LegR = { -62, 0, 0 } },
			dead = { all = { 84, 0, 0, up = 1.6 }, ArmL = { 0, 0, -50 }, ArmR = { 0, 0, 50 } },
		},
		sway = { Bell = { 0, 0, 12, every = 2.2 }, Chain = { 14, 0, 0, every = 2 }, Head = { 0, 7, 0, every = 4 } }, walk = { LegL = { 26, 0, 0 }, LegR = { -26, 0, 0 }, Trunk = { 0, 0, 4 } },
	},
	on = {
		bells = function(info: any, scene: any)
			scene.creature:pose({ "stunned" }, 0.3)
			scene.shake(0.9)
			scene.sound("fight")
			for i = 0, 3 do
				scene.later(i * 0.5, function() local at = scene.at(); scene.ring(at.x, at.z, 16 - i * 2, "Water") end)
			end
			-- Air runs out of the helmet for as long as he kneels.
			for i = 1, math.floor((info.time or 8) / 0.8) do scene.later(i * 0.8, function() local at = scene.at(); scene.burst(at.x, 9, at.z, "Water", 2) end) end
		end,
	},
}
