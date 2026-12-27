--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
-- No pushing and no hurry: Roblox asks for calm words, because children read them.
return {
	empty = "Nothing is on sale right now.",
	essence = "Essence", vip = "VIP", limited = "Limited", ["theme"] = "Effects", finisher = "Finishers", pose = "Win poses", emote = "Emotes", trail = "Trails",
	price = "{n} Robux", see = "See price", wear = "Wear", off = "Take off", owned = "Yours", number = "No. {n}", chosen = "{n} of {most}", take = "Take {n}",
	essenceSays = "Essence buys skills, ultimates, elements and the second set. All of them can also be earned by playing.",
	packSays = "About {time} of play",
	boostSays = "Matches pay double. The hour only runs while you are in a match.", boostLeft = "{n} minutes left",
	vipSays = "Gold name tag and crown, which you can hide\n20% more Essence from every match\nEight emotes on the wheel instead of four\nThe Gold Koi trail\nNothing that changes a fight. Bought once, kept.",
	limitedSays = "On sale until {date}. After that these are not sold again. Each one carries its purchase number.",
	themeSays = "A new look and sound for every {element} move", themesSays = "Only the look and sound change. Shapes, sizes and timing stay the same.",
	finisherSays = "Plays when you win a match", poseSays = "Your pose on the result screen", emoteSays = "For the lobby and after a match", trailSays = "Behind you in the lobby and on dashes",
	fiveSays = "Any five emotes you do not have yet", owedSays = "You have {n} emotes to choose. They are already paid for.",
	try = "Try", back = "Back", notYet = "Not on sale yet", vipTry = "Gold name tag, small crown and the Gold Koi trail", limitedSoon = "On sale for the first 30 days after the game opens. After that these are not sold again.",
	wheel = "My emotes", wheelSays = "Tap an emote to put it on your wheel or take it off. {n} of {most} chosen.", wheelFull = "The wheel is full. Take one off first.",
	testing = "Test version: nothing can be bought yet. Every look is free to try and wear.", testSale = "Test version: nothing can be bought yet.",
	testBuy = "Nothing can be bought in the test version yet, so no Robux were used.",
	granted = "You got {item}", paidback = "You already had {item}, so you got Essence instead", numbered = "Your {item} is No. {n}",
	unsaved = "Roblox could not load your progress, so the shop is closed for this visit. Please rejoin.", closed = "This is not on sale right now.", failed = "That did not work. Nothing was charged.",
} :: { [string]: string }
