--!strict
-- Raw results for choosing the Guardians' health: every fight at a random health around the one in the table.
-- lune run tests/guardians/measure.luau <Guardian> <level> <players> <tries before> <fights> <spread> [skill]
-- prints: guardian level players tries health won seconds. tune.py runs all of them and reads the result.
-- spread 0 measures the table as it is.
local process = require("@lune/process")
local Host = require("../story/host")
local Party = require("./party")
local Build = require("../../src/shared/content/Guardians/Build")
local a = process.args
local guardian, level, n, tries, fights, spread, skill = a[1], a[2], tonumber(a[3]) :: number, tonumber(a[4]) :: number, tonumber(a[5]) :: number, tonumber(a[6]) :: number, tonumber(a[7] or "4.5") :: number
local list = Build.ById[guardian].health[level]
local usual = list[n]
local rng = Host.rng(n * 100 + tries)
for i = 1, fights do
	list[n] = usual * math.exp((rng() * 2 - 1) * spread)
	local s = Party.attempt(guardian, level, n, skill, tries, i + 5000 * n)
	print(guardian, level, n, tries, list[n], if s.run.result == "won" then 1 else 0, s.run.time)
end
