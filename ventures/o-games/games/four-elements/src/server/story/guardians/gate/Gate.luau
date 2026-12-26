--!strict
-- The Guardian Fights' side of the lobby: answers "guardian" and "times", checks the level is open
-- for everyone in the party, writes the ticket and calls Travel.send. Owner: Guardian Fights (stream 10).
-- Built into the Lobby and Story places at the same path, so it may only require common, shared and this folder.
local Gate = {}
-- party = everyone in this player's party, the player included (the lobby passes Queue.party).
function Gate.start(_party: (Player) -> { Player }) end
return Gate
