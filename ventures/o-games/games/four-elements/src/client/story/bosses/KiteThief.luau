--!strict
-- Captain Corvo, the Kite Thief: a lean man in a long coat, a hook on a torn line, and the great kite he
-- hangs from in phase 1. When he comes down the kite tears loose and flies off (poses without a number are phase 2).
local COAT, TRIM, SASH, HAT, FACE = { 58, 62, 92 }, { 222, 176, 84 }, { 186, 58, 50 }, { 40, 42, 62 }, { 214, 170, 138 }
local RED, CREAM, BLUE = { 192, 62, 50 }, { 236, 224, 196 }, { 62, 128, 142 }
local parts: { any } = {
	-- coat and belt
	{ "cloth", 0, 5.9, 0, 2.7, 2.6, 1.6, on = "Trunk", color = COAT }, { "cloth", 0, 6.1, -0.82, 0.9, 2.1, 0.1, on = "Trunk", color = CREAM }, { "cloth", 0, 4.5, 0, 2.6, 0.55, 1.7, on = "Trunk", color = SASH }, { "gold", 0, 4.5, -0.9, 0.7, 0.6, 0.15, on = "Trunk" },
	{ "cloth", -1.55, 7, 0, 1.2, 0.5, 1.9, on = "Trunk", color = TRIM, turn = { 0, 0, 12 } }, { "cloth", 1.55, 7, 0, 1.2, 0.5, 1.9, on = "Trunk", color = TRIM, turn = { 0, 0, -12 } },
	{ "cloth", -0.75, 3.1, 0.85, 1.35, 2.9, 0.25, on = "Tails", color = COAT, turn = { 8, 0, -4 } }, { "cloth", 0.75, 3.1, 0.85, 1.35, 2.9, 0.25, on = "Tails", color = COAT, turn = { 8, 0, 4 } }, { "cloth", 0, 1.75, 1.15, 2.9, 0.25, 0.3, on = "Tails", color = TRIM, turn = { 8, 0, 0 } },
	-- head: scarf over the nose, wide hat, a long feather
	{ "skin", 0, 8.1, 0, 1.4, 1.4, 1.4, on = "Head", color = FACE }, { "cloth", 0, 7.7, -0.06, 1.5, 0.75, 1.5, on = "Head", color = SASH }, { "glow", -0.33, 8.3, -0.72, 0.28, 0.16, 0.06, on = "Head" }, { "glow", 0.33, 8.3, -0.72, 0.28, 0.16, 0.06, on = "Head" },
	{ "cloth", 0, 8.85, 0, 3.1, 0.22, 2.5, on = "Head", color = HAT, turn = { 0, 0, -6 } }, { "cloth", 0, 9.35, 0.1, 1.5, 1, 1.4, on = "Head", color = HAT, turn = { 0, 0, -6 } }, { "cloth", 0, 9.02, 0.1, 1.6, 0.25, 1.5, on = "Head", color = TRIM, turn = { 0, 0, -6 } },
	{ "cloth", 1, 10.1, 0.7, 0.2, 1.9, 0.6, on = "Head", color = RED, turn = { 34, 0, -20 } }, { "cloth", 0.5, 7.4, 1.5, 0.6, 0.3, 1.9, on = "Tails", color = SASH, turn = { -16, 14, 0 } },
	-- arms; left the hook, right the fan
	{ "cloth", -1.85, 6, 0, 0.95, 2.3, 1, on = "ArmL", color = COAT }, { "cloth", 1.85, 6, 0, 0.95, 2.3, 1, on = "ArmR", color = COAT }, { "cloth", -1.85, 4.8, 0, 1.15, 0.5, 1.2, on = "ArmL", color = TRIM }, { "cloth", 1.85, 4.8, 0, 1.15, 0.5, 1.2, on = "ArmR", color = TRIM },
	{ "skin", -1.85, 4.3, 0, 0.7, 0.6, 0.7, on = "ArmL", color = FACE }, { "skin", 1.85, 4.3, 0, 0.7, 0.6, 0.7, on = "ArmR", color = FACE },
	{ "iron", -1.85, 3.5, 0, 0.25, 1.3, 0.25, on = "ArmL" }, { "iron", -1.85, 2.8, -0.45, 0.25, 0.25, 1, on = "ArmL" }, { "iron", -1.85, 3.15, -0.85, 0.25, 0.8, 0.25, on = "ArmL" },
	-- legs and boots
	{ "dark", -0.7, 3.2, 0, 0.95, 1.9, 1, on = "LegL" }, { "dark", 0.7, 3.2, 0, 0.95, 1.9, 1, on = "LegR" }, { "wood", -0.7, 1.2, 0, 1.1, 2.4, 1.15, on = "LegL" }, { "wood", 0.7, 1.2, 0, 1.1, 2.4, 1.15, on = "LegR" }, { "wood", -0.7, 0.35, -0.6, 1.1, 0.7, 1, on = "LegL" }, { "wood", 0.7, 0.35, -0.6, 1.1, 0.7, 1, on = "LegR" },
	{ "gold", -0.7, 2.3, 0, 1.25, 0.25, 1.3, on = "LegL" }, { "gold", 0.7, 2.3, 0, 1.25, 0.25, 1.3, on = "LegR" },
}
-- The fan: five ribs of kite cloth.
for n = -2, 2 do table.insert(parts, { "cloth", 1.85 + n * 0.02, 3 - math.abs(n) * 0.18, -n * 0.75, 0.12, 2.6, 0.72, on = "ArmR", color = if n % 2 == 0 then RED else CREAM, turn = { -n * 17, 0, 0 } }) end
-- The great kite: a diamond of four sails on two spars, a tail of bows, and the bar he holds.
for _, s in { { -1, -1, RED }, { 1, -1, CREAM }, { -1, 1, CREAM }, { 1, 1, RED } } :: { { any } } do
	for n = 0, 3 do table.insert(parts, { "cloth", s[1] * (2.1 + n * 3.4), 15 + n * 0.45, s[2] * (6.4 - n * 1.5) * 0.52, 3.4, 0.2, (6.4 - n * 1.5) * 1.04, on = "Sail", color = s[3], turn = { 0, 0, s[1] * 8 } }) end
end
for _, p in {
	{ "wood", 0, 15.2, 0, 0.4, 0.4, 15.5, on = "Sail" }, { "wood", -7, 15.9, 0, 14.4, 0.35, 0.35, on = "Sail", turn = { 0, 0, -8 } }, { "wood", 7, 15.9, 0, 14.4, 0.35, 0.35, on = "Sail", turn = { 0, 0, 8 } }, { "gold", 0, 15.1, 0, 3, 0.4, 3, on = "Sail", turn = { 0, 45, 0 } }, { "tile", 0, 15, 0, 1.8, 0.5, 1.8, on = "Sail", turn = { 0, 45, 0 }, color = BLUE },
	{ "wood", 0, 10.4, -0.2, 6.4, 0.35, 0.35, on = "Kite" }, { "dark", -3, 12.7, 0, 0.14, 4.8, 0.14, on = "Kite" }, { "dark", 3, 12.7, 0, 0.14, 4.8, 0.14, on = "Kite" },
	{ "dark", 0, 14.6, 11.4, 0.16, 0.16, 8, on = "KiteTail" },
} :: { any } do table.insert(parts, p) end
for n = 0, 3 do table.insert(parts, { "cloth", 0, 14.6, 9.4 + n * 2.1, 2.1 - n * 0.3, 0.2, 0.7, on = "KiteTail", color = if n % 2 == 0 then BLUE else RED, turn = { 0, 0, 14 } }) end

-- In phase 2 the kite is gone from every pose.
local function down(p: any): any p.Kite = { 20, 60, 30, up = 260, on = -120 }; return p end
local function hang(p: any): any
	p.ArmL = p.ArmL or { 172, 0, 10 }
	p.ArmR = p.ArmR or { 172, 0, -10 }
	p.Sail = { 48, 0, 0 } -- its painted side toward whoever runs after him
	p.LegL, p.LegR = { -24, 0, 0 }, { -10, 0, 0 }
	return p
end
return {
	creature = {
		bones = {
			Trunk = { at = { 0, 4.4, 0 } }, Head = { at = { 0, 7.3, 0 }, on = "Trunk" }, Tails = { at = { 0, 4.6, 0.8 }, on = "Trunk" }, ArmL = { at = { -1.8, 6.9, 0 }, on = "Trunk" }, ArmR = { at = { 1.8, 6.9, 0 }, on = "Trunk" },
			LegL = { at = { -0.7, 4.2, 0 } }, LegR = { at = { 0.7, 4.2, 0 } }, Kite = { at = { 0, 15, 0 } }, Sail = { at = { 0, 15, 0 }, on = "Kite" }, KiteTail = { at = { 0, 14.8, 7.6 }, on = "Sail" },
		},
		parts = parts,
		poses = {
			rest1 = hang({}), Pots1 = hang({ ArmR = { 60, 0, 30 }, Trunk = { -14, 20, 0 }, Head = { -20, 0, 0 } }), PotsHit = hang({ ArmR = { 14, 0, 0 }, Trunk = { -24, -20, 0 } }), open1 = hang({ Trunk = { 0, 0, 8 } }), show1 = hang({}),
			rest = down({ ArmL = { 24, 0, -10 }, ArmR = { 40, 0, 12 } }), show = down({ Trunk = { 10, 0, 0 }, ArmR = { 120, 0, 0 } }), shift = down({ all = { 0, 0, 0, up = -1 }, Trunk = { -30, 0, 0 }, LegL = { 60, 0, 0 }, LegR = { -50, 0, 0 }, ArmL = { -30, 0, 0 }, ArmR = { -30, 0, 0 } }),
			Hook = down({ Trunk = { 14, -34, 0 }, ArmL = { 200, 0, -20 }, ArmR = { 40, 0, 20 }, LegL = { -26, 0, 0 }, LegR = { 20, 0, 0 } }), HookHit = down({ Trunk = { -18, 40, 0 }, ArmL = { 92, 0, 0 }, ArmR = { -30, 0, 0 }, LegL = { 30, 0, 0 }, LegR = { -20, 0, 0 } }),
			Fan = down({ Trunk = { 8, 62, 0 }, ArmR = { 96, 40, 0 }, ArmL = { 20, 0, -30 }, LegR = { -20, 0, 0 } }), FanHit = down({ Trunk = { -8, -58, 0 }, ArmR = { 96, -30, 0 }, ArmL = { -30, 0, -20 }, LegR = { 24, 0, 0 } }),
			Swoop = down({ all = { -34, 0, 0 }, ArmL = { 40, 0, -80 }, ArmR = { 40, 0, 80 }, LegL = { 50, 0, 0 }, LegR = { 30, 0, 0 } }), SwoopHit = down({ all = { 0, 0, 0, up = -1.2 }, Trunk = { -36, 0, 0 }, ArmL = { -20, 0, -60 }, ArmR = { 70, 0, 20 }, LegL = { 64, 0, 0 }, LegR = { -56, 0, 0 } }),
			Whirl = down({ all = { 0, 0, 0, up = -0.8 }, Trunk = { -12, 80, 0 }, ArmL = { 90, 0, -60 }, ArmR = { 90, 0, 60 }, LegL = { 40, 0, 0 }, LegR = { -34, 0, 0 } }), WhirlHit = down({ Trunk = { 0, -100, 0 }, ArmL = { 90, 0, -80 }, ArmR = { 90, 0, 80 } }),
			open = down({ all = { 0, 0, 0, up = -0.7 }, Trunk = { -26, 0, 6 }, Head = { -18, 0, 0 }, ArmL = { 26, 0, 0 }, ArmR = { 26, 0, 0 }, LegL = { 34, 0, 0 }, LegR = { 6, 0, 0 } }),
			dead = down({ all = { 0, 0, 0, up = -2 }, Trunk = { -20, 0, 0 }, Head = { -26, 0, 0 }, LegL = { 86, 0, -14 }, LegR = { 86, 0, 14 }, ArmL = { -14, 0, -16 }, ArmR = { -14, 0, 16 } }),
		},
		sway = { Tails = { 12, 0, 0, every = 1.6 }, KiteTail = { 0, 16, 0, every = 2.1 }, Head = { 0, 7, 0, every = 3.1 } }, walk = { LegL = { 36, 0, 0 }, LegR = { -36, 0, 0 }, ArmL = { -16, 0, 0 } }, stride = 9,
	},
	on = {
		device = function(info: any, scene: any) scene.data[info.id] = info.on end,
		bossbar = function(info: any, scene: any) scene.data.phase = info.phase end,
		boss = function(info: any, scene: any)
			scene.data.phase = info.phase or scene.data.phase
			if info.mode ~= "shift" then return end
			local p = scene.at()
			scene.burst(p.X, p.Y + 8, p.Z, "Air", 9)
			scene.shake(0.7)
			scene.sound("slam", p.X, p.Z)
		end,
	},
	-- The line that holds the kite runs from the next post up to the bar: it also shows the way.
	frame = function(scene: any, _dt: number)
		local d = scene.data
		if not d.lines then
			d.lines = (require :: any)(game:GetService("ReplicatedStorage").Shared.content.Chapters.AirBosses).kiteThief.lines3
			d.rope = scene.prop("cloth", 0, -80, 0, 0.3, 0.3, 1, { color = Color3.fromRGB(236, 224, 196), clear = 1 })
		end
		local post = nil
		if (d.phase or 1) == 1 then for _, l in d.lines do if not d[l.id] then post = l; break end end end
		d.rope.Transparency = if post then 0 else 1
		if not post then return end
		local from, to = Vector3.new(post.x, post.y + 5, post.z), scene.at() + Vector3.new(0, 12, 0)
		d.rope.Size = Vector3.new(0.3, 0.3, (to - from).Magnitude)
		d.rope.CFrame = CFrame.lookAt(scene.origin + (from + to) / 2, scene.origin + to)
	end,
}
