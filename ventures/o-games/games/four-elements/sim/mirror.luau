-- Is there an advantage in being fighter 1? Same skill, random sets, in the game's OWN current rules.
local H = require("../tests/harness")
local E = { "Fire", "Water", "Earth", "Air" }
local w, n = 0, 0
for s = 1, 3000 do
	local l = 1 + s % 4
	local r = H.duel({ level = l, elements = E, slots = 3 }, { level = l, elements = E, slots = 3 }, s * 13)
	w += if r.winner == 1 then 1 elseif r.winner == 0 then 0.5 else 0; n += 1
end
print(string.format("fighter 1 wins %.1f%% of %d", w / n * 100, n))
