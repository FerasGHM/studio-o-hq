--!nocheck
-- Every screen of the lobby, for a new player, for one half way and for one who owns everything: it draws,
-- draws again when the save changes, has all its words, and everything is at most three taps from the menu.
local C = require("../lib/check")
local R = require("./roblox")
local World = require("./world")
local Saves = require("./saves")
local SCREENS = { "menu", "more", "play", "versus", "sets", "skills", "story", "guardians", "quests", "profile", "settings", "party", "emotes", "book" }

local STORY = { story = true, guardian = true }

for _, who in { "new", "middle", "all" } do
	local w = World.new(R, { touch = true, modes = STORY, save = Saves[who] })
	w.start(); w.pass(3)
	local Bus, Panel = w.load("shared/api/Bus"), w.load("client/lobby/Panel")
	local empty, raw = {}, {}
	for _, name in SCREENS do
		Bus.fire("open", name)
		w.pass(0.2)
		Bus.fire("profile", w.load("client/common/Save").data())
		w.pass(0.2)
		local body = w.gui:FindFirstChild("Panel") and w.gui.Panel.Back.Window:FindFirstChild("Body")
		if not body or #body:GetChildren() == 0 or Panel.now() ~= name then table.insert(empty, name) end
		for _, o in w.gui:GetDescendants() do
			local t = (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text or ""
			if string.match(t, "^%l+%.[%w_%.]+$") or string.find(t, "{%w+}") then table.insert(raw, name .. ": " .. t) end
		end
		Panel.close()
	end
	C.that(who .. ": every screen draws", #empty == 0, table.concat(empty, ", "))
	C.that(who .. ": every word is there", #raw == 0, table.concat(raw, "; "))
	C.that(who .. ": no warnings", #w.warnings == 0, w.warnings[1])
end

-- Three taps from the menu. Each line is the taps after MENU, then what must have happened.
local w = World.new(R, { touch = true, modes = STORY, save = Saves.middle })
w.start(); w.pass(3)
local function path(what, taps, good)
	table.clear(w.called)
	w.load("client/lobby/Panel").close()
	w.tap("Menu")
	local ok, err = pcall(function() for _, t in taps do w.tap(t); w.pass(0.1) end end)
	C.that(what .. " in " .. #taps .. " taps", ok and #taps <= 3 and good(), if ok then nil else err)
end
local function called(name, a, b) return function() return w.called[name] ~= nil and (a == nil or w.last[2] == a) and (b == nil or w.last[3] == b) end end
local function seen(name) return function() local o = w.find(name); return o ~= nil and w.seen(o) end end
for _, m in { "duel", "2v2", "3v3", "brawl" } do path("Quick Match " .. m, { "Door_play", "Mode_" .. m }, called("play", m)) end
for _, n in { 0, 1, 8 } do path("PC level " .. n, { "Door_play", "Open_versus", "Level" .. n }, called("pc", n)) end
path("change a set", { "Door_sets", "Backdraft" }, called("setSave"))
path("see a skill's price", { "Door_sets", "MoreSkills", "Tab_Fire" }, seen("Buy"))
path("buy another element", { "Door_sets", "MoreSkills", "Tab_Air" }, seen("BuyElement"))
path("the story", { "Door_story" }, function() local p = w.gui:FindFirstChild("Panel"); for _, o in p:GetDescendants() do if string.match(o.Name, "^Play_") then return true end end return false end)
for i, lv in { "Challenger", "Champion", "Legend" } do path("Guardians, " .. lv, { "Door_play", "Open_guardians", "Tab_" .. lv }, seen("Fight")) end
path("fight a Guardian", { "Door_play", "Open_guardians", "Fight" }, called("guardian"))
path("the quests", { "Door_more", "Door_quests" }, function() return w.load("client/lobby/Panel").now() == "quests" end)
path("the profile", { "Door_more", "Door_profile" }, function() return w.load("client/lobby/Panel").now() == "profile" end)
path("the looks to wear", { "Door_more", "Door_profile", "Tab_looks" }, seen("ToShop"))
path("the settings", { "Door_more", "Door_settings" }, function() return w.load("client/lobby/Panel").now() == "settings" end)
path("one step back", { "Door_play", "Open_versus", "PageBack" }, function() return w.load("client/lobby/Panel").now() == "play" end)
path("the shop", { "Door_shop" }, function() return w.load("client/lobby/Panel").now() == "shop" end)
C.that("no warnings on the way", #w.warnings == 0, w.warnings[1])

-- The profile: totals, the split by type, and what is only shown when there is any.
local function texts(o) local out = {}; for _, x in o:GetDescendants() do if x.ClassName == "TextLabel" then table.insert(out, x.Text) end end return table.concat(out, " ") end
path("the profile's battles", { "Door_more", "Door_profile" }, seen("Row_duel"))
C.that("totals: 22 played, 12 won, 7 lost", texts(w.find("Total_battlesPlayed")) == "22 Battles played" and texts(w.find("Total_battlesWon")) == "12 Won" and texts(w.find("Total_battlesLost")) == "7 Lost")
C.that("duels from both ways are one row", #w.find("Row_duel"):GetChildren() > 0 and string.find(texts(w.find("Row_duel")), "1v1") ~= nil and string.find(texts(w.find("Row_duel")), "7") ~= nil and string.find(texts(w.find("Row_duel")), "4") ~= nil, texts(w.find("Row_duel")))
C.that("Guardian Fights have their own row", w.find("Row_guardian") ~= nil)
C.that("draws, early exits and older battles are said", string.find(texts(w.gui.Panel), "Drawn 1 Left early 2 Older battles 3") ~= nil)
local fresh = World.new(R, { touch = true, save = Saves.new })
fresh.start(); fresh.pass(3); fresh.tap("Menu"); fresh.tap("Door_more"); fresh.tap("Door_profile")
C.that("a new player sees zeros and what to do", fresh.find("Row_duel") == nil and texts(fresh.find("Total_battlesPlayed")) == "0 Battles played" and not string.find(texts(fresh.gui.Panel), "Left early"))

-- As released: nothing on any screen leads to the story or the Guardians, or speaks of them.
for _, who in { "new", "middle", "all" } do
	-- The server swaps such quests for others (economy/Daily.refresh).
	local function save(p)
		if Saves[who] then Saves[who](p) end
		for _, q in p.quests.list do if q.id == "chapter" or q.id == "guardian" then q.id = "tryNew" end end
	end
	local r = World.new(R, { touch = true, save = save })
	r.start(); r.pass(3)
	local found = {}
	for _, name in SCREENS do
		if name == "story" or name == "guardians" then continue end
		r.load("shared/api/Bus").fire("open", name); r.pass(0.2)
		for _, x in r.gui:GetDescendants() do
			if x.ClassName ~= "TextLabel" and x.ClassName ~= "TextButton" or not r.seen(x) then continue end
			local t = string.lower(x.Text)
			for _, no in { "story", "guardian", "chapter", "prologue", "temple" } do if string.find(t, no, 1, true) then table.insert(found, name .. ": " .. x.Text) end end
		end
		r.load("client/lobby/Panel").close()
	end
	C.that(who .. ": nothing about the story as released", #found == 0, table.concat(found, "; "))
	C.that(who .. ": no doors to it", #r.warnings == 0 and r.find("Door_story") == nil and r.find("Open_guardians") == nil, r.warnings[1])
end

-- Versus PC starts at the level the server suggests.
local w2 = World.new(R, { touch = true, save = Saves.middle, botLevel = 6 })
w2.start(); w2.pass(3)
w2.tap("Menu"); w2.tap("Door_play"); w2.tap("Open_versus"); w2.tap("StartPc")
C.that("Versus PC offers the suggested level", w2.called.pc == 1 and w2.last[2] == 6)

-- Won an element and left before choosing: the lobby asks, and the choice counts.
local function won(p) Saves.middle(p); p.learned["pick:Fire"] = true; p.skills.EmberRush = true end
local w4 = World.new(R, { touch = true, save = won })
w4.start(); w4.pass(3)
C.that("an open choice is offered on arrival", w4.load("client/lobby/Panel").now() == "pick")
w4.tap("Keep")
C.that("not before two are chosen", w4.called.claim == nil)
w4.tap("FlareBurst"); w4.tap("Backdraft"); w4.tap("Keep"); w4.pass(0.3)
C.that("the choice is kept and the window goes", w4.called.claim == 1 and w4.save.skills.FlareBurst and w4.save.skills.Backdraft and not w4.save.skills.EmberRush and w4.load("client/lobby/Panel").now() == nil)

-- Buying with real taps: an element without choosing anything first, and every refusal says why.
do
	local b = World.new(R, { touch = true, save = function(p) p.essence = 2499 end })
	b.start(); b.pass(3)
	local Panel = b.load("client/lobby/Panel")
	local function says(t) return string.find(texts(b.gui.Panel), t, 1, true) ~= nil end
	b.load("shared/api/Bus").fire("open", "skills", "Air"); b.pass(0.2)
	C.that("nothing to pick on an element that is not owned", b.find("Pick") == nil and b.find("BuyElement") ~= nil)
	b.tap("BuyElement"); b.pass(0.1)
	C.that("too little: says how much is missing", b.called.buy == nil and says("You need 1 more Essence"), texts(b.gui.Panel))
	b.save.essence = 5000; b.load("client/common/Save").call("hello"); b.pass(0.1)
	b.tap("BuyElement"); b.pass(0.1); b.save.essence = 100; b.tap("BuyElement"); b.pass(0.1)
	C.that("the server refuses: says why", b.called.buy == 1 and says("You need 2,400 more Essence"), texts(b.gui.Panel))
	b.save.essence = 5000; b.load("client/common/Save").call("hello"); b.pass(0.1)
	local real = b.answers.buy
	b.answers.buy = function() return false end
	b.tap("BuyElement"); b.pass(0.1); b.tap("BuyElement"); b.pass(0.1)
	C.that("no answer: says so", says("did not work"), texts(b.gui.Panel))
	b.answers.buy = real
	b.tap("BuyElement"); b.pass(0.1); b.tap("BuyElement"); b.pass(0.2)
	C.that("bought: the choice of two skills opens", b.save.essence == 2500 and table.find(b.save.elements, "Air") ~= nil and Panel.now() == "pick", Panel.now())
	b.tap("Deflect"); b.tap("GustPalm"); b.tap("Keep"); b.pass(0.3)
	C.that("the two are kept, and the skills are back", b.save.skills.Deflect and b.save.skills.GustPalm and Panel.now() == "skills" and b.find("BuyElement") == nil, Panel.now())
	b.tap("Tab_Water"); b.pass(0.1)
	C.that("the next element says which battles are missing", string.find(b.find("BuyElement").Text, "15") ~= nil, b.find("BuyElement").Text)
	C.that("no warnings from buying", #b.warnings == 0, b.warnings[1])
end
C.that("no warnings from the choice", #w4.warnings == 0, w4.warnings[1])

-- The private test version: one button, everything open, nothing owned by it.
C.that("no test button in any other version", w.find("Powers").Text == "POWERS" and w.load("client/common/Save").data().tester == nil)
local w5 = World.new(R, { touch = true, save = Saves.new, testing = true })
w5.start(); w5.pass(3)
local Free = require("../../src/shared/economy/Profile")
local function plain() local p = Free.copy(w5.save); p.tester = nil; return p end
local own, ownKit = plain(), Free.kit(w5.save)
C.that("own set until the button is pressed", #ownKit.sets == 1 and w5.seen(w5.find("Powers")))
w5.tap("Powers"); w5.pass(0.2)
C.that("the button opens two sets", w5.load("client/lobby/Panel").now() == "test" and #Free.kit(w5.save).sets == 2 and Free.setCount(w5.save) == 2)
local count = 0
for _, place in { "Place1", "Place4" } do
	w5.tap(place); w5.pass(0.1)
	for _, e in { "Fire", "Water", "Earth", "Air" } do
		w5.tap("Tab_" .. e); w5.pass(0.1)
		for _, c in w5.find("Scroll"):GetChildren() do if c.ClassName == "TextButton" then count += 1 end end
	end
end
C.that("all 20 skills and 12 ultimates are there", count == 32, tostring(count))
w5.tap("Set2"); w5.pass(0.1)
w5.tap("Place2"); w5.pass(0.1); w5.tap("Tab_Air"); w5.pass(0.1); w5.tap("Crescent"); w5.pass(0.1)
C.that("a tapped place takes the next skill, the others stay", Free.kit(w5.save).sets[2].skills[2] == "Crescent" and Free.kit(w5.save).sets[2].skills[1] ~= "Crescent" and #Free.kit(w5.save).sets[2].skills == 3)
w5.tap("Place1"); w5.pass(0.1)
w5.tap("Tab_Air"); w5.pass(0.1); w5.tap("Crescent"); w5.pass(0.1)
C.that("a skill already taken is not taken twice", Free.kit(w5.save).sets[2].skills[1] ~= "Crescent")
w5.tap("Place4"); w5.pass(0.1); w5.tap("Tab_Air"); w5.pass(0.1); w5.tap("Tempest"); w5.pass(0.1)
local two = Free.kit(w5.save).sets[2]
C.that("skills and ultimates nobody owns can be taken", table.find(two.skills, "Crescent") ~= nil and two.ult == "Tempest", table.concat(two.skills, " ") .. " " .. two.ult)
C.that("what the player owns did not change", Free.same(plain(), own))
w5.tap("TestOff"); w5.pass(0.2)
C.that("back to the own sets", Free.same(Free.kit(w5.save), ownKit) and w5.load("client/lobby/Panel").now() == nil)
w5.tap("Powers"); w5.pass(0.2)
C.that("the free sets are remembered", Free.kit(w5.save).sets[2].ult == "Tempest")
if w5.load("client/lobby/Panel").now() then w5.load("client/lobby/Panel").close() end
w5.pass(0.3)
C.that("start over stands under it, only here", w5.seen(w5.find("StartOver")) and not w.find("StartOver").Visible)
w5.tap("StartOver"); w5.pass(0.2); w5.tap("StartOver"); w5.pass(0.2)
C.that("one tap or a quick double tap only asks", w5.startedOver == nil and w5.find("StartOver").Text == "ERASE ALL? TAP AGAIN")
w5.pass(6)
C.that("the question goes away by itself", w5.find("StartOver").Text == "START OVER")
w5.tap("StartOver"); w5.pass(6); w5.tap("StartOver"); w5.pass(1)
C.that("a late tap asks again", w5.startedOver == nil)
w5.tap("StartOver"); w5.pass(0.2)
C.that("the second tap does it, once", w5.startedOver == 1)
C.that("no warnings from the test version", #w5.warnings == 0, w5.warnings[1])

-- What the queue says is on the screen, and can be left.
local w3 = World.new(R, { touch = true, save = Saves.middle })
w3.start(); w3.pass(3)
local queue = w3.remotes.Queue.OnClientEvent
queue:Fire("searching", { mode = "duel", since = w3.now }); w3.pass(5)
C.that("searching: the mode and the time", w3.seen(w3.find("Status")) and string.find(w3.find("Status"):FindFirstChildOfClass("TextLabel").Text, "0:0[45]") ~= nil, w3.find("Status"):FindFirstChildOfClass("TextLabel").Text)
C.that("searching: PLAY is away, Cancel is there", not w3.seen(w3.find("Play")) and w3.seen(w3.find("Cancel")))
w3.tap("Cancel")
queue:Fire("cancelled", { why = "player" }); w3.pass(0.5)
C.that("cancelled: PLAY is back", w3.called.cancel == 1 and w3.seen(w3.find("Play")))
queue:Fire("pad", { on = true, pad = "duel2", mode = "duel", places = 1, sides = { { "1" }, {} }, sets = {}, count = 1, most = 2, need = 1, starter = 1, offer = true }); w3.pass(0.5)
C.that("on a battle spot alone: start or Quick Match", w3.find("Fill") ~= nil and w3.find("Quick") ~= nil)
queue:Fire("pad", { on = true, pad = "brawl2", mode = "brawl", places = 12, sides = { { "1", "2", "3", "4" }, {} }, sets = {}, count = 4, most = 12, need = 0, starter = 1, ends = w3.now + 9, offer = true }); w3.pass(0.5)
local function status() return w3.find("Status"):FindFirstChildOfClass("TextLabel").Text end
C.that("four in a Brawl: how many, the countdown, and START", string.find(status(), "4 in%. Starts in %d") ~= nil and w3.find("Fill") ~= nil, status())
w3.tap("Fill")
C.that("the tap reaches the server", w3.called.pad == 1)
local function second(starter: number, offer: boolean)
	queue:Fire("pad", { on = true, pad = "brawl2", mode = "brawl", places = 12, sides = { { "7", "1" }, {} }, sets = {}, count = 2, most = 12, need = 2, starter = starter, offer = offer }); w3.pass(0.5)
end
second(7, false)
C.that("second on the spot: no START button, and a name even if that player just left", w3.find("Fill") == nil and string.find(status(), "The first player") ~= nil, status())
second(1, true)
C.that("the first one steps off: START passes on", w3.find("Fill") ~= nil and w3.seen(w3.find("Fill")))
queue:Fire("pad", { on = false }); w3.pass(0.5)
queue:Fire("found", { mode = "duel" }); w3.pass(0.5)
C.that("found: nothing left to press", not w3.seen(w3.find("Play")) and w3.seen(w3.find("Status")))
-- The stage: one button for the thing the player stands before, and the shop opens on it.
do
	local w4 = World.new(R, { touch = true, testing = true, save = function(p) Saves.middle(p); p.settings.guided = true end })
	w4.start(); w4.pass(3); w4.load("client/lobby/Home").hush()
	local Plaza, list = w4.load("client/lobby/world/Plaza"), w4.load("shared/content/Market").featured(w4.load("client/common/Save").data())
	local opened, bad = {}, {}
	w4.load("shared/api/Bus").on("open", function(what, id) table.insert(opened, what .. " " .. tostring(id)) end)
	local prompt
	for n, item in list do
		w4.body.HumanoidRootPart.CFrame = Plaza.stand(n) * w4.env.CFrame.new(0, 0, -6)
		w4.pass(0.5)
		prompt = w4.find("Prompt")
		if not w4.seen(prompt) or not string.find(prompt.Text, item.name, 1, true) then table.insert(bad, item.id .. ": " .. prompt.Text) else w4.tap("Prompt") end
		w4.load("client/lobby/Panel").close(); w4.load("client/looks/Tryon").close()
		if opened[#opened] ~= "shop " .. item.id then table.insert(bad, item.id .. " opened " .. tostring(opened[#opened])) end
	end
	C.that("before each figure on the stage: TRY it, and the shop opens on it", #list >= 3 and #bad == 0, table.concat(bad, "; "))
	w4.body.HumanoidRootPart.CFrame = Plaza.arrive(1); w4.pass(0.5)
	local first = #w4.onStage
	w4.pass(30)
	C.that("the stage shows other things in turns", first == #list and #w4.onStage >= first + 4 and w4.onStage[first + 1] ~= w4.onStage[1], table.concat(w4.onStage, " "))
	C.that("at the arrival point nothing asks for a tap", not w4.seen(w4.find("Prompt")))
end
-- The guide to read: from the big book and from the menu, every page complete, and nothing in it about real money
-- or about what is not in this version.
do
	local w4 = World.new(R, { touch = true, save = function(p) Saves.middle(p); p.settings.guided = true end })
	w4.start(); w4.pass(3); w4.load("client/lobby/Home").hush()
	local Layout, Panel, Text = w4.load("shared/lobby/Layout"), w4.load("client/lobby/Panel"), w4.load("shared/api/Text")
	local x, z = Layout.at(Layout.Ways.battle, Layout.BOOK.side, Layout.BOOK.out + 5)
	w4.body.HumanoidRootPart.CFrame = w4.env.CFrame.new(x, 3.4, z); w4.pass(0.5)
	C.that("before the big book: READ THE GUIDE", w4.seen(w4.find("Prompt")) and w4.find("Prompt").Text == "READ THE GUIDE", w4.find("Prompt").Text)
	w4.tap("Prompt")
	local bad, pages, words = {}, w4.load("shared/lobby/Book").pages(), {}
	C.that("the guide opens, with a topic for every page", Panel.now() == "book" and #pages == 6)
	for i, page in pages do
		if i > 1 then w4.tap("NextPage") end
		for _, l in w4.find("Page"):GetDescendants() do
			if l.ClassName ~= "TextLabel" and l.ClassName ~= "TextButton" then continue end
			table.insert(words, l.Text)
			local low = string.lower(l.Text)
			for _, no in { "robux", "story", "guardian", "chapter", "vip", "{", "book_", "lobby." } do if string.find(low, no, 1, true) then table.insert(bad, page.id .. ": " .. l.Text) end end
			if #l.Text > 125 then table.insert(bad, page.id .. " too long: " .. l.Text) end
		end
		for _, r in page.rows do if not w4.find("Line_" .. r.key) then table.insert(bad, page.id .. " lacks " .. r.key) end end
	end
	C.that("no word about Robux, the story or the Guardians, nothing unfinished", #words > 40 and #bad == 0, table.concat(bad, "; "))
	for key, text in require("../../src/shared/content/Strings/Lobby") do if string.sub(key, 1, 5) == "book_" and string.find(string.lower(text), "robux") then table.insert(bad, key) end end
	C.that("nor in the words for other devices", #bad == 0, table.concat(bad, "; "))
	C.that("the last page has no NEXT", w4.find("NextPage") == nil)
	w4.tap("Topic_fight"); w4.tap("Practice"); w4.pass(2)
	C.that("from the first page to the practice", Panel.now() == nil and w4.load("client/lobby/School") ~= nil and w4.find("Coach") ~= nil)
	C.that("no warnings from the guide", #w4.warnings == 0, w4.warnings[1])
end
do -- the same message twice is shown once
	local h = w3.load("client/lobby/Home")
	h.toast("one"); h.toast("one"); h.toast("two")
	local n = 0
	for _, c in w3.find("Toasts"):GetChildren() do if c.ClassName == "TextLabel" then n += 1 end end
	C.that("the same message is never shown twice at once", n == 2, tostring(n))
end
C.that("no warnings from the queue", #w3.warnings == 0, w3.warnings[1])
C.done()
