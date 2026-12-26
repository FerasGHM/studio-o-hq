--!strict
-- A quick look at the balance, so a changed number that breaks it is noticed. The bounds are wide
-- because the sample is small; tests/rules/balance.py measures properly.
local Moves = require("../../src/shared/rules/Moves")
local Skills = require("../../src/shared/content/Skills")
local C = require("../lib/check")
local H = require("./harness")

local function share(n: number, pair: (number, () -> number) -> (H.Seat, H.Seat)): number
	local won = 0
	for seed = 1, n do
		local rng = H.rng(seed * 31 + 7)
		local a, b = pair(seed, rng)
		a.team, b.team = 1, 2
		local w = H.best({ a, b }, seed, 99).winner
		won += if w == 1 then 1 elseif w == 0 then 0.5 else 0
	end
	return won / n * 100
end
local function within(name: string, value: number, low: number, high: number)
	C.that(string.format("%s: %d to %d%%", name, low, high), value >= low and value <= high, string.format("%.0f%%", value))
end

for _, e in Moves.ELEMENTS do
	within(e .. "'s starting skills against any set", share(140, function(seed, rng)
		local l = 2 + 2 * (seed % 4)
		return { level = l, sets = H.basics(e) }, { level = l, sets = H.sets(rng, 1) }
	end), 35, 62)
end
within("two sets against one", share(140, function(seed, rng)
	return { level = 1 + seed % 8, sets = H.sets(rng, 2) }, { level = 1 + seed % 8, sets = H.sets(rng, 1) }
end), 42, 66)
within("the same set on both sides", share(140, function(seed, rng)
	local sets = H.sets(rng, 1)
	return { level = 1 + seed % 8, sets = sets }, { level = 1 + seed % 8, sets = sets }
end), 38, 62)
within("three rush skills", share(100, function(seed, rng)
	return { level = 3 + seed % 6, sets = H.one({ "EmberRush", "Slipstream", "Skystep" }, "Inferno") }, { level = 3 + seed % 6, sets = H.sets(rng, 1) }
end), 40, 74)
C.that("every skill has its five numbers", (function()
	for _, s in Skills.List do for _, k in { "startup", "recovery", "cooldown", "energy", "damage" } do if type(s.set[k]) ~= "number" then return false end end end
	return true
end)())
C.done()
