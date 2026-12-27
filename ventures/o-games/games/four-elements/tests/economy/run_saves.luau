--!nocheck
-- Nothing earned is ever lost or counted twice: the real save code on several pretend servers.
local C = require("../lib/check")
local W = require("./roblox")
local Profile = require("../../src/shared/economy/Profile")
math.randomseed(7)

local ID = 501
local key = "p_" .. ID
local function stored(id) local s = W.stores.player_v3 and W.stores.player_v3["p_" .. (id or ID)]; return s and s.Data end
local function reset() W.stores.player_v3, W.stores.progress_v1, W.fail = {}, {}, nil; table.clear(W.warnings) end
local function earn(sv, p, n) sv.Data.change(p, function(d) d.essence += n end) end
local function result(o) local r = { mode = "duel", source = "quick", won = false, left = false, seconds = 100, rivals = {}, friend = false, kos = 0, hitMinutes = 0, stats = {}, landed = {}, setsLanded = 0, used = {} }; for k, v in o or {} do r[k] = v end; return r end
-- A server with nobody on it, ready to use
local n = 0
local function open() n += 1; return W.server("S" .. n) end
local OLD = { v = 1, level = 13, xp = 5, start = "Air", elements = { "Air", "Fire" }, skills = { GustPalm = true, Cyclone = true, EmberRush = true, FlareBurst = true, Crescent = true }, loadout = { Air = { "GustPalm", "Cyclone" }, Fire = { "EmberRush" } } }

do -- a new player
	reset()
	local a = open()
	local p = a.join(ID); W.run(5)
	C.that("a new player is asked for an element", a.Data.loaded(p) and a.Data.safe(p) and a.ask(p, "hello").choose)
	local v = a.ask(p, "choose", "Water", { "Geyser", "TideShell" }, "Abyss")
	C.that("and gets it, with three quests", v.data.start == "Water" and v.data.skills.TideShell and #v.data.quests.list == 3 and v.data.botLevel == 1)
	C.that("choosing twice changes nothing", a.ask(p, "choose", "Fire").data.start == "Water")
	local paid = a.Data.finish(p, result({ won = true }))
	C.that("a won match pays 200 and counts", paid.essence >= 200 and a.Data.get(p).fights == 1 and a.sent[p].data.essence == a.Data.get(p).essence)
	a.Data.finish(p, result({ mode = "pc", botLevel = 0 }))
	C.that("each match is reported once, the still dummy is not", #a.log == 1 and a.log[1].name == "match" and a.log[1].save == a.Data.get(p))
	W.run(12)
	C.that("written within seconds, without leaving", stored().essence == a.Data.get(p).essence and stored().fights == 1)
	C.that("hidden fields are not sent", a.sent[p].data.skill == nil and a.sent[p].data.receipts == nil and a.sent[p].data.rivals == nil)
	-- Buying
	local before = a.Data.get(p).essence
	a.ask(p, "buy", "skill:TideWhip"); a.ask(p, "buy", "skill:TideWhip")
	C.that("pressing buy twice charges once", a.Data.get(p).essence == before - 150 and a.Data.get(p).skills.TideWhip)
	a.fighting[p] = true
	earn(a, p, 5000); a.ask(p, "buy", "slot:2")
	C.that("nothing is bought during a fight", a.Data.get(p).slots == 1)
	a.fighting[p] = false
	local set = { skills = { "TideWhip", "Geyser" }, ult = "Abyss", lead = "Water", name = "\255bad" }
	a.ask(p, "setSave", 1, set)
	C.that("a made-up set name is refused", a.Data.get(p).sets[1].name == "")
	set.name = "Storm"; a.ask(p, "setSave", 1, set)
	C.that("a name from the list is kept", a.Data.get(p).sets[1].name == "Storm")
	-- Mistakes in other code
	local e, f = a.Data.get(p).essence, a.Data.get(p).fights
	local ok1 = pcall(a.Data.change, p, function(d) d.essence -= 100; d.fights += 1; error("half way") end)
	local ok2 = pcall(a.Data.change, p, function(d) d.essence = 0 / 0 end)
	local ok3 = pcall(a.Data.change, p, function(d) d.looks.worn = { "a", x = "b" } end)
	local ok4 = pcall(a.Data.change, p, function(d) d.learned.x = function() end end)
	C.that("a change that fails or cannot be stored is undone whole", not (ok1 or ok2 or ok3 or ok4) and a.Data.get(p).essence == e and a.Data.get(p).fights == f and Profile.unstorable(a.Data.get(p)) == nil and #a.Data.get(p).looks.worn == 0)
	local quests = W.copy(a.Data.get(p).quests)
	a.leave(p); W.run(5)
	local p2 = a.join(ID); W.run(5)
	local same = true
	for i, q in quests.list do local x = a.Data.get(p2).quests.list[i]; if x.id ~= q.id or x.got ~= q.got then same = false end end
	C.that("rejoining keeps the same quests", same and a.Data.get(p2).essence == e)
	-- Midnight, while online
	W.run(86400 - (W.epoch + W.t) % 86400 - 30)
	local day = a.Data.get(p2).quests.day
	W.run(60)
	C.that("new quests arrive at 00:00 UTC while playing", a.Data.get(p2).quests.day == day + 1 and a.sent[p2].data.quests.day == day + 1)
	a.leave(p2); W.run(5)
end

do -- saves from the private test game
	reset()
	W.stores.progress_v1[key] = W.copy(OLD)
	local a = open()
	W.fail = function(_, store) return store == "progress_v1" and "before" end
	local p = a.join(ID); W.run(20)
	C.that("old save unreachable: playable, marked as not kept", a.Data.loaded(p) and not a.Data.safe(p) and a.Data.view(p).unsaved)
	a.ask(p, "choose", "Fire"); a.Data.finish(p, result({ won = true })); W.run(15)
	a.leave(p); W.run(10)
	C.that("and nothing is written over it", stored().v == nil and W.stores.progress_v1[key].level == 13)
	W.fail = nil
	p = a.join(ID); W.run(10)
	local d = a.Data.get(p)
	C.that("the next visit carries it over", d and a.Data.safe(p) and d.start == "Air" and d.skills.Crescent and d.essence == 13 * 300 + 1500, d and d.essence)
	a.leave(p); W.run(10)
	C.that("the old save itself is left alone", W.stores.progress_v1[key].level == 13 and W.stores.progress_v1[key].v == 1)
	local b = open()
	p = b.join(ID); W.run(10)
	C.that("it is carried over only once", b.Data.get(p).essence == 13 * 300 + 1500)
	b.leave(p); W.run(5)
	-- Damaged
	reset()
	W.stores.progress_v1[key] = { v = 1, level = "x" }
	p = b.join(ID); W.run(10)
	C.that("an old save that makes no sense: playable, not kept, not overwritten", b.Data.loaded(p) and not b.Data.safe(p) and W.stores.progress_v1[key].level == "x")
	b.leave(p); W.run(5)
	reset()
	p = b.join(ID); W.run(5); b.ask(p, "choose", "Fire"); b.leave(p); W.run(5)
	W.stores.player_v3[key].Data = { v = 2, elements = 5 }
	p = b.join(ID); W.run(5)
	C.that("the same for a damaged new save", b.Data.loaded(p) and not b.Data.safe(p))
	b.leave(p); W.run(5)
	C.that("which stays as it was for repair", stored().elements == 5)
end

do -- between servers
	reset()
	local a, b = open(), open()
	local p = a.join(ID); W.run(5); a.ask(p, "choose", "Earth"); W.run(12)
	-- Travel: the new server opens the save while the old one still holds it
	local lost = 0
	local total = a.Data.get(p).essence
	local from, to = a, b
	for i = 1, 40 do
		earn(from, p, i); total += i -- never saved by hand
		local early = (i % 4) * 0.7 -- the player reaches the new server this long before the old one notices
		local q
		if early > 0 then q = to.join(ID); W.run(early); from.leave(p) else from.leave(p); q = to.join(ID) end
		W.run(30)
		if not to.Data.get(q) or to.Data.get(q).essence ~= total or not to.Data.safe(q) then lost += 1 end
		p, from, to = q, to, from
	end
	C.that("40 trips between places lose nothing", lost == 0 and total > 0, lost)
	-- The old server keeps the player: it is told, and its later changes do not count
	local q = to.join(ID); W.run(60)
	C.that("two servers never both own a save", to.Data.safe(q) and not from.Data.safe(p) and from.sent[p].unsaved)
	earn(from, p, 100000); from.Data.save(p); earn(to, q, 1); total += 1
	from.leave(p); W.run(20); to.leave(q); W.run(20)
	C.that("what happens on the losing server is not kept", stored().essence == total, stored().essence - total)
	-- Crash
	local c = open()
	p = c.join(ID); W.run(5)
	c.Data.finish(p, result({ won = true })); W.run(11)
	total = c.Data.get(p).essence
	c.crash()
	local d = open()
	q = d.join(ID); W.run(60)
	C.that("a match survives a server crash 11 seconds later", d.Data.safe(q) and d.Data.get(q).essence == total)
	-- Shutdown
	earn(d, q, 77); d.close(); W.run(10)
	C.that("a server that closes saves everyone", stored().essence == total + 77)
end

do -- leaving while the save is still being opened, and coming straight back to the same server
	reset()
	local a = open()
	local p = a.join(ID); W.run(5); a.ask(p, "choose", "Air"); earn(a, p, 900); a.leave(p); W.run(10)
	local usual, bad = W.latency, {}
	W.latency = 2
	for i = 0, 12 do
		local early = a.join(ID); W.run(i / 2 + 0.1); a.leave(early); W.run(0.3)
		p = a.join(ID); W.run(40)
		if not a.Data.safe(p) or not a.Data.get(p) or a.Data.get(p).essence ~= 900 then table.insert(bad, i / 2) end
		a.leave(p); W.run(20)
	end
	W.latency = usual
	C.that("leaving while loading and coming straight back: the save opens", #bad == 0, table.concat(bad, " "))
end

do -- the store is down
	reset()
	local a = open()
	local p = a.join(ID); W.run(5); a.ask(p, "choose", "Air"); earn(a, p, 900); a.leave(p); W.run(10)
	W.fail = function() return "before" end
	p = a.join(ID); W.run(80)
	C.that("no answer for 50 seconds: the player gets in, not kept", a.Data.loaded(p) and not a.Data.safe(p))
	a.ask(p, "choose", "Fire"); earn(a, p, 5); W.fail = nil; W.run(30); a.leave(p); W.run(30)
	C.that("the real save is untouched", stored().start == "Air" and stored().essence == 900)
	p = a.join(ID); W.run(60)
	C.that("and is back next time", a.Data.safe(p) and a.Data.get(p).essence == 900)
	earn(a, p, 50)
	W.fail = function() return "before" end
	a.leave(p); W.run(45); W.fail = nil; W.run(60)
	C.that("leaving during an outage saves once it ends", stored().essence == 950)
end

do -- everything at once: a flaky store, crashes, and fast rejoining, for many visits
	local wrong, visits, kept = {}, 0, 0
	for user = 1, 25 do
		reset()
		W.fail = function() local r = math.random(); return if r < 0.08 then "before" elseif r < 0.16 then "after" else nil end
		local servers = { open(), open() }
		-- essence = 1 for each thing earned; `sure` = all that must be there, `most` = all that ever happened
		local sure, most, started = 0, 0, false
		for _ = 1, 14 do
			local i = math.random(#servers)
			local sv = servers[i]
			local p = sv.join(user); W.run(75)
			visits += 1
			local d = sv.Data.get(p)
			if sv.Data.safe(p) then
				if not d then
					if started then table.insert(wrong, "save gone"); break end
					sv.ask(p, "choose", "Fire"); d = sv.Data.get(p)
					started = true
				end
				if d.essence < sure or d.essence > most then table.insert(wrong, `user {user}: {d.essence}, not {sure} to {most}`) end
				sure, most = d.essence, d.essence
				kept += 1
				for _ = 1, math.random(6) do earn(sv, p, 1); most += 1; if math.random(2) == 1 then sv.Data.saveSoon(p) end; W.run(math.random() * 9) end
			end
			if math.random(5) == 1 then
				sv.crash(); servers[i] = open() -- what was not yet written may be gone, but never doubled
				if not stored(user) or not stored(user).v then started = false end
				W.run(700)
			else
				if sv.Data.safe(p) then sure = most end
				sv.leave(p)
				W.run(math.random(3) * 0.2 + (if math.random(3) == 1 then 60 else 0))
			end
		end
	end
	C.that("a flaky store, crashes and quick rejoins: nothing lost, nothing doubled", #wrong == 0 and kept > 200, #wrong > 0 and table.concat(wrong, "; ") or `{visits} visits, {kept} kept`)
end
do -- the private test version: free sets that never touch what is owned
	reset(); W.fail = nil
	local SET = { skills = { "Crescent", "Quake", "Geyser" }, ult = "Tempest", lead = "Air" }
	W.game = 777 -- any other experience
	local a = open()
	local p = a.join(ID); W.run(5)
	a.ask(p, "choose", "Fire")
	local v = a.ask(p, "test", true)
	a.ask(p, "testSave", 1, SET)
	C.that("another experience: refused, and nothing is offered", v.data.tester == nil and a.Data.get(p).tester == nil and #Profile.kit(a.Data.get(p)).sets == 1)
	a.leave(p); W.run(20)
	W.game = 10794475950
	local b = open()
	p = b.join(ID); W.run(5)
	-- The rules on this server are the server's own copy, as in Roblox.
	local Real = b.load("shared/economy/Profile")
	local function own() local d = Profile.copy(b.Data.get(p)); d.tester, d.visit = nil, nil; return d end
	local before = own()
	C.that("the test version: own set until switched on", b.ask(p, "hello").data.tester.on == false and #Real.kit(b.Data.get(p)).sets == 1)
	b.ask(p, "test", true); b.ask(p, "testSave", 1, SET)
	local kit = Real.kit(b.Data.get(p))
	C.that("then two sets of anything go into battle", #kit.sets == 2 and kit.sets[1].ult == "Tempest" and kit.sets[1].skills[2] == "Quake")
	b.ask(p, "testSave", 1, { skills = { "Nonsense" }, ult = "Tempest", lead = "Air" })
	b.ask(p, "testSave", 1, { skills = { "Quake" }, ult = "Nonsense", lead = "Earth" })
	b.ask(p, "testSave", 1, { skills = { "Quake" }, ult = "Tempest", lead = "Fire" })
	C.that("only real skills and ultimates", Real.kit(b.Data.get(p)).sets[1].skills[1] == "Crescent")
	C.that("nothing owned changed", Profile.same(own(), before))
	b.leave(p); W.run(20)
	local c = open()
	p = c.join(ID); W.run(5)
	C.that("the battle server finds the same sets", c.load("shared/economy/Profile").kit(c.Data.get(p)).sets[1].ult == "Tempest")
	c.ask(p, "test", false)
	C.that("switched off: the own set again", #c.load("shared/economy/Profile").kit(c.Data.get(p)).sets == 1)
	c.ask(p, "test", true); c.leave(p); W.run(20)
	W.game = 777
	local d = open()
	p = d.join(ID); W.run(5)
	C.that("the same save elsewhere: own set, nothing shown", #d.load("shared/economy/Profile").kit(d.Data.get(p)).sets == 1 and d.ask(p, "hello").data.tester == nil)
	W.game = nil
end
do -- START OVER, in the private test version only
	reset()
	W.stores.progress_v1[key] = W.copy(OLD)
	W.stores.player_v3.p_777 = nil
	W.game = 10794475950
	local a = open()
	local function kick(p) p.Kick = function(_, why) p.out = why; a.leave(p) end; return p end
	local p, friend = kick(a.join(ID)), a.join(777); W.run(5)
	a.ask(friend, "choose", "Earth"); earn(a, friend, 900)
	earn(a, p, 4000); a.ask(p, "test", true); a.Data.save(p); a.Data.save(friend); W.run(15)
	C.that("before: the old progress and all powers", stored().essence >= 4000 and stored().tester.on and #stored().elements == 2)
	a.fighting[p] = true
	C.that("not during a fight", a.ask(p, "startOver") == false and a.Data.get(p) ~= nil)
	a.fighting[p] = false
	a.ask(p, "startOver")
	C.that("start over sends the player out with a word", type(p.out) == "string" and #p.out > 10)
	local again = a.join(ID); W.run(8)
	local v = a.ask(again, "hello")
	C.that("back at once, they choose their first element", a.Data.safe(again) and v.choose and v.data == nil)
	a.leave(again); W.run(5)
	local b = open()
	local later = b.join(ID); W.run(8)
	C.that("also on another server, without the very old save", b.Data.safe(later) and b.ask(later, "hello").choose)
	local new = b.ask(later, "choose", "Fire")
	C.that("and start with nothing", new.data.essence == 0 and new.data.fights == 0 and #new.data.elements == 1 and not new.data.tester.on and next(new.data.story.done) == nil)
	b.leave(later); W.run(5)
	local c = open()
	local third = c.join(ID); W.run(8)
	C.that("the new save is kept like any other", c.Data.get(third) ~= nil and c.Data.get(third).start == "Fire")
	C.that("nobody else's save is touched", a.Data.get(friend).essence == 900 and stored(777).start == "Earth")
	c.leave(third); a.leave(friend); W.run(5)
	W.game = nil
	local d = open()
	local q = d.join(ID); W.run(8)
	C.that("no such thing in any other game", d.ask(q, "startOver") == false and d.Data.get(q).start == "Fire")
	d.leave(q); W.run(5)
end
W.fail = nil
W.run(200)
C.that("no errors in any server", #W.errors == 0, W.errors[1])
C.done()
