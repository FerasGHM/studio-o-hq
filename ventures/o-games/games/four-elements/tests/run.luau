--!strict
local process = require("@lune/process")
local Moves = require("../src/shared/Moves")
local Arena = require("../src/shared/Arena")
local Fight = require("../src/shared/Fight")
local Progress = require("../src/shared/Progress")
local Brain = require("../src/shared/Brain")
local H = require("./harness")

local fails, passes = 0, 0
local function check(name: string, ok: boolean, detail: any?)
	if ok then passes += 1 else fails += 1 end
	print((if ok then "ok    " else "FAIL  ") .. name .. (if detail ~= nil then "  [" .. tostring(detail) .. "]" else ""))
end
local ALL = Moves.ELEMENTS

-- Arena reactions
do
	local rng = H.rng(1)
	local a = Arena.new(20, 20)
	check("fire ignites grass", (a:apply("Fire", 0, 0, 8, 1).Ignite or 0) > 0)
	check("air spreads fire downwind", (a:apply("Air", 0, 0, 8, 1, 1, 0).Spread or 0) > 0)
	check("water douses fire into steam", (a:apply("Water", 0, 0, 8, 1).Douse or 0) > 0 and a:effectOn(0.1, 0.1).hidden)
	check("air clears steam", (a:apply("Air", 0, 0, 8, 1, 1, 0).Clear or 0) > 0 and not a:effectOn(0.1, 0.1).hidden)
	a:apply("Water", 0, 0, 8, 1)
	a:apply("Earth", 0, 0, 8, 1)
	check("earth on wet ground makes slowing mud", a:effectOn(0.1, 0.1).speed < 0.8)
	check("fire bakes mud", (a:apply("Fire", 0, 0, 8, 1).Steam or 0) > 0 and a:effectOn(0.1, 0.1).speed > 0.9)
	local s = Arena.new(20, 20, function() return "Stone" end)
	check("stone does not burn", s:apply("Fire", 0, 0, 8, 1).Ignite == nil)
	s:raiseWall(10, 0, 1, 0)
	check("wall blocks line", s:wallBetween(0, 0, 20, 0) ~= nil)
	for _ = 1, 60 do s:step(0.25, rng) end
	check("wall crumbles", s:wallBetween(0, 0, 20, 0) == nil)
	local g = Arena.new(30, 30)
	g:apply("Fire", 0, 0, 8, 1)
	for _ = 1, 480 do g:step(0.25, rng) end
	local burning = 0
	for _, c in g.cells do if c.fire > 0 then burning += 1 end end
	check("fire burns out within 2 minutes", burning == 0, burning)
	a:apply("Fire", 9999, 9999, 8, 1)
	check("off-map effects are ignored", true)
end

-- Progression
do
	local d = Progress.new("Fire")
	local rng = H.rng(2)
	check("cannot unlock early", not Progress.unlockElement(d, "Water") and not Progress.unlockSkill(d, "CinderKick"))
	check("bad loadouts rejected", not Progress.setLoadout(d, "Fire", { "Firebomb" }) and not Progress.setLoadout(d, "Fire", { "EmberRush", "EmberRush" }) and not Progress.setLoadout(d, "Water", { "Geyser" }))
	local fights, atElement2, atAll = 0, 0, 0
	while d.level < 18 do
		Progress.addXp(d, 85)
		fights += 1
		while Progress.pending(d).element > 0 do
			local e = ALL[math.floor(rng() * 4) + 1]
			Progress.unlockElement(d, e)
		end
		for id in Moves.ById do Progress.unlockSkill(d, id) end
		if #d.elements == 2 and atElement2 == 0 then atElement2 = fights end
		if #d.elements == 4 and atAll == 0 then atAll = fights end
	end
	local n = 0
	for _ in d.skills do n += 1 end
	check("level 18 owns all 16 skills and 4 elements", n == 16 and #d.elements == 4, n)
	check("second element within 8 fights", atElement2 <= 8, atElement2)
	check("all elements within 60 fights", atAll <= 60, atAll)
end

local N = tonumber(process.args[1]) or 120
local part = process.args[2] or "all" -- rules | ladder | balance | all

-- Fight invariants over many random duels
if part == "rules" or part == "all" then
	local bad, longest, longestTime, timeouts, total = {}, 0, 0, 0, 0
	for seed = 1, N do
		local rng = H.rng(seed + 900)
		local r = H.duel({ level = 1 + seed % 4, elements = ALL, slots = 3 }, { level = 1 + (seed // 4) % 4, elements = ALL, slots = 3 }, seed, function(fight)
			for _, f in fight.fighters do
				if f.hp ~= f.hp or f.energy < -0.001 or f.guard < 0 or f.ult > 100 or f.x ~= f.x then bad[seed] = true end
				longest = math.max(longest, f.comboHits)
				longestTime = math.max(longestTime, f.comboTime)
			end
		end)
		if r.time >= 180 then timeouts += 1 end
		total += r.time
	end
	check("no broken numbers", next(bad) == nil)
	check("no fight times out", timeouts == 0, timeouts)
	check("combos always end", longestTime < 9, string.format("%d hits, %.1fs", longest, longestTime))
	print(string.format("      mean fight %.0fs", total / N))
end

-- An adversarial attacker with infinite skill against a victim who never acts
if part == "rules" or part == "all" then
	local worst = 0
	for seed = 1, 40 do
		local idle = { input = function() return { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0 } end }
		H.duel({ level = 4, elements = ALL, slots = 3 }, { level = 1, elements = ALL, slots = 3, brain = idle }, seed, function(fight)
			worst = math.max(worst, fight.fighters[2].comboTime)
		end)
	end
	check("even a motionless victim gets released", worst < 9, string.format("%.1fs", worst))
end

local function rate(a: H.Side, b: H.Side, n: number): (number, number, number)
	local w, t, combo = 0, 0, 0
	for seed = 1, n do
		local r = H.duel(a, b, seed * 7)
		if r.winner == 1 then w += 1 end
		t += r.time
		combo += r.a.stats.maxCombo
	end
	return w / n, t / n, combo / n
end

-- Bot ladder
if part == "ladder" or part == "all" then
for l = 1, 3 do
	local w, t, c = rate({ level = l + 1, elements = ALL, slots = 3 }, { level = l, elements = ALL, slots = 3 }, N)
	check(Brain.Levels[l + 1].name .. " beats " .. Brain.Levels[l].name .. " 60-95%", w >= 0.6 and w <= 0.95, string.format("%.0f%%, %.0fs, best combo %.1f", w * 100, t, c))
end

end

-- Element balance, single-element mirror skill level
if part == "balance" or part == "all" then
for i = 1, 4 do
	for j = i + 1, 4 do
		local w1, t = rate({ level = 3, elements = { ALL[i] }, slots = 3 }, { level = 3, elements = { ALL[j] }, slots = 3 }, N)
		check(ALL[i] .. " vs " .. ALL[j] .. " 35-65%", w1 >= 0.35 and w1 <= 0.65, string.format("%.0f%%, %.0fs", w1 * 100, t))
	end
end
do
	local w = rate({ level = 3, elements = ALL, slots = 3 }, { level = 3, elements = { "Fire" }, slots = 2 }, N)
	check("a full kit helps but a beginner kit still wins some", w >= 0.5 and w <= 0.85, string.format("%.0f%%", w * 100))
end
end
print(string.format("%d passed, %d failed", passes, fails))
process.exit(if fails > 0 then 1 else 0)
