--!nocheck
-- A brand new player from the first join to the end of the finale and after, for one starting element.
-- Used by run_<element>.luau, one file each, so they run beside each other.
local Life = require("./life")
local process = require("@lune/process")
local function questless(d) for _, q in d.quests.list do if q.got > 0 or q.paid then return false end end; return true end
return function(start, seed, hand)
	local clock = os.clock()
	local ORDER = { Fire = { "Water", "Air", "Earth" }, Water = { "Earth", "Fire", "Air" }, Earth = { "Air", "Water", "Fire" }, Air = { "Fire", "Earth", "Water" } }
	local one, two, three = table.unpack(ORDER[start])
	local buyer = start == "Water" or start == "Air" -- buys in the lobby what the story would give; the story pays it back
	local me = if hand then hand.new({ seed = seed, name = start }) else Life.new({ seed = seed, name = start })
	local net, who = me.net, me.who
	local basic, ults = Life.BASIC[start], Life.ULTS[start]
	local function step(text) print(string.format("%s %.1f s: %s", start, os.clock() - clock, text)) end

	step("first join and the choices")
	me:join()
	net:run(1)
	local v = me:direct("hello")
	me:check(v and v.choose == true and v.data == nil and not v.unsaved, "a new player is not asked to choose")
	for _, x in { { "chapter", "Prologue" }, { "play", "duel" }, { "pc", 1 }, { "guardian", "EmberFox", "Challenger" }, { "claim", one, { "a", "b" } }, { "pad", "fill" } } do
		me:check(me:direct(table.unpack(x)) == false, x[1] .. " works before the choice")
	end
	me:direct("buy", "slot:2"); me:direct("setSave", 1, { skills = { basic[1] }, ult = ults[1], lead = start })
	for _, bad in { { "Hush", { basic[1], basic[2] }, ults[1] }, { start, { basic[1] }, ults[1] }, { start, { basic[1], basic[1] }, ults[1] }, { start, { basic[1], Life.BASIC[one][1] }, ults[1] }, { start, { basic[1], basic[2] }, ults[3] }, { start, { basic[1], basic[2] }, Life.ULTS[one][1] } } do
		me:direct("choose", table.unpack(bad))
		me:check(me:save() == nil, "a wrong choice was taken: " .. tostring(bad[1]))
	end
	me:ask("choose", start, { basic[1], basic[3] }, ults[2])
	local d = me:save()
	me:check(d ~= nil and d.start == start and #d.elements == 1 and d.skills[basic[1]] and d.skills[basic[3]] and not d.skills[basic[2]] and d.ults[ults[2]] and not d.ults[ults[1]], "the choice is not in the save")
	me:check(d.essence == 0 and d.fights == 0 and d.slots == 1 and #d.sets == 1 and d.sets[1].ult == ults[2], "a new save starts with something else")
	step("prologue")
	-- On a real screen the game itself goes on to the prologue now.
	if not hand then
		me:direct("choose", one, { Life.BASIC[one][1], Life.BASIC[one][2] }, Life.ULTS[one][1])
		me:same(me:save().start, start, "a second choice")
		me:sound("after the choice")

		me:gone(one .. "1"); me:gone("Ash1"); me:gone("Finale1"); me:gone(start .. "1")
		me:refused("skill:" .. basic[2]); me:refused("element:" .. one); me:refused("slot:2"); me:refused("slot:3"); me:refused("essence:9999")
	end
	local r = me:chapter("Prologue")
	me:check(r and r.next ~= nil, "nothing offered after the prologue")
	me:home()
	me:buy("skill:" .. basic[2], 150)
	me:refused("skill:" .. basic[2])
	me:direct("setSave", 1, { skills = { basic[1], basic[2], basic[3] }, ult = ults[2], lead = start })
	me:same(#me:save().sets[1].skills, 3, "third skill in the set")
	me:direct("setSave", 2, { skills = { basic[1] }, ult = ults[2], lead = start })
	me:same(#me:save().sets, 1, "a second set before it is owned")

	step("battles in every mode up to 14")
	me:battles(3)
	me:pack(400); me:buy("ult:" .. ults[1], 400)
	me:battles(12)
	for _, k in { "duel:quick", "2v2:quick", "3v3:quick", "brawl:quick", "pc:pc", "duel:pad", "2v2:pad", "3v3:pad", "brawl:pad" } do me:check(me:save().record[k] ~= nil, k .. " never played") end

	step("another day, another visit")
	local q = me:save().quests
	net.skipped += 86400
	net:run(16)
	me:check(me:save().quests.day == q.day + 1 and questless(me:save()), "no new quests on a new day") -- while online
	me:quit("evening")
	net.skipped += 3 * 86400
	me:join()
	me:check(me:save().quests.day == q.day + 4 and questless(me:save()), "no new quests after three days away")
	me:sound("days later")
	me:quit("evening"); me:join()
	me:same(me:save().quests.day, q.day + 4, "the same day twice")

	local refund = 0
	if buyer then
		step("buying an element and the second set")
		me:pack(3000 + 5000)
		me:refused("element:" .. one, { Life.BASIC[one][1], Life.BASIC[two][1] })
		me:buy("element:" .. one, 3000, { Life.BASIC[one][2], Life.BASIC[one][3] })
		me:buy("slot:2", 5000)
		me:direct("setSave", 2, { skills = { Life.BASIC[one][2], basic[1] }, ult = ults[1], lead = one })
		me:same(#me:save().sets, 2, "second set saved")
		refund = 8000
		me:refused("element:" .. two)
	end

	step("first temple: " .. one)
	me:gone("Ash1")
	me:temple(one, { refund = refund })
	if not buyer then
		-- On the result: the two skills that come with the element.
		local a, b, c = table.unpack(Life.BASIC[one])
		me:check(me:direct("claim", one, { a, Life.BASIC[two][1] }) == false, "a wrong pair was taken")
		me:check(me:ask("claim", one, { b, c }) == true, "the two skills were refused")
		local s = me:save().skills
		me:check(s[b] and s[c] and not s[a], "the claimed skills are not the ones chosen")
		me:check(me:direct("claim", one, { a, b }) == false, "skills claimed twice")
	else me:check(me:direct("claim", one, { Life.BASIC[one][1], Life.BASIC[one][2] }) == false, "a bought element offers skills again") end
	me:home()
	me:direct("setSave", 2, { skills = { Life.BASIC[one][2] }, ult = Life.ULTS[one][3], lead = one })
	me:same(me:save().sets[2] and me:save().sets[2].ult, Life.ULTS[one][3], "the Guardian's ultimate in the second set")

	step("the gate at 15 battles")
	me:battles(14)
	me:gone(two .. "1"); me:gone(start .. "1"); me:gone("Ash2")
	me:pack(6000); me:refused("element:" .. two)
	me:battles(15)
	if buyer then me:buy("element:" .. two, 6000, { Life.BASIC[two][1], Life.BASIC[two][3] }) end
	step("first duel with Ash, second temple: " .. two)
	me:chapter("Ash1")
	me:home()
	me:temple(two, { refund = if buyer then 6000 else 0 })
	if hand and not buyer then me:ask("claim", two, { Life.BASIC[two][1], Life.BASIC[two][3] }) end -- the screen lets nobody go on without choosing
	-- Leaves without choosing: the choice waits in the lobby, and survives a visit.
	me:home()
	if not buyer and not hand then
		me:quit("before choosing"); me:join()
		local a, b, c = table.unpack(Life.BASIC[two])
		me:check(me:ask("claim", two, { a, c }) == true, "the skills cannot be chosen later")
		me:check(me:save().skills[c] and not me:save().skills[b], "chosen later, but not taken")
		me:sound("after choosing later")
	end

	step("the gate at 30 battles")
	me:battles(29)
	me:gone(three .. "1"); me:gone("Finale1")
	me:pack(10000); me:refused("element:" .. three)
	me:battles(30)
	if start == "Air" then me:buy("element:" .. three, 10000, { Life.BASIC[three][2], Life.BASIC[three][3] }) end
	step("second duel, third temple: " .. three)
	me:chapter("Ash2")
	me:temple(three, { refund = if start == "Air" then 10000 else 0 })
	me:same(#me:save().elements, 4, "elements after three temples")
	if hand and start ~= "Air" then me:ask("claim", three, { Life.BASIC[three][2], Life.BASIC[three][3] }) end

	step("finale")
	me:gone("Finale2"); me:gone(start .. "1")
	r = me:chapter("Finale1")
	me:same(r and r.next, "Finale2", "after the first half")
	me:chapter("Finale2")
	me:check(me:shared("economy/Temples").finished(me:save()), "the story is not finished")
	me:home()
	net:run(12)
	me:check(who.last.Lobby and who.last.Lobby.bell ~= nil, "the Great Bell did not ring")
	me:check(me:save().looks.owned.AshBow and me:save().looks.owned.AshTrail, "looks won from Ash are missing")
	who.last.Lobby.bell = nil
	me:battle(Life.ROUND[1]); net:run(12)
	me:check(who.last.Lobby == nil or who.last.Lobby.bell == nil, "the bell rang twice")

	step("after the finale")
	me:pack(6000); me:buy("ult:" .. ults[3], 6000)
	me:chapter(start .. "1"); me:home()
	if not hand then me:chapter(one .. "9"); me:home() end -- again, for 50; no screen offers this one
	step("Guardian Fights")
	local g = ({ Fire = "FrostStag", Water = "SandWyrm", Earth = "ThunderRoc", Air = "EmberFox" })[start]
	me:check(me:direct("guardian", g, "Champion") == false and me:direct("guardian", g, "Nothing") == false, "a closed Guardian opened")
	me:guardian(g, "Challenger", false, 0)
	me:check(me:direct("guardian", g, "Champion") == false, "a lost fight opened the next level")
	me:guardian(g, "Challenger", true, 1000)
	me:guardian(g, "Challenger", true, 120)
	me:guardian(g, "Champion", true, 1500)
	me:guardian(g, "Legend", true, 2500)
	local looks = 0
	for _, l in me:shared("content/Guardians/Levels").LOOKS[g] do if me:save().looks.owned[l] then looks += 1 end end
	me:same(looks, 3, "looks won from the Guardian")
	local t = me:direct("times", g, "Legend")
	me:check(type(t) == "table", "no board of times")

	step("the last evening")
	local last = me:quit("the end")
	me:join()
	local x = Life.diff(last, me:save())
	me:check(x == nil, "lost overnight: " .. tostring(x))
	me:sound("at the end")
	step("done")
	if not me:done() then process.exit(1) end
end
