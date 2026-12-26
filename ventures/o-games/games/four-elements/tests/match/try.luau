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
	w.run(3)
	for _,m in w.said[late] or {} do print("late",m.kind,m.t) end for _,m in w.said[P[1]] do if m.kind~="gone" then print("p1",m.kind,m.t) end end print(late.Parent,#w.trips)
	local s = last(w, late, "start")
	C.that("and then has their own seat back", s ~= nil and s.fighters[tostring(s.you)].userId == 102 and s.fighters[tostring(s.you)].team == 2)
	C.that("the match ends", w.run(500, over(w, late)))
	clean("arriving late", w)
end
