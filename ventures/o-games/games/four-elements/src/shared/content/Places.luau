--!strict
-- Roblox's number for each place, per experience (game.GameId), so the staging copy never sends
-- players into the live game. Owner: integration. 0 = that place does not exist; Travel refuses to go there.
-- Only the start place needs to stand here. server/common/Where finds the other two by their names.
export type Set = { lobby: number, match: number, story: number }
local Places = {}
Places.ByGame = {
	[10794475950] = { lobby = 75213009679455, match = 106441035816891, story = 113162958013648 }, -- "Four Elements Test"
} :: { [number]: Set }
-- Always the same table for an experience, so a number found later is seen by everyone who asked before.
function Places.of(gameId: number): Set
	local set = Places.ByGame[gameId]
	if not set then
		set = { lobby = 0, match = 0, story = 0 }
		Places.ByGame[gameId] = set
	end
	return set
end
return Places
