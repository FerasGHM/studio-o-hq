--!strict
-- How a Guardian Fight changes with 1, 2, 3 and 4 players. Owner: Guardian Fights (stream 10).
-- Each list is for 1, 2, 3 and 4 players. The Guardian's health is set so that the real rules (server/story/
-- guardians/Run) give the clear rates of sim/RESULTS.md. It differs from the table there for two reasons: the
-- simulation never let the second of two players revive the first, which made pairs look weaker than they are,
-- and its Legend was equally hard for every team size. tests/guardians/run_rates.luau replays all of it.
export type Level = {
	health: { number }, -- the Guardian's, as a share of its health against one player
	player: { number }, -- share of a player's usual health
	knockouts: { number }, -- each player's own; the last one leaves them down until a teammate revives them
	revives: { number }, -- shared by the team
	groupAttacks: { number }, -- different group attacks in each phase
	groupTurns: { number }, -- how many turns they get each time the Guardian goes through its attacks
	speed: number, -- how much faster than Challenger its attacks come
	seconds: number, -- the fight is lost after this long
}
local function level(l: any): Level
	return { health = l.health, player = { 1, 0.85, 0.78, 0.75 }, knockouts = l.knockouts, revives = { 0, 2, 3, 4 }, groupAttacks = { 0, 1, 2, 2 }, groupTurns = { 0, 1, 2, 3 }, speed = l.speed, seconds = l.seconds }
end
local function ordinary(speed: number): Level return level({ health = { 1, 1.45, 1.95, 2.3 }, knockouts = { 3, 2, 2, 2 }, speed = speed, seconds = 900 }) end
return {
	Challenger = ordinary(1), Champion = ordinary(1.2),
	Legend = level({ health = { 1, 1.3, 1.7, 2 }, knockouts = { 2, 1, 1, 1 }, speed = 1.2, seconds = 360 }),
	ReturnSeconds = 5, -- a player with knock-outs left comes back by themselves after this
	ReviveSeconds = 3, ReviveHealth = 0.5, ReviveRange = 7, -- studs
	EveryoneShare = 0.5, -- most of the ordinary attacks that may threaten all players at once
	Telegraph = 0.35, -- no attack is shown for less
}
