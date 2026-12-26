--!strict
-- Named surfaces for maps, solids, devices and creatures: Roblox material, colour, how clear it is.
-- One palette keeps the temples in one style; a part may still name its own colour.
local Palette: { [string]: { any } } = {
	stone = { "Limestone", 176, 164, 144 }, slate = { "Slate", 112, 118, 134 }, basalt = { "Basalt", 62, 52, 54 }, marble = { "Marble", 226, 224, 218 }, brick = { "Brick", 150, 92, 70 }, rock = { "Rock", 122, 118, 106 },
	wood = { "WoodPlanks", 172, 126, 84 }, dark = { "Wood", 78, 56, 42 }, roof = { "CeramicTiles", 172, 62, 48 }, tile = { "CeramicTiles", 62, 128, 142 },
	sand = { "Sand", 204, 178, 128 }, grass = { "Grass", 104, 142, 72 }, snow = { "Snow", 226, 234, 244 }, cloud = { "Snow", 240, 246, 252 },
	ice = { "Ice", 176, 222, 244, 0.15 }, glass = { "Glass", 170, 216, 236, 0.55 }, water = { "Glass", 44, 128, 176, 0.35 },
	iron = { "Metal", 94, 96, 104 }, gold = { "Metal", 214, 172, 84 }, cloth = { "Fabric", 190, 58, 50 }, skin = { "SmoothPlastic", 150, 150, 156 }, fur = { "Fabric", 120, 84, 60 }, shell = { "SmoothPlastic", 74, 116, 132 },
	ember = { "Neon", 255, 124, 48 }, lava = { "CrackedLava", 232, 130, 64 }, glow = { "Neon", 255, 224, 160 }, crystal = { "Neon", 150, 226, 255 }, storm = { "Neon", 190, 170, 255 },
	grey = { "Slate", 128, 128, 132 }, hush = { "SmoothPlastic", 70, 72, 80 },
}
return Palette
