local M = require("./match")
local t0 = os.clock()
local w, n, tt, maxd, maxt = 0, 60, 0, 0, 0
for s = 1, n do
	local rng = M.rng(s)
	local r = M.best({ { team = 1, level = 8, sets = M.sets(rng, 2) }, { team = 2, level = 4, sets = M.sets(rng, 2) } }, s, 99)
	if r.winner == 1 then w += 1 end
	tt += r.time / r.rounds
	maxd = math.max(maxd, r.seats[1].maxComboDmg); maxt = math.max(maxt, r.seats[1].maxComboTime, r.seats[2].maxComboTime)
	if s == 1 then for k, v in r.seats[1] do if k ~= "by" then print(k, v) end end for id, b in r.seats[1].by do print(id, b.casts, b.hits, b.dmg) end end
end
print("win", w / n, "round", tt / n, "maxcombo dmg", maxd, maxt, "clock/match", (os.clock() - t0) / n)
t0 = os.clock()
local seats = {}
local rng = M.rng(5)
for i = 1, 12 do seats[i] = { team = i, level = 1 + i % 8, sets = M.sets(rng, 1) } end
local b = M.brawl(seats, 1, 120)
for i, x in b.info do print(i, seats[i].level, x.kos, x.deaths, x.points, x.ganged) end
print("brawl 120s", os.clock() - t0)
