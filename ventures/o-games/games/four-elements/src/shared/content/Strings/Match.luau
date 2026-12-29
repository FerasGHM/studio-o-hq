--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
return {
	trainee = "{name} · Trainee",
	botLevel = "{name} · {level}",
	dummy = "Training dummy",
	round = "ROUND {n}", finalRound = "FINAL ROUND", fight = "FIGHT!", ko = "K.O.", timeUp = "TIME!", brawl = "BRAWL!",
	roundWon = "ROUND WON", roundLost = "ROUND LOST", roundDraw = "DRAW",
	watching = "Watching {name}",
	back = "Back in {n}",
	damage = "{n} damage", hits = "{n} hits", best = "Best {n}",
	feed = "{by} knocked out {fallen}",
	gainKo = "+{n}  K.O.", gainAssist = "+{n}  Assist", gainStreak = "+{n}  Streak ended",
	leave = "LEAVE", stay = "STAY", leaveAsk = "Leave this battle?",
	leaveMatch = "It counts as a loss and pays no Essence. After {n} in an hour, Quick Match closes for {minutes} minutes.",
	leaveBrawl = "You keep the Essence you have earned in this round.",
	leavePc = "It pays no Essence and does not count.",
	leaving = "Going back to the lobby...",
	-- buttons
	strike = "STRIKE", guard = "GUARD", dash = "DASH", jump = "JUMP", ult = "ULT", escape = "ESCAPE", escapeReady = "ESCAPE READY",
	-- results
	win = "VICTORY", loss = "DEFEATED", draw = "DRAW", first = "1ST PLACE", place = "PLACE {n}",
	left = "Your opponent left. The win is yours.",
	score = "{a} : {b}",
	statDamage = "Damage", statCombo = "Best combo", statKos = "K.O.s", statPerfect = "Perfect guards", statReactions = "Reactions", statTime = "Time",
	essence = "+{n} Essence", unpaid = "No Essence this time",
	pay = "Match", -- label of the ordinary pay line
	fights = "Fights played: {n}",
	home = "BACK TO THE LOBBY", continue = "CONTINUE",
	homeIn = "Back to the lobby in {n}",
	nextIn = "Next round in {n}",
	point = "{n} pt", points = "{n} pts",
	away = "You were away, so you left the fight.",
	quest = "{got} / {need}",
} :: { [string]: string }
