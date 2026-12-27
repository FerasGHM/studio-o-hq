--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
-- No pushing and no hurry: Roblox asks for calm words, because children read them.
return {
	empty = "Nothing is on sale right now.",
	featured = "Featured", looks = "Looks", emotes = "Emotes", essence = "Essence", limited = "Limited", ["theme"] = "Effects", finisher = "Finishers", pose = "Win poses", emote = "Emotes", trail = "Trails",
	themeOne = "Effect", finisherOne = "Finisher", poseOne = "Win pose", emoteOne = "Emote", trailOne = "Trail",
	price = "{n} Robux", see = "See price", wear = "Wear", off = "Take off", owned = "Yours", number = "No. {n}", wearing = "Wearing",
	essenceSays = "Essence buys skills, ultimates and elements. You also earn it by playing.",
	packSays = "About {time} of play",
	boostSays = "1 hour, runs only during matches", boostLeft = "{n} minutes left",
	vipSays = "Gold name and crown, Gold Koi trail, 20% more Essence, 8 emotes on the wheel",
	themeSays = "A new look and sound for every {element} move", themeShelf = "New look and sound for your moves. They hit exactly the same.",
	finisherSays = "Plays when you win a match", poseSays = "Your pose on the result screen", emoteSays = "For the lobby and after a match", trailSays = "Behind you in the lobby and on dashes",
	finisherShelf = "Plays when you win a match", trailShelf = "Behind you in the lobby and on dashes", emoteShelf = "For the lobby and after a match", poseShelf = "How you stand on the result screen",
	back = "Back", vipTry = "Gold name and crown, Gold Koi trail, 20% more Essence, 8 emotes on the wheel",
	wheel = "My emotes", wheelSays = "Tap an emote to put it on your wheel or take it off. {n} of {most} chosen.", wheelFull = "The wheel is full. Take one off first.",
	testBuy = "Nothing can be bought in the test version yet, so no Robux were used.",
	granted = "You got {item}", paidback = "You already had {item}, so you got Essence instead", numbered = "Your {item} is No. {n}",
	unsaved = "Roblox could not load your progress, so the shop is closed for this visit. Please rejoin.", closed = "This is not on sale right now.", failed = "That did not work. Nothing was charged.",
} :: { [string]: string }
