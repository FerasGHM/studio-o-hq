--!strict
-- What stands around each arena. A scenery is built on each player's own device, stops nobody and stays
-- outside the ring where the fight is. Sceneries[id](origin, folder) builds it and returns where falling
-- water is heard, or nil. An arena without one here gets fx/Scene's own.
local stages = script.Parent.stages
local Sceneries: { [string]: (Vector3, Instance) -> Vector3? } = {
	PlazaRing = require(stages.PlazaRing),
	EmberholdTerrace = require(stages.Emberhold),
	TidewatchPools = require(stages.Tidewatch),
	StonereachQuarry = require(stages.Stonereach),
	SkyhavenGarden = require(stages.Skyhaven),
	TheCrossing = require(stages.Crossing),
}
return Sceneries
