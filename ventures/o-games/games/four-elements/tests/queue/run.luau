--!strict
-- Headless tests of the queue stream: the pure rules, one by one. Whole lobbies: run_pads, run_quick, run_leaving, run_population.
local C = require("../lib/check")
local Pairing = require("../../src/server/lobby/queue/Pairing")
local Parties = require("../../src/server/lobby/queue/Parties")
local Standing = require("../../src/server/common/Travel/Standing")
local Open = require("../../src/server/common/Travel/Open")
local Remotes = require("../../src/shared/api/Remotes")
local Modes = require("../../src/shared/content/Modes")
local rules = Modes.Queue
local DUEL, TWO, THREE = Modes.ById.duel, Modes.ById["2v2"], Modes.ById["3v3"]

local n = 0
local function entry(skill: number, sets: { number }, at: number, new: boolean?): any
	n += 1
	local people, high = {}, 0
	for i, s in sets do table.insert(people, { id = n * 10 + i, sets = s }); high = math.max(high, s) end
	return { key = "e" .. n, bucket = "q", mode = "x", people = people, sets = high, skill = skill, new = new == true, at = at }
end
local function total(team: { any }, bots: { number }): number
	local t = 0
	for _, e in team do for _, p in e.people do t += p.sets end end
	for _, b in bots do t += b end
	return t
end

-- Skill and widening
C.that("equal players fight at once", #Pairing.find({ entry(3, { 1 }, 0), entry(3.5, { 1 }, 0) }, 0, rules, DUEL) == 1)
do
	local a, b = entry(2, { 1 }, 0), entry(3.6, { 1 }, 0)
	local at = nil
	for t = 0, 19 do if not at and #Pairing.find({ a, b }, t, rules, DUEL) == 1 then at = t end end
	C.that("a gap of 1.6 is allowed after 10 s, by widening every 5 s", at == 10, at)
	local c = entry(8, { 1 }, 0)
	C.that("a beginner never meets an expert", #Pairing.find({ a, c }, 19, rules, DUEL) == 0)
	local g = Pairing.find({ entry(3, { 1 }, 0), entry(3.7, { 1 }, 1), entry(3.1, { 1 }, 2) }, 3, rules, DUEL)
	C.that("the closest opponent is chosen", #g == 1 and g[1].teams[2][1].skill == 3.1)
end
-- Set counts
do
	local mixed = 0
	for t = 0, 30 do for _, g in Pairing.find({ entry(3, { 1 }, 0), entry(3, { 2 }, 0) }, t, rules, DUEL) do if #g.teams[2] > 0 then mixed += 1 end end end
	C.that("a Duel never mixes set counts, however long the wait", mixed == 0)
	local four = { entry(3, { 1 }, 0), entry(3, { 1 }, 0), entry(3, { 2 }, 0), entry(3, { 2 }, 0) }
	C.that("Teams do not mix in the first 10 s", #Pairing.find(four, 9.9, rules, TWO) == 0)
	local g = Pairing.find(four, 10, rules, TWO)
	C.that("Teams mix after 10 s with equal totals", #g == 1 and total(g[1].teams[1], g[1].bots[1]) == 3 and total(g[1].teams[2], g[1].bots[2]) == 3)
	C.that("three and one cannot be made equal, so they wait", #Pairing.find({ entry(3, { 1 }, 0), entry(3, { 1 }, 0), entry(3, { 1 }, 0), entry(3, { 2 }, 0) }, 15, rules, TWO) == 0)
end
-- Bots after 20 s
do
	C.that("alone: no bots before 20 s", #Pairing.find({ entry(4, { 2 }, 0) }, 19.9, rules, DUEL) == 0)
	local g = Pairing.find({ entry(4.4, { 2 }, 0) }, 20, rules, DUEL)
	C.that("alone: a Trainee with as many sets at 20 s", #g == 1 and #g[1].bots[2] == 1 and g[1].bots[2][1] == 2 and g[1].level == 4)
	g = Pairing.find({ entry(4, { 1 }, 0), entry(4, { 1 }, 18), entry(4, { 1 }, 19) }, 20, rules, THREE)
	C.that("people first, bots for the rest", #g == 1 and #g[1].bots[1] + #g[1].bots[2] == 3)
end
-- Parties stay together; teams are even
do
	local bad, matches = 0, 0
	local state = 1
	local function r(k: number): number state = (state * 48271) % 2147483647; return state % k + 1 end
	for _ = 1, 400 do
		local list = {}
		for _ = 1, r(12) do
			local sets = {}
			for i = 1, r(3) do sets[i] = r(2) end
			table.insert(list, entry(1 + r(60) / 10, sets, r(24) - 1, r(6) == 1))
		end
		for _, mode in { TWO, THREE } do
			local used = {}
			for _, g in Pairing.find(list, 24, rules, mode) do
				matches += 1
				local same = true
				for team = 1, 2 do
					local size = #g.bots[team]
					for _, e in g.teams[team] do
						size += #e.people
						if used[e] then bad += 1 end
						used[e] = true
						if e.sets ~= g.teams[1][1].sets then same = false end
					end
					if size ~= mode.size then bad += 1 end
				end
				if not same and total(g.teams[1], g.bots[1]) ~= total(g.teams[2], g.bots[2]) then bad += 1 end
			end
		end
	end
	C.that("400 random crowds: teams full, nobody twice, mixed teams have equal totals", bad == 0 and matches > 400, matches .. " matches")
end
-- Newcomers (Quick Matches 4 to 10)
do
	local new, old, new2 = entry(2, { 1 }, 0, true), entry(2, { 1 }, 0), entry(2.5, { 1 }, 0, true)
	C.that("a newcomer waits for other newcomers first", #Pairing.find({ new, old }, 5, rules, DUEL) == 0)
	C.that("two newcomers fight at once", #Pairing.find({ new, old, new2 }, 0, rules, DUEL) == 1)
	C.that("after 10 s anyone will do", #Pairing.find({ new, old }, 10, rules, DUEL) == 1)
end
-- Many people in one queue
do
	-- The fastest of three tries: another program using the computer can slow down any single one.
	local g, ms = {}, math.huge
	for _ = 1, 3 do
		local list = {}
		for i = 1, 200 do list[i] = entry(1 + (i * 37 % 70) / 10, { i % 2 + 1 }, i % 20) end
		local t = os.clock()
		g = Pairing.find(list, 20, rules, THREE)
		ms = math.min(ms, (os.clock() - t) * 1000)
	end
	C.that("200 waiting are sorted out within one step", #g >= 25 and ms < 400, string.format("%d matches, %.0f ms", #g, ms))
end

-- Parties
do
	local k = 0
	local p = Parties.new(function() k += 1; return "party" .. k end)
	C.that("invite, accept", p:invite("a", "b", 0) and p:invited("b", "a", 5) and p:join("b", "a") ~= nil and #p:members("a") == 2)
	C.that("an invitation cannot be repeated or used late", p:invite("a", "c", 0) and not p:invite("a", "c", 10) and not p:invited("c", "a", 31) and not p:invited("d", "a", 0))
	p:join("c", "a"); p:join("d", "a")
	C.that("four is the most", not p:invite("a", "e", 0) and #p:members("c") == 4)
	local rest = p:quit("a")
	C.that("leaving takes one out", #rest == 3 and #p:members("a") == 1 and #p:members("b") == 3)
	local q = Parties.new(function() return "x" end)
	q:back("a", "party1"); q:back("b", "party1"); q:back("c", "party2")
	C.that("a party finds itself again in a lobby", #q:members("a") == 2 and #q:members("c") == 1)
end

-- Skill number and leavers
do
	local function save(): any return { skill = {}, quits = {}, stats = {}, fights = 0 } end
	local function result(o: any): any
		local r = { mode = "duel", source = "quick", mine = 3, theirs = 3, score = 1, left = false, now = 0 }
		for k, v in o do (r :: any)[k] = v end
		return r
	end
	local s = save()
	for _ = 1, 60 do Standing.ended(s, result({ mine = Standing.of(s, "duel"), theirs = Standing.of(s, "duel") })) end
	C.that("winning raises the number, up to 8", s.skill.duel == 8 and s.stats.quick == 60 and s.skill.teams == nil)
	for _ = 1, 100 do Standing.ended(s, result({ mine = Standing.of(s, "duel"), theirs = Standing.of(s, "duel"), score = 0 })) end
	C.that("losing lowers it, down to 1", s.skill.duel == 1)
	s = save()
	Standing.ended(s, result({ source = "pad" }))
	C.that("pads do not move it", next(s.skill) == nil and s.stats.quick == nil)
	-- A player as strong as a level 5 bot, meeting opponents of their own number
	local state = 99
	local function r(): number state = (state * 48271) % 2147483647; return state / 2147483647 end
	local sum, k = 0, 0
	for _ = 1, 40 do
		s = save()
		for i = 1, 60 do
			local mine = Standing.of(s, "duel")
			Standing.ended(s, result({ mine = mine, theirs = mine, score = if r() < Standing.expected(5, mine) then 1 else 0 }))
			if i > 30 then sum += s.skill.duel; k += 1 end
		end
	end
	C.that("the number settles at the real strength", math.abs(sum / k - 5) < 0.4, string.format("%.2f", sum / k))
	s = save()
	Standing.ended(s, result({ left = true, now = 1000 })); Standing.ended(s, result({ left = true, now = 2000, source = "pad" }))
	C.that("two early leaves: no pause", Standing.pause(s, 2001, rules) == 0)
	Standing.ended(s, result({ left = true, now = 3000 }))
	C.that("three within an hour: five minutes", Standing.pause(s, 3000, rules) == 300 and Standing.pause(s, 3301, rules) == 0)
	Standing.ended(s, result({ left = true, now = 9000 }))
	C.that("later leaves start a new count", Standing.pause(s, 9000, rules) == 0)
	Standing.ended(s, result({ left = true, now = 9001, mode = "brawl" }))
	C.that("leaving a Brawl is allowed", #s.quits == 4)
end

-- Places in an open Brawl
do
	local line: any = { n = 10, held = {} }
	local one = Open.hold(line, { 1, 2 }, 12, 0) :: any
	C.that("two places are kept", Open.taken(one, 0) == 12 and Open.hold(one, { 3 }, 12, 0) == nil)
	C.that("places kept for people who never come are free again", Open.hold(one, { 3 }, 12, 36) ~= nil)
	C.that("an arrival uses the kept place", Open.taken(Open.beat(one, { 1, 5, 6 }, 1), 1) == 4)
end
C.that("requests are checked", Remotes.validAction("play", 1, "2v2") and not Remotes.validAction("play", 1, "5v5") and Remotes.validAction("pc", 1, 0) and Remotes.validAction("pad", 1, "fill") and Remotes.validAction("party", 2, "invite", 5) and not Remotes.validAction("party", 2, "invite", -1))
C.done()
