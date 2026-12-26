--!strict
-- The team rules of a Guardian Fight, opening levels, and rewards.
local C = require("../lib/check")
local Run = require("../../src/server/story/guardians/Run")
local Scaling = require("../../src/shared/content/Guardians/Scaling")
local Levels = require("../../src/shared/content/Guardians/Levels")
local Looks = require("../../src/shared/content/Looks")
local Profile = require("../../src/shared/economy/Profile")

local function new(level: string, n: number): (any, { [number]: Run.Place })
	local ids, at = {}, {} :: { [number]: Run.Place }
	for i = 1, n do ids[i] = i; at[i] = { x = i * 30, z = 0, still = true } end
	return Run.new(Run.rules(Scaling, level, n), ids), at
end
-- Runs for some seconds and collects the events.
local function pass(run: any, at: any, seconds: number): { any }
	local all = {}
	for _ = 1, math.round(seconds * 20) do for _, e in run:step(0.05, at) do table.insert(all, e) end end
	return all
end

-- Numbers
for _, level in Levels.LEVELS do
	local good = true
	for n = 1, 4 do
		local r = Run.rules(Scaling, level, n)
		if n > 1 then
			local b = Run.rules(Scaling, level, n - 1)
			-- More health than a smaller team faces, but less for each player to take off.
			if not (r.health > b.health and r.health / n < b.health / (n - 1) and r.player < b.player and r.groupShare > b.groupShare and r.revives > b.revives) then good = false end
		elseif r.revives ~= 0 or r.groupAttacks ~= 0 or r.groupShare ~= 0 or r.health ~= 1 or r.player ~= 1 then good = false end
	end
	C.that(level .. " grows with the team, slower than the team", good)
end

-- Alone
do
	local run, at = new("Challenger", 1)
	for i = 1, 2 do
		run:knocked(1)
		C.that("alone, knock-out " .. i .. " is not the end", #pass(run, at, 4.8) == 0 and run.result == nil)
		local ev = pass(run, at, 0.4)
		C.that("back after 5 s with full health", #ev == 1 and ev[1].id == 1 and ev[1].health == 1)
	end
	run:knocked(1)
	pass(run, at, 0.1)
	C.that("the third knock-out loses", run.result == "lost" and run.why == "team")
	local late, place = new("Legend", 1)
	pass(late, place, 359)
	C.that("Legend is still open at 5:59", late.result == nil)
	pass(late, place, 2)
	C.that("and lost at 6:00", late.result == "lost" and late.why == "time")
end

-- Reviving
do
	local run, at = new("Legend", 2)
	run:knocked(1)
	C.that("a group's Legend knock-out does not end by itself", #pass(run, at, 8) == 0 and run.team[1].state == "out")
	at[2].x = 32
	pass(run, at, 2)
	C.that("reviving takes 3 s", run.team[1].by == 2 and run:view().team["1"].progress > 0.6)
	run:hit(2)
	C.that("a hit starts it over", #pass(run, at, 2.8) == 0)
	local ev = pass(run, at, 0.4)
	C.that("back with half health, one revive used", #ev == 1 and ev[1].by == 2 and ev[1].health == 0.5 and run.revives == 1)
	run:knocked(1)
	pass(run, at, 2); at[2].x = 90; pass(run, at, 0.1); at[2].x = 32
	C.that("walking away starts it over", #pass(run, at, 2.8) == 0 and #pass(run, at, 0.4) == 1 and run.revives == 0)
	run:knocked(1)
	C.that("no revives left: watching", #pass(run, at, 10) == 0 and run.team[1].state == "out" and run.result == nil)
	run:knocked(2)
	pass(run, at, 0.1)
	C.that("everyone down loses", run.result == "lost" and run.why == "team")
end
do
	local run, at = new("Legend", 2)
	run:knocked(1); at[2].x = 32; at[2].still = false
	C.that("nobody revives while attacking", #pass(run, at, 6) == 0)
	run, at = new("Challenger", 2)
	run:knocked(1); run:knocked(2); pass(run, at, 0.1)
	C.that("everyone down at once loses, also with knock-outs left", run.result == "lost")
	run, at = new("Challenger", 2)
	run:knocked(1); run:knocked(1)
	C.that("one knock-out counts once", run.team[1].left == 1 and #pass(run, at, 5.1) == 1)
	run, at = new("Legend", 4)
	run:knocked(1); run:knocked(2)
	at[1].x, at[2].x, at[3].x = 30, 30, 30
	C.that("one player revives one at a time", #pass(run, at, 3.2) == 1 and #pass(run, at, 3.2) == 1)
	run, at = new("Legend", 3)
	run:knocked(1); at[2].x, at[3].x = 30, 30
	C.that("two helpers use one revive", #pass(run, at, 4) == 1 and run.revives == 2)
	run, at = new("Legend", 2)
	run:knocked(1); run:leave(2); pass(run, at, 0.1)
	C.that("lost when the last one standing leaves", run.result == "lost")
	run, at = new("Challenger", 2)
	run:leave(2); run:knocked(1)
	C.that("whoever stays alone may still come back", #pass(run, at, 5.1) == 1 and run.result == nil)
	run:won(); run:knocked(1); pass(run, at, 1)
	C.that("a win stays a win", run.result == "won")
end

-- Levels and rewards
do
	local p = Profile.new("Fire") :: any
	C.that("Challenger is open from the start, the rest is not", Levels.open(p, "SandWyrm", "Challenger") and not Levels.open(p, "SandWyrm", "Champion") and not Levels.open(p, "SandWyrm", "Legend"))
	C.that("unknown fights are refused", not Levels.open(p, "Firebird", "Challenger") and Levels.parse("SandWyrm:Easy") == nil and Levels.parse("x") == nil and Levels.parse("SandWyrm:Legend") == "SandWyrm")
	local r = Levels.clear(p, "SandWyrm", "Challenger", 200)
	C.that("first clear: 1,000 and the look", r.first and r.essence == 1000 and p.essence == 1000 and r.look == "Dune" and p.looks.owned.Dune and not r.record)
	C.that("opens the next level of that Guardian only", Levels.open(p, "SandWyrm", "Champion") and not Levels.open(p, "SandWyrm", "Legend") and not Levels.open(p, "EmberFox", "Champion"))
	r = Levels.clear(p, "SandWyrm", "Challenger", 210)
	C.that("again, slower: 120 and the best time stays", r.essence == 120 and r.look == nil and not r.first and not r.record and p.guardians["SandWyrm:Challenger"] == 200)
	r = Levels.clear(p, "SandWyrm", "Challenger", 150)
	C.that("again, faster: a new best", r.record and r.best == 150)
	local all = Profile.new("Air") :: any
	local looks = {}
	for _, g in Levels.GUARDIANS do for _, l in Levels.LEVELS do
		C.that(g .. " " .. l .. " opens in turn", Levels.open(all, g, l))
		looks[(Levels.clear(all, g, l, 100)).look :: string] = true
	end end
	local n = 0
	for id in looks do if Looks.ById[id] and Looks.ById[id].from == "guardian" then n += 1 end end
	C.that("twelve first clears pay 20,000 and give twelve looks", all.essence == 20000 and n == 12, all.essence)
	C.that("nothing that affects a fight", #all.elements == 1 and all.slots == 1 and #Profile.problems(all) == 0)
end
C.done()
