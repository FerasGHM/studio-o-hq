--!strict
-- Whole fights with bot players: every Guardian, alone and with four, at the lowest and highest level. How often each
-- team wins is measured with tune.py, which takes minutes; here a few fights show that nothing breaks.
local C = require("../lib/check")
local Party = require("./party")
local Build = require("../../src/shared/content/Guardians/Build")
local Levels = require("../../src/shared/content/Guardians/Levels")

local wins, alone, revived = 0, 0, 0
for _, g in Levels.GUARDIANS do
	for _, t in { { "Challenger", 1 }, { "Challenger", 4 }, { "Legend", 2 }, { "Legend", 4 } } :: { { any } } do
		local level, n = t[1], t[2]
		local kinds: { [string]: number }, shown: { [string]: boolean }, ends, ok = {}, {}, 0, true
		local skills = table.create(n, 7) -- good players who know the fight, so that they see every phase
		for seed = 1, 3 do
			local s, h = Party.fight(g, level, skills, 20, seed, function(m)
				kinds[m.kind] = (kinds[m.kind] or 0) + 1
				if m.kind == "boss" and m.info.attack then shown[m.info.attack .. m.info.phase] = true end
				if m.kind == "end" then ends += 1 end
			end)
			for _, f in h.fight.fighters do if f.hp ~= f.hp or f.x ~= f.x or math.abs(f.x) > 61 or math.abs(f.z) > 61 then ok = false end end
			if s.run.time > 900 or s.run.result == "won" ~= (s.boss.f.state == "dead") then ok = false end
			if s.run.revives < s.run.rules.revives then revived += 1 end
			if s.run.result == "won" then wins += 1 end
		end
		local missing = {}
		for i, p in Build.def(g, level, n).phases do
			local group = false
			for _, a in p.attacks do
				local seen = shown[(a.pose or a.id) .. i]
				if a.minPlayers then group = group or seen elseif n == 1 and i == 1 and not seen then table.insert(missing, a.id) end
			end
			if n == 4 and not group then table.insert(missing, "group attack in phase " .. i) end
		end
		C.that(`{g} {level} with {n}: one clean end, its attacks appear`, ok and ends == 3 and #missing == 0 and kinds.team > 0, table.concat(missing, " "))
	end
end
C.that("good players who know the fights win most of them", wins >= 24, wins .. " of 48")
C.that("teammates revive each other", revived > 0, revived)
for _, g in Levels.GUARDIANS do
	local won = 0
	for seed = 1, 12 do if Party.attempt(g, "Challenger", 1, 4.5, 0, seed).run.result == "won" then won += 1 end end
	alone += won
end
C.that("an average player alone rarely wins the first try", alone <= 10, alone .. " of 48")
C.done()
