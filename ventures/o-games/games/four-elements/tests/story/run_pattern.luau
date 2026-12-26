--!strict
-- The boss pattern system, tried with a boss that uses every kind of attack.
local C = require("../lib/check")
local Host = require("./host")
local Pupil = require("./pupil")
local Pattern = require("../../src/shared/story/Pattern")
local Shapes = require("../../src/shared/story/Shapes")

local function attack(id: string, more: any): any
	local a: any = { id = id, hit = { kind = "circle", range = 0, radius = 8 }, delay = 1, opening = 2, damage = 20 }
	for k, v in more do a[k] = v end
	return a
end
local SAMPLE: any = {
	id = "Sample", name = "Sample", element = "Fire", health = 700, size = 4, walk = 10, near = 8,
	phases = {
		{ untilHealth = 0.66, hint = "story.x", closed = 0.6, attacks = {
			attack("Slam", {}),
			attack("Dive", { hit = { kind = "lane", range = 50, width = 5 }, active = 0.5, travel = "lane", count = 3, opening = 5, leave = { time = 6, dps = 4 } }),
			attack("Wave", { hit = { kind = "ring", range = 45, width = 3 }, active = 1.2, jump = true, aim = "boss", everyone = true, guard = "no" }),
		} },
		{ untilHealth = 0.33, hint = "story.x", attacks = {
			attack("Part", { aim = "pair", minPlayers = 2, delay = 2 }),
			attack("Feathers", { aim = "random", marks = 6, count = 3, gap = 0.6, hit = { kind = "circle", range = 0, radius = 7 }, opening = 3 }),
			attack("Safe", { aim = "centre", hit = { kind = "all", range = 80, safe = { { x = 20, z = 0, radius = 8 }, { x = -20, z = 0, radius = 8 } } }, delay = 2.4, everyone = true }),
			attack("Hunt", { aim = "target", follow = 0.4, travel = "mark", y = -20, opening = 3 }),
		} },
		{ untilHealth = 0, hint = "story.x", attacks = { attack("Arm", { hit = { kind = "sweep", range = 50, width = 2.5, turn = 360 }, active = 2, jump = true, guard = "no" }), attack("Claw", { hit = { kind = "cone", range = 16, angle = 60 }, delay = 0.7, guard = "perfect" }) } },
	},
}

C.that("the sample boss is well formed", #Pattern.check(SAMPLE) == 0, table.concat(Pattern.check(SAMPLE), "; "))
do
	local bad = table.clone(SAMPLE)
	bad.phases = { { untilHealth = 0.5, hint = "x", attacks = { attack("A", { delay = 0.2 }), attack("B", { everyone = true }), attack("C", { everyone = true, hit = { kind = "cone", range = 3 } }) } } }
	C.that("mistakes in a boss's table are named", #Pattern.check(bad) == 4, table.concat(Pattern.check(bad), "; "))
end

-- Geometry
do
	local at = { x = 0, z = 0, fx = 0, fz = 1 }
	local ring: any = { kind = "ring", range = 40, width = 2 }
	C.that("a ring reaches a spot only as it passes", Shapes.inside(ring, at, 0.5, 20, 0) and not Shapes.inside(ring, at, 0, 20, 0) and not Shapes.inside(ring, at, 1, 20, 0))
	local arm: any = { kind = "sweep", range = 40, width = 2, turn = 180 }
	C.that("an arm turns", Shapes.inside(arm, at, 0, 0, 20) and Shapes.inside(arm, at, 1, 0, -20) and not Shapes.inside(arm, at, 1, 0, 20))
	local all: any = { kind = "all", range = 60, safe = { { x = 10, z = 0, radius = 5 } } }
	C.that("safe ground is safe", Shapes.inside(all, at, 0, 0, 0) and not Shapes.inside(all, at, 0, 10, 0))
end

-- One attack at a time against a statue
local function single(a: any, x: number, setup: ((any, any) -> ())?, brain: any?): (any, any, any)
	local h = Host.new({ seed = 3 })
	local me = h:add(1, Host.kit("Fire"), brain, { x, 0 })
	local b = h:boss({ id = "One", name = "One", element = "Fire", health = 500, size = 3, phases = { { untilHealth = 0, hint = "x", attacks = { a } } } })
	if setup then setup(h, me) end
	h:run(6, function() return b.mode == "open" or me.hp < 120 end)
	h:step() -- blows struck between two steps are reported with the next one
	return h, me, b
end
do
	local h, me, b = single(attack("Slam", {}), 5)
	C.that("an attack hits after its warning, not before", me.hp < 120 and h.t > 1.7 and h.t < 2, h.t)
	h, me, b = single(attack("Slam", {}), 20)
	C.that("it misses whoever is outside, then the boss is open", me.hp == 120 and b.mode == "open")
	h:run(h.t + 2.5, function() return b.mode ~= "open" end)
	C.that("the opening lasts as long as the table says", math.abs(b.t) < 0.05 and b.mode == "rest")
	local still = { input = function(_) return { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0, guard = true } end }
	h, me = single(attack("Slam", {}), 5, nil, still)
	C.that("a guard stops an ordinary attack", me.hp > 115 and (h.counts.blocked or 0) == 1, me.hp)
	h, me = single(attack("Slam", { guard = "perfect" }), 5, nil, still)
	C.that("a plain guard breaks against a heavy one", (h.counts.guardbreak or 0) == 1)
	h, me = single(attack("Slam", { guard = "no" }), 5, nil, still)
	C.that("no guard stops an unguardable one", me.hp <= 100, me.hp)
	local hop = { input = function(self) local host = self.host return { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0, jump = host.t > 1.95 and host.t < 2 } end }
	local wave = attack("Wave", { hit = { kind = "ring", range = 40, width = 2 }, active = 1, jump = true })
	h, me = single(wave, 10, nil, hop)
	C.that("a wave is jumped", me.hp == 120, me.hp)
	h, me = single(wave, 10)
	C.that("or it hits", me.hp < 120)
end

-- Phases, damage and weak spots
do
	local h = Host.new({ seed = 5 })
	local me = h:add(1, Host.kit("Fire"), nil, { 6, 0 })
	local seen: { number } = {}
	local def = table.clone(SAMPLE)
	local b = h:boss(def)
	b.f.hp = 100
	h:step()
	C.that("a burst cannot skip a phase", b.phase == 2 and b.mode == "shift" and math.abs(b.f.hp - 700 * 0.66) < 0.01, b.f.hp)
	b.f.hp = 100
	h:step()
	C.that("the next phase starts at its own threshold", b.phase == 3)
	C.that("nothing hurts it between phases", b:takes(me, {}) == 0)
	table.insert(seen, b.phase)
	local again = Host.new({ seed = 5 }):boss(SAMPLE, { phase = 2 })
	C.that("a retry starts at the phase reached", math.abs(again.f.hp - 700 * 0.66) < 0.01 and again.phase == 2)
	me.hp = 10
	h.fight:hit(b.f, me, { cooldown = 1, energy = 0, startup = 0, active = 0, recovery = 0, id = "x", name = "x", element = "Fire", damage = 1000, stun = 0, push = 0, lift = 0, shape = { kind = "sphere", range = 0 } }, 0, 0)
	C.that("a player can be knocked out", me.state == "dead")
	h:run(h.t + 5, function() return false end)
	C.that("the boss waits when nobody is left", b.mode ~= "open" and #b.marks == 0)
end

-- Whole fights with bot players
local function attempt(def: any, level: number, seed: number, memory: any, phase: number, players: number): (boolean, number, number, any)
	local h = Host.new({ seed = seed })
	local team = {}
	for i = 1, players do table.insert(team, h:add(1, Host.kit("Water"), Pupil.new(level, h.rng, memory), { 18 + 4 * i, 6 * i })) end
	local b = h:boss(def, { phase = phase, players = players })
	local won, t = h:run(400, function()
		if b.f.state == "dead" then return true end
		for _, f in team do if f.state ~= "dead" then return false end end
		return true
	end)
	return b.f.state == "dead", b.phase, t, b
end
do
	local from = os.clock()
	for name, level in Pupil.LEVELS do
		local tries, fails, long = 0, 0, 0
		for player = 1, 20 do
			local memory, phase, won = {}, 1, false
			for try = 1, 25 do
				local t
				won, phase, t = attempt(SAMPLE, level, player * 100 + try, memory, phase, 1)
				tries += 1
				long += t
				if won then break end
			end
			if not won then fails += 1 end
		end
		C.that("a " .. name .. " beats the sample boss in the end", fails == 0, string.format("%.1f tries, %.1f min", tries / 20, long / 20 / 60))
	end
	local wins, met = 0, {}
	for seed = 1, 10 do
		local won, _, _, b = attempt(SAMPLE, 4.5, seed, met, 1, 3)
		if won then wins += 1 end
	end
	local alone = {}
	for seed = 1, 5 do attempt(SAMPLE, 6, seed, alone, 2, 1) end
	C.that("three players meet the group attack and one never does", met.Part ~= nil and alone.Part == nil and alone.Feathers ~= nil, wins .. " of 10 won")
	print(string.format("bot fights took %.1f s", os.clock() - from))
end
C.done()
