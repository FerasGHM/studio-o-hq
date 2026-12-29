--!strict
-- The battle modes. Owner: match (stream 4). Source: plan/modes.md.
export type Mode = {
	id: string, name: string, teams: number, size: number, -- fighters per team; Brawl: 12 teams of one
	rounds: number, seconds: number, -- rounds needed to win; length of one round
	queue: string?, -- which hidden skill number Quick Match uses
	grid: number, -- arena cells per side
}
local function mode(id: string, name: string, teams: number, size: number, rounds: number, seconds: number, queue: string?, grid: number): Mode
	return { id = id, name = name, teams = teams, size = size, rounds = rounds, seconds = seconds, queue = queue, grid = grid }
end
return {
	ById = {
		pc = mode("pc", "Versus PC", 2, 1, 2, 99, nil, 30),
		duel = mode("duel", "1v1", 2, 1, 2, 99, "duel", 30),
		["2v2"] = mode("2v2", "2v2", 2, 2, 2, 120, "teams", 30),
		["3v3"] = mode("3v3", "3v3", 2, 3, 2, 120, "teams", 30),
		brawl = mode("brawl", "Free for All", 12, 1, 1, 480, "brawl", 60),
	} :: { [string]: Mode },
	Brawl = { respawn = 3, safe = 2, ko = 2, assist = 1, streakFrom = 3, streakBonus = 2, bots = 6, padBots = 4 },
	Queue = { widenEvery = 5, mixTeamsAfter = 10, botsAfter = 20, padCountdown = 5, padBrawlCountdown = 10, padBrawlFrom = 4, gentle = 3, newcomer = 10, party = 3, leaves = 3, leaveWindow = 3600, leavePause = 300 },
}
