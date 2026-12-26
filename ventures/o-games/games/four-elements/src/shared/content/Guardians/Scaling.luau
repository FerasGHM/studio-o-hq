--!strict
-- How a Guardian Fight changes with 1, 2, 3 and 4 players. Owner: Guardian Fights (stream 10).
-- Tested in the simulation; see plan/modes.md.
local ordinary = { health = { 1, 1.25, 1.95, 2.35 }, player = { 1, 0.85, 0.78, 0.75 }, knockouts = { 3, 2, 2, 2 }, revives = { 0, 2, 3, 4 }, groupAttacks = { 0, 1, 2, 2 } }
return {
	Challenger = ordinary, Champion = ordinary,
	Legend = { health = { 1, 0.95, 1.7, 2.15 }, player = ordinary.player, knockouts = { 2, 1, 1, 1 }, revives = { 0, 2, 3, 4 }, groupAttacks = ordinary.groupAttacks, seconds = 360 },
	ReviveSeconds = 3, ReviveHealth = 0.5,
	EveryoneShare = 0.5, -- most of the ordinary attacks that may threaten all players at once
	Telegraph = 0.35, -- no attack is shown for less
}
