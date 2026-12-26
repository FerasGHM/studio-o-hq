--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
return {
	Challenger = "Challenger", Champion = "Champion", Legend = "Legend",
	closed = "{name} has not opened this level yet. Beat the level before it first.",
	revive = "Stand beside a fallen teammate to bring them back",
	watching = "No revives left. You are watching.",
	lostTeam = "Everyone was knocked out",
	lostTime = "Time ran out",
	EmberFox1 = "It heals by running through its own fires. Hit it when it stops.",
	EmberFox2 = "Three foxes, one is real. Follow the burning footprints.",
	EmberFox3 = "Jump the ring of fire. After three dashes it is tired.",
	FrostStag1 = "Its antlers stop hits from the front. Make its charge miss, then strike.",
	FrostStag2 = "Cracked ice breaks if you stay on it. Keep moving.",
	FrostStag3 = "When the snow closes in, run to a clear patch.",
	SandWyrm1 = "It comes up where the sand ripples. It cannot reach you on stone.",
	SandWyrm2 = "The sand tide covers everything but the stone islands.",
	SandWyrm3 = "Few islands are left. Hit it while it is above the sand.",
	ThunderRoc1 = "Lightning is marked a second early. Hit the Roc after it dives.",
	ThunderRoc2 = "Struck ground stays charged. Do not stand on it.",
	ThunderRoc3 = "When the whole sky lights up, run to the calm circle.",
	won = "Guardian beaten in {time}",
} :: { [string]: string }
