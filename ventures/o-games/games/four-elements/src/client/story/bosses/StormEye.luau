--!strict
-- The Guardian of Skyhaven: a great eye of light with lids of cloud, and three rings of storm turning round
-- it. In phase 1 the calm circle is drawn here too, from the same function the server uses.
local Y = 40 -- the platform
local CLOUD, DARK = { 150, 152, 186 }, { 82, 82, 116 }
local parts: { any } = {
	-- the eye looks along -z
	{ "storm", 0, 0, 0, 7, 7, 7, on = "Core", shape = "Ball", name = "Core" }, { "glow", 0, 0, -0.55, 6.5, 6.5, 6.5, on = "Core", shape = "Ball", color = { 188, 184, 232 } }, { "crystal", 0, 0, -2.45, 3.3, 3.3, 3.3, on = "Core", shape = "Ball", color = { 116, 92, 224 } }, { "hush", 0, 0, -3.5, 1.5, 2, 1.4, on = "Core", shape = "Ball", color = { 26, 20, 52 } }, { "glow", -0.65, 0.8, -4, 0.5, 0.5, 0.3, on = "Core", shape = "Ball" },
	-- lids: each a brow of three blocks
	{ "cloud", 0, 3, -1.7, 5, 2, 4.4, on = "LidT", color = DARK }, { "cloud", -2.9, 2.6, -1, 2.6, 1.9, 4, on = "LidT", color = DARK, turn = { 0, 26, 24 } }, { "cloud", 2.9, 2.6, -1, 2.6, 1.9, 4, on = "LidT", color = DARK, turn = { 0, -26, -24 } }, { "storm", 0, 2.1, -3.95, 3.6, 0.22, 0.22, on = "LidT" },
	{ "cloud", 0, -3.1, -1.4, 4.6, 1.7, 4, on = "LidB", color = CLOUD }, { "cloud", -2.7, -2.7, -0.8, 2.4, 1.6, 3.6, on = "LidB", color = CLOUD, turn = { 0, 26, -24 } }, { "cloud", 2.7, -2.7, -0.8, 2.4, 1.6, 3.6, on = "LidB", color = CLOUD, turn = { 0, -26, 24 } },
	{ "cloud", 0, 1, 3, 6.4, 5.4, 3, on = "Core", color = DARK, turn = { 0, 0, 20 } }, { "cloud", 0, -1, 3.4, 5, 5.6, 2.6, on = "Core", color = CLOUD, turn = { 0, 0, -24 } },
	-- two long arms of storm, for the sweeps
	{ "cloud", -6.6, 0.4, 0, 4, 2.1, 2.4, on = "ArmL", color = CLOUD, turn = { 0, 0, 14 } }, { "cloud", -9.8, -0.9, -0.5, 3.6, 1.6, 1.9, on = "ArmL", color = DARK, turn = { 0, 0, 28 } }, { "storm", -12.2, -2.4, -0.9, 2.8, 0.5, 0.5, on = "ArmL", turn = { 0, 0, 40 } }, { "storm", -9.2, -0.7, -1.8, 4.6, 0.25, 0.25, on = "ArmL", turn = { 0, 0, 24 } },
	{ "cloud", 6.6, 0.4, 0, 4, 2.1, 2.4, on = "ArmR", color = CLOUD, turn = { 0, 0, -14 } }, { "cloud", 9.8, -0.9, -0.5, 3.6, 1.6, 1.9, on = "ArmR", color = DARK, turn = { 0, 0, -28 } }, { "storm", 12.2, -2.4, -0.9, 2.8, 0.5, 0.5, on = "ArmR", turn = { 0, 0, -40 } }, { "storm", 9.2, -0.7, -1.8, 4.6, 0.25, 0.25, on = "ArmR", turn = { 0, 0, -24 } },
	-- a funnel down to the stone
	{ "cloud", 0, -5, 0.4, 4.4, 1.2, 4.4, on = "Ring3", color = CLOUD, turn = { 0, 20, 4 } }, { "cloud", 0.3, -6.3, 0.2, 2.8, 1.1, 2.8, on = "Ring1", color = DARK, turn = { 0, 50, -5 } }, { "storm", 0, -7.4, 0, 1.1, 1.2, 1.1, on = "Ring3", turn = { 0, 45, 0 } },
}
-- Rings: lumps of cloud with a flash of light between some of them. Kept off the front so the eye stays open to see.
local RINGS = { { 6.6, 4.2, 8 }, { 8.6, 0, 9 }, { 5.8, -4.2, 6 } }
for r, k in RINGS do
	for n = 1, k[3] do
		local a = n / k[3] * math.pi * 2
		local x, z = math.cos(a) * k[1], math.sin(a) * k[1]
		if r == 2 then table.insert(parts, { if n % 3 == 0 then "storm" else "rock", x, k[2] + math.sin(a * 2), z, if n % 3 == 0 then 0.6 else 1.1, if n % 3 == 0 then 1.8 else 0.9, 1, on = "Ring2", turn = { n * 40, -math.deg(a), n * 25 } })
		else table.insert(parts, { "cloud", x, k[2], z, 2, 1.3, 3.4, on = "Ring" .. r, color = if n % 2 == 0 then CLOUD else DARK, turn = { 0, -math.deg(a), 10 } }) end
	end
end
local SPIN: { [string]: number } = { Ring1 = 1.1, Ring2 = -0.8, Ring3 = 1.7 }
return {
	creature = {
		bones = { Core = { at = { 0, 0, 0 } }, LidT = { at = { 0, 0, 0 }, on = "Core" }, LidB = { at = { 0, 0, 0 }, on = "Core" }, ArmL = { at = { -4.6, 0.8, 0 } }, ArmR = { at = { 4.6, 0.8, 0 } }, Ring1 = { at = { 0, 0, 0 } }, Ring2 = { at = { 0, 0, 0 } }, Ring3 = { at = { 0, 0, 0 } } },
		parts = parts, scale = 0.8, hover = 10.8, -- high enough that whoever strikes it from below stays in view
		poses = {
			rest = {}, show = { LidT = { -16, 0, 0 }, LidB = { 12, 0, 0 } },
			Lance = { LidT = { -26, 0, 0 }, LidB = { 22, 0, 0 }, ArmL = { 0, -50, 0 }, ArmR = { 0, 50, 0 }, Core = { 0, 0, 0, on = -1.4 } }, LanceHit = { LidT = { 26, 0, 0 }, LidB = { -14, 0, 0 }, Core = { 0, 0, 0, on = 2 }, ArmL = { 0, 40, 0 }, ArmR = { 0, -40, 0 } },
			Shock = { LidT = { 18, 0, 0 }, ArmL = { 0, 0, -58 }, ArmR = { 0, 0, 58 } }, ShockHit = { ArmL = { 0, 0, 30 }, ArmR = { 0, 0, -30 } },
			Bolts = { LidT = { 18, 0, 0 }, ArmL = { 0, 0, -58 }, ArmR = { 0, 0, 58 } }, BoltsHit = { ArmL = { 0, 0, 30 }, ArmR = { 0, 0, -30 } }, Bolt = { LidT = { 18, 0, 0 }, ArmL = { 0, 0, -58 }, ArmR = { 0, 0, 58 } }, BoltHit = { ArmL = { 0, 0, 30 }, ArmR = { 0, 0, -30 } },
			Squall = { all = { 0, 0, 0, up = 3 }, LidT = { -20, 0, 0 }, ArmL = { 0, 0, -40 }, ArmR = { 0, 0, 40 } }, SquallHit = { all = { 0, 0, 0, up = -2.4 }, ArmL = { 0, 0, 10 }, ArmR = { 0, 0, -10 } },
			Crown = { Core = { 34, 0, 0, up = 1 }, LidT = { 26, 0, 0 }, ArmL = { 0, 0, -80 }, ArmR = { 0, 0, 80 } }, Rain = { Core = { 44, 0, 0, up = 1.5 }, LidT = { 30, 0, 0 }, ArmL = { 0, 0, -86 }, ArmR = { 0, 0, 86 } },
			Gale = { Core = { 0, 0, 0, on = -1.6 }, LidT = { -24, 0, 0 }, LidB = { 20, 0, 0 }, ArmL = { 0, 60, 0 }, ArmR = { 0, -60, 0 } }, GaleHit = { Core = { 0, 0, 0, on = 1.6 }, LidT = { 28, 0, 0 }, ArmL = { 0, -60, 0 }, ArmR = { 0, 60, 0 } },
			Doom = { all = { 0, 0, 0, up = 4 }, Core = { -30, 0, 0 }, LidT = { 30, 0, 0 }, LidB = { -20, 0, 0 }, ArmL = { 0, 0, -96 }, ArmR = { 0, 0, 96 } }, DoomHit = { all = { 0, 0, 0, up = -1 }, ArmL = { 0, 0, 40 }, ArmR = { 0, 0, -40 } },
			Arm = { ArmL = { 0, 30, -20 }, ArmR = { 0, 84, 30 }, LidT = { -14, 0, 0 } }, ArmHit = { ArmL = { 0, 90, 20 }, ArmR = { 0, 90, -30 } },
			-- Tired: it sinks, the lids wide open, the light laid bare.
			open = { all = { 0, 0, 0, up = -3.2 }, LidT = { 46, 0, 0 }, LidB = { -36, 0, 0 }, ArmL = { 0, 0, 34 }, ArmR = { 0, 0, -34 }, Core = { -8, 0, 7 } },
			shift = { all = { 0, 0, 0, up = 4 }, LidT = { -30, 0, 0 }, LidB = { 26, 0, 0 }, ArmL = { 0, 0, -70 }, ArmR = { 0, 0, 70 } },
			dead = { all = { 0, 0, 0, up = -4.5 }, Core = { -16, 0, 0 }, LidT = { -38, 0, 0 }, LidB = { 34, 0, 0 }, ArmL = { 0, 0, 60 }, ArmR = { 0, 0, -60 } },
		},
		sway = { all = { 0, 0, 3, every = 4, up = 0.5 }, ArmL = { 0, 10, 8, every = 2.4 }, ArmR = { 0, -10, -8, every = 2.7 } },
	},
	on = {
		bossbar = function(info: any, scene: any) scene.data.phase = info.phase end,
		boss = function(info: any, scene: any)
			local d = scene.data
			d.phase, d.mode = info.phase or d.phase, info.mode
			if info.mode == "shift" then
				scene.shake(1.1)
				scene.sound("slam", 0, 0)
				for i = 0, 5 do scene.later(i * 0.12, function() scene.burst(math.cos(i) * 14, Y + 1, math.sin(i) * 14, "Air", 7) end) end
			end
		end,
	},
	frame = function(scene: any, dt: number)
		local d = scene.data
		-- The rings turn without end, faster while it winds up, slower when it is tired.
		local fast = if d.mode == "show" then 2.2 elseif d.mode == "open" or d.mode == "dead" then 0.3 else 1
		d.fast = (d.fast or 1) + (fast - (d.fast or 1)) * math.min(1, dt * 4)
		d.turn = (d.turn or 0) + dt * d.fast
		for name, speed in SPIN do
			local b = scene.creature.bones[name]
			b.now = CFrame.Angles(0, d.turn * speed, 0)
			b.to = b.now
		end
		-- The calm circle: a pale disc and a ring of light that drifts round the core.
		if not d.calm then
			d.calm = (require :: any)(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirParts)
			d.disc = scene.prop("crystal", 0, 0, 0, d.calm.CALM * 2, 0.12, 0, { shape = "Cylinder", clear = 1 })
			d.edge = {}
			for n = 1, 20 do d.edge[n] = scene.prop("crystal", 0, 0, 0, 0.35, 0.35, d.calm.CALM * 0.3, { clear = 1 }) end
		end
		local on = d.phase == 1
		if not on and not d.shown then return end
		d.shown = on
		local x, z = d.calm.calm(scene.t)
		d.disc.Transparency = if on then 0.72 else 1
		d.disc.CFrame = CFrame.new(scene.origin + Vector3.new(x, Y + 0.14, z)) * CFrame.Angles(0, 0, math.pi / 2)
		for n, p in d.edge do
			local a = n / #d.edge * math.pi * 2 + scene.t * 0.5
			p.Transparency = if on then 0.1 else 1
			p.CFrame = CFrame.new(scene.origin + Vector3.new(x + math.cos(a) * d.calm.CALM, Y + 0.25, z + math.sin(a) * d.calm.CALM)) * CFrame.Angles(0, -a, 0)
		end
	end,
}
