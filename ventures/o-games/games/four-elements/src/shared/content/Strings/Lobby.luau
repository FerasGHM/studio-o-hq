--!strict
-- Words shown to players by this stream. Key without the stream name -> English text.
return {
	title = "FOUR ELEMENTS", loading = "Getting your progress", loadRoom = "Opening the Choice Room", loadLobby = "Raising the temples", toPrologue = "Walking to your temple",
	lost = "Roblox couldn't load your progress. What you saved before is safe: leave and rejoin to get it back. Nothing from this visit is saved.",
	tryAgain = "That did not work. Please try again.", notOpen = "This is not open yet.",

	-- Names of the screens, and one line for each door of the menu
	menu_play = "FIGHT", menu_story = "STORY", menu_sets = "POWERS", menu_shop = "SHOP", menu_how = "HOW TO PLAY", menu_more = "MORE",
	menu_quests = "Daily quests", menu_profile = "Profile", menu_party = "Friends", menu_emotes = "Emotes", menu_settings = "Settings",
	door_how = "Read it, or practise it", door_more = "Quests, friends and more", door_party = "Fight side by side", door_emotes = "Wave, clap, dance",
	screen_more = "More", screen_versus = "Versus PC", powers = "POWERS", moreSkills = "GET MORE SKILLS", withFriends = "PLAY WITH FRIENDS", pcLevels = "Or tap a level. 1 is easy, 8 is very hard.",
	schoolOffer = "Welcome! Shall I show you how to fight? It takes one minute.", showMe = "SHOW ME", skip = "SKIP", goOn = "OK",
	schoolDone = "Well done! To fight, press PLAY or step on a coloured pad. To change your skills, press POWERS.",
	schoolSkipped = "To fight, press PLAY or step on a coloured pad. POWERS changes your skills. MENU has more help.",
	screen_menu = "Menu", screen_play = "Tap to fight", screen_sets = "Powers", screen_skills = "Skills", screen_story = "Story", screen_guardians = "Guardians", screen_shop = "Shop", screen_wheel = "My emotes",
	screen_quests = "Daily quests", questsShort = "QUESTS {got}/{n}", screen_profile = "Profile", screen_settings = "Settings", screen_party = "Friends", screen_emotes = "Emotes",
	door_play = "Find a battle now", door_sets = "Choose what you fight with", door_story = "Wake the silent temples",
	door_guardians = "Fight a giant, alone or with friends", door_shop = "Looks, Essence and VIP", door_profile = "Your record and your looks", door_settings = "Sound, camera and effects",

	-- Always on the screen
	menu = "MENU", play = "PLAY", party = "PARTY", partyN = "PARTY {n}", emote = "EMOTE", of = "{got} / {n}", yours = "Yours", try = "TRY",
	travelling = "Battle found! Taking you there", searching = "Looking for {mode}   {time}", cancel = "CANCEL",
	someone = "The first player", spotStarts = "{mode}: {got} in. Starts in {n}", oneSet = "1 set", twoSets = "2 sets",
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
	partyBattles = "Up to three people fight on your side in 2v2, 3v3 and Free for All.", partySays = "Up to three people fight on your side in 2v2, 3v3 and Free for All, and up to four against a Guardian.", leaveParty = "LEAVE PARTY", invite = "INVITE", invited = "ASKED", inParty = "With you", alone = "Nobody else is here right now.",

	-- Settings
	set_music = "Music", setSays_music = "In the lobby and in battles", set_sound = "Sounds", setSays_sound = "Hits, moves and buttons", set_motion = "Camera movement", setSays_motion = "Off: the camera stays calmer",
	set_flashes = "Bright flashes", setSays_flashes = "Off: no white flashes, less shaking", set_standardLooks = "Plain effects on others", setSays_standardLooks = "On: opponents show the usual colours",
	set_quality = "Effects", setSays_quality = "Auto fits your device.", set_controls = "Buttons in battle", setSays_controls = "How big they are on a touch screen.",
	auto = "Auto", low = "Low", medium = "Medium", high = "High", controlsNormal = "Normal", controlsBig = "Big",

	-- Signs and things to walk up to
	sign_duel = "1v1", sign_2v2 = "2v2", sign_3v3 = "3v3", sign_brawl = "FREE\nFOR ALL", sign_stage = "FROM THE SHOP", sign_book = "HOW TO PLAY", sign_temple = "{element} TEMPLE", sign_story = "STORY GATE", sign_guardian = "GUARDIAN GATE", sign_altar = "ALTAR OF SKILLS",
	use_stage = "TRY {name}", use_book = "READ THE GUIDE", stageLimited = "Limited: {n} Robux", stagePrice = "{n} Robux", use_story = "OPEN THE STORY", use_guardian = "CHOOSE A GUARDIAN", 
	openAltar = "TRY AND BUY SKILLS", talkTo = "TALK TO {name}", look = "LOOK CLOSER", roostAsleep = "{guardian} sleeps. Only the story can wake it.", roostAwake = "{guardian} watches you, wide awake.",

	-- Practice buttons
	strike = "STRIKE", jump = "JUMP", click = "Click",

	-- The first five minutes
	chooseElement = "Walk to an element and try it", chooseThis = "CHOOSE {element}", pickSkills = "Keep 2 of these 3 skills   ({n} / 2)", pickUlt = "Keep 1 ultimate", next = "NEXT", begin = "BEGIN", back = "BACK",
	about_Fire = "Fast and hot. Keep the pressure on.", about_Water = "Long reach. Pull them in and throw them up.", about_Earth = "Slow and heavy. Every hit counts.", about_Air = "The quickest hands. Launch, chase, repeat.",
	guideAltar_Fire = "Ha! Ready for more? Spend your first Essence: {skill} is waiting on the altar. Follow the lights!", guideAltar_Water = "Welcome. You have just enough for {skill}. Follow the lights to the altar.",
	guideAltar_Earth = "Good. Solid. The altar has {skill} for you. Follow the lights. No rush.", guideAltar_Air = "Come on, come on, {skill} is on the altar. Follow the lights!",
	guidePlay = "It is yours, and already in your set. Now show somebody. Press PLAY.", takeMe = "TAKE ME THERE", later = "LATER",

	-- The guide to read (shared/lobby/Book)
	screen_book = "How to play", bookPractice = "PRACTISE ON A DUMMY",
	book_fight = "FIGHTING", book_battles = "BATTLES", book_elements = "ELEMENTS", book_sets = "SKILLS AND SETS", book_essence = "ESSENCE", book_leave = "LEAVING",
	book_fight_strike_t = "Strike", book_fight_strike = "{key} when you are close. Quick hits in a row make a combo.",
	book_fight_strike_1 = "Tap STRIKE", book_fight_strike_2 = "Click", book_fight_strike_3 = "Press X",
	book_fight_guard_t = "Guard", book_fight_guard = "{key} to block. Block just before a hit lands, and the attacker is stunned.",
	book_fight_guard_1 = "Hold GUARD", book_fight_guard_2 = "Hold F", book_fight_guard_3 = "Hold LT",
	book_fight_dash_t = "Dash and escape", book_fight_dash = "{key} to dodge. Caught in a combo? The same button breaks you free, once every {n} seconds.",
	book_fight_dash_1 = "Tap DASH", book_fight_dash_2 = "Press Q", book_fight_dash_3 = "Press B",
	book_fight_round_t = "Win", book_fight_round = "Empty your opponent's health bar to win the round. Win {n} rounds to win the battle.",
	book_battles_duel_t = "1v1", book_battles_duel = "You against one other fighter. The first to win {n} rounds wins.",
	book_battles_teams_t = "2v2 and 3v3", book_battles_teams = "Two teams. Bring friends, or get new ones. The first team to win {n} rounds wins.",
	book_battles_brawl_t = "Free for All", book_battles_brawl = "Up to {n} fighters, all against all, for {minutes} minutes. Each knock-out gives {points} points. Most points win.",
	book_battles_start_t = "Start a battle", book_battles_start = "Step on a battle pad, or press PLAY anywhere. The first player on a pad can press START NOW.",
	book_elements_Fire_t = "Fire", book_elements_Fire = "Fast and hot. Grass burns, and anyone standing in it burns too.",
	book_elements_Water_t = "Water", book_elements_Water = "Long reach. Water on flames makes steam, and steam hides you.",
	book_elements_Earth_t = "Earth", book_elements_Earth = "Slow and heavy. Earth on wet ground makes mud, and mud slows everyone.",
	book_elements_Air_t = "Air", book_elements_Air = "The quickest hands. Wind spreads flames across the ground.",
	book_sets_set_t = "Your set", book_sets_set = "A set holds {n} skills and 1 ultimate. You can mix elements. Change it under POWERS.",
	book_sets_energy_t = "Energy", book_sets_energy = "Every skill uses energy and then needs a short rest. Energy fills up again by itself.",
	book_sets_ult_t = "Ultimate", book_sets_ult = "Your strongest move. It charges while you fight. Use it when its button lights up.",
	book_sets_second_t = "Second set", book_sets_second = "With two sets you can switch in the middle of a battle. The second one costs {cost} Essence.",
	book_essence_earn_t = "Win or lose, you earn", book_essence_earn = "A win in 1v1, 2v2 or 3v3 gives {win} Essence. A loss still gives {loss}.",
	book_essence_earnAll_t = "Free for All", book_essence_earnAll = "{ko} for each knock-out, and {minute} for each minute in which you land a hit. Up to {most} a round.",
	book_essence_quests_t = "Daily quests", book_essence_quests = "{n} new ones every day. Each gives {each} Essence. Find them in the menu under MORE.",
	book_essence_spend_t = "Spend it", book_essence_spend = "Skills cost {from} to {to}. Your next element costs {element}, the last one {last}. Buy them at a temple's altar.",
	book_leave_pad_t = "Before a battle", book_leave_pad = "Changed your mind? Step off the pad, or press CANCEL while the game looks for a battle.",
	book_leave_battle_t = "In a battle", book_leave_battle = "Press LEAVE at the left edge of the screen, then LEAVE again to be sure.",
	book_leave_cost_t = "What it costs", book_leave_cost = "Leaving a 1v1, 2v2 or 3v3 is a loss without Essence. After {n} in an hour, Quick Match closes for {minutes} minutes.",
	book_leave_home_t = "Free for All", book_leave_home = "Leave whenever you like. You keep the Essence you have earned in that round.",

	-- Mentors
	nextChapter = "NEXT CHAPTER", another = "ANOTHER TIP", bye = "BYE",
	tip_Fire1 = "Stay close! Fire strikes are quick. Four in a row and they land on their back.", tip_Fire2 = "Grass burns. Set it alight and let them stand in it. Stone and sand never burn.", tip_Fire3 = "Somebody hiding behind a guard? Comet Drive goes right through it.",
	tip_Water1 = "Your strikes reach further than anyone's. Stay one step away.", tip_Water2 = "Water on flames makes steam, and steam hides you.", tip_Water3 = "Geyser throws them up. Press dash right after, and you fly up to them.",
	tip_Earth1 = "Slow hands, big hits. Wait until they miss. Then hit.", tip_Earth2 = "Wet ground and earth make mud. Nobody runs in mud.", tip_Earth3 = "Bulwark is a wall. Stand behind it when things fly at you.",
	tip_Air1 = "Fastest strikes there are! The last one throws them up. Jump after them!", tip_Air2 = "Wind makes a fire spread. Whose fire? Doesn't matter!", tip_Air3 = "Deflect sends anything thrown right back. Try it on a Stone Shot.",
} :: { [string]: string }
