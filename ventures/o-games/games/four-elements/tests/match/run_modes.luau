--!nocheck
-- Whole matches of every mode through the real server and client code, see roblox.luau: with bots, with
-- people, and with people who leave, arrive late or do nothing.
local C = require("../lib/check")
local World = require("./roblox")
local Hands = require("./players")
local last, count = Hands.last, Hands.count

-- A server opened for a ticket. `people` numbers P1, P2 ...; P1 is the local player. absent[i] = not there yet.
local function open(o)
	local seats = {}
	local size = ({ duel = 1, ["2v2"] = 2, ["3v3"] = 3, brawl = 0 })[o.mode]
	for i = 1, o.people do table.insert(seats, { userId = 100 + i, team = (i - 1) % 2 + 1, party = if i % 2 == 1 then 1 else 2 }) end
	for i = o.people + 1, size * 2 do table.insert(seats, { team = (i - 1) % 2 + 1, botLevel = 3 }) end
	local w = World.new({ seed = o.seed, ticket = { kind = "match", mode = o.mode, arena = o.arena, source = "quick", seats = seats, setCount = o.sets or 1 } })
	Hands.listen(w)
	w.people = {}
	function w.arrive(i)
		local p = w.player("P" .. i, { id = 100 + i, ["local"] = i == 1 })
		w.people[i] = p
		Hands.play(w, p, Hands.dice(o.seed + i), if (o.still or {})[i] then 0 else 1)
		return p
	end
	-- Players arrive with a save, made in the lobby.
	w.each(function()
		local Data = w.server.loaded["server/common/Data"]
		for i, p in w.people do
			if Data and p.Parent and Data.loaded(p) and not Data.get(p) then
				local Profile = w.server.load("shared/economy/Profile")
				local d = Profile.new(({ "Fire", "Water", "Earth", "Air" })[(i - 1) % 4 + 1])
				d.fights, d.learned = 20, { fight = true, swap = true }
				if (o.sets or 1) == 2 then d.slots = 2; d.sets[2] = Profile.copy(d.sets[1]) end
				assert(#Profile.problems(d) == 0, table.concat(Profile.problems(d), ", "))
				Data.create(p, d)
			end
		end
	end)
	for i = 1, o.people do if not (o.absent or {})[i] then w.arrive(i) end end
	w.boot()
	return w, w.people
end
local function clean(name, w)
	local first = w.errors[1] or w.warnings[1]
	C.that(name .. ": no errors, no warnings", first == nil, first and string.sub(first, 1, 1200))
	C.that(name .. ": every snapshot fits", w.biggest <= 900, w.biggest .. " bytes")
end
local function over(w, p) return function() return count(w, p, "end") > 0 end end

-- 1. Every arena once, over the modes with two sides
for n, o in {
	{ mode = "duel", arena = "EmberholdTerrace", people = 1 }, { mode = "duel", arena = "TidewatchPools", people = 2, sets = 2 },
	{ mode = "2v2", arena = "StonereachQuarry", people = 3 }, { mode = "3v3", arena = "SkyhavenGarden", people = 4, sets = 2 },
} do
	o.seed = n
	local name = o.mode .. " in " .. o.arena
	local w, P = open(o)
	C.that(name .. ": starts", w.run(30, function() return last(w, P[1], "start") ~= nil end))
	local start = last(w, P[1], "start")
	local n1 = 0
	for _ in start.fighters do n1 += 1 end
	C.that(name .. ": everybody is there", n1 == #w.options.ticket.seats and start.arena == o.arena, n1)
	C.that(name .. ": it ends", w.run(400, over(w, P[1])))
	local result = last(w, P[1], "end")
	C.that(name .. ": won by two rounds", result and (result.wins[1] == 2 or result.wins[2] == 2), result and result.wins[1] .. ":" .. result.wins[2])
	C.that(name .. ": it pays", result and result.paid.essence > 0, result and result.paid.essence)
	for i, p in P do
		local r = last(w, p, "end")
		C.that(name .. ": P" .. i .. " is told", r ~= nil and r.won == (r.wins[(i - 1) % 2 + 1] == 2), r and tostring(r.won))
	end
	w.run(6)
	C.that(name .. ": the result is on screen", table.find(w.words(), if result.won then "VICTORY" else "DEFEATED") ~= nil)
	w.run(30)
	C.that(name .. ": everyone goes home", #w.trips == #P, #w.trips)
	clean(name, w)
end

-- 2. Someone leaves
do
	local w, P = open({ mode = "duel", people = 2, seed = 11 })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(12)
	w.leave(P[2])
	w.run(2)
	local r = last(w, P[1], "end")
	C.that("a rival who leaves a Duel loses it at once", r and r.won and r.why == "left", r and r.why)
	w.run(8)
	clean("leaving a Duel", w)
end
do
	local w, P = open({ mode = "2v2", people = 4, seed = 12 })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(8)
	w.leave(P[3])
	w.run(3)
	local seat = last(w, P[1], "seat")
	C.that("in 2v2 a Trainee takes the empty seat", seat and seat.bot and seat.id ~= nil, seat and seat.name)
	C.that("and the match still ends", w.run(500, over(w, P[1])))
	C.that("the one who left is not paid", last(w, P[3], "end") == nil)
	clean("leaving 2v2", w)
end
-- 3. Someone arrives late, and someone never does
do
	local w, P = open({ mode = "2v2", people = 4, seed = 13, absent = { [2] = true, [4] = true } })
	w.run(15)
	C.that("the match waits for players on their way", last(w, P[1], "start") == nil)
	w.run(12)
	local start = last(w, P[1], "start")
	C.that("after 20 s it starts with Trainees", start ~= nil)
	local late = w.arrive(2)
	w.run(4)
	C.that("a late player waits for the next round", last(w, late, "start") == nil and late.Parent ~= nil)
	w.run(400, function() return count(w, P[1], "start") >= 2 end)
	w.run(1)
	local s = last(w, late, "start")
	C.that("and then has their own seat back", s ~= nil and s.fighters[tostring(s.you)].userId == 102 and s.fighters[tostring(s.you)].team == 2)
	C.that("the match ends", w.run(500, over(w, late)))
	clean("arriving late", w)
end
-- 4. Someone does nothing
do
	local w, P = open({ mode = "2v2", people = 2, seed = 14, still = { [2] = true } })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	C.that("a player who does nothing for 30 s is taken out", w.run(500, function() return table.find(w.trips, P[2]) ~= nil end))
	clean("doing nothing", w)
end
C.done()
