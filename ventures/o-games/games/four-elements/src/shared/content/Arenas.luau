--!strict
-- The battle arenas. Owner: match (stream 4). Source: plan/modes.md.
-- ground(x, z) names the base of a cell: Grass | Stone | Sand | Wood | Pool.
local Map = require("../rules/Map")
export type Arena = { id: string, name: string, grid: number, modes: { string }, ready: boolean, ground: ((number, number) -> string)?, wind: { x: number, z: number }? }
local FIGHTS = { "pc", "duel", "2v2", "3v3" }
return {
	{ id = "PlazaRing", name = "Plaza Ring", grid = Map.SIZE, modes = FIGHTS, ready = true, ground = Map.baseAt },
	{ id = "EmberholdTerrace", name = "Emberhold Terrace", grid = 30, modes = FIGHTS, ready = false },
	{ id = "TidewatchPools", name = "Tidewatch Pools", grid = 30, modes = FIGHTS, ready = false },
	{ id = "StonereachQuarry", name = "Stonereach Quarry", grid = 30, modes = FIGHTS, ready = false },
	{ id = "SkyhavenGarden", name = "Skyhaven Garden", grid = 30, modes = FIGHTS, ready = false },
	{ id = "TheCrossing", name = "The Crossing", grid = 60, modes = { "brawl" }, ready = false },
} :: { Arena }
