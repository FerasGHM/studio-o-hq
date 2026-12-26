--!strict
-- The Frost Stag: body, poses, cracked ice and falling through it. Format: client/story/Creature.
-- Owner: Guardian Fights (stream 10). Its attacks: shared/content/Guardians/FrostStag.
local COAT, PALE, HOOF = { 134, 158, 186 }, { 222, 234, 246 }, { 52, 62, 82 }
local bones: any = {
	Chest = { at = { 0, 9, -2 } }, Hips = { at = { 0, 8.8, 3 } }, Neck = { at = { 0, 10.4, -4 }, on = "Chest" }, Head = { at = { 0, 15, -6.4 }, on = "Neck" }, Jaw = { at = { 0, 14.3, -7.4 }, on = "Head" }, Tail = { at = { 0, 10, 5.8 }, on = "Hips" },
}
local parts: { any } = {
	{ "fur", 0, 9.2, -2.2, 4.6, 5.2, 5.4, on = "Chest", color = COAT }, { "fur", 0, 8, -4, 3.4, 4, 2.6, on = "Chest", color = PALE, turn = { -14, 0, 0 } }, { "fur", 0, 9.1, 2, 3.8, 4.2, 5, on = "Hips", color = COAT }, { "fur", 0, 9.1, 4.4, 4.2, 4.4, 3, on = "Hips", color = COAT },
	{ "snow", 0, 11.9, -1.8, 3.4, 0.7, 4.6, on = "Chest" }, { "snow", 0, 11.3, 2.8, 2.6, 0.6, 5, on = "Hips" },
	{ "fur", 0, 12.4, -5, 2.6, 5.4, 2.8, on = "Neck", color = COAT, turn = { -26, 0, 0 } }, { "snow", 0, 11, -6.1, 2.8, 4.6, 1.6, on = "Neck", turn = { -20, 0, 0 } }, { "ice", 0, 9, -6, 1, 2.6, 0.8, on = "Neck", turn = { -10, 0, 0 } }, { "ice", -0.9, 9.6, -5.9, 0.7, 2, 0.6, on = "Neck", turn = { -10, 0, 8 } }, { "ice", 0.9, 9.6, -5.9, 0.7, 2, 0.6, on = "Neck", turn = { -10, 0, -8 } },
	{ "fur", 0, 15.4, -7, 2.2, 2.3, 2.8, on = "Head", color = COAT }, { "fur", 0, 14.8, -9, 1.5, 1.5, 2.4, on = "Head", color = COAT, turn = { -10, 0, 0 } }, { "fur", 0, 14.7, -10.2, 1.2, 0.9, 0.4, on = "Head", color = HOOF }, { "fur", 0, 14, -8.7, 1.2, 0.5, 2.2, on = "Jaw", color = PALE },
	{ "crystal", -1.05, 15.8, -7.9, 0.25, 0.45, 0.7, on = "Head", turn = { 0, 0, 10 } }, { "crystal", 1.05, 15.8, -7.9, 0.25, 0.45, 0.7, on = "Head", turn = { 0, 0, -10 } }, { "crystal", 0, 16.8, -7.6, 0.7, 0.7, 0.4, on = "Head", turn = { 0, 0, 45 } },
	{ "snow", 0, 9.6, 6.4, 1.1, 2.2, 1, on = "Tail", turn = { 20, 0, 0 } },
}
for _, s in { -1, 1 } do
	local side = if s < 0 then "L" else "R"
	table.insert(parts, { "fur", 1.7 * s, 15.9, -5.9, 1.7, 0.7, 0.5, on = "Head", color = COAT, turn = { 0, 14 * s, 22 * s } })
	-- Antlers: a beam that sweeps out and up, with ice tines
	for _, a in {
		{ 1.5, 17.6, -6.4, 0.6, 2.8, 0.6, 0, -34 }, { 2.9, 19.9, -6.2, 0.55, 3, 0.55, 8, -24 }, { 3.8, 22.6, -5.7, 0.45, 3, 0.45, 14, -10 }, { 4, 25, -5, 0.32, 2.4, 0.32, 20, 4 },
		{ 2, 18.8, -8, 0.4, 2.6, 0.4, -62, -14 }, { 3.4, 21.4, -7.6, 0.38, 2.9, 0.38, -52, -10 }, { 4.9, 21.4, -6, 0.38, 2.6, 0.38, 4, -62 }, { 5.2, 24, -5.4, 0.32, 2.4, 0.32, 10, -50 }, { 3.2, 24.2, -6.4, 0.3, 2, 0.3, -30, 24 },
	} do table.insert(parts, { "ice", a[1] * s, a[2], a[3], a[4], a[5], a[6], on = "Head", turn = { a[7], 0, a[8] * s } }) end
	for _, e in { { "F", -3.2 }, { "B", 4.4 } } :: { { any } } do
		local leg, foot, back, z = "Leg" .. e[1] .. side, "Foot" .. e[1] .. side, e[1] == "B", e[2]
		local b = if back then 0.9 else 0
		bones[leg] = { at = { 1.5 * s, 8, z }, on = if back then "Hips" else "Chest" }
		bones[foot] = { at = { 1.5 * s, 4.2, z + b }, on = leg }
		table.insert(parts, { "fur", 1.5 * s, 6.3, z + b * 0.4, 1.5, 4.4, if back then 2.4 else 1.7, on = leg, color = COAT, turn = { if back then -12 else 0, 0, 0 } })
		table.insert(parts, { "fur", 1.5 * s, 2.7, z + b, 0.9, 3.6, 1, on = foot, color = PALE })
		table.insert(parts, { "slate", 1.5 * s, 0.55, z + b - 0.1, 1.3, 1.1, 1.6, on = foot, color = HOOF })
		table.insert(parts, { "ice", 1.5 * s, 1.3, z + b, 1.35, 0.5, 1.4, on = foot })
	end
end
local lower = { all = { -5, 0, 0, up = -0.7, on = -1.5 }, Neck = { -58, 0, 0 }, Head = { 6, 0, 0 }, LegFL = { 46, 0, 0 }, FootFL = { -72, 0, 0 }, LegBL = { -16, 0, 0 }, LegBR = { -10, 0, 0 } }
local rear = { all = { 38, 0, 0, up = 2.6, on = -1 }, Neck = { -12, 0, 0 }, Head = { -22, 0, 0 }, Jaw = { -16, 0, 0 }, LegFL = { 44, 0, 0 }, LegFR = { 24, 0, 0 }, FootFL = { -88, 0, 0 }, FootFR = { -70, 0, 0 }, LegBL = { -34, 0, 0 }, LegBR = { -34, 0, 0 } }
local twist = { all = { 0, 24, 0 }, Neck = { -44, 30, 0 }, Head = { -12, 26, 16 }, LegFL = { 14, 0, 0 }, LegBR = { -14, 0, 0 } }
local call = { Neck = { 24, 0, 0 }, Head = { 20, 0, 0 }, Jaw = { -30, 0, 0 }, all = { 3, 0, 0 } }

return {
	creature = {
		bones = bones, parts = parts, stride = 17,
		poses = {
			rest = {}, show = lower, open = { all = { -8, 0, 5, up = -1.6 }, Neck = { -62, 0, 12 }, Head = { 22, 0, 16 }, Jaw = { -18, 0, 0 }, LegFL = { 40, 0, 0 }, FootFL = { -66, 0, 0 }, LegFR = { 24, 0, 0 }, FootFR = { -46, 0, 0 } },
			shift = call, dead = { all = { 0, 0, 82, up = 2 }, Neck = { -24, 0, 0 } },
			Charge = lower, TurnAndCharge = lower, ChargeTheFar = lower, AntlerToss = twist, AntlerSweep = twist, BackKick = { all = { -26, 0, 0, up = 1.6, on = 1 }, Neck = { 20, 0, 0 }, LegBL = { -74, 0, 0 }, LegBR = { -62, 0, 0 }, FootBL = { -20, 0, 0 }, LegFL = { 24, 0, 0 }, LegFR = { 24, 0, 0 } },
			Stomp = rear, IceShards = call, IceLine = call, Hail = call, HeavyHail = call, Whiteout = rear, FrostBond = call,
		},
		sway = { Tail = { 0, 14, 0, every = 1.4 }, Neck = { 2.5, 0, 0, every = 2.6 }, Head = { 0, 5, 0, every = 3.8 } },
		walk = { LegFL = { 30, 0, 0 }, LegFR = { -30, 0, 0 }, LegBL = { -28, 0, 0 }, LegBR = { 28, 0, 0 }, FootFL = { -24, 0, 0 }, FootFR = { 24, 0, 0 }, FootBL = { 16, 0, 0 }, FootBR = { -16, 0, 0 } },
	},
	on = {
		-- White lines across the ice, one star of them per cracked place; gone when the ice breaks or heals.
		crack = function(info: any, scene: any)
			local cracks = scene.data.cracks or {}
			scene.data.cracks = cracks
			local list = {}
			for n = 1, 5 do
				local a = info.id * 1.7 + n * math.pi * 0.4
				local long = 2.6 + (n * 37 + info.id * 13) % 5 * 0.55
				table.insert(list, scene.prop("snow", info.x + math.cos(a) * long * 0.5, 0.22, info.z + math.sin(a) * long * 0.5, long, 0.06, 0.28, { turn = { 0, -math.deg(a), 0 } }))
			end
			cracks[info.id] = list
			scene.later(info.time, function() for _, p in list do p:Destroy() end; cracks[info.id] = nil end)
		end,
		plunge = function(info: any, scene: any)
			for _, p in scene.data.cracks and scene.data.cracks[info.ice] or {} do p:Destroy() end
			scene.burst(info.x, 1, info.z, "Water", 9)
			scene.sound("WaterHeavy", info.x, info.z)
		end,
	},
}
