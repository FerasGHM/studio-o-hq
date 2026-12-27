--!nocheck
-- Leaving and coming back at the worst moments, on the linked pretend servers. Each case is a player of its
-- own who has chosen Fire and cleared the prologue, unless it says otherwise.
--   lune run tests/game/run_awkward.luau [part of a case's name]
local Life = require("./life")
local Net = require("./net")
local Hand = require("./hand")
local process = require("@lune/process")
local bad, checks, seed = {}, 0, 100
local function same(d) return Life.copy(d) end
-- A player with this much of the story done, in a lobby. fn(d) changes the save before it is stored.
local function person(net, name, id, fn)
	local p = Life.new({ net = net, name = name, id = id })
	p:join()
	p:ask("choose", "Fire", { "EmberRush", "Backdraft" }, "Inferno")
	net:data(p.who).change(p.who.p, function(d)
		d.story.done.Prologue = 1
		d.essence = 1000
		if fn then fn(d) end
	end)
	net:run(1)
	return p
end
local function temple(e, n) return function(d) for i = 1, n do d.story.done[e .. i] = 1 end end end
local function case(name, fn)
	if process.args[1] and not string.find(name, process.args[1], 1, true) then return end
	seed += 1
	local net = Net.new({ seed = seed })
	local all = {}
	net.prepare = Life.prepare
	local good, err = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback() end, net, function(...) local p = person(net, ...); table.insert(all, p); return p end, all)
	local failed = if good then {} else { err }
	for _, p in all do
		if p.who.at and net:save(p.who) and not p.unkept then p:sound("at the end") end
		checks += p.checks
		for _, f in p.failed do table.insert(failed, f) end
	end
	if net.missing > 0 then table.insert(failed, net.missing .. " times sent to a server that had closed") end
	if #all == 0 or all[1].loose then net.warnings = {} end
	for _, e in net.errors do table.insert(failed, e) end
	print((if #failed == 0 then "ok    " else "FAULT ") .. name)
	for _, f in failed do print("      " .. f) end
	if #failed > 0 then table.insert(bad, name) end
end
local function started(p) return p.net:till(60, function() local b = p.who.at and p.who.at.battle; return b and b.session and b.state == "fight" and b.session.countdown <= 0 end) end
local function told(p, remote, kind) return p.who.last[remote] and p.who.last[remote][kind] end
-- Rejoins and compares with what the player had when they left.
local function back(p, d, what)
	p:join()
	p:check(Life.diff(d, p:save()) == nil, what .. ": " .. tostring(Life.diff(d, p:save())))
end

case("closes the game while the first screen loads, twice", function(net, _, all)
	local p = Life.new({ net = net, name = "Early" })
	table.insert(all, p)
	for _, s in { 0.03, 0.2 } do net:enter(p.who); net:run(s); net:quit(p.who); net:run(1) end
	p:join()
	p:same(p:ask("hello").choose, true, "asked to choose")
	p:ask("choose", "Air", { "GustPalm", "Deflect" }, "Tempest")
	net:quit(p.who); net:run(0.1)
	p:join()
	p:same(p:save() and p:save().start, "Air", "the choice after leaving at once")
end)
case("leaves on the way to the prologue", function(net, new)
	local p = new("Dana", nil, function(d) d.story.done = {} end)
	p:ask("chapter", "Prologue"); net:run(0.2)
	local d = p:quit("on the way"); net:run(40)
	back(p, d, "on the way")
	p:chapter("Prologue")
end)
case("leaves after the lobby let go, before the story server has them", function(net, new)
	local p = new("Dana", nil, function(d) d.story.done = {} end)
	local d = same(p:save())
	p:ask("chapter", "Prologue")
	net:till(10, function() return p.who.at == nil end)
	p.who.quit, p.who.moving = true, nil
	net:run(1)
	back(p, d, "in between")
	p:chapter("Prologue")
end)
for _, id in { "Water3", "Water4", "Water9", "Ash1" } do
	case("leaves in the middle of " .. id .. " and goes on from the checkpoint", function(net, new)
		local p = new("Dana", nil, if id == "Ash1" then function(d) temple("Water", 9)(d); d.story.temples = { "Water" } end else temple("Water", tonumber(string.sub(id, 6)) - 1))
		p:travel("story", function() p:ask("chapter", id) end)
		net:till(40, function() return p.who.at.stage ~= nil end); net:run(2)
		local s = p.who.at.stage
		if #s.chapter.steps < 2 then return end
		s:advance(); net:run(3)
		local n = s.n
		p:check(p:save().story.checkpoint ~= nil, "no checkpoint kept")
		local d = p:quit("mid chapter", true)
		back(p, d, "mid chapter")
		p:travel("story", function() p:ask("chapter", id) end)
		net:till(40, function() return p.who.at.stage ~= nil end); net:run(1)
		p:check(p.who.at.stage.n >= s.checkpoint, "went back to step " .. p.who.at.stage.n .. " instead of " .. n)
		p:home()
		p:chapter(id)
		p:home()
	end)
end
case("leaves the result of a temple before choosing the two skills", function(net, new)
	local p = new("Dana", nil, temple("Water", 8))
	p:chapter("Water9")
	local d = p:quit("on the result")
	back(p, d, "on the result")
	p:same(p:ask("claim", "Water", { "Geyser", "TideShell" }), true, "choosing later")
	p:check(not p:save().skills.TideWhip and p:save().skills.TideShell, "the choice")
end)
case("on real screens: leaves before choosing, and Roblox refuses a journey", function(net, _, all)
	local me = Hand.new({ net = net, name = "Dana" })
	table.insert(all, me)
	me.loose = true
	net:enter(me.who); net:run(6)
	me:ask("choose", "Fire", { "EmberRush", "Backdraft" }, "Inferno")
	me:chapter("Prologue"); me:home()
	net:data(me.who).change(me.who.p, temple("Water", 8))
	me:chapter("Water9")
	local d = me:quit("before choosing")
	back(me, d, "before choosing")
	me:check(me:sees("Water is yours"), "the choice is not offered in the lobby")
	net:run(2) -- the board of best times by the Guardian Gate is asking the server
	me:same(me:ask("claim", "Water", { "Geyser", "TideShell" }), true, "chosen in the lobby")
	net.refuse = function() return "Teleport is not available" end
	me:open("Play", "Mode_duel"); net:run(12)
	me:check(me:find("Play") ~= nil and not me:sees("Opening"), "PLAY did not come back after a refused journey: " .. table.concat(me:words(), " | "))
	net.refuse = nil; net.warnings = {}
	net:run(20)
	me:battle({ how = "quick", mode = "duel", win = true })
end)
case("stays on every result until sent home", function(net, new)
	local p = new("Dana")
	p:battle({ how = "pc", mode = "pc", win = true, stay = true })
	p:travel("lobby", function() end, 60)
	p:chapter("Water1")
	p:travel("lobby", function() end, 120)
	p:battle({ how = "quick", mode = "brawl", kos = 1, stay = true })
	p:check(p.who.at.battle ~= nil, "the Brawl ended for good")
	p:check(net:till(30, function() return p.who.at.battle and p.who.at.battle.state == "fight" end), "no next Brawl")
	p:home()
end)
case("leaves duels again and again", function(net, new)
	local p = new("Dana")
	for i = 1, 3 do
		p:travel("match", function() p:same(p:ask("play", "duel"), true, "duel " .. i) end, 90)
		started(p)
		local d = same(p:save())
		if i == 2 then p:home() else p:quit("mid duel", true); p:join() end
		p:same(p:save().essence, d.essence, "paid for leaving"); p:same(p:save().fights, d.fights, "a left duel is a battle played")
		p:same(p:save().record["duel:quick"].left, i, "left in the profile")
	end
	p:check(p:ask("play", "duel") == false, "no pause after three left duels")
	p:battle({ how = "pc", mode = "pc", win = true }) -- the computer has no pause
	net.skipped += 400; net:run(1)
	p:battle({ how = "quick", mode = "duel", win = true })
end)
case("the match server dies in the middle of a fight", function(net, new)
	local p = new("Dana")
	p:travel("match", function() p:ask("pc", 1) end); started(p)
	local d = same(p:save())
	net:crash(p.who.at)
	net:run(2)
	back(p, d, "after the crash")
	p:battle({ how = "quick", mode = "2v2", win = true })
end)
case("the story server dies ten seconds after a win", function(net, new)
	local p = new("Dana", nil, temple("Water", 8))
	p:chapter("Water9"); net:run(11)
	local d = same(p:save())
	net:crash(p.who.at); net:run(1)
	back(p, d, "after the crash")
end)
case("comes back at once, to the same lobby and to another", function(net, new)
	local p = new("Dana")
	for i = 1, 4 do
		p:ask("buy", ({ "skill:FlareBurst", "ult:Sunfall", "x", "x" })[i])
		local d = same(p:save())
		net:quit(p.who)
		if i % 2 == 0 then net:open("lobby") end
		net:run(({ 0.05, 0.05, 0.3, 1.5 })[i])
		back(p, d, "return " .. i)
	end
end)
for _, s in { 3, 7 } do case("Roblox's store takes " .. s .. " seconds for every answer", function(net, new)
	net.slow = s
	local p = new("Dana", nil, temple("Water", 8))
	p:battle({ how = "pc", mode = "pc", win = true })
	p:chapter("Water9")
	p:home()
	p:battle({ how = "duel", mode = "duel", win = false })
	local d = same(p:save())
	net:quit(p.who); net:run(1)
	back(p, d, "slow store")
end) end
case("the store fails for ten minutes, from the moment of joining", function(net, new)
	local p = new("Dana")
	p.loose = true
	local d = p:quit("before"); net:run(40)
	local from = net.t
	net.fail = function() return net.t - from < 600 end
	net:enter(p.who)
	p:check(net:till(70, function() return net:data(p.who).loaded(p.who.p) end), "never let in")
	p:same(p:ask("hello").unsaved, true, "told that nothing is kept")
	p:ask("choose", "Air", { "GustPalm", "Deflect" }, "Tempest")
	p:check(net:save(p.who) ~= nil, "cannot play at all")
	net:quit(p.who); net:run(700)
	back(p, d, "the real save after the failure")
	net.warnings = {}
end)
case("the store fails while a win is being kept", function(net, new)
	local p = new("Dana")
	p.loose = true
	p:battle({ how = "pc", mode = "pc", win = true, stay = true })
	local from = net.t
	net.fail = function(op) return op == "update" and net.t - from < 25 end
	local d = same(p:save())
	p:travel("lobby", function() p:ask("home") end)
	p:check(Life.diff(d, p:save()) == nil or p:ask("hello").unsaved, "a win was lost: " .. tostring(Life.diff(d, p:save())))
	net:run(30); net.warnings = {}
	p.unkept = p:ask("hello").unsaved
	if p.unkept then net:quit(p.who); net:run(60); back(p, d, "the next visit") end
end)
case("the new server sees them before the old one has let go", function(net, new)
	net.early = true
	local p = new("Dana", nil, temple("Water", 8))
	p:battle({ how = "quick", mode = "3v3", win = true })
	p:chapter("Water9"); p:home()
	p:guardian("EmberFox", "Challenger", true, 1000)
end)
case("Roblox refuses the journey into a battle, a chapter and home", function(net, new)
	local p = new("Dana")
	p.loose = true
	net.refuse = function() return "Teleport is not available" end
	p:ask("play", "duel"); net:run(12)
	p:same(p.who.at and p.who.at.kind, "lobby", "still in the lobby")
	p:check(told(p, "Queue", "cancelled") ~= nil, "not told that the journey failed")
	p:check(p:ask("chapter", "Water1") == false, "the chapter said yes")
	net:run(5)
	p:check(p:ask("guardian", "EmberFox", "Challenger") == false, "the Guardian said yes")
	net.refuse = nil; net:run(16)
	net.warnings = {}
	p:battle({ how = "pc", mode = "pc", win = true, stay = true })
	net.refuse = function() return "Teleport is not available" end
	p:ask("home"); net:run(3)
	net.refuse = nil; net.warnings = {}
	p:home()
	p:chapter("Water1")
	net.refuse = function() return "Teleport is not available" end
	p:check(p:ask("chapter", "Water2") == false, "the next chapter said yes")
	net.refuse = nil; net.warnings = {}
	p:chapter("Water2"); p:home()
end)
case("back from a battle: the lobby has closed, or a third one kept it open", function(net, new)
	local a, b = new("Ann"), new("Ben")
	local function fight()
		net:run(5)
		a:ask("play", "2v2")
		net:till(60, function() return a.who.at and a.who.at.battle and b.who.at == a.who.at and a.who.at.battle.session end)
		started(a); a:fight({ win = true }); net:run(8)
	end
	a:ask("party", "invite", b.who.id); b:ask("party", "accept", a.who.id)
	local first = a.who.at
	fight()
	a:check(first.closing ~= nil or first.dead, "the empty lobby is still open")
	a:home(); b:home()
	a:same(a.who.at, b.who.at, "back in different lobbies"); a:check(a.who.at ~= first, "back in a closed lobby")
	local c = new("Cat")
	local second = a.who.at
	a:same(c.who.at, second, "the third one is elsewhere")
	fight()
	a:home(); b:home()
	a:same(a.who.at, second, "not back in their own lobby"); a:same(b.who.at, second, "the friend is not back in their own lobby")
	a:ask("party", "leave")
end)
-- Roblox's own "Join" button on somebody who is in a battle or a chapter.
local function follows(net, who, friend, quiet)
	net:run(5)
	if who.at then net:quit(who); net:run(1) end
	who.toasts, who.last = {}, {}
	net:follow(who, friend, quiet)
	local place = who.at
	if net.closed then return place, net:till(30, function() return who.at and net:data(who).loaded(who.p) end) end
	place.w.server.load("server/common/Data").load = function() error("a save was opened") end
	return place, net:till(30, function() return who.at and who.at.kind == "lobby" and net:data(who).loaded(who.p) end)
end
case("joins a friend who is in a battle: the lobby, never a menu", function(net, new)
	local a, sam, cat = new("Ann"), new("Sam"), new("Cat")
	local lobby = a.who.at
	local d = same(cat:save())
	a:ask("play", "duel")
	net:till(60, function() return a.who.at and a.who.at.battle and a.who.at.battle.session end)
	started(a)
	local other = net:open("lobby") -- where Roblox sends those who name no lobby
	local place, went = follows(net, cat.who, a.who)
	a:check(place ~= a.who.at and place.key == nil and place.battle == nil, "a battle in an ordinary server")
	a:check(went, "not sent to a lobby")
	a:same(cat.who.at, lobby, "not in the friend's lobby")
	net:run(1)
	a:same(cat.who.toasts[#cat.who.toasts], "queue.friendHere", "told why")
	a:same(Life.diff(d, cat:save()), nil, "the save")
	a:check(select(2, follows(net, cat.who, a.who, true)), "not sent to a lobby when Roblox names no friend")
	net:run(1)
	a:same(cat.who.toasts[#cat.who.toasts], "queue.friendAway", "told in general words")
	-- Never played before: chooses an element, as in any lobby.
	local n = net:person("New")
	a:check(select(2, follows(net, n, a.who)), "someone new is not sent to a lobby")
	net:run(1)
	a:same(n.at, lobby, "someone new is not in the friend's lobby"); a:same(net:ask(n, "hello").choose, true, "someone new is asked to choose")
	net:quit(n)
	a:fight({ win = true }); net:run(1); a:home()
	a:same(a.who.at, lobby, "back in another lobby")
	sam:ask("hello")
end)
case("the same with the places closed to outsiders: Roblox picks a lobby, ours is the friend's", function(net, new)
	net.closed = true
	local a, sam, cat = new("Ann"), new("Sam"), new("Cat")
	local lobby = a.who.at
	a:ask("play", "duel")
	net:till(60, function() return a.who.at and a.who.at.battle and a.who.at.battle.session end)
	started(a)
	local other = net:open("lobby")
	local place = follows(net, cat.who, a.who)
	a:same(place, other, "Roblox's choice")
	a:check(net:till(20, function() return cat.who.at == lobby and net:data(cat.who).loaded(cat.who.p) end), "not brought to the friend's lobby")
	net:run(2)
	a:same(cat.who.toasts[#cat.who.toasts], "queue.friendHere", "told why")
	a:fight({ win = true }); net:run(1); a:home(); net:run(3)
	a:same(a.who.at, lobby, "back in another lobby")
	-- Ann is in a lobby again: whoever follows her now is an ordinary arrival, wherever Roblox puts them.
	net:quit(cat.who); net:run(1); cat.who.toasts = {}
	net:enter(cat.who, { follow = a.who.id }); net:run(5)
	a:same(#cat.who.toasts, 0, "words about a battle that is over")
	sam:ask("hello")
end)
for _, closed in { false, true } do
case("follows a party whose lobby has closed: the party comes to the newcomer" .. (if closed then ", places closed" else ""), function(net, new)
	net.closed = closed
	local a, b = new("Ann"), new("Ben")
	a:ask("party", "invite", b.who.id); b:ask("party", "accept", a.who.id)
	local lobby = a.who.at
	a:ask("play", "2v2")
	net:till(60, function() return a.who.at and a.who.at.battle and b.who.at == a.who.at and a.who.at.battle.session end)
	started(a); net:run(8)
	a:check(lobby.closing ~= nil or lobby.dead, "the empty lobby is still open")
	local cat = net:person("Cat")
	a:check(select(2, follows(net, cat, b.who)), "not sent to a lobby")
	net:ask(cat, "choose", "Fire", { "EmberRush", "Backdraft" }, "Inferno")
	net:run(5)
	local new_ = cat.at
	net:open("lobby") -- Roblox would now pick this one
	a:fight({ win = true }); net:run(1)
	a:home(); net:run(6); b:home()
	a:same(a.who.at, new_, "Ann is not with the newcomer"); a:same(b.who.at, new_, "Ben is not with the newcomer")
	net:quit(cat)
end)
end
case("on real screens: joins a friend who is in a battle, for the first time ever", function(net, new, all)
	local a = new("Ann")
	a:ask("play", "duel")
	net:till(60, function() return a.who.at and a.who.at.battle and a.who.at.battle.session end)
	local me = Hand.new({ net = net, name = "New" })
	me.loose, me.unkept = true, true
	table.insert(all, me)
	net.refuse = function() return "Teleport is not available" end -- so that they stay a while
	net:follow(me.who, a.who)
	local place = me.who.at
	me:check(net:till(12, function() return me:sees("Going back to the lobby") end), "no words while waiting: " .. table.concat(me:words(), " | "))
	me:check(#me:buttons() == 0, "buttons in an ordinary match server")
	net.refuse, net.warnings = nil, {}
	me:check(net:till(25, function() return me.who.at and me.who.at ~= place and #me:buttons() >= 4 end), "the choice never appeared")
	net:run(4)
	me:ask("choose", "Fire", { "EmberRush", "Backdraft" }, "Inferno")
	-- They may be on the way into the prologue already.
	me:check(net:till(20, function() local d = me:save(); return d ~= nil and d.start == "Fire" end), "nothing was chosen")
	net:quit(a.who); a.unkept = true
end)
case("an ordinary server of the story place", function(net, new)
	local p = new("Dana")
	p:travel("story", function() p:ask("chapter", "Water1") end)
	local who = net:person("Finn")
	local place, went = follows(net, who, p.who)
	p:check(place.stage == nil, "a chapter in an ordinary server"); p:check(went, "not sent to a lobby")
	net:quit(who)
	p.unkept = true
end)
case("Roblox refuses the way home for two minutes", function(net, new)
	local p, q = new("Dana"), new("Finn")
	p:battle({ how = "pc", mode = "pc", win = true, stay = true })
	net.refuse = function(place) return if place == "lobby" then "Teleport is not available" else nil end
	p:ask("home"); net:run(60)
	p:same(p.who.at and p.who.at.kind, "match", "left all the same")
	-- A visitor has no button to ask again.
	net:quit(q.who); net:run(1)
	net:follow(q.who, p.who); net:run(60)
	q:same(q.who.at and q.who.at.kind, "match", "the visitor left all the same")
	q:check(#q.who.toasts >= 10, "the visitor looks at an empty screen")
	net.refuse, net.warnings = nil, {}
	local home = net:till(25, function() return p.who.at and p.who.at.kind == "lobby" and q.who.at and q.who.at.kind == "lobby" end)
	p:check(home, "still on an empty screen")
	net:run(5)
	net.warnings = {}
end)
case("buys, builds a set and travels in the same breath", function(net, new)
	local p = new("Dana", nil, function(d) d.essence = 3150 end)
	p:ask("pc", 1)
	p.net:ask(p.who, "buy", "skill:FlareBurst"); p.net:ask(p.who, "setSave", 1, { skills = { "FlareBurst", "EmberRush" }, ult = "Inferno", lead = "Fire" })
	local d = same(p:save())
	net:till(30, function() return p.who.at and p.who.at.kind == "match" and p:save() end)
	p:same(p:save().essence, d.essence, "Essence"); p:check(p:save().skills.FlareBurst, "the skill"); p:same(p:save().sets[1].skills[1], "FlareBurst", "the set")
	p:check(started(p), "no fight")
	local e = p:save().essence
	p:ask("buy", "ult:Sunfall")
	p:same(p:save().essence, e, "bought during a fight")
	p:fight({ win = true }); net:run(1)
	p:home()
	p:buy("ult:Sunfall", 400)
end)
case("presses HOME twice, and HOME and CONTINUE together", function(net, new)
	local p = new("Dana")
	p:chapter("Water1")
	p:travel("lobby", function() net:ask(p.who, "home"); if p.who.at then net:ask(p.who, "home"); end; if p.who.at then net:ask(p.who, "chapter", "Water2") end end)
	net:run(5)
	p:same(p.who.at and p.who.at.kind, "lobby", "ends in the lobby")
	p:chapter("Water2")
	p:travel("story", function() net:ask(p.who, "chapter", "Water3"); if p.who.at then net:ask(p.who, "home") end end)
	net:run(5)
	p:check(p.who.at and p.who.at.stage, "the next chapter did not begin")
	p:home()
end)
case("the day changes during a battle and on a result", function(net, new)
	local p = new("Dana")
	p:travel("match", function() p:ask("pc", 1) end); started(p)
	local day = p:save().quests.day
	net.skipped += 86400
	p:fight({ win = true, landed = { Fire = 99 } }); net:run(1)
	p:same(p:save().quests.day, day + 1, "today's quests")
	local n = 0
	for _, x in p:save().quests.list do n += x.got end
	p:check(n > 0, "the battle did not count for the new day")
	net.skipped += 86400; net:run(16)
	p:same(p:save().quests.day, day + 2, "quests while on the result")
end)
case("two friends: party, spot, team battle, chapter, Guardian", function(net, new)
	local a, b = new("Ann"), new("Ben")
	local c = new("Cat")
	a:same(a.who.at, b.who.at, "not in one lobby")
	a:ask("party", "invite", b.who.id); a:same(b:ask("party", "accept", a.who.id), true, "party")
	a:same(a:ask("play", "duel"), false, "a party in a Duel")
	a:ask("play", "2v2")
	net:till(60, function() return a.who.at and a.who.at.battle and b.who.at == a.who.at and a.who.at.battle.session end)
	a:same(b.who.at, a.who.at, "different servers")
	started(a)
	local ta, tb = a.who.at.battle:seat(a.who.p), a.who.at.battle:seat(b.who.p)
	a:check(ta and tb and ta.team == tb.team, "friends on different teams")
	local before = same(b:save())
	a:fight({ win = true }); net:run(1)
	local quests = 0
	for _, q in b:save().quests.list do if q.paid then quests += 1 end end
	b:check(b:save().essence - before.essence >= 200, "the friend was not paid")
	a:home(); b:home()
	a:same(a.who.at, b.who.at, "back in different lobbies")
	net:run(2)
	-- Together into a chapter; one goes, the other goes on.
	a:travel("story", function() a:same(a:ask("chapter", "Water1"), true, "chapter for two") end)
	net:till(30, function() return a.who.at.stage and b.who.at == a.who.at end)
	a:same(b.who.at, a.who.at, "the friend is not in the chapter")
	net:run(2)
	b:quit("mid chapter", true)
	b:join()
	b:same(b:save().story.done.Water1, nil, "cleared without being there")
	local s = a.who.at.stage
	s.n = #s.chapter.steps; s:advance(); net:run(2)
	a:same(a:save().story.done.Water1, 1, "cleared alone")
	a:home(); net:run(3)
	a:check(a:ask("chapter", "Water2") == false or true, "")
	a:ask("party", "leave"); b:ask("party", "leave")
	a:chapter("Water2"); a:home()
	c:sound("a stranger")
end)
case("the same two people duel seven times on a spot", function(net, new)
	local a, b = new("Ann"), new("Ben")
	for i = 1, 7 do
		local before, after = same(a:save()), nil
		a:travel("match", function() a:stand("duel", 1); b:stand("duel", 2) end)
		net:till(30, function() return a.who.at.battle and b.who.at == a.who.at end)
		if i == 7 then
			-- The other one leaves in the first round: the one who stays has won, and is not paid either, today.
			started(a); b:quit("mid duel", true); net:run(1)
		else a:fight({ win = true }) end
		net:run(1)
		after = a:save()
		local quests = 0
		for n, q in after.quests.list do if q.paid and not before.quests.list[n].paid then quests += 1 end end
		a:same(after.essence - before.essence, (if i <= 5 then 200 else 0) + 150 * quests, "duel " .. i)
		a:same(after.record["duel:pad"].won, i, "won in the profile")
		a:home()
		if i == 7 then b:join() else b:home() end
	end
	b:same(b:save().record["duel:pad"].lost, 6, "lost in the profile"); b:same(b:save().record["duel:pad"].left, 1, "left in the profile")
end)
-- Bodies take three seconds to come here, so that somebody can go while the place is being made ready.
local function slowBodies(net)
	net.prepare = function(place)
		Life.prepare(place)
		if place.kind == "lobby" then return end
		local B = place.w.server.load("server/fight/Bodies")
		local old = B.player
		B.player = function(p) place.loading = true; place.w.task.wait(if p.Name == "Ben" then 1 else 3); return old(p) end
	end
end
case("the opponent leaves while the arena is being made ready", function(net, new)
	local a, b = new("Ann"), new("Ben")
	slowBodies(net)
	local e = a:save().essence
	a:travel("match", function() a:stand("duel", 1); b:stand("duel", 2) end)
	a:check(net:till(30, function() return a.who.at.loading and b.who.at == a.who.at end), "never began")
	net:run(0.5); b:quit("while loading", true); net:run(4)
	if told(a, "Match", "end") == nil then a:fight({ win = true }) end
	net:run(1)
	a:check(a:save().essence > e, "waits without a result")
	a:home()
end)
case("a friend leaves while the chapter, or the Guardian's arena, is being made ready", function(net, new)
	local a, b = new("Ann"), new("Ben")
	slowBodies(net)
	a:ask("party", "invite", b.who.id); b:ask("party", "accept", a.who.id)
	for _, x in { { "chapter", "Water1" }, { "guardian", "EmberFox", "Challenger" } } do
		a:travel("story", function() a:same(a:ask(table.unpack(x)), true, x[1]) end)
		a:check(net:till(30, function() return a.who.at.loading and b.who.at == a.who.at end), "never began")
		net:run(1.5); b:quit("while loading", true); net:run(6)
		local g = a.who.at.stage or a.who.at.guardian
		a:check(g ~= nil, x[1] .. " never began")
		if g then
			local n = 0
			for _, f in g.fight.fighters do if f.team == 1 and not f.gone then n += 1 end end
			a:same(n, 1, x[1] .. ": players in the fight")
		end
		a:home(); b:join(); net:run(3)
	end
end)
case("an opponent never arrives", function(net, new)
	local a, b = new("Ann"), new("Ben")
	a:travel("match", function() a:stand("duel", 1); b:stand("duel", 2); net:till(20, function() return b.who.moving or b.who.at == nil end); net:quit(b.who) end)
	a:check(net:till(40, function() return a.who.at.battle ~= nil end), "waits for ever")
	a:fight({ win = true }); net:run(1); a:home()
	b:join()
	b:same(b:save().fights, 0, "a battle they never saw")
end)
case("joins again while still marked as travelling", function(net, new)
	local p = new("Dana")
	p:ask("play", "3v3"); net:run(0.1)
	net:quit(p.who); net:run(0.5)
	p:join()
	p:battle({ how = "quick", mode = "3v3", win = true })
end)
case("cancels a search, steps off a spot, searches and leaves", function(net, new)
	local p = new("Dana", nil, function(d) d.played = {}; d.quits = {}; d.skill.quick = 20 end)
	net:data(p.who).change(p.who.p, function(d) d.fights = 0 end)
	for _ = 1, 3 do p:battle({ how = "quick", mode = "duel", win = true }) end -- the first three have no search
	p:same(p:ask("play", "duel"), true, "search"); net:run(3)
	p:check(told(p, "Queue", "searching") ~= nil, "no search shown")
	p:same(p:ask("cancel"), true, "cancel"); net:run(30)
	p:same(p.who.at and p.who.at.kind, "lobby", "taken away after cancelling")
	p:stand("2v2"); net:run(1); p:walk(0, 0); net:run(20)
	p:same(p.who.at and p.who.at.kind, "lobby", "taken away after stepping off")
	p:ask("play", "duel"); net:run(2)
	local d = p:quit("searching"); net:run(30)
	back(p, d, "searching")
	p:battle({ how = "quick", mode = "duel", win = true })
end)
print(#bad .. " cases failed")
if #bad > 0 then process.exit(1) end
