--!strict
-- Everything that pays Essence. Owner: economy (stream 2). Source: plan/progression.md.
return {
	loss = 40, win = 200, -- Duel, 2v2, 3v3
	pcSame = 0.6, pcEasy = 0.2, -- share of the above in Versus PC: bot at or above the suggested level, or easier
	brawlMinute = 10, brawlKo = 20, brawlMax = 300, -- per minute with a landed hit, per KO, most per round
	sameRival = 5, -- battles a day against the same person that still pay
	friend = 0.1, vip = 0.2, boost = 2, -- party with a friend +10%, VIP +20%, Double Essence x2
	quest = 150, questsPerDay = 3,
	-- prologue: also what a new player starts with while the story is off
	story = { prologue = 150, ordinary = 300, midboss = 600, guardian = 1500, finale = 2000, replay = 50 },
	guardianFirst = { Challenger = 1000, Champion = 1500, Legend = 2500 }, guardianAgain = 120,
	group = 500, -- once, for joining the Roblox group
	oldLevel = 300, -- a level from the first test version
	oldSkill = 1500, -- a skill from the first test version that is no longer in the game
	hourMax = 2500, -- no mode may pay more than this an hour
}
