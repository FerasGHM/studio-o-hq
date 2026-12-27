--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
return {
	title = "FOUR ELEMENTS", loading = "Getting your progress", loadRoom = "Opening the Choice Room", loadLobby = "Raising the temples", toPrologue = "Walking to your temple",
	lost = "Roblox couldn't load your progress. What you saved before is safe: leave and rejoin to get it back. Nothing from this visit is saved.",
	tryAgain = "That did not work. Please try again.", notOpen = "This is not open yet.",

	-- Names of the screens, and one line for each door of the menu
	menu_play = "FIGHT", menu_story = "STORY", menu_sets = "POWERS", menu_shop = "SHOP", menu_how = "HOW TO PLAY", menu_more = "MORE",
	menu_quests = "Daily quests", menu_profile = "Profile", menu_party = "Friends", menu_emotes = "Emotes", menu_settings = "Settings",
	door_how = "Learn it in a minute", door_more = "Quests, friends and more", door_party = "Fight side by side", door_emotes = "Wave, clap, dance",
	screen_more = "More", screen_versus = "Versus PC", powers = "POWERS", moreSkills = "GET MORE SKILLS", withFriends = "PLAY WITH FRIENDS", pcLevels = "Or tap a level. 1 is easy, 8 is very hard.",
	schoolOffer = "Welcome! Shall I show you how to fight? It takes one minute.", showMe = "SHOW ME", skip = "SKIP", goOn = "OK",
	schoolDone = "Well done! To fight, press PLAY or step on a coloured spot. To change your skills, press POWERS.",
	schoolSkipped = "To fight, press PLAY or step on a coloured spot. To change your skills, press POWERS. You can learn more in the MENU.",
	screen_menu = "Menu", screen_play = "Tap to fight", screen_sets = "Powers", screen_skills = "Skills", screen_story = "Story", screen_guardians = "Guardians", screen_shop = "Shop", screen_wheel = "My emotes",
	screen_quests = "Daily quests", screen_profile = "Profile", screen_settings = "Settings", screen_party = "Friends", screen_emotes = "Emotes",
	door_play = "Find a battle now", door_sets = "Choose what you fight with", door_story = "Wake the silent temples",
	door_guardians = "Fight a giant, alone or with friends", door_shop = "Looks, Essence and VIP", door_profile = "Your record and your looks", door_settings = "Sound, camera and effects",

	-- Always on the screen
	menu = "MENU", play = "PLAY", party = "PARTY", partyN = "PARTY {n}", emote = "EMOTE", of = "{got} / {n}", yours = "Yours", try = "TRY",
	travelling = "Battle found! Taking you there", searching = "Looking for {mode}   {time}", cancel = "CANCEL",
	padEmpty = "Step here", someone = "The first player", spotStarts = "{mode}: {got} in. Starts in {n}", oneSet = "1 set", twoSets = "2 sets",
	invitedBy = "{name} invites you to their party", join = "JOIN", no = "NOT NOW",
	welcome = "Press the green PLAY button for your first battle", bell = "{name} has woken every temple!",
	screen_pick = "New element", pickWon = "{element} is yours. Keep 2 of these 3 skills   ({n} / 2)", pickWonSays = "The third one can be bought later at the Altar of Skills.", keep = "KEEP THESE",
	buy = "BUY {n}", sure = "Sure? {n}",

	-- Play
	quick = "Quick Match", 
	mode_duel = "One against one. Two rounds win it.", mode_2v2 = "You and one teammate against two others.", mode_3v3 = "Three on each side. Stay close to your team.", mode_brawl = "Everyone for themselves. Come and go as you like.",
	pc = "Versus PC", pcSays = "Fight the computer. Starts at once.", 
	dummy = "STILL DUMMY", arena = "Arena: {name}", anyArena = "Any", fightPc = "FIGHT LEVEL {n}",

	-- Sets and skills
	setN = "Set {n}", secondSet = "Second set: {n}", needSkill = "A set needs at least one skill.", ultimate = "Ultimate", skillN = "Skill {n}", empty = "Empty", strikes = "Strikes: {element}", rename = "NEXT NAME",
	screen_test = "Tap your powers", testOpen = "ALL POWERS", testOff = "BACK TO MY OWN", startOver = "START OVER", startOverSure = "ERASE ALL? TAP AGAIN",
	job_Rush = "Rush: gets you close", job_Push = "Push: makes room", job_Pull = "Pull: brings them to you", job_Launch = "Launch: air combos", job_Zone = "Range: hits from far", job_Break = "Break: beats a guard", job_Defend = "Defend: stops an attack",
	elementPickBuy = "Pick 2 of the first 3 skills to start {element} with.", elementReadyBuy = "{element} comes with its strikes and your 2 skills.",
	pick = "PICK", picked = "PICKED", elementPick = "Pick 2 of the first 3 skills to start {element} with. Or win {element} in the story at {temple}.", elementReady = "{element} comes with its strikes and your 2 skills. It can also be won in the story at {temple}.",

	-- Story
	playChapter = "PLAY: {name}", chapterOf = "{temple} {n}", chapters = "{n} of 9 chapters", chapter_Prologue = "Prologue", chapter_Ash1 = "Ash returns", chapter_Ash2 = "Ash again", chapter_Finale1 = "The Hush", chapter_Finale2 = "Your own shadow",
	homeSays = "Your home. {mentor} teaches here. The Hush comes here last.", awake = "{guardian} is awake.", templeSays = "{guardian} sleeps here. Wake it to win {element} and its ultimate.",
	prologueSays = "It begins at your own temple", finaleSays = "Three temples are awake. Now defend your own.", gateOpen = "A temple is open. Choose one to wake.", gateNeeds = "The next temple opens after {n} fights", gateHow = "Every battle counts, won or lost, also against the PC.", storyDone = "Every temple is awake. Your own is open as an extra.",

	-- Guardians
	level_Challenger = "Challenger", level_Champion = "Champion", level_Legend = "Legend",
	levelSays_Challenger = "Hard on purpose. Most players need a few tries.", levelSays_Champion = "New attacks, less time to see them coming.", levelSays_Legend = "Six minutes, and hardly any second chances.",
	guardian_EmberFox = "Splits into three. Only the real one leaves burning footprints.", guardian_FrostStag = "Charges across the ice. Hit it from the side, or after it misses.", guardian_SandWyrm = "Hunts under the sand. Only the stone islands are safe.", guardian_ThunderRoc = "Stays in the air. Strike when it dives.",
	prize = "Wins the {look} {kind} and {n} Essence", beaten = "Beaten. Fight again for Essence or a better time.", fastest = "Fastest: {name}, {time}", noTimes = "No time yet. Be the first.", fightGuardian = "FIGHT", beatFirst = "Beat {level} first", timesTitle = "FASTEST: CHALLENGER",
	kind_trail = "trail", kind_aura = "aura", kind_finisher = "finisher", kind_theme = "effects", kind_pose = "win pose", kind_title = "title",

	-- Quests, profile, party
	questsSays = "Each one pays {n} Essence. New ones in {h} h {m} min.", questPaid = "Paid", noQuests = "New quests come with your next battle.",
	battlesPlayed = "Battles played", battlesWon = "Won", battlesLost = "Lost", column_played = "Played", column_won = "Won", column_lost = "Lost", drawn = "Drawn", leftEarly = "Left early", earlier = "Older battles", guardianFights = "Guardian Fights", top3 = "Top 3: {n}", tab_battles = "BATTLES", tab_looks = "LOOKS", noBattles = "No battles yet. Press PLAY to fight your first one.", noTitle = "No title yet", skillsOwned = "Skills", ultsOwned = "Ultimates", templesAwake = "Temples awake", guardiansBeaten = "Guardians beaten",
	toShop = "SHOP", noLooksShop = "Nothing here yet. The shop has some.", noLooks = "Nothing here yet. Guardians and the story give looks, and the shop sells some.", worn = "On", wear = "Put on",
	partyBattles = "Up to three people fight on your side in 2v2, 3v3 and Brawl.", partySays = "Up to three people fight on your side in 2v2, 3v3 and Brawl, and up to four against a Guardian.", leaveParty = "LEAVE PARTY", invite = "INVITE", invited = "ASKED", inParty = "With you", alone = "Nobody else is here right now.",

	-- Settings
	set_music = "Music", setSays_music = "In the lobby and in battles", set_sound = "Sounds", setSays_sound = "Hits, moves and buttons", set_motion = "Camera movement", setSays_motion = "Off: the camera stays calmer",
	set_flashes = "Bright flashes", setSays_flashes = "Off: no white flashes, less shaking", set_standardLooks = "Plain effects on others", setSays_standardLooks = "On: opponents show the usual colours",
	set_quality = "Effects", setSays_quality = "Auto fits your device.", set_controls = "Buttons in battle", setSays_controls = "How big they are on a touch screen.",
	auto = "Auto", low = "Low", medium = "Medium", high = "High", controlsNormal = "Normal", controlsBig = "Big",

	-- Signs and things to walk up to
	sign_battle = "BATTLE GATE", sign_story = "STORY GATE", sign_guardian = "GUARDIAN GATE", sign_market = "MARKET", sign_mirror = "MIRROR", sign_limited = "LIMITED", sign_vip = "VIP", sign_altar = "ALTAR OF SKILLS",
	use_table = "BUILD YOUR SETS", use_story = "OPEN THE STORY", use_guardian = "CHOOSE A GUARDIAN", use_market = "OPEN THE SHOP", use_mirror = "SEE THE LOOKS", use_limited = "SEE THE LIMITED ITEMS", use_vip = "SEE VIP",
	openAltar = "TRY AND BUY SKILLS", talkTo = "TALK TO {name}", look = "LOOK CLOSER", roostAsleep = "{guardian} sleeps. Only the story can wake it.", roostAwake = "{guardian} watches you, wide awake.",

	-- Practice buttons
	strike = "STRIKE", jump = "JUMP", click = "Click",

	-- The first five minutes
	chooseElement = "Walk to an element and try it", chooseThis = "CHOOSE {element}", pickSkills = "Keep 2 of these 3 skills   ({n} / 2)", pickUlt = "Keep 1 ultimate", next = "NEXT", begin = "BEGIN", back = "BACK",
	about_Fire = "Fast and hot. Keep the pressure on.", about_Water = "Long reach. Pull them in and throw them up.", about_Earth = "Slow and heavy. Every hit counts.", about_Air = "The quickest hands. Launch, chase, repeat.",
	guideAltar_Fire = "Ha! That was a fight! Now spend what you earned: {skill} is waiting on the altar. Follow the lights!", guideAltar_Water = "Well done. You have just enough for {skill}. Follow the lights to the altar.",
	guideAltar_Earth = "Good. Solid. The altar has {skill} for you. Follow the lights. No rush.", guideAltar_Air = "You did it! Come on, come on, {skill} is on the altar. Follow the lights!",
	guidePlay = "It is yours, and already in your set. Now show somebody. Press PLAY.", takeMe = "TAKE ME THERE", later = "LATER",

	-- Mentors
	nextChapter = "NEXT CHAPTER", another = "ANOTHER TIP", bye = "BYE",
	tip_Fire1 = "Stay close! Fire strikes are quick. Four in a row and they land on their back.", tip_Fire2 = "Grass burns. Set it alight and let them stand in it. Stone and sand never burn.", tip_Fire3 = "Somebody hiding behind a guard? Comet Drive goes right through it.",
	tip_Water1 = "Your strikes reach further than anyone's. Stay one step away.", tip_Water2 = "Water on flames makes steam, and steam hides you.", tip_Water3 = "Geyser throws them up. Press dash right after, and you fly up to them.",
	tip_Earth1 = "Slow hands, big hits. Wait until they miss. Then hit.", tip_Earth2 = "Wet ground and earth make mud. Nobody runs in mud.", tip_Earth3 = "Bulwark is a wall. Stand behind it when things fly at you.",
	tip_Air1 = "Fastest strikes there are! The last one throws them up. Jump after them!", tip_Air2 = "Wind makes a fire spread. Whose fire? Doesn't matter!", tip_Air3 = "Deflect sends anything thrown right back. Try it on a Stone Shot.",
} :: { [string]: string }
