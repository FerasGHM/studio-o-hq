--!nocheck
-- The game as released: there is no story and there are no Guardian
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
me:ask("choose", "Water", { "Geyser", "TideShell" }, "Abyss")
net:run(12)
local d = me:save()
me:check(d ~= nil and d.start == "Water", "the choice is not in the save")
me:same(d.essence, 150, "Essence at the start")
noStory("after the choice")
me:check(me:direct("chapter", "Prologue") == false, "the prologue opens")
me:check(me:direct("chapter", "Fire1") == false, "a chapter opens")
me:check(me:direct("guardian", "EmberFox", "Challenger") == false, "a Guardian Fight opens")
net:run(5)
noStory("after asking for the story")
me:settle()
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
print(string.format("%d checks, %d failed", me.checks, #me.failed))
if #me.failed > 0 then process.exit(1) end
