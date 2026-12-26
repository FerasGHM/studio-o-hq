--!strict
-- The story's side of the lobby: answers "chapter", checks it is open for everyone in the party,
-- writes the ticket and calls Travel.send. Owner: story framework (stream 9).
-- Built into the Lobby and Story places at the same path, so it may only require common, shared and this folder.
local Gate = {}
-- party = everyone in this player's party, the player included (the lobby passes Queue.party).
function Gate.start(_party: (Player) -> { Player }) end
return Gate
