--!nocheck
-- The public files (tools/release.sh): there is no story and there are no Guardian
-- Fights. A new player on their own screen: from the first join to owning everything, with battles and Essence.
local process = require("@lune/process")
local Hand = require("./hand")
local Life = require("./life")
local me = Hand.new({ seed = 77, name = "Released", released = true })
local net, who = me.net, me.who
local PRICE = { elements = { 2500, 4000, 5500 }, second = 400, third = 500, ult = 1000, guardian = 2000, slot = 3000 }
local function noStory(where)
	for _, q in me:save().quests.list do me:check(q.id ~= "chapter" and q.id ~= "guardian", where .. ": a quest for " .. q.id) end
	me:same(who.at.kind, "lobby", where .. ": the place")
end

me:join(); net:run(1)
-- Two new players: the choice leads straight to a first battle that teaches. This one skips the lesson and leaves.
local function first(who, e, two, ult)
	if not who:travel("match", function() who:ask("choose", e, two, ult) end) then return nil end
	who:check(who.net:till(40, function() return who:sees("Step 1 of 6") end), "the first battle teaches nothing")
	local b = who.who.at.battle
	who:check(b ~= nil and b.mode.id == "duel" and #b.seats == 2 and b.seats[2].player == nil and b.seats[2].level == 1, "the first battle is not against one gentle Trainee")
	who.net:run(40)
	who:check(who.who.at.battle == b and b:has(who.who.p) and who:sees("Step 1 of 6"), "a new player who reads for 40 s is taken out of the lesson")
	who:tap("SKIP")
	who:check(who.net:till(10, function() return not who:sees("Step 1 of 6") and who:save().learned.fight == true end), "the lesson cannot be skipped")
	return b
end
first(me, "Water", { "Geyser", "TideShell" }, "Abyss")
me:travel("lobby", function() me:direct("home") end)
local d = me:save()
me:same(d.fights, 0, "a battle left early is not played")
me:check(d ~= nil and d.start == "Water", "the choice is not in the save")
me:same(d.essence, 150, "Essence at the start")
noStory("after the choice")
me:check(me:direct("chapter", "Prologue") == false, "the prologue opens")
me:check(me:direct("chapter", "Fire1") == false, "a chapter opens")
me:check(me:direct("guardian", "EmberFox", "Challenger") == false, "a Guardian Fight opens")
net:run(5)
noStory("after asking for the story")
me:settle()
-- Nothing of the private test version, although this is the experience it ran in.
local function noTesting(where)
	me:check(me:find("StartOver") == nil and not me:sees("ALL POWERS") and not me:sees("START OVER"), where .. ": a test button is on the screen")
	me:check(who.view == nil or who.view.data == nil or who.view.data.tester == nil, where .. ": the player's machine is told of the test version")
	local own = Life.copy(me:save())
	for _, x in { { "test", true }, { "testSave", 1, { skills = { "Quake" }, ult = "Tempest" } }, { "startOver" } } do me:direct(table.unpack(x)) end
	net:run(1)
	me:check(Life.diff(own, me:save()) == nil, where .. ": a test request changed the save: " .. tostring(Life.diff(own, me:save())))
	me:same(who.at and who.at.kind, "lobby", where .. ": after the test requests")
	me:same(#me:shared("economy/Profile").kit(me:save()).sets, #me:save().sets, where .. ": sets to fight with")
end
noTesting("first visit")
-- Someone who used ALL POWERS in the test version: what it left in the save counts for nothing here.
net:data(who).change(who.p, function(s) s.tester = { on = true, sets = { { skills = { "Quake", "Crescent" }, ult = "Tempest", lead = "Air", name = "" }, { skills = { "EmberRush" }, ult = "Inferno", lead = "Fire", name = "" } } } end)
net:run(0.5)
noTesting("a former tester")
me:same(table.concat(me:shared("economy/Profile").kit(me:save()).sets[1].skills, " "), "Geyser TideShell", "a former tester fights with")
do -- skills and ultimates that are not owned never get into a set, whatever a device sends
	local own = Life.copy(me:save())
	for _, set in { { skills = { "EmberRush" }, ult = "Abyss", lead = "Fire" }, { skills = { "Geyser", "Quake" }, ult = "Abyss", lead = "Water" }, { skills = { "Geyser", "TideWhip" }, ult = "Abyss", lead = "Water" }, { skills = { "Geyser" }, ult = "Tempest", lead = "Water" } } do me:direct("setSave", 1, set) end
	me:check(me:direct("claim", "Fire", { "EmberRush", "Backdraft" }) == false, "skills of an element that is not owned were claimed")
	me:check(Life.diff(own, me:save()) == nil, "a set took something not owned: " .. tostring(Life.diff(own, me:save())))
end
-- With 150 Essence, by hand: every button says what is missing.
me:open(); me:altar("Fire"); me:tap("BuyElement")
me:check(me:sees("You need 2,350 more Essence"), "an element that is too dear says nothing")
me:tap("Tab_Water"); me:inside("Undertow", "Buy")
me:check(me:sees("You need 650 more Essence"), "a skill that is too dear says nothing")
me:inside("GreatWave", "Buy")
me:check(me:sees("You need 250 more Essence"), "an ultimate that is too dear says nothing")
me:open("Menu", "Door_sets", "Slot2")
me:check(me:sees("You need 2,850 more Essence"), "the second set that is too dear says nothing")
me:open()
me:buy("skill:TideWhip", 150)
me:sound("the third skill")

me:battles(8) -- one of every kind by hand, the rest counted
for i = 1, 25 do net.skipped += 86400; net:run(16); noStory("day " .. i) end
me:pack(PRICE.second + PRICE.slot + PRICE.elements[1])
me:buy("ult:GreatWave", PRICE.second)
me:buy("slot:2", PRICE.slot)
me:buy("element:Fire", PRICE.elements[1], { "EmberRush", "Backdraft" })
me:battles(15)
me:pack(PRICE.elements[2]); me:buy("element:Earth", PRICE.elements[2], { "Pillar", "Bulwark" })
me:battles(30)
me:pack(PRICE.elements[3]); me:buy("element:Air", PRICE.elements[3], { "GustPalm", "Deflect" })
me:pack(PRICE.third); me:buy("skill:FlareBurst", PRICE.third)
me:pack(PRICE.ult); me:buy("ult:" .. (if me:save().ults.Inferno then "Sunfall" else "Inferno"), PRICE.ult)
me:pack(PRICE.guardian); me:buy("ult:Leviathan", PRICE.guardian)
me:pack(PRICE.guardian); me:buy("ult:Firebird", PRICE.guardian)
me:sound("at the end")
me:quit("the last evening"); me:join()
me:same(#me:save().elements, 4, "elements after coming back")
noStory("back again")
noTesting("back again")
do -- the other one plays it to the end; the second battle teaches no more
	local you = Hand.new({ seed = 78, name = "Winner", released = true })
	you:join(); you.net:run(1)
	first(you, "Fire", { "EmberRush", "Backdraft" }, "Inferno")
	you:fight({ win = true })
	you.net:run(0.5)
	you:same(you:save().fights, 1, "the first battle: battles played")
	you:check(you:save().essence >= 350, "the first battle pays nothing")
	you:home()
	you:travel("match", function() you:ask("play", "duel") end, 90)
	you.net:run(12)
	you:check(not you:sees("Step 1 of"), "the second battle teaches again")
	me.checks += you.checks
	for _, x in you.failed do table.insert(me.failed, x) end
end
print(string.format("%d checks, %d failed", me.checks, #me.failed))
if #me.failed > 0 then process.exit(1) end
