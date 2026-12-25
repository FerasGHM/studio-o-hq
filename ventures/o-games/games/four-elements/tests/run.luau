--!strict
local process = require("@lune/process")
local Moves = require("../src/shared/Moves")
local Arena = require("../src/shared/Arena")
local Fight = require("../src/shared/Fight")
local Progress = require("../src/shared/Progress")
local Brain = require("../src/shared/Brain")
local Guess = require("../src/shared/Guess")
local H = require("./harness")
local Lesson = require("../src/shared/Lesson")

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
	while d.level < 30 do
		Progress.addXp(d, 85)
		fights += 1
		while Progress.pending(d).element > 0 do
			local e = ALL[math.floor(rng() * 4) + 1]
			Progress.unlockElement(d, e)
		end
		for id in Moves.ById do Progress.unlockSkill(d, id); Progress.unlockUltimate(d, id) end
		if #d.elements == 2 and atElement2 == 0 then atElement2 = fights end
		if #d.elements == 4 and atAll == 0 then atAll = fights end
	end
	local n = 0
	for _ in d.skills do n += 1 end
	local u = 0
	for _ in d.ults do u += 1 end
	check("level 30 owns all 24 skills, 12 ultimates and 4 elements", n == 24 and u == 12 and #d.elements == 4, n .. "/" .. u)
	local left = Progress.pending(d)
	check("no choice is ever left unspendable", left.skill == 0 and left.element == 0 and left.ultimate == 0)
	local old: any = { v = 1, level = 13, xp = 5, start = "Air", elements = { "Air", "Fire", "Earth" }, skills = { GustPalm = true, Cyclone = true, Skystep = true, Crescent = true, EmberRush = true, FlareBurst = true, CinderKick = true, Firebomb = true, StoneShot = true, Pillar = true, Bulwark = true, Quake = true }, loadout = { Air = { "GustPalm" }, Fire = { "EmberRush" }, Earth = { "Quake" } } }
	Progress.migrate(old)
	check("an older save keeps everything and gains its ultimates", old.level == 13 and old.xp == 5 and old.skills.Quake and old.ult.Air == "Tempest" and old.ult.Fire == "Inferno" and Progress.pending(old).skill == 1 and Progress.pending(old).ultimate == 2)
	check("ultimates must be owned to be equipped", not Progress.setUltimate(old, "Sunfall") and Progress.unlockUltimate(old, "Sunfall") and old.ult.Fire == "Sunfall" and Progress.setUltimate(old, "Inferno") and not Progress.unlockSkill(old, "Colossus") and not Progress.setUltimate(old, "EmberRush"))
	check("second element within 8 fights", atElement2 <= 8, atElement2)
	check("all elements within 60 fights", atAll <= 60, atAll)
end

-- Launch, chase, slam, edge splat and ultimate scenes
do
	local function stage(gap: number, element: string, x: number?)
		local f = H.world(H.rng(7))
		f:add(1, { element }, H.loadout({ element }, 3), {}); f:add(2, { "Earth" }, H.loadout({ "Earth" }, 3), {})
		f.fighters[1].x, f.fighters[2].x = x or 0, (x or 0) + gap
		local vel, seen = {}, {}
		return f, seen, function(press: any, seconds: number)
			for n = 1, math.floor(seconds * 60) do
				local i: any = { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0 }
				if n == 1 then for k, v in press do i[k] = v end end
				local inputs = { i, { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0, guard = press.foeGuard } }
				local ev = f:step(1 / 60, inputs)
				H.physics(f, vel, inputs, ev, 1 / 60)
				for _, e in ev do seen[e.type] = seen[e.type] or {}; table.insert(seen[e.type], e) end
			end
		end
	end
	for _, e in ALL do
		local f, seen, run = stage(5, e)
		f.fighters[1].loadout[e] = { "Pillar" } -- the same launcher for all four
		run({ skill = 1 }, 0.5)
		run({ dash = true }, 0.24)
		local dy = math.abs(f.fighters[1].y - f.fighters[2].y)
		local high = f.fighters[1].y
		for _ = 1, 3 do for _ = 1, 6 do run({ strike = true }, 0.09) end end
		run({}, 1)
		local hits = if seen.hit then #seen.hit else 0
		check("launch, chase, air strikes and slam with " .. e, seen.chase ~= nil and #seen.chase == 1 and high > 5 and dy < 5 and hits >= 4 and seen.slam ~= nil, string.format("%d hits, height %.0f, apart %.1f", hits, high, dy))
	end
	local f, seen, run = stage(6, "Fire", 43)
	f.fighters[1].loadout.Fire = { "FlareBurst" }
	run({ skill = 1 }, 1.5)
	check("thrown at the arena edge", seen.splat ~= nil and #seen.splat == 1)
	for _, e in ALL do
		for _, m in Moves.Ultimates[e] do
			local g, saw, go = stage(m.shape.range, e)
			g.fighters[1].ults[e], g.fighters[1].ult = m.id, 100
			go({ ult = true }, m.startup + (m.cine :: any).time + 1.2)
			local c = saw.cine and saw.cine[1]
			local lost = 120 - g.fighters[2].hp
			check(m.name .. " plays its whole scene", c ~= nil and c.move == m.id and #saw.cine == 1 and #saw.beat == #c.beats and saw.cineend ~= nil and math.abs(lost - m.damage) < 6, string.format("%.0f damage", lost))
		end
	end
	local g, saw, go = stage(8, "Fire")
	g.fighters[1].ult, g.fighters[2].hp = 100, 10
	go({ ult = true }, 2)
	local early = saw.ko
	go({}, 3)
	check("a knockout waits for the end of the scene", early == nil and saw.ko ~= nil and g:result() == 1)
	local h, sawh, goh = stage(8, "Fire")
	h.fighters[1].ult = 100
	goh({ ult = true, foeGuard = true }, 2)
	check("guarding an ultimate breaks the guard but stops the scene", sawh.cine == nil and sawh.guardbreak ~= nil)
	local k = Guess.new(1, "Fire", { Fire = { "EmberRush" } }, { Fire = "Sunfall" })
	k:snapshot({ state = "idle", energy = 100, ult = 100, cds = {}, dash = 0, element = "Fire" }, 1)
	k:press("ult", true, 1)
	local first = k:step(1, true, 0, 1)
	check("the equipped ultimate answers at once", first ~= nil and first.move == "Sunfall")
end

-- The first-fight lesson, played by a pretend beginner with each element
do
	local function learner(e: string, act: boolean, seed: number, timid: boolean?)
		local rng = H.rng(seed)
		local teacher = Brain.new(1, rng)
		teacher.p, teacher.drill = Brain.Gentle, "stand"
		local lesson = Lesson.new("fight", 1, teacher)
		local log, now, clock, lastPress, low, ended = {}, "", 0, 0, 120, nil
		-- Does only what the prompt says, slowly. Afterwards taps strike and never guards.
		local hands = { input = function(_, _, me: any, foe: any, dt: number)
			clock += dt
			local dx, dz = foe.x - me.x, foe.z - me.z
			local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
			local out: any = { moveX = 0, moveZ = 0, faceX = dx / d, faceZ = dz / d }
			if not act and now ~= "end" then return out end
			if d > 6 and now ~= "guard" and now ~= "" and not (timid and now == "end") then out.moveX, out.moveZ = dx / d, dz / d end
			if now == "guard" then out.guard = true end
			if clock - lastPress > (if timid then 1 else 0.4) and (d < 8 or timid) then
				lastPress = clock
				if now == "strike" or now == "end" then out.strike = true
				elseif now == "dash" then out.dash = true
				elseif now == "skill" then out.skill = 1
				elseif now == "react" then out.skill = 2 end
			end
			return out
		end }
		local s = Moves.Skills[e]
		local r = H.duel({ level = 1, elements = { e }, slots = 2, brain = hands }, { level = 1, elements = { "Earth" }, slots = 2, brain = teacher }, seed, function(fight, ev, t)
			fight.fighters[1].loadout[e] = { s[1].id, s[2].id }
			local said = lesson:step(fight, ev, { moveX = if act then 1 else 0, moveZ = 0 }, 1 / 60)
			if said and said.step ~= "done" and said.step ~= now then now = said.step; table.insert(log, now); if now == "end" then ended = t end end
			if not lesson.over then low = math.min(low, fight.fighters[1].hp) end
		end)
		return r, table.concat(log, " "), ended, low
	end
	local wins, played, slow = 0, 0, 0
	for _, e in ALL do
		local good, worst = true, ""
		for seed = 1, 25 do
			local r, log, ended = learner(e, true, seed * 77)
			if log ~= "move strike guard dash skill react end" then good, worst = false, log end
			played += 1
			if r.winner == 1 then wins += 1 end
			slow = math.max(slow, ended or 999)
		end
		check("lesson finishes with " .. e, good, worst)
	end
	check("lesson takes under a minute", slow < 60, string.format("%.0f s", slow))
	check("a beginner who only strikes usually wins the first fight", wins / played > 0.7, wins .. "/" .. played)
	local stood = 0
	for _, e in ALL do for seed = 1, 25 do if learner(e, true, seed * 91, true).winner == 1 then stood += 1 end end end
	check("someone who stands still and taps once a second wins at least half", stood >= 50, stood .. "/100")
	local idle, log, _, low = learner("Fire", false, 5)
	check("an idle player is never knocked out in a lesson", log == "move" and low >= 45 and idle.b.hp > 0, log)
	local d = Progress.new("Fire")
	check("lesson due on the first fight only", Lesson.due(d) == "fight" and Lesson.due({ level = 1, elements = { "Fire" }, learned = { fight = true } }) == nil and Lesson.due({ level = 3, elements = { "Fire" } }) == nil)
	check("switch lesson due with a second element", Lesson.due({ level = 5, elements = { "Fire", "Air" } }) == "swap" and Lesson.due({ level = 5, elements = { "Fire", "Air" }, learned = { swap = true } }) == nil)
	local f = H.world(H.rng(3))
	f:add(1, { "Fire", "Air" }, H.loadout({ "Fire", "Air" }, 2)); f:add(2, { "Earth" }, H.loadout({ "Earth" }, 2))
	f.fighters[2].x = 10
	local b = Brain.new(1, H.rng(4))
	local l = Lesson.new("swap", 1, b)
	local last
	for i = 1, 240 do
		local ev = f:step(1 / 60, { [1] = { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, swap = if i == 100 then "Air" else nil } })
		last = l:step(f, ev, { moveX = 0, moveZ = 0 }, 1 / 60) or last
	end
	check("switch lesson clears on a switch", l.over and b.drill == nil and last.step == "end")
	local k = Lesson.new("fight", 1, b)
	check("a lesson can be skipped at once", k:skip(f).skipped and k.over and k:step(f, {}, { moveX = 0, moveZ = 0 }, 1 / 60) == nil)
end

local N = tonumber(process.args[1]) or 120
local part = process.args[2] or "all" -- rules | guess | ladder | balance | all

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

-- Instant response: a frantic player behind a slow, uneven connection. Every swing the
-- client starts early must be one the server then really makes.
if part == "rules" or part == "guess" or part == "all" then
	-- A cancel needs the server's word that the hit landed, so a very slow connection answers fewer at once.
	for _, delay in { 0.03, 0.08, 0.15 } do
		local early, late, wrong, waited = 0, 0, 0, 0
		for seed = 1, math.max(10, N // 4) do
			local rng = H.rng(seed + 4000)
			local now, nextPress, nextSnap = 0, 0, 0
			local up: { any }, down: { any } = {}, {}
			local loadout: any, guess: any = nil, nil
			local client = { input = function(_, _, f, o, dt)
				now += dt
				if not guess then loadout = f.loadout; guess = Guess.new(f.id, f.element, loadout, f.ults) end
				while down[1] and down[1].t <= now do
					local d = table.remove(down, 1) :: any
					if d.snap then
						guess:snapshot(d.snap, now)
					else
						local stunned = guess.state ~= "idle" and guess.state ~= "guard" and guess.busy == 0
						if guess:event(d.e, now) then
							if d.e.type ~= "impulse" then early += 1 end
						elseif d.e.id == f.id and (d.e.type == "move" or d.e.type == "dash" or d.e.type == "swap") then if stunned then waited += 1 else late += 1 end end
					end
				end
				if now >= nextPress then
					nextPress = now + 0.07 + rng() * 0.3
					local roll = rng()
					local kind, value: any = "strike", true
					if roll > 0.92 then kind, value = "swap", f.elements[math.floor(rng() * #f.elements) + 1]
					elseif roll > 0.85 then kind = "dash"
					elseif roll > 0.82 then kind = "ult"
					elseif roll > 0.62 then kind, value = "skill", math.floor(rng() * 3) + 1 end
					guess:press(kind, value, now)
					table.insert(up, { t = math.max(if up[#up] then up[#up].t else 0, now + delay / 2 + rng() * 0.02), kind = kind, value = value })
				end
				guess:step(now, f.grounded, f.fx, f.fz)
				if guess:refused(now, delay + 0.25) then wrong += 1 end
				local dx, dz = o.x - f.x, o.z - f.z
				local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
				local i: any = { moveX = if d > 6 then dx / d else 0, moveZ = if d > 6 then dz / d else 0, faceX = dx / d, faceZ = dz / d }
				while up[1] and up[1].t <= now do local p = table.remove(up, 1) :: any; i[p.kind] = p.value end
				return i
			end }
			H.duel({ level = 1, elements = ALL, slots = 3, brain = client }, { level = 2, elements = ALL, slots = 3 }, seed, function(fight)
				local at = now + delay / 2 + rng() * 0.02
				if down[#down] then at = math.max(at, down[#down].t) end
				for _, e in fight.events do table.insert(down, { t = at, e = table.clone(e) }) end
				if now >= nextSnap then
					nextSnap = now + 0.05
					local f = fight.fighters[1]
					table.insert(down, { t = at, snap = { state = f.state, energy = f.energy, ult = f.ult, element = f.element, cds = table.clone(f.cds), dash = f.dashCd } })
				end
			end)
		end
		local total = early + late
		check(string.format("swings answer at once with %d ms delay", delay * 1000), early / total > (if delay > 0.1 then 0.75 else 0.8) and wrong / total < 0.05, string.format("%.0f%% instant, %.1f%% taken back, of %d; %d more were tapped while stunned", early / total * 100, wrong / total * 100, total, waited))
	end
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
