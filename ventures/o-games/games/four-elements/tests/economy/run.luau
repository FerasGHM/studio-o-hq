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
