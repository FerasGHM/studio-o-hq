--!nocheck
-- Whole matches of every mode with two sides, through the real server and client code (roblox.luau).
local C = require("../lib/check")
local Hands = require("./players")
local Room = require("./room")
local last, count, open, clean, over = Hands.last, Hands.count, Room.open, Room.clean, Room.over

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

C.done()
