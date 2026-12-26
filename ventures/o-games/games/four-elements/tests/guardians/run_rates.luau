--!strict
-- Clear rates by team size, with the real team rules. See crowd.luau.
local C = require("../lib/check")
local Crowd = require("./crowd")
local FIGHTS = 1500
-- Average players: level, try, the clear rates wanted for 1, 2, 3 and 4 players. Challenger's are sim/RESULTS.md.
for _, t in { { "Challenger", 1, 7, 17, 22, 33 }, { "Legend", 5, 5, 8, 15, 20 } } :: { { any } } do
	local before = -1
	for n = 1, 4 do
		local got = Crowd.rate(t[1], n, 4.5, t[2] - 1, FIGHTS)
		C.that(`{t[1]} try {t[2]}, {n} players: within 5 points of {t[2 + n]}%`, math.abs(got - t[2 + n]) <= 5, string.format("%.1f%%", got))
		if n > 1 then C.that(`{t[1]} try {t[2]}: {n} players find it easier than {n - 1}`, got > before) end
		before = got
	end
end
for _, t in { { "Champion", 5, 3.7 }, { "Legend", 15, 4.5 }, { "Legend", 5, 6 } } :: { { any } } do
	local rates, up = {}, true
	for n = 1, 4 do
		rates[n] = Crowd.rate(t[1], n, t[3], t[2] - 1, FIGHTS)
		if n > 1 and rates[n] < rates[n - 1] then up = false end
	end
	C.that(`{t[1]} try {t[2]}, skill {t[3]}: every added player helps`, up, string.format("%.0f %.0f %.0f %.0f", table.unpack(rates)))
end
C.that("a first try alone at Challenger is won by under 10%", Crowd.rate("Challenger", 1, 4.5, 0, FIGHTS) < 10)
C.that("a tenth try is won by over 60%", Crowd.rate("Challenger", 1, 4.5, 9, FIGHTS) > 60)
C.done()
