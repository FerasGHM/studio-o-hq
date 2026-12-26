--!strict
-- The Forge Twins. One body for both, in two builds: Bram is broad and bearded, Bryn is taller, with a mask
-- pushed up and a long braid. The hammer is drawn on whoever holds it.
local function make(id: string, broad: boolean): any
	local w = if broad then 1.12 else 0.94
	local top = if broad then 0 else 0.7
	local bones: any = {
		Trunk = { at = { 0, 4.6, 0 } }, Head = { at = { 0, 9.7 + top, 0 }, on = "Trunk" }, Hair = { at = { 0, 10 + top, 0.9 }, on = "Head" },
		ArmL = { at = { -2.3 * w, 8.9 + top, 0 }, on = "Trunk" }, ArmR = { at = { 2.3 * w, 8.9 + top, 0 }, on = "Trunk" }, HandL = { at = { -2.9 * w, 6.6 + top, 0 }, on = "ArmL" }, HandR = { at = { 2.9 * w, 6.6 + top, 0 }, on = "ArmR" },
		LegL = { at = { -1.1 * w, 4.4, 0 } }, LegR = { at = { 1.1 * w, 4.4, 0 } },
	}
	local LEATHER, SOOT = { 122, 70, 44 }, { 124, 120, 122 } -- skin gone grey
	local parts: { any } = {
		{ "skin", 0, 7.8 + top / 2, 0, 4 * w, 3.8 + top, 2.4 * w, on = "Trunk", color = SOOT }, { "cloth", 0, 5.2, 0, 3.5 * w, 1.8, 2.2 * w, on = "Trunk", color = { 84, 62, 58 } },
		{ "cloth", 0, 6.4, -1.3 * w, 3 * w, 5.6, 0.3, on = "Trunk", color = LEATHER }, { "cloth", 0, 3, -1.25 * w, 3.2 * w, 2.6, 0.3, on = "Trunk", color = LEATHER }, { "gold", 0, 5.3, -1.45 * w, 1.1, 0.9, 0.3, on = "Trunk" },
		{ "cloth", 0, 5.3, 0, 3.8 * w, 0.7, 2.5 * w, on = "Trunk", color = { 62, 44, 36 } }, { "iron", 1.6 * w, 4.6, -1.3, 0.4, 1.8, 0.4, on = "Trunk" }, { "iron", 1.05 * w, 4.6, -1.35, 0.3, 1.5, 0.3, on = "Trunk" },
		{ "skin", 0, 10.7 + top, -0.1, 1.9, 2.1, 1.9, on = "Head", color = SOOT }, { "ember", -0.45, 10.9 + top, -1.08, 0.4, 0.2, 0.1, on = "Head" }, { "ember", 0.45, 10.9 + top, -1.08, 0.4, 0.2, 0.1, on = "Head" },
	}
	if broad then
		for _, p in { { "fur", 0, 9.8, -1, 2, 1.7, 0.9, on = "Head" }, { "fur", 0, 8.8, -1.2, 1.4, 1.2, 0.8, on = "Head" }, { "gold", 0, 8.3, -1.2, 0.8, 0.4, 0.9, on = "Head" }, { "fur", 0, 11.8, 0.1, 2.1, 0.5, 2.1, on = "Head" } } :: { any } do table.insert(parts, p) end
	else
		for _, p in { { "iron", 0, 12.8, -0.7, 2.1, 1.9, 0.5, on = "Head", turn = { 40, 0, 0 } }, { "ember", 0, 13.2, -1, 1.3, 0.3, 0.3, on = "Head", turn = { 40, 0, 0 } }, { "roof", 0, 12.2, 0.3, 2.1, 0.8, 1.9, on = "Head" }, { "roof", 0, 9.6, 1.4, 0.8, 3.4, 0.7, on = "Hair" }, { "gold", 0, 7.8, 1.4, 0.95, 0.4, 0.85, on = "Hair" } } :: { any } do table.insert(parts, p) end
	end
	for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
		local e: number = s[2]
		table.insert(parts, { "skin", e * 2.7 * w, 8 + top, 0, 1.5 * w, 2.9, 1.6 * w, on = "Arm" .. s[1], color = SOOT })
		table.insert(parts, { "iron", e * 2.75 * w, 9.2 + top, 0, 1.9 * w, 0.9, 1.9 * w, on = "Arm" .. s[1] })
		table.insert(parts, { "skin", e * 2.9 * w, 5.8 + top, 0, 1.35 * w, 2, 1.4 * w, on = "Hand" .. s[1], color = SOOT })
		table.insert(parts, { "cloth", e * 2.9 * w, 4.5 + top, 0, 1.7 * w, 1.6, 1.7 * w, on = "Hand" .. s[1], color = LEATHER })
		table.insert(parts, { "cloth", e * 1.1 * w, 3.1, 0, 1.6 * w, 2.8, 1.7 * w, on = "Leg" .. s[1], color = { 84, 62, 58 } })
		table.insert(parts, { "dark", e * 1.1 * w, 0.9, -0.2, 1.8 * w, 1.8, 2.3 * w, on = "Leg" .. s[1] })
	end
	-- The hammer, head up when the arm is raised.
	for i, p in { { "dark", 2.9 * w, 4.4 + top, -2.6, 0.6, 0.6, 7 }, { "iron", 2.9 * w, 4.4 + top, -6.4, 2.6, 4, 2.4 }, { "ember", 2.9 * w, 4.4 + top, -6.4, 2.7, 2.2, 1.2 }, { "gold", 2.9 * w, 4.4 + top, -5, 1.2, 1.2, 0.6 } } :: { any } do
		p.on, p.name, p.clear = "HandR", "Hammer" .. i, 1
		table.insert(parts, p)
	end
	local up = { Trunk = { 14, 0, 0 }, ArmL = { 150, 0, 14 }, ArmR = { 160, 0, -6 }, HandR = { 20, 0, 0 }, LegL = { 16, 0, 0 }, LegR = { -18, 0, 0 } }
	return {
		creature = {
			bones = bones, parts = parts, stride = 9,
			poses = {
				rest = { ArmL = { 12, 0, -8 }, ArmR = { 26, 0, 8 }, HandL = { 24, 0, 0 } }, show = up, Slam = up, Anvil = up,
				Swing = { Trunk = { -6, -46, 0 }, ArmR = { 74, -40, 30 }, ArmL = { 50, 20, 0 }, LegL = { 14, 0, 0 }, LegR = { -14, 0, 0 } },
				Throw = { Trunk = { 12, -56, 0 }, ArmR = { 96, -60, 0 }, ArmL = { 88, 10, 0 }, LegL = { 20, 0, 0 }, LegR = { -20, 0, 0 } },
				Jab = { Trunk = { -8, 30, 0 }, ArmL = { 60, 0, 0 }, HandL = { 80, 0, 0 }, ArmR = { 60, 0, 0 }, HandR = { 70, 0, 0 }, LegL = { -16, 0, 0 }, LegR = { 14, 0, 0 } },
				Coals = { Trunk = { 10, 34, 0 }, ArmL = { 158, 0, 20 }, HandL = { 20, 0, 0 }, ArmR = { 30, 0, 14 } },
				open = { all = { 0, 0, 0, up = -0.5 }, Trunk = { -30, 0, 0 }, Head = { -14, 0, 0 }, ArmL = { 34, 0, 0 }, ArmR = { 34, 0, 0 }, LegL = { 16, 0, 0 }, LegR = { -12, 0, 0 } },
				shift = { Trunk = { 16, 0, 0 }, Head = { 16, 0, 0 }, ArmL = { 40, 0, -60 }, ArmR = { 40, 0, 60 } },
				dead = { all = { 0, 0, 0, up = -2.6 }, Trunk = { -26, 0, 0 }, Head = { -24, 0, 0 }, ArmL = { 18, 0, 0 }, ArmR = { 18, 0, 0 }, LegL = { 84, 0, 0 }, LegR = { 84, 0, 0 } }, -- sits down, tired out
			},
			sway = { Trunk = { 2, 0, 0, every = 2.4 }, Hair = { 8, 0, 5, every = 1.8 } }, walk = { LegL = { 30, 0, 0 }, LegR = { -30, 0, 0 }, ArmL = { -18, 0, 0 } },
		},
		on = {
			-- { to } = the smith who has the hammer now.
			hammer = function(info: any, scene: any)
				local mine = info.to == id
				if mine == scene.data.armed then return end
				scene.data.armed = mine
				for i = 1, 4 do local p = scene.creature.named["Hammer" .. i]; if p then p.Transparency = if mine then 0 else 1 end end
				if mine then local at = scene.at(); scene.burst(at.X, at.Y + 6, at.Z, "Fire", 5) end
			end,
		},
	}
end
local bram = make("SmithBram", true)
bram.make = make
return bram
