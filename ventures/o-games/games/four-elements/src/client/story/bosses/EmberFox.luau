--!strict
-- The Ember Fox: body, poses, and the two false foxes of its split. Format: client/story/Creature.
-- Owner: Guardian Fights (stream 10). Its attacks: shared/content/Guardians/EmberFox.
local RUST, CREAM, SOOT = { 206, 86, 36 }, { 244, 214, 176 }, { 58, 38, 36 }
local bones: any = {
	Chest = { at = { 0, 5, -1.5 } }, Hips = { at = { 0, 4.8, 2 } }, Neck = { at = { 0, 6, -3 }, on = "Chest" }, Head = { at = { 0, 7.6, -4.4 }, on = "Neck" }, Jaw = { at = { 0, 7, -5.4 }, on = "Head" },
	EarL = { at = { -0.8, 8.9, -4.6 }, on = "Head" }, EarR = { at = { 0.8, 8.9, -4.6 }, on = "Head" },
	Tail1 = { at = { 0, 5.4, 4 }, on = "Hips" }, Tail2 = { at = { 0, 6.4, 7 }, on = "Tail1" }, Tail3 = { at = { 0, 7.8, 10 }, on = "Tail2" },
}
local parts: { any } = {
	{ "fur", 0, 5.1, -1.6, 3.1, 3.3, 4, on = "Chest", color = RUST }, { "fur", 0, 5.6, -2.6, 2.7, 2.9, 2.6, on = "Chest", color = RUST, turn = { 28, 0, 0 } }, { "fur", 0, 3.9, -2.4, 2.1, 1.9, 2.8, on = "Chest", color = CREAM },
	{ "fur", 0, 5, 1.6, 2.5, 2.6, 4, color = RUST, on = "Hips" }, { "fur", 0, 4.9, 3.2, 2.7, 2.9, 2.4, on = "Hips", color = RUST },
	{ "ember", 0, 6.9, -0.8, 0.5, 0.5, 2.8, on = "Chest" }, { "ember", 0, 6.4, 1.6, 0.4, 0.4, 2.6, on = "Hips" },
	{ "fur", 0, 6.7, -3.5, 2, 2.6, 2, on = "Neck", color = RUST, turn = { -32, 0, 0 } }, { "fur", 0, 5.7, -4, 1.6, 2, 1.2, on = "Neck", color = CREAM, turn = { -32, 0, 0 } },
	{ "ember", 0, 7.9, -2.6, 0.4, 1.4, 0.9, on = "Neck", turn = { -30, 0, 0 } },
	{ "fur", 0, 7.9, -5, 2.4, 2.1, 2.2, on = "Head", color = RUST }, { "fur", -0.95, 7.4, -5.4, 0.8, 1.2, 1.5, on = "Head", color = CREAM, turn = { 0, 0, 14 } }, { "fur", 0.95, 7.4, -5.4, 0.8, 1.2, 1.5, on = "Head", color = CREAM, turn = { 0, 0, -14 } },
	{ "fur", 0, 7.6, -6.7, 1.1, 0.9, 1.8, on = "Head", color = RUST, turn = { -6, 0, 0 } }, { "fur", 0, 7.7, -7.7, 0.5, 0.45, 0.4, on = "Head", color = SOOT, shape = "Ball" }, { "fur", 0, 7, -6.3, 0.85, 0.35, 1.7, on = "Jaw", color = CREAM },
	{ "ember", -0.8, 8.25, -6.05, 0.55, 0.28, 0.25, on = "Head", turn = { 0, 14, -22 }, color = { 255, 214, 96 } }, { "ember", 0.8, 8.25, -6.05, 0.55, 0.28, 0.25, on = "Head", turn = { 0, -14, 22 }, color = { 255, 214, 96 } },
	{ "fur", 0, 6.2, 5.6, 1.7, 1.7, 3.4, on = "Tail1", color = RUST, turn = { 18, 0, 0 } }, { "fur", 0, 7.3, 8.4, 2.4, 2.4, 3.6, on = "Tail2", color = RUST, turn = { 24, 0, 0 } },
	{ "lava", 0, 8.6, 11, 2.1, 2.1, 2.8, on = "Tail3", turn = { 30, 0, 45 } }, { "ember", 0, 9.7, 12.6, 1.4, 1.4, 2.4, on = "Tail3", turn = { 38, 0, 45 } }, { "ember", 0, 10.9, 13.9, 0.7, 0.7, 1.9, on = "Tail3", turn = { 48, 0, 45 }, color = { 255, 214, 96 } },
}
for _, s in { -1, 1 } do
	local side = if s < 0 then "L" else "R"
	table.insert(parts, { "fur", 0.85 * s, 9.6, -4.6, 0.95, 1.9, 0.5, on = "Ear" .. side, color = RUST, turn = { 4, 0, -10 * s } })
	table.insert(parts, { "fur", 0.95 * s, 10.6, -4.6, 0.5, 0.8, 0.42, on = "Ear" .. side, color = SOOT, turn = { 4, 0, -10 * s } })
	table.insert(parts, { "ember", 0.85 * s, 9.5, -4.9, 0.4, 1.1, 0.12, on = "Ear" .. side, turn = { 4, 0, -10 * s } })
	for _, e in { { "F", -2.5, 4.4 }, { "B", 3, 4.6 } } :: { { any } } do
		local leg, foot = "Leg" .. e[1] .. side, "Foot" .. e[1] .. side
		local z, back = e[2], e[1] == "B"
		bones[leg] = { at = { 1.15 * s, e[3], z }, on = if back then "Hips" else "Chest" }
		bones[foot] = { at = { 1.15 * s, 2.3, z + (if back then 0.7 else 0) }, on = leg }
		table.insert(parts, { "fur", 1.15 * s, 3.5, z + (if back then 0.2 else 0), 1.1, 2.7, if back then 1.8 else 1.2, on = leg, color = RUST, turn = { if back then -16 else 4, 0, 0 } })
		table.insert(parts, { "fur", 1.15 * s, 1.4, z + (if back then 0.6 else 0), 0.75, 2.2, 0.8, on = foot, color = SOOT, turn = { if back then 10 else 0, 0, 0 } })
		table.insert(parts, { "fur", 1.15 * s, 0.35, z - 0.3 + (if back then 0.6 else 0), 0.9, 0.6, 1.4, on = foot, color = SOOT })
		table.insert(parts, { "ember", 1.15 * s, 0.75, z + (if back then 0.6 else 0), 0.95, 0.25, 1, on = foot })
	end
end
local crouch = { all = { 8, 0, 0, up = -1.1, on = -1 }, Neck = { -34, 0, 0 }, Head = { 26, 0, 0 }, EarL = { 40, 0, 0 }, EarR = { 40, 0, 0 }, LegFL = { 34, 0, 0 }, LegFR = { 34, 0, 0 }, FootFL = { -34, 0, 0 }, FootFR = { -34, 0, 0 }, LegBL = { -30, 0, 0 }, LegBR = { -30, 0, 0 }, FootBL = { 34, 0, 0 }, FootBR = { 34, 0, 0 }, Tail1 = { 26, 0, 0 } }
local leap = { all = { 24, 0, 0, up = 1 }, Neck = { -16, 0, 0 }, Jaw = { -28, 0, 0 }, LegFL = { 62, 0, 0 }, LegFR = { 50, 0, 0 }, FootFL = { -50, 0, 0 }, FootFR = { -46, 0, 0 }, LegBL = { -58, 0, 0 }, LegBR = { -46, 0, 0 }, Tail1 = { -22, 0, 0 }, Tail2 = { -16, 0, 0 } }
local wind = { all = { 0, 32, 0, up = -0.8 }, Chest = { 0, 14, 0 }, Hips = { 0, -18, 0 }, Head = { 0, -34, 0 }, Tail1 = { 0, -46, 0 }, Tail2 = { 0, -40, 0 }, Tail3 = { 0, -30, 0 }, LegFL = { 20, 0, 0 }, LegBR = { -20, 0, 0 } }
local howl = { all = { 10, 0, 0, up = -0.4 }, Neck = { 34, 0, 0 }, Head = { 38, 0, 0 }, Jaw = { -30, 0, 0 }, Tail1 = { 40, 0, 0 }, Tail2 = { 24, 0, 0 }, EarL = { 40, 0, 0 }, EarR = { 40, 0, 0 } }

-- The false foxes. They look exactly like the real one; only its footprints burn.
local function foxes(info: any, scene: any)
	local d = scene.data
	d.split = { angle = info.angle, way = info.way, ring = info.ring, show = info.show, k = info.k, me = info.me }
	if d.fakes then return end
	d.fakes = {}
	for _ = 1, 2 do table.insert(d.fakes, scene.twin()) end
end
local function frame(scene: any, dt: number)
	local s = scene.data.split
	if not s then return end
	s.k += dt / s.show
	local n = 0
	for which = 0, 2 do
		if which == s.me then continue end
		n += 1
		local a = s.angle + s.way * 2.6 * math.min(1, s.k) + which * math.pi * 2 / 3
		local run = math.clamp((s.k - 1) * s.show / 0.5, 0, 1) * s.ring * 1.7
		local x, z = math.cos(a) * (s.ring - run), math.sin(a) * (s.ring - run)
		local fx, fz = -math.sin(a) * s.way, math.cos(a) * s.way
		if s.k >= 1 then fx, fz = -math.cos(a), -math.sin(a) end
		scene.data.fakes[n].step(x, 0, z, fx, fz, dt)
	end
	if s.k * s.show > s.show + 0.7 then -- a puff of sparks, and only the real one is left
		for _, f in scene.data.fakes do
			scene.burst(f.x, 3, f.z, "Fire", 6)
			f.destroy()
		end
		scene.data.fakes, scene.data.split = nil, nil
	end
end
return {
	creature = {
		bones = bones, parts = parts, stride = 13,
		poses = {
			rest = {}, show = crouch, open = { all = { 0, 0, 0, up = -1 }, Neck = { -42, 0, 0 }, Head = { -8, 0, 0 }, Jaw = { -24, 0, 0 }, EarL = { 30, 0, -20 }, EarR = { 30, 0, 20 }, Tail1 = { -34, 0, 0 }, Tail2 = { -20, 0, 0 }, LegFL = { 16, 0, -8 }, LegFR = { 16, 0, 8 } },
			shift = howl, dead = { all = { 0, 0, 84, up = 1.2 }, Neck = { -20, 0, 0 }, Tail1 = { -30, 0, 0 } },
			Pounce = leap, Dash = crouch, DoubleBack = crouch, HuntTheFar = crouch, Feast = crouch, Split = leap,
			TailSpin = wind, EmberBurst = wind, TailSweep = wind, Kindle = howl, Wildfire = howl, Firestorm = howl, TwinFlames = howl,
		},
		sway = { Tail1 = { 0, 12, 0, every = 1.7 }, Tail2 = { 4, 16, 0, every = 1.7, late = -0.7 }, Tail3 = { 6, 20, 0, every = 1.7, late = -1.4 }, Chest = { 0, 0, 0, every = 1.2, up = 0.08 } },
		walk = { LegFL = { 40, 0, 0 }, LegFR = { -40, 0, 0 }, LegBL = { -40, 0, 0 }, LegBR = { 40, 0, 0 }, FootFL = { -22, 0, 0 }, FootFR = { 22, 0, 0 }, FootBL = { 22, 0, 0 }, FootBR = { -22, 0, 0 } },
	},
	on = {
		foxes = foxes,
		heal = function(info: any, scene: any)
			local p = scene.at()
			for n = 1, math.min(4, info.fires) do scene.later(n * 0.08, function() scene.burst(p.X, 3 + n, p.Z, "Fire", 5) end) end
		end,
	},
	frame = frame,
}
