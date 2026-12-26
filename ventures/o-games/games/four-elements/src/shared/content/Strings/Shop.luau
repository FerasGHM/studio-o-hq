--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
-- No pushing and no hurry: Roblox asks for calm words, because children read them.
return {
	title = "Shop", balance = "{n} Essence", close = "Close", empty = "Nothing is on sale right now.",
	essence = "Essence", vip = "VIP", limited = "Limited", ["theme"] = "Effects", finisher = "Finishers", pose = "Win poses", emote = "Emotes", trail = "Trails",
	price = "{n}", free = "Free", see = "See price", wear = "Wear", off = "Take off", owned = "Yours", number = "No. {n}", choose = "Choose", take = "Take {n}",
	essenceSays = "Essence buys skills, ultimates, elements and the second set. All of them can also be earned by playing.",
	packSays = "About {time} of play",
	boostSays = "Matches pay double Essence for one hour. The hour only runs while you are in a match.", boostLeft = "{n} minutes left",
	vipSays = "Gold name tag and crown, which you can hide\n20% more Essence from every match\nEight emotes on the wheel instead of four\nThe Gold Koi trail\nNothing that changes a fight. Bought once, kept.",
	limitedSays = "On sale until {date}. After that these are not sold again. Each one carries its purchase number.",
	themeSays = "New colours, particles and sounds for every {element} move. Shapes, sizes and timing stay the same.",
	finisherSays = "Plays when you win a match", poseSays = "Your pose on the result screen", emoteSays = "For the lobby and after a match", trailSays = "Behind you in the lobby and on dashes",
	fiveSays = "Any five emotes you do not have yet", owedSays = "You have {n} emotes to choose. They are already paid for.",
	granted = "You got {item}", paidback = "You already had {item}, so you got Essence instead", numbered = "Your {item} is No. {n}",
	unsaved = "Roblox could not load your progress, so the shop is closed for this visit. Please rejoin.", closed = "This is not on sale right now.", failed = "That did not work. Nothing was charged.",
} :: { [string]: string }
