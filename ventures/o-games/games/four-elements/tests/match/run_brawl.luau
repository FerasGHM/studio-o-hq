--!nocheck
-- A whole Brawl through the real server and client code, see roblox.luau: with bots, with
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

-- Brawl: people come and go, everyone fights everyone, and the next round starts by itself.
local w, P = open({ mode = "brawl", arena = "TheCrossing", people = 3, seed = 21, absent = { [3] = true } })
C.that("Brawl starts with whoever is there", w.run(40, function() return last(w, P[1], "start") ~= nil end))
local function ids(info) local n = 0; for _ in info.fighters do n += 1 end; return n end
C.that("Trainees make it six", ids(last(w, P[1], "start")) == 6, ids(last(w, P[1], "start")))
C.that("Quick Match may send more players", w.opened > 0 and not w.shut)
w.run(30)
local p3 = w.arrive(3)
w.run(6)
local s3 = last(w, p3, "start")
C.that("a player joins in the middle", s3 ~= nil and s3.fighters[tostring(s3.you)] ~= nil)
C.that("and takes a Trainee's place", last(w, P[1], "gone") ~= nil)
-- Up to twelve
for i = 4, 12 do w.arrive(i) end
w.run(10)
local all = 0
for i, p in P do if last(w, p, "start") then all += 1 end end
C.that("twelve players fit", all == 12, all)
local extra = w.arrive(13)
w.run(5)
C.that("a thirteenth is sent back to the lobby", table.find(w.trips, extra) ~= nil)
w.run(60)
C.that("somebody was knocked out and came back", w.stood and w.stood > 0, w.stood)
local rows = last(w, P[1], "score").rows
C.that("the board lists all twelve", #rows == 12, #rows)
C.that("and somebody has points", rows[1].points >= 2, rows[1].points)
for i = 2, 6 do w.leave(P[i]) end
w.run(3)
C.that("players may leave", #last(w, P[1], "score").rows <= 9, #last(w, P[1], "score").rows)
C.that("eight minutes, then the podium", w.run(500, function() return count(w, P[1], "end") > 0 end))
local r = last(w, P[1], "end")
C.that("a podium of three", #r.top == 3 and #r.rows >= 6, #r.rows)
C.that("it pays", r.paid.essence > 0, r.paid.essence)
w.run(4)
C.that("the points are on screen", #w.words() > 10, table.concat(w.words(), " | "))
local before = count(w, P[1], "start")
w.run(12)
C.that("the next round starts by itself", count(w, P[1], "start") == before + 1)
w.run(20)
for i, p in P do w.leave(p) end
w.run(3)
C.that("when the last one leaves Quick Match stops sending", w.shut == true)
clean("Brawl", w)
C.done()
