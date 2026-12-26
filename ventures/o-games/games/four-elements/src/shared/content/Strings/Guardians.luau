--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
return {
	Challenger = "Challenger", Champion = "Champion", Legend = "Legend",
	closed = "{name} has not opened this level yet. Beat the level before it first.",
	revive = "Stand beside a fallen teammate to bring them back",
	watching = "No revives left. You are watching.",
	lostTeam = "Everyone was knocked out",
	lostTime = "Time ran out",
	won = "Guardian beaten in {time}",
} :: { [string]: string }
