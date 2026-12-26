--!strict
-- The Leviathan, Guardian of Tidewatch: neck and head out of the water, the rest shown as coils.
-- Front is -z; y = 0 is the water it rises from. Format: ../Creature.luau. Owner: the water temple's agent.
local HIDE, DARK, BELLY, FIN = { 40, 98, 122 }, { 24, 60, 82 }, { 196, 220, 212 }, { 110, 206, 224 }
-- The neck at rest, from below the ground to the head: height, and how far back.
local LINE = { { -9, 5 }, { -3.5, 6.4 }, { 2, 6.2 }, { 7.5, 4.6 }, { 12.5, 2 }, { 17, -1.4 } }
local bones: any, parts: { any } = {}, {}
for i = 1, #LINE - 1 do
	local p, q = LINE[i], LINE[i + 1]
	local name = "N" .. i
	bones[name] = { at = { 0, p[1], p[2] }, on = if i > 1 then "N" .. (i - 1) else nil }
	local dy, dz = q[1] - p[1], q[2] - p[2]
	local lean, long = math.deg(math.atan2(dz, dy)), math.sqrt(dy * dy + dz * dz)
	local y, z, w = (p[1] + q[1]) / 2, (p[2] + q[2]) / 2, 6.6 - i * 0.42
	local a = math.rad(lean)
	local function put(look: string, up: number, back: number, ww: number, h: number, d: number, color: any, more: any?)
		-- `up` along the neck, `back` across it
		local part: any = { look, 0, y + math.cos(a) * up - math.sin(a) * back, z + math.sin(a) * up + math.cos(a) * back, ww, h, d, on = name, color = color, turn = { lean, 0, 0 } }
		for k, v in more or {} do part[k] = v end
		table.insert(parts, part)
	end
	put("shell", 0, 0, w, long + 2, w * 0.8, HIDE)
	put("shell", 0, 0.5, w * 0.72, long + 2, w * 0.92, DARK)
	for n = -1, 1 do put("shell", n * long / 3, -w * 0.42, w * 0.7, long / 3 - 0.35, 0.8, BELLY) end
	for n = -0.5, 0.5 do put("ice", n * long / 2 + 0.6, w * 0.62, 0.4, 2.6, 2.8 - i * 0.16, FIN, { shape = "Wedge", clear = 0.1 }) end
	-- a line of lights down each side
	for _, s in { -1, 1 } do
		table.insert(parts, { "crystal", s * (w / 2 + 0.05), y, z, 0.25, 1.2, 0.8, on = name, turn = { lean, 0, 0 } })
	end
end
bones.Head = { at = { 0, 17, -1.4 }, on = "N5" }
bones.Jaw = { at = { 0, 16.4, -2.6 }, on = "Head" }
bones.CrestL = { at = { -2.6, 18.6, 0.4 }, on = "Head" }
bones.CrestR = { at = { 2.6, 18.6, 0.4 }, on = "Head" }
local head: { any } = {
	{ "shell", 0, 18.4, -2.4, 6.4, 4, 6, on = "Head", color = HIDE }, { "shell", 0, 18.2, -7, 4.8, 2.8, 4.8, on = "Head", color = HIDE }, { "shell", 0, 19.9, -6, 3, 1.2, 5.6, on = "Head", color = DARK }, { "shell", 0, 20.6, -1.4, 4.4, 1.4, 5, on = "Head", color = DARK },
	{ "hush", -1.1, 19.2, -9.3, 0.6, 0.5, 0.4, on = "Head" }, { "hush", 1.1, 19.2, -9.3, 0.6, 0.5, 0.4, on = "Head" },
	{ "shell", 0, 15.7, -6, 4.2, 1.2, 6.6, on = "Jaw", color = BELLY }, { "shell", 0, 16, -2.6, 5, 1.6, 2.4, on = "Jaw", color = DARK }, { "crystal", 0, 16.4, -5, 2.6, 0.3, 4.6, on = "Jaw", color = { 80, 170, 200 } },
	-- eyes under a heavy brow
	{ "crystal", -2.85, 19, -4.4, 0.7, 1.1, 1.5, on = "Head", color = { 255, 226, 120 } }, { "crystal", 2.85, 19, -4.4, 0.7, 1.1, 1.5, on = "Head", color = { 255, 226, 120 } }, { "shell", -2.7, 20, -4.6, 1.4, 0.8, 2.8, on = "Head", color = DARK, turn = { 14, 0, 0 } }, { "shell", 2.7, 20, -4.6, 1.4, 0.8, 2.8, on = "Head", color = DARK, turn = { 14, 0, 0 } },
	-- the crown fin
	{ "ice", 0, 22.6, 0.4, 0.5, 4, 5, on = "Head", shape = "Wedge", color = FIN, clear = 0.1 },
}
for _, h in head do table.insert(parts, h) end
for _, s in { -1, 1 } do
	local side = if s < 0 then "CrestL" else "CrestR"
	-- horns swept back, and a fan of fins behind the cheeks
	table.insert(parts, { "marble", s * 2.4, 21.6, 1.8, 0.9, 0.9, 4.4, on = "Head", turn = { -28, s * 14, 0 } })
	table.insert(parts, { "marble", s * 3, 23.4, 5, 0.6, 0.6, 3, on = "Head", turn = { -34, s * 14, 0 } })
	for n = 0, 2 do table.insert(parts, { "ice", s * (4.6 + n * 0.2), 19.8 - n * 1.9, 1 + n * 0.3, 4.4 - n * 0.7, 1.5, 0.35, on = side, color = FIN, clear = 0.1, turn = { 0, s * -34, s * (26 - n * 26) } }) end
	-- teeth
	for n = 0, 3 do
		table.insert(parts, { "marble", s * 1.9, 16.5, -5.2 - n * 1.2, 0.45, 1.3 - n * 0.12, 0.45, on = "Head", color = { 244, 240, 226 } })
		if n < 3 then table.insert(parts, { "marble", s * 1.6, 16.9, -5.8 - n * 1.2, 0.4, 0.9, 0.4, on = "Jaw", color = { 244, 240, 226 } }) end
	end
	-- whiskers
	table.insert(parts, { "crystal", s * 2.6, 16.4, -9, 0.25, 0.25, 4, on = "Head", turn = { -30, s * 40, 0 } })
end
local flare = { CrestL = { 0, 26, 0 }, CrestR = { 0, -26, 0 } }
local function with(pose: any): any for k, v in flare do pose[k] = v end return pose end
return {
	creature = {
		bones = bones, parts = parts, scale = 1.25,
		poses = {
			rest = {}, show = with({ N3 = { 14, 0, 0 }, N5 = { 12, 0, 0 }, Head = { 8, 0, 0 }, Jaw = { -30, 0, 0 } }),
			-- It hangs over the pool's edge, its head low enough to strike.
			open = { N2 = { -10, 0, 0 }, N3 = { -5, 0, 0 }, N4 = { -44, 0, 0 }, N5 = { -46, 0, 0 }, Head = { 96, 0, 6 }, Jaw = { -12, 0, 0 } },
			Bite = with({ N2 = { 10, 0, 0 }, N3 = { 24, 0, 0 }, N4 = { 14, 0, 0 }, N5 = { -24, 0, 0 }, Head = { -14, 0, 0 }, Jaw = { -40, 0, 0 } }),
			Spouts = with({ N4 = { 12, 0, 0 }, N5 = { 22, 0, 0 }, Head = { 44, 0, 0 }, Jaw = { -34, 0, 0 } }),
			Swallow = with({ N3 = { 8, 0, 0 }, N5 = { -40, 0, 0 }, Head = { -44, 0, 0 }, Jaw = { -46, 0, 0 } }),
			Lash = with({ N1 = { 0, 0, 14 }, N3 = { 0, 0, 16 }, N5 = { 0, 0, -18 }, Head = { 0, 0, -10 } }),
			rest3 = { N4 = { -10, 0, 0 }, Head = { 4, 0, 0 } }, Tail = with({ N3 = { 6, 0, -10 }, Head = { -8, 0, 8 } }), TailBack = with({ N3 = { 6, 0, 10 }, Head = { -8, 0, -8 } }),
			Rain = with({ N4 = { 12, 0, 0 }, N5 = { 22, 0, 0 }, Head = { 44, 0, 0 }, Jaw = { -34, 0, 0 } }), Slam = with({ N2 = { 12, 0, 0 }, N3 = { 20, 0, 0 }, N4 = { 12, 0, 0 }, Head = { -24, 0, 0 }, Jaw = { -20, 0, 0 } }),
			-- The long opening: neck and head flat on the stone.
			open3 = { all = { 0, 0, 0, on = -14 }, N2 = { -31, 0, 0 }, N3 = { -20, 0, 0 }, N4 = { -18, 0, 0 }, N5 = { 14, 0, 0 }, Head = { 50, 0, 6 }, Jaw = { -12, 0, 0 } },
			dead = { all = { 0, 0, 0, on = -10 }, N2 = { -31, 0, 8 }, N3 = { -20, 0, 0 }, N4 = { -18, 0, 6 }, N5 = { 14, 0, 0 }, Head = { 48, 0, 20 }, Jaw = { -20, 0, 0 } },
		},
		sway = { N2 = { 0, 0, 3, every = 3.6 }, N4 = { 0, 0, 5, every = 3.6 }, Head = { 0, 6, 0, every = 4.4 }, CrestL = { 0, 6, 0, every = 1.9 }, CrestR = { 0, 6, 0, every = 1.9 } },
	},
	on = {
		-- The last phase: its body closes round the whole place, in humps above the wall.
		coil = function(_info: any, scene: any)
			if scene.data.coils then return end
			local coils: { any } = {}
			scene.data.coils = coils
			for i = 0, 27 do
				local a = i / 28 * math.pi * 2
				if math.abs(math.sin(a / 2 + math.pi / 2)) < 0.12 then continue end -- the head's own place
				local hump = 7 + math.sin(i * 1.35) * 5
				local x, z = math.sin(a) * 70, -math.cos(a) * 70
				local hide = scene.prop("shell", x, hump, z, 17.5, 9, 9, { turn = -math.deg(a), roll = math.cos(i * 1.35) * 22, color = Color3.fromRGB(40, 98, 122) })
				local fin = scene.prop("ice", x, hump + 4, z, 6, 4.6, 0.6, { turn = -math.deg(a), roll = math.cos(i * 1.35) * 22, color = Color3.fromRGB(110, 206, 224) })
				local light = scene.prop("crystal", x - math.sin(a) * 4.6, hump - 3, z + math.cos(a) * 4.6, 5, 1, 0.4, { turn = -math.deg(a), roll = math.cos(i * 1.35) * 22 })
				for _, p in { hide, fin, light } do table.insert(coils, { p = p, cf = p.CFrame, i = i }) end
			end
			scene.data.rise = scene.t
			scene.shake(1.2)
			scene.sound("WaterUlt")
		end,
	},
	-- The coils rise, then slide slowly round.
	frame = function(scene: any, _dt: number)
		local coils = scene.data.coils
		if not coils then return end
		local k = math.clamp((scene.t - scene.data.rise) / 2, 0, 1)
		local rise = -16 * (1 - k * k * (3 - 2 * k))
		for _, c in coils do if c.p.Parent then c.p.CFrame = c.cf + Vector3.new(0, rise + math.sin(scene.t * 1.1 + c.i * 0.9) * 1.6, 0) end end
	end,
}
