--!strict
-- The team rules of a Guardian Fight, opening levels, and rewards.
local C = require("../lib/check")
local Run = require("../../src/server/story/guardians/Run")
local Scaling = require("../../src/shared/content/Guardians/Scaling")
local Levels = require("../../src/shared/content/Guardians/Levels")
local Looks = require("../../src/shared/content/Looks")
local Profile = require("../../src/shared/economy/Profile")
local Rewards = require("../../src/shared/economy/Rewards")
local Build = require("../../src/shared/content/Guardians/Build")
local Pattern = require("../../src/shared/story/Pattern")
local Text = require("../../src/shared/api/Text")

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
	for n = 2, 4 do
		local r, b = Run.rules(Scaling, level, n), Run.rules(Scaling, level, n - 1)
		if not (r.player < b.player and r.revives > b.revives and r.knockouts <= b.knockouts) then good = false end
	end
	C.that(level .. ": a bigger team has less health each and more revives", good and Run.rules(Scaling, level, 1).revives == 0 and Run.rules(Scaling, level, 1).player == 1)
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

-- Levels, looks and pay
do
	C.that("only real fights have a name", Levels.parse("SandWyrm:Easy") == nil and Levels.parse("Firebird:Legend") == nil and Levels.parse("x") == nil and Levels.parse(Levels.key("SandWyrm", "Legend")) == "SandWyrm")
	local p = Profile.new("Air") :: any
	local looks, turn = {}, true
	for _, g in Levels.GUARDIANS do for n, l in Levels.LEVELS do
		if not Rewards.guardianOpen(p, g, l) or (n < 3 and Rewards.guardianOpen(p, g, Levels.LEVELS[n + 1])) then turn = false end
		local look = Levels.look(g, l)
		Rewards.guardian(p, g, l, { cleared = true, seconds = 100 }, look)
		if p.looks.owned[look] and Looks.ById[look].from == "guardian" then table.insert(looks, look) end
	end end
	C.that("each level opens the next", turn)
	C.that("twelve first clears pay 20,000 and give twelve looks", p.essence == 20000 and #looks == 12, p.essence)
	C.that("and nothing that affects a fight", #p.elements == 1 and p.slots == 1 and #Profile.problems(p) == 0)
end

-- The four Guardians
for _, g in Levels.GUARDIANS do
	local wrong, seen = {}, {}
	for _, l in Levels.LEVELS do
		for n = 1, 4 do
			local d = Build.def(g, l, n)
			for _, text in Pattern.check(d) do table.insert(wrong, l .. n .. " " .. text) end
			for i, p in d.phases do
				local group, first = 0, {}
				for _, a in p.attacks do
					if a.minPlayers then group += 1; first[a.pose or a.id] = true end
					if a.delay / Build.speed(l) < Scaling.Telegraph then table.insert(wrong, a.id .. " too fast at " .. l) end
					seen[l .. n .. i] = #p.attacks
				end
				local kinds = 0
				for _ in first do kinds += 1 end
				if kinds ~= Scaling[l].groupAttacks[n] or group ~= Scaling[l].groupTurns[n] then table.insert(wrong, l .. n .. " group attacks") end
				if Text.get(p.hint :: string) == p.hint then table.insert(wrong, "no words for " .. tostring(p.hint)) end
			end
			if n > 1 then
				local before = Build.def(g, l, n - 1)
				if d.health <= before.health or d.health / n >= before.health / (n - 1) then table.insert(wrong, l .. n .. " health") end
			end
		end
	end
	for i = 1, 3 do if seen["Champion1" .. i] <= seen["Challenger1" .. i] then table.insert(wrong, "Champion adds nothing to phase " .. i) end end
	C.that(g .. " keeps the plan's rules at every level and team size", #Build.ById[g].phases == 3 and #wrong == 0, table.concat(wrong, "; "))
end
C.done()
