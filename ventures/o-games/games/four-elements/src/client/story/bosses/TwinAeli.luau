--!strict
-- Aeli, the sky-blue twin, and the shape both sisters share (TwinOela uses it). While they stand close
-- together a band of light runs between them: they are healing, and it is time to part them.
-- A beaten twin kneels, so "open" and "dead" are the same pose.
type Colors = { [string]: { number } }
local spots: { [string]: Vector3 } = {}
local function dancer(c: Colors, side: number): any
	local parts: { any } = {
		-- a fitted top, a wide sash, four layers of skirt
		{ "cloth", 0, 4.05, 0, 1.6, 1.5, 0.95, on = "Trunk", color = c.main }, { "cloth", 0, 4.2, -0.5, 0.5, 1.2, 0.1, on = "Trunk", color = c.pale, turn = { 0, 0, side * 18 } }, { "cloth", 0, 3.2, 0, 1.55, 0.55, 1.05, on = "Trunk", color = c.sash }, { "gold", 0, 3.2, -0.56, 0.5, 0.5, 0.12, on = "Trunk", turn = { 0, 0, 45 } },
		{ "cloth", 0, 2.7, 0, 1.9, 0.6, 1.4, on = "Skirt", color = c.main }, { "cloth", 0, 2.2, 0, 2.4, 0.6, 1.9, on = "Skirt", color = c.main }, { "cloth", 0, 1.7, 0, 2.9, 0.5, 2.4, on = "Skirt", color = c.pale }, { "cloth", 0, 1.3, 0, 3.3, 0.35, 2.8, on = "Skirt", color = c.main },
		{ "cloth", 0, 3.3, 0.75, 1.9, 1.1, 0.4, on = "Trunk", color = c.sash }, { "cloth", -0.5, 2, 1.2, 0.5, 2.1, 0.15, on = "Bow", color = c.sash, turn = { 12, 0, -8 } }, { "cloth", 0.5, 2, 1.2, 0.5, 2.1, 0.15, on = "Bow", color = c.sash, turn = { 12, 0, 8 } },
		-- head, hair in a high bun with a crescent comb
		{ "skin", 0, 5.4, 0, 1.05, 1.1, 1, on = "Head", color = { 238, 204, 178 } }, { "cloth", 0, 5.75, 0.14, 1.2, 0.8, 1.1, on = "Head", color = c.hair }, { "cloth", side * 0.62, 5.2, 0.1, 0.2, 1.5, 0.7, on = "Head", color = c.hair }, { "cloth", 0, 4.9, 0.55, 1, 1.6, 0.3, on = "Head", color = c.hair },
		{ "cloth", 0, 6.45, 0.25, 0.85, 0.85, 0.85, on = "Head", color = c.hair, shape = "Ball" }, { "gold", side * 0.5, 6.5, 0.2, 0.9, 0.14, 0.14, on = "Head", turn = { 0, 0, side * 30 } }, { "glow", side * 0.95, 6.75, 0.2, 0.25, 0.25, 0.25, on = "Head", shape = "Ball", color = c.sash },
		{ "hush", -0.25, 5.42, -0.51, 0.18, 0.1, 0.04, on = "Head" }, { "hush", 0.25, 5.42, -0.51, 0.18, 0.1, 0.04, on = "Head" }, { "cloth", 0, 5.12, -0.51, 0.24, 0.08, 0.04, on = "Head", color = { 206, 84, 88 } },
		-- legs
		{ "skin", -0.4, 1, 0, 0.5, 2, 0.55, on = "LegL", color = c.pale }, { "skin", 0.4, 1, 0, 0.5, 2, 0.55, on = "LegR", color = c.pale }, { "cloth", -0.4, 0.18, -0.12, 0.55, 0.36, 0.95, on = "LegL", color = c.sash }, { "cloth", 0.4, 0.18, -0.12, 0.55, 0.36, 0.95, on = "LegR", color = c.sash },
	}
	-- Wide sleeves, a fan in each hand, a long ribbon behind each arm.
	for _, a in { { "L", -1 }, { "R", 1 } } :: { { any } } do
		local s: number, bone, trail = a[2], "Arm" .. a[1], "Trail" .. a[1]
		for _, p in {
			{ "cloth", s * 1.1, 4.2, 0, 0.6, 1.2, 0.6, on = bone, color = c.main }, { "cloth", s * 1.1, 3.25, 0.1, 0.75, 1, 1.2, on = bone, color = c.pale }, { "skin", s * 1.1, 2.6, 0, 0.35, 0.45, 0.35, on = bone, color = { 238, 204, 178 } },
			{ "cloth", s * 1.1, 1.75, -0.45, 0.1, 1.4, 0.5, on = bone, color = c.sash, turn = { 24, 0, 0 } }, { "cloth", s * 1.1, 1.65, 0, 0.1, 1.5, 0.55, on = bone, color = c.pale }, { "cloth", s * 1.1, 1.75, 0.45, 0.1, 1.4, 0.5, on = bone, color = c.sash, turn = { -24, 0, 0 } },
			{ "cloth", s * 1.35, 3.6, 1.2, 0.12, 0.45, 2.2, on = trail, color = c.sash, turn = { 12, 0, 0 } }, { "cloth", s * 1.5, 3.3, 3.1, 0.12, 0.4, 2, on = trail, color = c.pale, turn = { -8, s * 10, 0 } }, { "cloth", s * 1.75, 3.5, 4.8, 0.12, 0.35, 1.6, on = trail, color = c.sash, turn = { 16, s * 6, 0 } },
		} :: { any } do table.insert(parts, p) end
	end
	local kneel = { all = { 0, 0, 0, up = -1.3 }, Trunk = { -30, 0, 0 }, Head = { -28, 0, 0 }, LegL = { 84, 0, 0 }, LegR = { -70, 0, 0 }, ArmL = { 34, 0, -10 }, ArmR = { 34, 0, 10 } }
	return {
		bones = {
			Trunk = { at = { 0, 3, 0 } }, Head = { at = { 0, 4.8, 0 }, on = "Trunk" }, ArmL = { at = { -0.95, 4.65, 0 }, on = "Trunk" }, ArmR = { at = { 0.95, 4.65, 0 }, on = "Trunk" }, TrailL = { at = { -1.2, 3.8, 0.2 }, on = "ArmL" }, TrailR = { at = { 1.2, 3.8, 0.2 }, on = "ArmR" },
			Skirt = { at = { 0, 2.9, 0 } }, Bow = { at = { 0, 3.1, 1 }, on = "Trunk" }, LegL = { at = { -0.4, 2.1, 0 } }, LegR = { at = { 0.4, 2.1, 0 } },
		},
		parts = parts,
		poses = {
			rest = { ArmL = { 20, 0, -34 }, ArmR = { 20, 0, 34 } },
			show = { ArmL = { 150, 0, -30 }, ArmR = { 150, 0, 30 }, Trunk = { 10, 0, 0 } },
			-- Aeli: one foot back, fans low behind her, then straight through.
			GaleStep = { all = { 0, 0, 0, up = -0.5 }, Trunk = { -26, side * -20, 0 }, ArmL = { -66, 0, -20 }, ArmR = { -66, 0, 20 }, LegL = { 40, 0, 0 }, LegR = { -46, 0, 0 } },
			GaleStepHit = { Trunk = { -34, 0, 0 }, ArmL = { 100, 0, -14 }, ArmR = { 100, 0, 14 }, LegL = { -44, 0, 0 }, LegR = { 36, 0, 0 } },
			-- Oela: up on her toes with both ribbons high, then a full turn.
			Ribbon = { all = { 0, 0, 0, up = 0.7 }, Trunk = { 14, 90, 0 }, ArmL = { 176, 0, -16 }, ArmR = { 176, 0, 16 }, LegR = { -34, 0, 0 } },
			RibbonHit = { Trunk = { 0, -120, 0 }, ArmL = { 80, 0, -88 }, ArmR = { 80, 0, 88 }, LegR = { 40, 0, 0 } },
			open = kneel, dead = kneel,
		},
		sway = { TrailL = { 0, 26, 10, every = 1.5 }, TrailR = { 0, -26, 10, every = 1.7 }, Bow = { 14, 0, 0, every = 1.4 }, Skirt = { 0, 12, 3, every = 1.8 }, ArmL = { 0, 0, -10, every = 2.2 }, ArmR = { 0, 0, 10, every = 2.2 }, all = { 0, 0, 0, up = 0.12, every = 1.1 } },
		walk = { LegL = { 34, 0, 0 }, LegR = { -34, 0, 0 } }, stride = 6,
	}
end
local MAIN, PALE, SASH, HAIR = { 96, 164, 210 }, { 222, 238, 248 }, { 58, 104, 160 }, { 44, 48, 72 }
return {
	creature = dancer({ main = MAIN, pale = PALE, sash = SASH, hair = HAIR }, -1),
	on = {
		twins = function(info: any, scene: any)
			if info.traded then
				for _, p in spots do scene.burst(p.X, p.Y, p.Z, "Air", 6) end
				scene.sound("AirHeavy")
			else scene.data.healing = info.healing end
		end,
	},
	frame = function(scene: any, _dt: number)
		local d = scene.data
		spots.Aeli = scene.at()
		local a, b = spots.Aeli, spots.Oela
		if not d.band then
			d.band = {}
			for n = 1, 7 do d.band[n] = scene.prop("glow", 0, -80, 0, 1, 0.22, 0.22, { color = Color3.fromRGB(170, 240, 200), clear = 1 }) end
		end
		local on = d.healing and b ~= nil
		for n, p in d.band do
			p.Transparency = if on then 0.15 else 1
			if on then
				-- A garland that hangs between them, with the light running along it.
				local function at(k: number): Vector3 return a:Lerp(b, k) + Vector3.new(0, 1 + math.sin(scene.t * 5 + k * 9) * 0.5, 0) end
				local from, to = at((n - 1) / 7), at(n / 7)
				local long = (to - from).Magnitude
				if long > 0.05 then p.Size, p.CFrame = Vector3.new(0.24, 0.24, long), CFrame.lookAt(scene.origin + (from + to) / 2, scene.origin + to) end
			end
		end
	end,
	-- For TwinOela.
	dancer = dancer, spots = spots,
}
