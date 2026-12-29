--!strict
-- The five chapters around the temples, played by bot players at three levels of skill.
local process = require("@lune/process")
local C = require("../lib/check")
local Host = require("./host")
local Around = require("../../src/shared/content/Chapters/Around")
local Read = require("./read")
local Place = require("./place")
C.that("the chapters are well formed", #Read.problems(Around) == 0, table.concat(Read.problems(Around), "\n"))
local TWO = Host.kit("Water", "Fire")
local RANK = { Prologue = 1, Ash1 = 2, Ash2 = 3, Finale1 = 4, Finale2 = 4 }
-- lune run tests/story/run_around.luau Ash1   plays one chapter, 6 times each
local only = process.args[1]
for _, c in Around do
	if only and c.id ~= only then continue end
	for _, e in { "Fire", "Water", "Earth", "Air" } do
		local wrong = Place.check(c, e)
		C.that(c.id .. ": the map at the " .. e .. " temple", #wrong == 0, table.concat(wrong, "\n"))
	end
	for _, who in Read.PLAYERS do
		local r = Read.play(c, { level = who.level, rank = RANK[c.id], kit = if c.id == "Prologue" then Host.kit("Water") else TWO, runs = if only then 6 else 2, limit = 1800 })
		C.that(c.id .. ": " .. who.name, r.won == r.runs, r.text)
	end
end
C.done()
