--!strict
-- The Colossus: a mountain that stood up. Amber in both knees, in its back and on its brow: one for each part of
-- the fight. In the third part its fighter is up at the brow (13.2), so those poses set the body down again.
-- Rules: shared/content/Chapters/EarthBosses.
local ROCK, PALE, DEEP, MOSS = { 156, 130, 102 }, { 192, 168, 132 }, { 104, 84, 70 }, { 104, 128, 66 }
local AMBER = { 255, 180, 76 }
local bones: any = {
	Hip = { at = { 0, 12, 0 } }, Torso = { at = { 0, 13, 0 }, on = "Hip" }, Head = { at = { 0, 26, -1.4 }, on = "Torso" }, Plates = { at = { 0, 24, 4 }, on = "Torso" },
	ArmL = { at = { -9, 23.4, 0 }, on = "Torso" }, ArmR = { at = { 9, 23.4, 0 }, on = "Torso" }, ForeL = { at = { -11, 16, 0 }, on = "ArmL" }, ForeR = { at = { 11, 16, 0 }, on = "ArmR" },
	LegL = { at = { -4.2, 12, 0 } }, LegR = { at = { 4.2, 12, 0 } }, KneeL = { at = { -4.5, 6.4, -2 }, on = "LegL" }, KneeR = { at = { 4.5, 6.4, -2 }, on = "LegR" },
}
local parts: { any } = {
	{ "rock", 0, 12.4, 0, 9, 3.6, 6, on = "Hip", color = DEEP }, { "gold", 0, 13.9, 0, 9.6, 0.8, 6.6, on = "Hip" }, { "gold", 0, 11.6, -3.2, 3, 3, 0.8, on = "Hip", turn = { 0, 0, 45 } }, { "rock", 0, 9.6, -2.8, 3.4, 4, 0.8, on = "Hip", color = PALE },
	{ "rock", 0, 17, 0, 9.6, 5.6, 6.6, on = "Torso", color = ROCK }, { "rock", 0, 22, 0, 15, 6, 8.6, on = "Torso", color = ROCK }, { "rock", 0, 25.2, 0.4, 12, 1.8, 7.4, on = "Torso", color = PALE },
	{ "rock", -3.4, 21.8, -4.5, 6, 4.4, 1, on = "Torso", turn = { 0, 6, 4 }, color = PALE }, { "rock", 3.4, 21.8, -4.5, 6, 4.4, 1, on = "Torso", turn = { 0, -6, -4 }, color = PALE },
	{ "gold", 0, 18.6, -3.6, 0.8, 5, 0.6, on = "Torso" }, { "crystal", 0, 20.4, -5, 0.9, 2.6, 0.5, on = "Torso", color = AMBER },
	{ "grass", -5, 25.6, 1, 5, 0.9, 6, on = "Torso", color = MOSS }, { "grass", 5.4, 25.4, 0.4, 3.6, 0.8, 5, on = "Torso", color = MOSS },
	-- The amber in its back, and the plates that cover it.
	{ "crystal", 0, 20, 4.7, 4.4, 4.4, 1, on = "Torso", turn = { 0, 0, 45 }, color = AMBER, name = "Back" }, { "gold", 0, 20, 4.4, 5.6, 5.6, 0.8, on = "Torso", turn = { 0, 0, 45 } },
	{ "rock", -2.6, 20.4, 5.8, 5, 7.4, 1.2, on = "Plates", turn = { 0, -8, 3 }, color = DEEP }, { "rock", 2.6, 20.4, 5.8, 5, 7.4, 1.2, on = "Plates", turn = { 0, 8, -3 }, color = ROCK },
	-- Head
	{ "rock", 0, 28.6, -1.6, 5.4, 5.6, 5, on = "Head", color = ROCK }, { "rock", 0, 30.2, -4.1, 6, 1.4, 1.4, on = "Head", color = PALE }, { "rock", 0, 28.4, -4.5, 1.2, 2.8, 1.1, on = "Head", color = PALE },
	{ "rock", 0, 26.3, -4, 4, 1.7, 1.6, on = "Head", color = PALE }, { "rock", 0, 27.2, -4.2, 3, 0.3, 0.6, on = "Head", color = { 58, 46, 42 } },
	{ "ember", -1.5, 29, -4.15, 1.3, 0.55, 0.4, on = "Head", color = { 255, 220, 130 } }, { "ember", 1.5, 29, -4.15, 1.3, 0.55, 0.4, on = "Head", color = { 255, 220, 130 } },
	{ "gold", 0, 31.6, -1.6, 6, 1, 5.6, on = "Head" }, { "gold", 0, 32.2, -4.3, 2.6, 2.6, 0.7, on = "Head", turn = { 0, 0, 45 } }, { "crystal", 0, 32.2, -4.7, 1.7, 1.7, 0.7, on = "Head", turn = { 0, 0, 45 }, color = AMBER, name = "Brow" },
	{ "grass", 0, 32.4, 0, 4.4, 0.9, 3.4, on = "Head", color = MOSS },
}
local function add(p: any) table.insert(parts, p) end
for _, s in { { "L", -1 }, { "R", 1 } } :: { { any } } do
	local x, n = s[2], s[1]
	add({ "gold", x * 3.2, 28.8, -1.4, 1, 3.6, 3, on = "Head" })
	-- Shoulders like cliffs, in layers.
	add({ "rock", x * 10, 25, 0, 7, 4, 8, on = "Arm" .. n, turn = { 0, 0, x * -8 }, color = PALE }); add({ "rock", x * 10.4, 27.2, 0.2, 5, 1.6, 6, on = "Arm" .. n, turn = { 0, 0, x * -8 }, color = DEEP }); add({ "rock", x * 11, 28.8, 0.6, 2, 3, 2.4, on = "Arm" .. n, turn = { 0, 20, x * -16 }, color = ROCK })
	add({ "rock", x * 11, 19.4, 0, 4.4, 7.4, 4.8, on = "Arm" .. n, color = DEEP })
	add({ "rock", x * 11.2, 12.8, -0.4, 5.6, 7, 6, on = "Fore" .. n, color = ROCK }); add({ "gold", x * 11.2, 14.8, -0.4, 6.1, 1, 6.5, on = "Fore" .. n }); add({ "gold", x * 11.2, 10.4, -0.4, 6.1, 0.8, 6.5, on = "Fore" .. n })
	add({ "crystal", x * 14.2, 12.6, -0.4, 0.5, 2.6, 1, on = "Fore" .. n, color = AMBER })
	add({ "rock", x * 11.2, 7.6, -0.6, 5.4, 4, 5.6, on = "Fore" .. n, color = PALE }) -- the hand
	for f = -1, 1 do add({ "rock", x * 11.2 + f * 1.75, 5.2, -1.4, 1.5, 2.6, 3.4, on = "Fore" .. n, color = if f == 0 then ROCK else DEEP }) end
	add({ "rock", x * 8.2, 7, -2, 1.5, 2.8, 2, on = "Fore" .. n, color = ROCK })
	-- Legs with the amber knees.
	add({ "rock", x * 4.3, 9.6, 0, 5, 5.4, 5.4, on = "Leg" .. n, color = ROCK }); add({ "rock", x * 4.5, 3.6, 0, 5.6, 5.4, 6, on = "Leg" .. n, color = DEEP }); add({ "rock", x * 4.6, 0.9, -0.9, 6.4, 1.8, 8, on = "Leg" .. n, color = PALE })
	add({ "gold", x * 4.5, 2.4, -0.2, 6.1, 0.7, 6.4, on = "Leg" .. n })
	add({ "gold", x * 4.5, 6.4, -3, 3.8, 3.8, 0.8, on = "Knee" .. n, turn = { 0, 0, 45 } }); add({ "crystal", x * 4.5, 6.4, -3.6, 2.7, 2.7, 0.9, on = "Knee" .. n, turn = { 0, 0, 45 }, color = AMBER, name = "Knee" .. n })
end

-- Second part: it draws the knees in and bends over them.
local function low(more: any): any
	local out: any = { Hip = { 0, 0, 0, up = -2.4 }, LegL = { 16, 0, 0, up = -1.6 }, LegR = { -14, 0, 0, up = -1.6 }, KneeL = { 0, 0, 0, on = -3.4 }, KneeR = { 0, 0, 0, on = -3.4 }, Torso = { -14, 0, 0 } }
	for k, v in more do out[k] = v end
	return out
end
-- Third part: sunk to the hips in the broken floor, one hand on the ground, the brow just above the last ledge.
local FALL = -13.2 - 9.5
local function fallen(more: any): any
	local out: any = { all = { 0, 0, 0, up = FALL, on = -5.4 }, Torso = { -26, 0, 0 }, Head = { 4, 0, 0 }, ArmL = { 74, 24, 0 }, ForeL = { -10, 0, 0 }, ArmR = { 20, 0, 24 }, KneeL = { 0, 0, 0, on = -3.4 }, KneeR = { 0, 0, 0, on = -3.4 } }
	for k, v in more do out[k] = v end
	return out
end
local FIST = { Torso = { 10, 22, 0 }, ArmR = { 156, 0, 6 }, ForeR = { 40, 0, 0 }, ArmL = { -20, 0, -14 }, Head = { -10, -14, 0 } }
local STOMP = { all = { 0, 0, -5 }, LegR = { 58, 0, 0, up = 1.6 }, ArmL = { 0, 0, -40 }, ArmR = { 0, 0, 40 }, Torso = { 8, 0, 0 } }
local HAMMER = { Torso = { 20, 0, 0 }, ArmL = { 162, 0, 22 }, ArmR = { 162, 0, -22 }, ForeL = { 24, 0, 0 }, ForeR = { 24, 0, 0 }, Head = { -14, 0, 0 } }
-- The moment each blow lands.
local FISTHIT = { Torso = { -34, -14, 0 }, ArmR = { 62, 0, 0 }, ArmL = { -30, 0, -20 }, Head = { 16, 8, 0 } }
local STOMPHIT = { all = { 0, 0, 3, up = -0.6 }, ArmL = { 0, 0, -20 }, ArmR = { 0, 0, 20 }, Torso = { -14, 0, 0 } }
local HAMMERHIT = { Torso = { -44, 0, 0 }, ArmL = { 60, 0, 14 }, ArmR = { 60, 0, -14 }, Head = { 20, 0, 0 } }
-- In the back: the plates stand open.
local BARE = low({ Torso = { -44, 0, 0 }, Plates = { 96, 0, 0, up = 2 }, Head = { -10, 0, 0 }, ArmL = { 50, 0, -8 }, ArmR = { 50, 0, 8 } })
return {
	creature = {
		bones = bones, parts = parts, stride = 16,
		poses = {
			rest = {}, show = { Torso = { 6, 0, 0 } }, Fist = FIST, FistHit = FISTHIT, Stomp = STOMP, StompHit = STOMPHIT, Hammer = HAMMER, HammerHit = HAMMERHIT,
			-- After a blow it leans on its fists; the knees stand free.
			open = { Torso = { -34, 0, 0 }, ArmL = { 46, 0, -10 }, ArmR = { 46, 0, 10 }, Head = { 12, 0, 0 }, LegL = { 8, 0, 0 }, LegR = { 8, 0, 0 } },
			shift = { Torso = { 14, 0, 0 }, ArmL = { 30, 0, -70 }, ArmR = { 30, 0, 70 }, Head = { 26, 0, 0 } },
			rest2 = low({}), show2 = low({ Torso = { -4, 0, 0 } }), LowFist = low(FIST), LowFistHit = low(FISTHIT), LowHammer = low(HAMMER), LowHammerHit = low(HAMMERHIT), LowStomp = low({ LegR = { 40, 0, 0, up = 1 }, ArmL = { 0, 0, -40 }, ArmR = { 0, 0, 40 } }),
			open2 = low({ Torso = { -26, 0, 0 }, ArmL = { 40, 0, -8 }, ArmR = { 40, 0, 8 } }), Bare = BARE,
			shift3 = fallen({ ArmR = { 90, 0, 40 }, Head = { 24, 0, 0 } }),
			rest3 = fallen({}), show3 = fallen({ ArmR = { 110, 0, 16 } }), Palm = fallen({ ArmR = { 150, 0, 14 }, ForeR = { -30, 0, 0 } }), Slap = fallen({ Torso = { -18, -14, 0 }, ArmL = { 128, 20, 0 }, ForeL = { 20, 0, 0 } }),
			Shrug = fallen({ Torso = { -10, 0, 8 }, ArmL = { 60, 0, -30 }, ArmR = { 60, 0, 50 }, Head = { 20, 0, 0 } }),
			open3 = fallen({ ArmR = { 64, -18, 6 }, Head = { -4, 0, 0 } }),
			PalmHit = fallen({ Torso = { -36, 0, 0 }, ArmR = { 66, 0, 4 } }), SlapHit = fallen({ ArmL = { 74, 24, 0 }, Torso = { -34, 8, 0 } }),
			dead = fallen({ Torso = { -58, 0, 0, up = -2 }, Head = { -24, 0, 0 }, ArmR = { 60, 0, 20 } }), -- it can only fall in the third part
		},
		walk = { LegL = { 18, 0, 0 }, LegR = { -18, 0, 0 }, Torso = { 0, 4, 1.5 } }, sway = { Head = { 0, 5, 0, every = 5 }, Torso = { 1.5, 0, 0, every = 4 } },
	},
	on = {
		-- A blow of the giant cracks a pillar: dust, and at the last one it breaks.
		crack = function(info: any, scene: any)
			local at = ({ { -27, -20 }, { 27, -20 }, { -27, 20 }, { 27, 20 } })[tonumber(string.match(tostring(info.id), "%d+")) or 0]
			if not at then return end
			scene.burst(at[1], 6 + (info.n or 1) * 3, at[2], "Earth", 5)
			scene.shake(0.35)
		end,
		-- The pillar comes down on it. Its back stands open.
		pillarfall = function(info: any, scene: any)
			for i = 0, 4 do
				local k = i / 4
				scene.later(k * 0.35, function() scene.burst(info.x + (info.tx - info.x) * k, 12 - k * 6, info.z + (info.tz - info.z) * k, "Earth", 7) end)
			end
			scene.ring(info.tx, info.tz, 14, "Earth")
			scene.shake(1)
			scene.later(0.1, function() scene.creature:pose({ "Bare" }, 0.4) end)
		end,
	},
}
