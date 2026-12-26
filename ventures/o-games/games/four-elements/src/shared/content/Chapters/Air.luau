--!strict
-- The nine chapters of the Air temple, in order. Owner: that temple's agent (stream 9). Source: plan/story.md.
-- Skyhaven floats: most places here are platforms over nothing, 40 studs up, and a fall is below 18.
local Types = require("../../api/Types")
return {
	require("./AirRuns").leap,
	require("./AirFights").rooftops,
	require("./AirPuzzles").windmills,
	require("./AirBosses").kiteThief,
	require("./AirFights").eyeWall,
	require("./AirPuzzles").chimeHall,
	require("./AirRuns").glider,
	require("./AirBosses").twinDancers,
	require("./AirGuardian"),
} :: { Types.Chapter }
