--!strict
-- Words of the story. Key without "story." -> English text. The chapters around the temples are here;
-- each temple's words are in its own file (StoryFire and so on), with keys that start with the chapter's id.
local out = {
	-- People
	["mentor.Fire"] = "Brannoc", ["mentor.Water"] = "Sela", ["mentor.Earth"] = "Odo", ["mentor.Air"] = "Wren",
	["guardian.Fire"] = "The Firebird", ["guardian.Water"] = "The Leviathan", ["guardian.Earth"] = "The Colossus", ["guardian.Air"] = "The Storm Eye",
	ash = "Ash", hush = "The Hush",
	["temple.Fire"] = "Emberhold", ["temple.Water"] = "Tidewatch", ["temple.Earth"] = "Stonereach", ["temple.Air"] = "Skyhaven",
	["foe.Hushed"] = "Hushed Student", ["foe.Brawler"] = "Hushed Brawler", ["foe.Thrower"] = "Hushed Thrower", ["foe.Warden"] = "Hushed Warden", ["foe.Dancer"] = "Hushed Dancer",
	["foe.Hound"] = "Cinder Hound", ["foe.Wisp"] = "Ash Wisp", ["foe.Crab"] = "Tide Crab", ["foe.Eel"] = "Mist Eel",
	["foe.Sentinel"] = "Stone Sentinel", ["foe.Burrower"] = "Burrower", ["foe.Hawk"] = "Gale Hawk", ["foe.WindDancer"] = "Wind Dancer",
	-- Screens
	lives = "Tries left: {n}", wave = "Wave {n} of {of}", failed = "Try again", phase = "Phase {n}", safe = "Safe spot {n} of {of}",
	cleared = "Chapter cleared", time = "Time {t}", continue = "Continue", again = "Play again", home = "Back to the lobby",
	pick = "{name} is yours. Choose two skills to start with", take = "Take these two", refund = "You had already bought this: {n} Essence back",
	choose = "Choose your skills", far = "{n} studs to go",
	carrying = "Carrying: {what}", ["carry.flame"] = "a flame", wrong = "Wrong order. Start again",
	many = "A chapter is for one or two players", notYet = "{name} cannot play this chapter yet", chapter = "Chapter {n}", losses = "Tries: {n}", reward = "+{n} Essence", next = "Next chapter",
	won = "{name} is yours", slot = "You can now carry two sets", ult = "New ultimate: {name}", look = "New look: {name}", skip = "Skip", friend = "{name} left",
	locked = "Clear the chapter before this one first", gate = "{have} of {need} fights played",
	-- Prologue
	["Prologue.name"] = "The Day the Bells Stopped",
	["Prologue.a"] = "Three bells rang this morning, and then they didn't. Listen. Nothing.",
	["Prologue.b"] = "That student has gone grey and doesn't know me. Stay with me and do as I say.",
	["Prologue.c"] = "You felt that? The temple has chosen you. Let it all out, now!",
	["Prologue.d"] = "Look, the colour is coming back. You didn't hurt them. You woke them.",
	["Prologue.e"] = "Three temples are silent and ours is the last one ringing. We have some walking to do.",
	["Prologue.1"] = "Wake the student", ["Prologue.2"] = "Use your ultimate",
	-- Ash at the Gate
	["Ash1.name"] = "Ash at the Gate",
	["Ash1.a"] = "Hushed at the plaza gate. They came straight for us, so somebody is leading them.",
	["Ash1.b"] = "You always were the loud one. I learned here too, remember?",
	["Ash1.c"] = "It's quiet where I am now. No bells, no lessons, no one shouting. You'd like it.",
	["Ash1.d"] = "You learned a second element? So did I.",
	["Ash1.e"] = "Fine. Go and wake the next one. It won't help you.",
	["Ash1.f"] = "That was my best student. Let them go. You'll meet again.",
	["Ash1.1"] = "Clear the gate", ["Ash1.2"] = "Beat Ash",
	["Ash1.hint"] = "Ash changes element right after a hit lands. Guard through the change, then strike.",
	-- Ash in the Rain
	["Ash2.name"] = "Ash in the Rain",
	["Ash2.a"] = "It hasn't rained on this plaza in years. Mind the wet ground. Fire won't hold on it.",
	["Ash2.b"] = "Two temples ringing. I could hear them from the road. I couldn't sleep.",
	["Ash2.c"] = "Make it stop. Make it all stop!",
	["Ash2.d"] = "Do it, then. Finish it.",
	["Ash2.e"] = "...I forgot what this place sounds like in the rain.",
	["Ash2.f"] = "They could have hit you just now, and they didn't. Remember that.",
	["Ash2.1"] = "Hold the plaza", ["Ash2.2"] = "Beat Ash in the storm",
	["Ash2.hint"] = "The lightning marks where you stand. Step off the mark and Ash has to come to you.",
	-- Finale 1
	["Finale1.name"] = "The Last Bell",
	["Finale1.a"] = "It has come home. The grass is bone dry, so one flame will clear a row of them. Yours or theirs.",
	["Finale1.b"] = "Water on the stones! Fire makes steam here, and earth makes mud. Use it.",
	["Finale1.c"] = "The roof is giving way. Watch the shadows, not the enemy.",
	["Finale1.d"] = "Now the wind. Let it carry you, and let it carry them.",
	["Finale1.e"] = "That bell is the last sound left. I came to ring it down.",
	["Finale1.f"] = "Why won't you just be quiet?",
	["Finale1.g"] = "Easy. Breathe. There's your colour, Ash. There you are.",
	["Finale1.h"] = "I can hear it. I can hear everything. It's coming up the stairs. Let me help.",
	["Finale1.1"] = "Fight in the dry grass", ["Finale1.2"] = "Fight on the wet ground", ["Finale1.3"] = "Fight under falling stone", ["Finale1.4"] = "Fight in the wind", ["Finale1.5"] = "Beat Ash one last time",
	["Finale1.hint"] = "Ash rests less at the end. Save your ultimate for that part.",
	-- Finale 2
	["Finale2.name"] = "The Hush",
	["Finale2.a"] = "It has no shape of its own, so it took yours. It knows every move you know.",
	["Finale2.b"] = "But not mine. Go left, I'll go right!",
	["Finale2.Fire"] = "WE BURN AGAIN.", ["Finale2.Water"] = "THE TIDE ANSWERS.", ["Finale2.Earth"] = "THE MOUNTAIN STANDS UP.", ["Finale2.Air"] = "THE SKY REMEMBERS YOU.",
	["Finale2.c"] = "THE LAST BELL IS YOURS. RING IT.",
	["Finale2.d"] = "So this is what loud feels like.",
	["Finale2.e"] = "Go on, then. Let the whole plaza hear it.",
	["Finale2.1"] = "Beat the Hush",
	["Finale2.hint"] = "It fights like you. When the ground turns grey, get to the clear circles first and hit it after.",
} :: { [string]: string }
for _, more in { require("./StoryFire"), require("./StoryWater"), require("./StoryEarth"), require("./StoryAir") } do
	for k, v in more :: any do out[k] = v end
end
return out
