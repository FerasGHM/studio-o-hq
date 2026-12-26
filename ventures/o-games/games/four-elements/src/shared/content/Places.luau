--!strict
-- Roblox's number for each place, per experience (game.GameId), so the staging copy never sends
-- players into the live game. Owner: integration. An experience that is not listed cannot travel.
export type Set = { lobby: number, match: number, story: number }
local Places = {}
Places.ByGame = {} :: { [number]: Set }
local NONE: Set = { lobby = 0, match = 0, story = 0 }
-- 0 = that place does not exist; Travel refuses to go there.
function Places.of(gameId: number): Set return Places.ByGame[gameId] or NONE end
return Places
