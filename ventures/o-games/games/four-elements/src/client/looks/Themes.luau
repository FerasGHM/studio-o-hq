--!strict
-- Effect themes: what one element's moves are drawn in. A theme repaints and never reshapes, so what a move
-- is, how big it is and when it lands reads the same for everybody (tests/shop/run_looks holds it to that).
-- Fields: fx/Palette.Look. `swap` gives a move another sound out of fx/Sfx; only the 399 and limited ones do.
local Themes = {}
local C, M, V = Color3.fromRGB, Enum.Material, Vector3.new
type Look = { [string]: any }
local TEX = "rbxasset://textures/particles/"
local STAR, SQUARE = TEX .. "sparkles_main.dds", TEX .. "SquareParticle.png"

-- The five inks, white-hot to ash, also give the bright line, the body and the dark side of a cut.
local function theme(ink: { Color3 }, more: Look): Look
	local t: Look = { ink = ink, edge = ink[1], soft = ink[2], shade = ink[4], spark = ink[1] }
	for k, v in more do t[k] = v end
	return t
end
-- Small slips that turn over on the way down: petals, leaves, scales, paper.
local function slips(color: { Color3 }, size: number, squash: number, glow: number?, fall: number?): any
	return { tex = SQUARE, color = color, size = { size, size, size * 0.6 }, clear = { 0, 0.05, 1 }, squash = squash, turn = 260, fall = V(0, fall or -7, 0), glow = glow or 0, front = 0.5 }
end
local function stars(color: { Color3 }, size: number): any
	return { tex = STAR, color = color, size = { 0, size, 0 }, clear = { 0, 0.1, 1 }, turn = 120, glow = 0.8, fall = V(0, -1, 0), front = 0.5 }
end

local ALL: { [string]: Look } = {
	---------------------------------------------------------------- Fire
	DragonLantern = theme({ C(255, 246, 214), C(255, 204, 92), C(236, 44, 40), C(146, 12, 32), C(62, 20, 28) }, { -- red lacquer, gold paper
		mote = slips({ C(255, 224, 130), C(255, 190, 70), C(226, 60, 40) }, 0.4, 0.2, 0.6, -5),
		dust = C(126, 40, 40),
	}),
	SolarFlare = theme({ C(255, 255, 248), C(255, 246, 170), C(255, 206, 52), C(226, 122, 8), C(84, 56, 26) }, { -- the white-gold of the sun itself
		mote = stars({ C(255, 255, 240), C(255, 224, 110) }, 1.5),
		dust = C(170, 120, 50),
		swap = { FireSwing = { "AirSwing", 0.8 }, FireHeavy = { "FirebombEnd", 1.25 }, FireGather = { "SolarRing", 1.3 }, FireUlt = { "FirebombEnd", 0.75 }, FlareBurst = { "FirebombEnd", 1.1 }, EmberRush = { "rush", 1.3 } },
	}),
	SunriseFlame = theme({ C(255, 250, 238), C(255, 212, 172), C(255, 128, 116), C(204, 58, 128), C(88, 42, 84) }, { -- the first pink of the day
		mote = stars({ C(255, 244, 226), C(255, 170, 150), C(226, 96, 156) }, 1.3),
		dust = C(176, 96, 120),
		swap = { FireSwing = { "WaterSwing", 0.75 }, FireHeavy = { "FlareBurst", 1.2 }, FireGather = { "WaterGather", 1.5 }, FireUlt = { "SolarRing", 0.85 } },
	}),
	---------------------------------------------------------------- Water
	KoiStream = theme({ C(250, 255, 250), C(176, 240, 226), C(34, 172, 168), C(8, 92, 112), C(24, 62, 76) }, { -- a green pond, and what swims in it
		mote = slips({ C(255, 132, 56), C(255, 246, 236), C(250, 96, 40) }, 0.46, 0.6, 0.2, -16),
		solid = { [M.Ice] = { C(120, 222, 210) } },
	}),
	Glacier = theme({ C(255, 255, 255), C(214, 240, 252), C(146, 200, 232), C(86, 132, 186), C(66, 88, 112) }, { -- water that has just stopped being water
		mote = stars({ C(255, 255, 255), C(196, 230, 255) }, 1),
		dust = C(206, 224, 236),
		solid = { [M.Ice] = { C(226, 244, 252), M.Glacier } },
		swap = { WaterSwing = { "FrostLanceEnd", 1.5 }, WaterHeavy = { "shatter", 1.1 }, WaterGather = { "inhale", 0.55 }, WaterUlt = { "shatter", 0.6 }, Geyser = { "FrostLanceEnd", 0.8 } },
	}),
	MorningTide = theme({ C(255, 252, 240), C(255, 216, 190), C(112, 188, 226), C(72, 88, 182), C(76, 74, 122) }, { -- blue below, sunrise on the foam
		mote = stars({ C(255, 240, 220), C(255, 190, 160) }, 1.1),
		solid = { [M.Ice] = { C(196, 206, 246) } },
		swap = { WaterSwing = { "Slipstream", 1.3 }, WaterHeavy = { "Geyser", 1.15 }, WaterGather = { "Undertow", 1.6 }, WaterUlt = { "Undertow", 0.9 } },
	}),
	---------------------------------------------------------------- Earth
	CrystalVein = theme({ C(252, 238, 255), C(220, 172, 255), C(150, 92, 230), C(82, 42, 148), C(58, 42, 88) }, { -- amethyst, broken open
		mote = stars({ C(250, 236, 255), C(190, 130, 255) }, 1.1),
		dust = C(120, 96, 160),
		solid = { [M.Slate] = { C(136, 92, 212), M.Glass }, [M.Basalt] = { C(86, 54, 150), M.Glass }, [M.Rock] = { C(118, 78, 190), M.Glass }, [M.Ground] = { C(74, 52, 116), M.Slate } },
	}),
	AutumnGarden = theme({ C(255, 246, 206), C(250, 196, 92), C(212, 112, 44), C(128, 58, 34), C(84, 54, 40) }, { -- mossy stone under falling leaves
		mote = slips({ C(236, 150, 50), C(206, 70, 40), C(240, 196, 84) }, 0.5, 0.5, 0, -5),
		dust = C(170, 124, 78),
		solid = { [M.Slate] = { C(134, 128, 78), M.Cobblestone }, [M.Basalt] = { C(214, 116, 42), M.Grass }, [M.Rock] = { C(128, 120, 78), M.Cobblestone }, [M.Grass] = { C(206, 118, 44) } },
		swap = { EarthSwing = { "land", 0.9 }, EarthHeavy = { "crumble", 0.9 }, EarthGather = { "AirGather", 0.7 }, EarthUlt = { "FaultLine", 0.8 }, Pillar = { "Bulwark", 1 } },
	}),
	GildedStone = theme({ C(255, 252, 230), C(255, 224, 128), C(226, 172, 62), C(134, 92, 40), C(82, 66, 50) }, { -- white marble mended with gold
		mote = slips({ C(255, 236, 160), C(236, 186, 76) }, 0.3, 0.1, 0.7, -10),
		dust = C(226, 212, 184),
		solid = { [M.Slate] = { C(236, 232, 224), M.Marble }, [M.Basalt] = { C(226, 176, 72), M.Metal }, [M.Rock] = { C(232, 226, 216), M.Marble }, [M.Ground] = { C(196, 184, 164), M.Marble } },
		swap = { EarthSwing = { "block", 1.1 }, EarthHeavy = { "wall", 1.15 }, EarthGather = { "crumble", 1.2 }, EarthUlt = { "Quake", 0.9 } },
	}),
	---------------------------------------------------------------- Air
	CherryBlossom = theme({ C(255, 248, 251), C(255, 218, 230), C(248, 170, 198), C(194, 98, 138), C(154, 112, 134) }, {
		mote = slips({ C(255, 200, 216), C(246, 146, 178), C(255, 238, 244) }, 0.42, 0.4, 0.1, -4),
		dust = C(226, 190, 202),
	}),
	Thunderhead = theme({ C(250, 250, 255), C(204, 200, 255), C(128, 132, 214), C(62, 64, 120), C(66, 68, 96) }, { -- a storm cloud, and the light in it
		mote = { tex = SQUARE, color = { C(255, 255, 255), C(190, 180, 255) }, size = { 0.3, 0.2, 0 }, squash = { 3, 1.6, 0 }, facing = "along", glow = 1, front = 0.6, fall = V(0, -10, 0) },
		dust = C(78, 82, 116),
		swap = { AirSwing = { "snap", 1.3 }, AirHeavy = { "crack", 1.2 }, AirGather = { "EarthGather", 0.65 }, AirUlt = { "Quake", 0.75 }, Crescent = { "snap", 1 } },
	}),
	RoseWind = theme({ C(255, 250, 238), C(255, 226, 190), C(244, 158, 146), C(178, 66, 96), C(136, 92, 104) }, { -- red petals on a golden wind
		mote = slips({ C(196, 36, 66), C(232, 74, 92), C(255, 206, 140) }, 0.5, 0.15, 0, -4),
		dust = C(222, 176, 160),
		swap = { AirSwing = { "WaterSwing", 1.35 }, AirHeavy = { "rush", 1.25 }, AirGather = { "inhale", 0.7 }, AirUlt = { "rush", 0.7 }, GustPalm = { "rush", 1.4 } },
	}),
}
Themes.All = ALL
return Themes
