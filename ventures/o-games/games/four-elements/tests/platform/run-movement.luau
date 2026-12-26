--!nocheck
-- The movement check against honest players on bad connections, and against cheats. Real rules, real
-- bots, the real Guard. An honest player must never be removed; a cheat must gain nothing.
local C = require("../lib/check")
local Fake = require("./fake")
local Bots = require("./bots")
local LINKS = {
	good = { delay = 0.03, jitter = 0.01, stall = 0, every = 1e9 },
	phone = { delay = 0.09, jitter = 0.05, stall = 0.3, every = 8 },
	bad = { delay = 0.16, jitter = 0.1, stall = 1, every = 6 },
}
-- One fight of `seconds`; everyone on `link`, fighter 1 cheating if asked.
local function play(link, cheat, seconds, seed)
	local g = Fake.new()
	local Guard = g.load("src/server/common/Guard")
	g.load("src/shared/content/Flags").modes.removalMoving = true
	local fight, brains, rng = Bots.fight(2, 2, 30, seed)
	local ps, devices = {}, {}
	for i, f in fight.fighters do
		ps[i] = g.join(i)
		Guard.placed(ps[i], f.x, f.z)
		devices[i] = Bots.device(fight, i, LINKS[link], if i == 1 then cheat else nil, rng)
	end
	local out = { off = 0, far = 0, steps = 0, most = 0, removed = nil, run = 0 }
	local events, dt = {}, 1 / 60
	for _ = 1, seconds * 60 do
		g.now += dt
		local inputs = Bots.think(fight, brains, dt)
		for i, f in fight.fighters do
			local seen = devices[i]:step(dt, inputs[i], events, fight.fighters[3 - i])
			local x, z = Guard.moved(ps[i], seen.x, seen.z, seen.grounded, 22 * fight:speed(f), dt)
			if i == 1 then
				local gap = Guard.gap(ps[1])
				out.steps += 1
				if gap > 0 then out.off += 1 end
				if gap > 6 then out.far += 1 end
				out.most = math.max(out.most, select(2, Guard.points(ps[1])))
				out.run += math.sqrt((x - f.x) ^ 2 + (z - f.z) ^ 2)
			end
			f.x, f.z, f.y, f.grounded = x, z, seen.y, seen.grounded
		end
		events = fight:step(dt, inputs)
		for _, e in events do if e.type == "impulse" then Guard.push(ps[e.id], e.x, e.y, e.z) end end
		for _, f in fight.fighters do f.hp = math.max(f.hp, 60) end -- keeps the fight going
		if ps[1].props.kicked then out.removed = out.steps / 60; break end
	end
	return out
end

for _, link in { "good", "phone", "bad" } do
	local removed, off, far, steps, most = 0, 0, 0, 0, 0
	for seed = 1, 16 do
		local r = play(link, nil, 240, seed)
		if r.removed then removed += 1 end
		off += r.off; far += r.far; steps += r.steps; most = math.max(most, r.most)
	end
	C.that("honest, " .. link .. " connection: nobody removed in 16 fights of 4 minutes", removed == 0 and most < 70, string.format("%d removed, highest score %.0f of 100, held back %.1f%% of the time, by over 6 studs %.2f%%", removed, most, off / steps * 100, far / steps * 100))
end
-- A cheat that walks in a straight line: what the rules believe, against what its device claims.
do
	local g = Fake.new()
	local Guard = g.load("src/server/common/Guard")
	local function dash(times, blink)
		local p = g.join(math.random(1e9))
		Guard.placed(p, 0, 0)
		local claim, x = 0, 0
		for i = 1, 600 do
			g.now += 1 / 60
			claim += 22 * times / 60
			if blink and i % 120 == 0 then claim += blink end
			x = Guard.moved(p, claim, 0, true, 22, 1 / 60)
		end
		return x / 220
	end
	local honest, two, five, jumpy = dash(1), dash(2), dash(5), dash(1, 40)
	C.that("an honest walk is followed exactly", math.abs(honest - 1) < 0.001)
	C.that("running 2 or 5 times too fast gains at most a quarter", two < 1.32 and five < 1.32, string.format("%.2f and %.2f of an honest walk", two, five))
	C.that("jumping 40 studs every 2 s gains at most a quarter", jumpy < 1.32, string.format("%.2f", jumpy))
	local p = g.join(5)
	Guard.placed(p, 0, 0)
	local x = Guard.moved(p, 50, 0, true, 22, 1 / 60)
	C.that("one leap across the arena moves the fighter at most 11 studs", x < 11, string.format("%.1f", x))
end
local caught = {}
for _, cheat in { "faster", "blink", "fly" } do
	local n, slowest = 0, 0
	for seed = 1, 10 do
		local r = play("good", cheat, 240, seed)
		if r.removed then n += 1; slowest = math.max(slowest, r.removed) end
	end
	caught[cheat] = n
	print(string.format("info  cheat %-7s in a real fight: removed in %d of 10 fights of 4 minutes, the slowest after %.0f s", cheat, n, slowest))
end
C.that("most cheats that move impossibly are removed within one fight", caught.fly >= 9 and caught.faster >= 6 and caught.blink >= 8)
C.done()
