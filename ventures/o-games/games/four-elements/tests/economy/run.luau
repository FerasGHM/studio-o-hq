--!strict
local C = require("../lib/check")
local Profile = require("../../src/shared/economy/Profile")
local Economy = require("../../src/shared/economy/Economy")
local Skills = require("../../src/shared/content/Skills")

local function clean(p: any): boolean return #Profile.problems(p) == 0 end
local function why(p: any): string return table.concat(Profile.problems(p), ", ") end

-- New players
for _, e in Profile.ELEMENTS do
	local p = Profile.new(e) :: any
	C.that("a new " .. e .. " player", clean(p) and #p.sets == 1 and #p.sets[1].skills == 2, why(p))
end
do
	local p = Profile.new("Fire", { "Backdraft", "EmberRush" }, "Sunfall") :: any
	C.that("first choices are kept", clean(p) and p.skills.Backdraft and p.sets[1].ult == "Sunfall")
	C.that("choices outside the offer are refused", Profile.new("Fire", { "CometDrive", "EmberRush" }) == nil and Profile.new("Fire", { "EmberRush", "EmberRush" }) == nil and Profile.new("Fire", nil, "Firebird") == nil and Profile.new("Fire", nil, "Abyss") == nil and Profile.new("Metal") == nil)
end

-- Buying everything a story player buys costs what the plan says
do
	local p = Profile.new("Fire") :: any
	p.fights, p.essence = 30, 200000
	C.that("poor players cannot buy", select(2, Economy.buy(Profile.new("Fire") :: any, "skill:Backdraft", 0)) == "poor")
	local before = p.essence
	local story = { "Water", "Earth", "Air" }
	for i, e in story do
		Economy.award(p, "element:" .. e)
		for _, u in Skills.of("ult", e, "guardian") do Economy.award(p, "ult:" .. u) end
		if i == 1 then Economy.award(p, "slot:2") end
	end
	for _, s in Skills.List do Economy.buy(p, "skill:" .. s.id, 0) end
	for _, u in Skills.Ultimates do Economy.buy(p, "ult:" .. u.id, 0) end
	C.that("a story player's whole game costs 49,050", before - p.essence == 49050, before - p.essence)
	local n = 0
	for _ in p.skills do n += 1 end
	C.that("and is everything", n == 20 and clean(p) and Economy.price(p, "skill:Quake") == nil, why(p))
	C.that("nothing is sold twice", select(2, Economy.buy(p, "skill:Quake", 0)) == "owned")
end

-- Buying instead of playing the story
do
	local p = Profile.new("Air") :: any
	p.essence = 100000
	C.that("second element 3,000 at once", Economy.price(p, "element:Fire") == 3000 and Economy.buy(p, "element:Fire", 7, { "Backdraft", "FlareBurst" }) and p.skills.Backdraft and not p.skills.EmberRush)
	C.that("third element needs 15 fights", select(2, Economy.price(p, "element:Water")) == "fights")
	p.fights = 15
	C.that("third element 6,000", Economy.price(p, "element:Water") == 6000 and Economy.buy(p, "element:Water", 8))
	C.that("fourth needs 30 fights, 10,000", Economy.price(p, "element:Earth") == nil)
	p.fights = 30
	C.that("fourth element 10,000", Economy.price(p, "element:Earth") == 10000)
	Economy.buy(p, "slot:2", 9)
	local e = p.essence
	C.that("the story pays back what was bought", Economy.award(p, "element:Fire") == 3000 and Economy.award(p, "slot:2") == 5000 and p.essence == e + 8000 and Economy.award(p, "slot:2") == 0)
	C.that("skills of an element not owned are refused", select(2, Economy.price(p, "skill:Pillar")) == "element" and not Economy.give(p, "skill:Pillar"))
	C.that("a failed choice costs nothing", (function() local x = p.essence; local ok = Economy.buy(p, "element:Earth", 1, { "Quake", "Pillar" }); return not ok and p.essence == x and #p.elements == 3 end)())
	C.that("the save stays valid", clean(p), why(p))
end

-- Sets
do
	local p = Profile.new("Fire") :: any
	p.essence = 100000
	Economy.buy(p, "element:Water", 0); Economy.buy(p, "skill:Backdraft", 0)
	local mixed = { skills = { "EmberRush", "TideWhip", "Backdraft" }, ult = "Inferno", lead = "Water" }
	C.that("a set can mix elements", Economy.saveSet(p, 1, mixed) and clean(p))
	C.that("bad sets are refused", not Economy.saveSet(p, 1, { skills = { "EmberRush" }, ult = "Inferno", lead = "Water" }) and not Economy.saveSet(p, 1, { skills = { "Quake" }, ult = "Inferno", lead = "Earth" }) and not Economy.saveSet(p, 1, { skills = { "EmberRush", "EmberRush" }, ult = "Inferno", lead = "Fire" }) and not Economy.saveSet(p, 1, { skills = { "EmberRush" }, ult = "Abyss", lead = "Fire" }) and not Economy.saveSet(p, 1, { skills = {}, ult = "Inferno", lead = "Fire" }))
	C.that("no second set without the slot", not Economy.saveSet(p, 2, mixed))
	Economy.give(p, "slot:2")
	C.that("second set with it", Economy.saveSet(p, 2, mixed) and #Profile.kit(p).sets == 2 and clean(p))
end

-- Pay
do
	local p = Profile.new("Fire") :: any
	local function pay(change: any, opts: any?): number
		local r: any = { mode = "duel", source = "quick", won = false, left = false, seconds = 100, rivals = {}, friend = false, kos = 0, hitMinutes = 0, stats = {}, landed = {}, setsLanded = 0, used = {} }
		for k, v in change do r[k] = v end
		return Economy.matchPay(p, r, opts or {})
	end
	C.that("40 for a loss, 200 for a win", pay({}) == 40 and pay({ won = true }) == 200)
	C.that("Versus PC pays 60% or 20%", pay({ mode = "pc", won = true, botLevel = 4 }, { suggested = 4 }) == 120 and pay({ mode = "pc", won = true, botLevel = 3 }, { suggested = 4 }) == 40)
	C.that("Brawl by minutes and KOs, at most 300", pay({ mode = "brawl", kos = 5, hitMinutes = 6 }) == 160 and pay({ mode = "brawl", kos = 40, hitMinutes = 8 }) == 300)
	C.that("leaving pays nothing, nor a sixth battle with one person", pay({ won = true, left = true }) == 0 and pay({ won = true }, { paidRivals = 5 }) == 0)
	p.passes.vip = true
	C.that("friend and VIP add up", pay({ won = true, friend = true }) == 260)
	p.boost = 60
	C.that("the boost doubles", pay({ won = true }) == 480)
end

-- The end of a match, a chapter and a Guardian Fight
do
	local Rewards = require("../../src/shared/economy/Rewards")
	local Temples = require("../../src/shared/economy/Temples")
	local DAY = 86400
	local function match(p: any, change: any, now: number?): any
		local r: any = { mode = "duel", source = "pad", won = true, left = false, seconds = 100, rivals = {}, friend = false, kos = 0, hitMinutes = 0, stats = {}, landed = {}, setsLanded = 0, used = {} }
		for k, v in change do r[k] = v end
		return Rewards.match(p, r, now or 20000 * DAY)
	end
	local p = Profile.new("Fire") :: any
	local got = {}
	for i = 1, 7 do got[i] = match(p, { rivals = { 7 } }).essence end
	C.that("five battles a day with one person pay, the sixth does not", table.concat(got, " ") == "200 200 200 200 200 0 0" and p.fights == 7)
	C.that("others still pay, also in a team with that person", match(p, { rivals = { 8 } }).essence == 200 and match(p, { mode = "2v2", rivals = { 9, 7 } }).essence == 0 and match(p, { mode = "brawl", rivals = { 7 }, kos = 2, hitMinutes = 3 }).essence == 70)
	C.that("and tomorrow it starts again", match(p, { rivals = { 7 } }, 20001 * DAY).essence == 200)
	local fights = p.fights
	C.that("the still dummy and leaving count for nothing", match(p, { mode = "pc", botLevel = 0 }).essence == 0 and match(p, { left = true }).essence == 0 and p.fights == fights)
	C.that("a Brawl joined late pays but is no fight", match(p, { mode = "brawl", partial = true, hitMinutes = 4 }).essence == 40 and p.fights == fights)
	p.boost = 150
	C.that("the boost runs only in matches", match(p, {}).essence == 400 and p.boost == 50 and match(p, {}).essence == 400 and p.boost == 0 and match(p, {}).essence == 200)

	local b = Profile.new("Air") :: any
	C.that("a beginner is offered bot level 1", Economy.botLevel(b) == 1)
	Economy.learnBot(b, 1, true); Economy.learnBot(b, 1, true)
	C.that("two wins raise it, weaker bots do not", Economy.botLevel(b) == 2 and (function() for _ = 1, 9 do Economy.learnBot(b, 1, true) end; return Economy.botLevel(b) == 2 end)())
	Economy.learnBot(b, 2, false); local one = Economy.botLevel(b); Economy.learnBot(b, 2, false)
	C.that("two losses lower it", one == 2 and Economy.botLevel(b) == 1)
	for _ = 1, 60 do Economy.learnBot(b, 8, true) end
	C.that("it stops at 8", Economy.botLevel(b) == 8)

	-- A whole story, in the player's own order
	local s = Profile.new("Earth") :: any
	s.essence = 3000 + 5000 + 6000
	Economy.buy(s, "element:Air", 0); Economy.buy(s, "slot:2", 0); Economy.buy(s, "ult:StormEye", 0)
	local function go(id: string, kind: string?, picks: any?): any return Rewards.chapter(s, { id = id, kind = kind or "fight" }, { cleared = true, picks = picks }) end
	C.that("only the prologue is open at first", table.concat(Temples.open(s), " ") == "Prologue" and go("Fire1").essence == 50 and not s.story.done.Fire1)
	C.that("the prologue pays for the third basic skill", go("Prologue").essence == 150 and Economy.buy(s, "skill:Bulwark", 0))
	C.that("then any temple but the player's own", table.concat(Temples.open(s), " ") == "Fire1 Water1 Air1")
	local function temple(e: string, picks: any?): any
		for i = 1, 8 do go(e .. i, if i == 3 or i == 7 then "midboss" else "fight") end
		return go(e .. 9, "guardian", picks)
	end
	s.essence = 0
	go("Air1")
	C.that("a temple once begun is finished first", table.concat(Temples.open(s), " ") == "Air2" and s.essence == 300)
	C.that("losing gives nothing", Rewards.chapter(s, { id = "Air2", kind = "fight" }, { cleared = false }).essence == 0 and not s.story.done.Air2)
	C.that("the first Guardian pays back element, ultimate and second set", temple("Air").essence == 1500 + 14000 and s.essence == 1500 + 14000 + 6 * 300 + 2 * 600 + 50 and Economy.owns(s, "slot:2"), s.essence)
	C.that("beating it again pays only the replay", go("Air9", "guardian").essence == 50 and #s.story.temples == 1)
	C.that("the second temple waits for 15 fights", table.concat(Temples.open(s), " ") == "Ash1")
	s.fights = 15; go("Ash1", "midboss")
	local w = temple("Water", { "TideShell", "Geyser" })
	C.that("the second gives its element with the chosen skills, and its ultimate", w.essence == 1500 and s.skills.TideShell and not s.skills.TideWhip and s.ults.Leviathan and s.slots == 2)
	go("Ash2", "midboss")
	C.that("the third waits for 30", #Temples.open(s) == 0)
	s.fights = 30; temple("Fire")
	go("Finale1")
	C.that("the finale pays 2,000 and its items", Rewards.chapter(s, { id = "Finale2", kind = "guardian", items = { "look:Harmony" } }, { cleared = true }).essence == 2000 and s.looks.owned.Harmony and Temples.finished(s))
	local before = s.essence
	C.that("the own temple is an extra: looks, no Essence", table.concat(Temples.open(s), " ") == "Earth1" and go("Earth1").essence == 0 and s.essence == before)
	C.that("the save is valid after the story", clean(s) and #s.elements == 4, why(s))

	local g = Rewards.guardian(s, "EmberFox", "Challenger", { cleared = true, seconds = 300 }, "EmberPaw")
	local h = Rewards.guardian(s, "EmberFox", "Challenger", { cleared = true, seconds = 250 }, "EmberPaw")
	C.that("a Guardian pays 1,000 once, then 120, and keeps the best time", g.essence == 1000 and h.essence == 120 and s.guardians["EmberFox:Challenger"] == 250 and s.looks.owned.EmberPaw)
	C.that("each level opens the next", Rewards.guardianOpen(s, "EmberFox", "Champion") and not Rewards.guardianOpen(s, "EmberFox", "Legend") and not Rewards.guardianOpen(s, "SandWyrm", "Champion"))
end

-- The record of battles
do
	local Record = require("../../src/shared/economy/Record")
	local Rewards = require("../../src/shared/economy/Rewards")
	local p = Profile.new("Fire") :: any
	local function play(change: any)
		local r: any = { mode = "duel", source = "quick", won = false, left = false, seconds = 100, rivals = {}, friend = false, kos = 0, hitMinutes = 0, stats = {}, landed = {}, setsLanded = 0, used = {} }
		for k, v in change do r[k] = v end
		Rewards.match(p, r, 20000 * 86400)
	end
	play({ won = true }); play({}); play({ source = "pad", won = true, stats = { kos = 2 } }); play({ draw = true }); play({ left = true })
	play({ mode = "2v2", won = true }); play({ mode = "3v3", source = "pad" })
	play({ mode = "pc", source = "pc", botLevel = 2, won = true }); play({ mode = "pc", source = "pc", botLevel = 0, won = true }); play({ mode = "pc", source = "pc", botLevel = 2, left = true })
	play({ mode = "brawl", won = true, place = 1, kos = 7 }); play({ mode = "brawl", place = 3 }); play({ mode = "brawl", place = 9 }); play({ mode = "brawl", place = 1, won = true, partial = true }); play({ mode = "brawl", left = true })
	Rewards.guardian(p, "EmberFox", "Challenger", { cleared = false, seconds = 90 }); Rewards.guardian(p, "EmberFox", "Challenger", { cleared = true, seconds = 200 }); Rewards.guardian(p, "SandWyrm", "Legend", { cleared = false })
	local s = Record.of(p)
	local t, d, b, g = s.total, s.modes.duel, s.modes.brawl, s.modes.guardian
	C.that("the total is the number that opens temples", t.played == 10 and t.played == p.fights and s.earlier == 0 and t.won == p.stats.wins, t.played)
	C.that("won, lost and drawn add up to it", t.won == 5 and t.lost == 4 and t.drawn == 1)
	C.that("each type is kept apart", d.played == 4 and d.won == 2 and d.lost == 1 and d.drawn == 1 and s.modes["2v2"].won == 1 and s.modes["3v3"].lost == 1 and s.modes.pc.played == 1)
	C.that("and Quick Match apart from battle spots", s.ways.duel.quick.played == 3 and s.ways.duel.pad.won == 1 and s.ways.duel.pad.kos == 2 and s.ways["3v3"].quick == nil)
	C.that("leaving people is counted by itself, leaving the PC or a Brawl is not", d.left == 1 and s.modes.pc.left == 0 and t.left == 1 and b.left == 0)
	C.that("a free for all is won by first place only; top three and late rounds are kept", b.played == 3 and b.won == 1 and b.lost == 2 and b.top3 == 2 and b.late == 1 and b.kos == 7)
	C.that("Guardian Fights stay out of the total", g.played == 3 and g.won == 1 and g.lost == 2 and s.ways.guardian["EmberFox:Challenger"].played == 2)
	C.that("the record can be stored and reaches the client", Profile.unstorable(p) == nil and Record.of(Profile.view(p)).total.played == 10)
	-- A save from before the record
	p.record = nil
	p = Profile.migrate(p)
	play({}); play({ won = true })
	s = Record.of(p)
	C.that("an existing save keeps its battles and wins", clean(p) and p.fights == 12 and s.total.played == 12 and s.earlier == 10 and s.total.won == 6 and s.total.lost == 1)
	-- A long random life always adds up
	local off = 0
	math.randomseed(9)
	for _ = 1, 3000 do
		local m = Record.MODES[math.random(5)]
		play({ mode = m, source = if m == "pc" then "pc" elseif math.random(2) == 1 then "quick" else "pad", botLevel = if m == "pc" then math.random(0, 8) else nil, won = math.random(2) == 1, draw = math.random(9) == 1 or nil, left = math.random(6) == 1, partial = if m == "brawl" and math.random(4) == 1 then true else nil })
		s = Record.of(p)
		if s.total.played ~= p.fights or s.earlier ~= 10 then off += 1 end
	end
	C.that("after 3,000 random battles the numbers still add up", off == 0, off)
end

-- Saves from the first test version
do
	local old: any = { v = 1, level = 13, xp = 5, start = "Air", elements = { "Air", "Fire", "Earth" }, skills = { GustPalm = true, Cyclone = true, Skystep = true, Crescent = true, EmberRush = true, FlareBurst = true, CinderKick = true, Firebomb = true, StoneShot = true, Pillar = true, Bulwark = true, Quake = true }, loadout = { Air = { "GustPalm", "Cyclone" }, Fire = { "EmberRush" }, Earth = { "Quake" } } }
	local p = Profile.migrate(old) :: any
	C.that("a level 13 save carries over", clean(p) and #p.elements == 3 and p.skills.Quake and p.skills.Crescent and p.ults.Upheaval and p.slots == 2 and p.sets[1].lead == "Air" and p.sets[1].skills[1] == "GustPalm", why(p))
	C.that("levels and removed skills become Essence", p.essence == 13 * 300 + 2 * 1500, p.essence)
	C.that("the lesson is not shown again", p.learned.fight == true and p.fights > 0, p.fights .. " fights")
	local v2: any = { v = 2, level = 1, xp = 30, start = "Water", elements = { "Water" }, skills = { TideWhip = true, Geyser = true }, loadout = { Water = { "TideWhip", "Geyser" } }, ults = { GreatWave = true }, ult = { Water = "GreatWave" }, mute = { music = true } }
	local q = Profile.migrate(v2) :: any
	C.that("a beginner's save carries over", clean(q) and q.settings.music == false and q.fights == 0 and not q.learned.fight, why(q))
	C.that("no save stays no save", Profile.migrate(nil) == nil and Profile.migrate({}) == nil)
	local again = Profile.migrate(p) :: any
	C.that("a carried-over save loads again unchanged", again == p and again.essence == p.essence)
	p.looks = nil
	C.that("fields added later are filled in", (Profile.migrate(p) :: any).looks ~= nil and clean(p))
	-- Any old save the first version could have made
	local broken = 0
	local seed = 1
	local function roll(n: number): number seed = (seed * 48271) % 2147483647; return seed % n + 1 end
	local ALL = { Fire = { "EmberRush", "FlareBurst", "CinderKick", "Firebomb", "SolarRing", "CometDrive" }, Water = { "TideWhip", "Geyser", "Slipstream", "Undertow", "FrostLance", "Maelstrom" }, Earth = { "StoneShot", "Pillar", "Bulwark", "Quake", "FaultLine", "BoulderCharge" }, Air = { "GustPalm", "Cyclone", "Skystep", "Crescent", "Downburst", "Vacuum" } }
	for _ = 1, 2000 do
		local es = table.clone(Profile.ELEMENTS)
		for i = 4, 2, -1 do local j = roll(i); es[i], es[j] = es[j], es[i] end
		while #es > roll(4) do table.remove(es) end
		local d: any = { v = 2, level = roll(50), xp = roll(60), start = es[1], elements = es, skills = {}, loadout = {}, ults = {}, ult = {} }
		for _, e in es do
			local ids = (ALL :: any)[e]
			d.loadout[e] = {}
			for i, id in ids do if i <= 2 or roll(2) == 1 then d.skills[id] = true; if #d.loadout[e] < 3 and roll(2) == 1 then table.insert(d.loadout[e], id) end end end
			if #d.loadout[e] == 0 then d.loadout[e] = { ids[1] } end
			local u = Skills.of("ult", e, "guardian")[1]
			d.ults[Skills.of("ult", e, "basic")[1]] = true
			if roll(2) == 1 then d.ults[u] = true; d.ult[e] = u end
		end
		local p2 = Profile.migrate(d) :: any
		if not clean(p2) then broken += 1; if broken == 1 then print(why(p2)) end end
	end
	C.that("2,000 random old saves all carry over", broken == 0, broken)
end
C.done()
