--!strict
-- The battle arenas. Owner: match (stream 4). Source: plan/modes.md.
-- ground(x, z) names the base of a cell, counted from 1: Grass | Stone | Sand | Wood | Pool.
-- Every arena but Plaza Ring looks the same from both sides, so no side of a match has better ground.
-- wind = studs a second, every second, added to projectiles.
local Map = require("../rules/Map")
export type Arena = { id: string, name: string, grid: number, modes: { string }, ready: boolean, ground: (number, number) -> string, wind: { x: number, z: number }? }
local FIGHTS = { "pc", "duel", "2v2", "3v3" }

-- Cells from the middle of a 30-cell arena.
local function from(x: number, z: number): (number, number, number)
	local dx, dz = x - 15.5, z - 15.5
	return dx, dz, math.sqrt(dx * dx + dz * dz)
end
local function near(dx: number, dz: number, x: number, z: number, r: number): boolean
	return (dx - x) ^ 2 + (dz - z) ^ 2 < r * r
end

-- Grass and timber round a single pool. Two boardwalks carry fire across.
local function emberhold(x: number, z: number): string
	local dx, dz, d = from(x, z)
	if d > 14 then return "Stone" end
	if d < 2.6 then return "Pool" end
	if d < 4.2 then return "Wood" end
	if math.abs(dx) < 1.6 or (d > 9 and d < 10.6) then return "Wood" end
	return "Grass"
end
-- Four pools with sand between them and planks where the paths meet.
local function tidewatch(x: number, z: number): string
	local dx, dz, d = from(x, z)
	if d > 14 then return "Stone" end
	local ax, az = math.abs(dx), math.abs(dz)
	if near(ax, az, 6.5, 6.5, 3.7) then return "Pool" end
	if d < 2.2 then return "Wood" end
	return "Sand"
end
-- Bare stone with drifts of sand. The few tufts of grass are too far apart to carry a fire.
local function stonereach(x: number, z: number): string
	local dx, dz, d = from(x, z)
	if d > 13 then return "Stone" end
	if near(dx, dz, 9, -8, 1.3) or near(dx, dz, -9, 8, 1.3) then return "Grass" end
	if near(dx, dz, 6, 6, 4) or near(dx, dz, -6, -6, 4) or near(dx, dz, 9, -1, 2) or near(dx, dz, -9, 1, 2) then return "Sand" end
	return "Stone"
end
-- A lawn with two stone lanes.
local function skyhaven(x: number, z: number): string
	local _, dz, d = from(x, z)
	if d > 13.4 or math.abs(math.abs(dz) - 5) < 1.6 then return "Stone" end
	return "Grass"
end

-- 60 cells. Fire is the +x +z quarter, then Water, Earth and Air, turning anticlockwise as in fx/Scene.
local function crossing(x: number, z: number): string
	local dx, dz = x - 30.5, z - 30.5
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 8 or d > 28 or math.min(math.abs(dx), math.abs(dz)) < 1.6 then return "Stone" end
	local ax, az = math.abs(dx), math.abs(dz)
	if dx > 0 and dz > 0 then
		if math.abs(ax - az) < 1.4 or (d > 18 and d < 20) then return "Wood" end
		return "Grass"
	elseif dx < 0 and dz > 0 then
		if near(ax, az, 10, 10, 3.6) or near(ax, az, 20, 8, 3.2) or near(ax, az, 8, 20, 3.2) then return "Pool" end
		return "Sand"
	elseif dx < 0 then
		if near(ax, az, 9, 16, 3.4) or near(ax, az, 16, 9, 3.4) then return "Sand" end
		return "Stone"
	end
	if math.abs(ax - 12) < 1.6 then return "Stone" end
	return "Grass"
end

return {
	{ id = "PlazaRing", name = "Plaza Ring", grid = Map.SIZE, modes = FIGHTS, ready = true, ground = Map.baseAt },
	{ id = "EmberholdTerrace", name = "Emberhold Terrace", grid = 30, modes = FIGHTS, ready = true, ground = emberhold },
	{ id = "TidewatchPools", name = "Tidewatch Pools", grid = 30, modes = FIGHTS, ready = true, ground = tidewatch },
	{ id = "StonereachQuarry", name = "Stonereach Quarry", grid = 30, modes = FIGHTS, ready = true, ground = stonereach },
	{ id = "SkyhavenGarden", name = "Skyhaven Garden", grid = 30, modes = FIGHTS, ready = true, ground = skyhaven, wind = { x = 0, z = 14 } },
	{ id = "TheCrossing", name = "The Crossing", grid = 60, modes = { "brawl" }, ready = true, ground = crossing },
} :: { Arena }
