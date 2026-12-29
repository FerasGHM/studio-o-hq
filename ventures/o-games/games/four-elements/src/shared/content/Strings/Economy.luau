--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
-- {name} is filled in: {mode}, {element}, {n}, {got}. quest.<id> is the text of each daily quest.
return {
	-- Lines of pay on the result screen (Types.Paid.lines)
	match = "Match", sameRival = "No pay: 5 battles today against the same person",
	quest = "Daily quest", chapter = "Chapter cleared", replay = "Chapter replayed",
	refund = "Paid back: you had already bought this", guardianFirst = "Guardian beaten", guardianAgain = "Guardian beaten again",
	-- Why something cannot be bought (second value of Economy.price and Economy.buy)
	["why.owned"] = "You own this", ["why.element"] = "Unlock this element first", ["why.fights"] = "Play {n} fights first",
	["why.poor"] = "You need {n} more Essence", ["why.busy"] = "You cannot buy during a battle", ["why.unknown"] = "Not for sale", ["why.picks"] = "Choose two different basic skills",
	-- Daily quests
	["quest.playMode"] = "Play {n} matches of {mode}", ["quest.winMode"] = "Win {n} matches of {mode}", ["quest.brawlKos"] = "Score {n} KOs in Free for All",
	["quest.landElement"] = "Land {n} {element} skills", ["quest.reactions"] = "Cause {n} arena reactions", ["quest.combo"] = "Land a combo of {n} hits",
	["quest.landUltimates"] = "Ultimates landed: {n}", ["quest.perfectGuard"] = "Perfect guards: {n}", ["quest.defend"] = "Stop an attack with a defensive skill",
	["quest.bothSets"] = "Win a match and land a skill from both sets", ["quest.chapter"] = "New story chapters cleared: {n}",
	["quest.guardian"] = "Start a Guardian Fight", ["quest.guardian2"] = "Reach the second phase of a Guardian Fight", ["quest.guardian3"] = "Reach the third phase of a Guardian Fight",
	["quest.tryNew"] = "Play a match with a skill or ultimate you bought this week", ["quest.otherMode"] = "Play a match of {mode}",
	["quest.winMode1"] = "Win a match of {mode}",
	-- The names a set can have. A save keeps the short key; players never type a name.
	["set.Ember"] = "Ember", ["set.Tide"] = "Tide", ["set.Stone"] = "Stone", ["set.Gale"] = "Gale",
	["set.Storm"] = "Storm", ["set.Rush"] = "Rush", ["set.Wall"] = "Wall", ["set.Trap"] = "Trap",
	["set.Sky"] = "Sky", ["set.Far"] = "Far", ["set.Close"] = "Close", ["set.Calm"] = "Calm",
	["set.Wild"] = "Wild", ["set.First"] = "First", ["set.Second"] = "Second", ["set.Practice"] = "Practice",
} :: { [string]: string }
