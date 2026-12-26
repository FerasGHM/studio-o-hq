--!strict
-- Quick Match, challenge pads, parties and moving players to a match. Owner: matchmaking (stream 5).
-- Registers the actions play, cancel, pad, pc and party (api/Remotes) and answers on Net.Queue.
-- The lobby's pads call Queue.stand and Queue.step; everything else reaches it through actions.
local Queue = {}
function Queue.start() end
-- A player stepped on or off a challenge pad: "duel" | "2v2" | "3v3" | "brawl", side 1 or 2.
function Queue.stand(_p: Player, _pad: string, _side: number) end
function Queue.step(_p: Player) end
function Queue.leave(_p: Player) end
-- Everyone in this player's party, the player included. Alone: just the player.
function Queue.party(p: Player): { Player } return { p } end
return Queue
