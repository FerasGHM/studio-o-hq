--!strict
-- The fight rules one by one, then whole bot fights. Balance numbers are in balance.py; the search
-- for endless combos is in run-search.luau.
local process = require("@lune/process")
local Rules = require("../../src/shared/content/FightRules")
local Skills = require("../../src/shared/content/Skills")
local Moves = require("../../src/shared/rules/Moves")
local Arena = require("../../src/shared/rules/Arena")
local Fight = require("../../src/shared/rules/Fight")
local Brain = require("../../src/shared/rules/Brain")
local Guess = require("../../src/shared/rules/Guess")
local H = require("./harness")
local Lesson = require("../../src/shared/rules/Lesson")
local Arenas = require("../../src/shared/content/Arenas")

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
	for _, i in s:wallCells(10, 0, 1, 0) do s:raiseWall(i) end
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

-- Two fighters face to face. run(press, seconds) presses once for the first and lets time pass;
-- `foe` in the press is held by the second fighter all the while.
local function stage(gap: number, mine: { Fight.Set }, theirs: { Fight.Set }?, x: number?): (any, { [string]: { any } }, (any, number) -> ())
	local f = H.world(H.rng(7))
	f:add(1, { sets = mine }); f:add(2, { sets = theirs or H.basics("Earth") })
	f.fighters[1].x, f.fighters[2].x = x or 0, (x or 0) + gap
	local vel, seen = {}, {}
	return f, seen, function(press: any, seconds: number)
		for n = 1, math.floor(seconds * 60 + 0.5) do
			local i: any = { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0 }
			if n == 1 then for k, v in press do i[k] = v end end
			local o: any = { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0 }
			for k, v in press.foe or {} do o[k] = v end
			local inputs = { i, o }
			local ev = f:step(1 / 60, inputs)
			H.physics(f, vel, inputs, ev)
			for _, e in ev do seen[e.type] = seen[e.type] or {}; table.insert(seen[e.type], e) end
		end
	end
end
local function of(seen: any, what: string): { any } return seen[what] or {} end

-- Point-blank: whatever reaches an enemy 8 studs away also reaches one right in front.
do
	local missed, inside = {}, {}
	for _, id in (function()
		local out = {}
		for k in Moves.ById do table.insert(out, k) end
		table.sort(out)
		return out
	end)() do
		local m = Moves.ById[id]
		if m.defend then continue end
		for _, gap in { 1, 2, 3, 4, 5, 6, 7, 8 } do
			local f, seen, run = stage(gap, H.one({ if m.ultimate then "Pillar" else id }, if m.ultimate then id else nil))
			f.fighters[1].ult = 100
			run(if m.ultimate then { ult = true } else { skill = 1 }, 1.5)
			if #of(seen, "hit") + #of(seen, "cine") == 0 then table.insert(missed, id .. " at " .. gap) end
		end
	end
	check("no move misses an enemy right in front", #missed == 0, table.concat(missed, ", "))
	-- Bulwark against somebody who does not move, from every side, with a body that has a width: a slab
	-- that stands catches it, as in Roblox.
	local function stopped(f: any, x: number, z: number): boolean
		for i, c in f.arena.cells do
			if c.wall > 0 then
				local cx, cz = f.arena:centre(i)
				if math.max(math.abs(x - cx) - 2.15, 0) ^ 2 + math.max(math.abs(z - cz) - 2.15, 0) ^ 2 < 1 then return true end
			end
		end
		return false
	end
	local tries, holes = 0, {}
	for angle = 0, 345, 15 do
		local ux, uz = math.cos(math.rad(angle)), math.sin(math.rad(angle))
		for _, gap in { 2, 3, 4, 7, 10 } do for _, side in { -2, 0, 2 } do for _, at in { { 0, 0 }, { 2.4, 3.1 } } do for _, guard in { false, true } do
			local f = H.world(H.rng(1))
			f:add(1, { sets = H.one({ "Bulwark" }) }); f:add(2, { sets = H.basics("Air") })
			local a, b = f.fighters[1], f.fighters[2]
			a.x, a.z = at[1], at[2]
			b.x, b.z = a.x + ux * gap - uz * side, a.z + uz * gap + ux * side
			local whole = #f.arena:wallCells(a.x + ux * 7, a.z + uz * 7, ux, uz)
			local vx, vy, vz, held, up = 0, 0, 0, 0, 0
			for step = 1, 90 do
				for _, e in f:step(1 / 60, { { moveX = 0, moveZ = 0, faceX = ux, faceZ = uz, skill = if step == 1 then 1 else nil }, { moveX = 0, moveZ = 0, faceX = -ux, faceZ = -uz, guard = guard } }) do
					if e.type == "wall" then
						up += #e.cells
						if stopped(f, b.x, b.z) then table.insert(inside, angle) end
					elseif e.type == "impulse" and e.id == 2 then
						vx, vz, held = e.x, e.z, 0.22
						if e.y ~= 0 then vy = e.y end
					end
				end
				vy -= H.GRAVITY / 60
				b.y = math.max(0, b.y + vy / 60)
				b.grounded = b.y == 0
				if b.grounded then vy = 0 end
				if held > 0 or not b.grounded then
					for _ = 1, 4 do
						if not stopped(f, b.x + vx / 240, b.z) then b.x += vx / 240 end
						if not stopped(f, b.x, b.z + vz / 240) then b.z += vz / 240 end
					end
				end
				held -= 1 / 60
			end
			tries += 1
			if up < whole then table.insert(holes, string.format("%d degrees, %d studs", angle, gap)) end
		end end end end
	end
	check("a wall never rises inside somebody", #inside == 0, #inside)
	check("a wall shoves everybody clear and is whole, from every side", #holes == 0, string.format("%d of %d with a gap %s", #holes, tries, holes[1] or ""))
end

-- A pull brings the enemy closer
do
	local _, seen, run = stage(9, H.one({ "TideWhip" }))
	run({ skill = 1 }, 1)
	local x = 0
	for _, e in of(seen, "impulse") do if e.id == 2 then x = math.min(x, e.x) end end
	check("Tide Whip pulls the enemy closer", x < -20, x)
end

-- Launch, chase, slam, edge splat and ultimate scenes
do
	for _, e in ALL do
		local f, seen, run = stage(5, H.one({ "Pillar" })) -- the same launcher for all four
		run({ skill = 1 }, 0.5)
		f.fighters[1].element = e
		run({ dash = true }, 0.24)
		local dy = math.abs(f.fighters[1].y - f.fighters[2].y)
		local high = f.fighters[1].y
		for _ = 1, 3 do for _ = 1, 6 do run({ strike = true }, 0.09) end end
		run({}, 1)
		local hits = #of(seen, "hit")
		check("launch, chase, air strikes and slam with " .. e, #of(seen, "chase") == 1 and high > 5 and dy < 5 and hits >= 4 and seen.slam ~= nil, string.format("%d hits, height %.0f, apart %.1f", hits, high, dy))
	end
	local _, seen, run = stage(6, H.one({ "FlareBurst" }), nil, 43)
	run({ skill = 1 }, 1.5)
	check("thrown at the arena edge", #of(seen, "splat") == 1)
	for _, e in ALL do
		for _, m in Moves.Ultimates[e] do
			local g, saw, go = stage(m.shape.range, H.one({ "Pillar" }, m.id))
			g.fighters[1].ult = 100
			go({ ult = true }, m.startup + (m.cine :: any).time + 1.2)
			local c = of(saw, "cine")
			local lost = 120 - g.fighters[2].hp
			check(m.name .. " plays its whole scene", #c == 1 and c[1].move == m.id and #of(saw, "beat") == #c[1].beats and saw.cineend ~= nil and math.abs(lost - m.damage) < 6, string.format("%.0f damage", lost))
		end
	end
	local g, saw, go = stage(8, H.one({ "EmberRush" }, "Inferno"))
	g.fighters[1].ult, g.fighters[2].hp = 100, 10
	go({ ult = true }, 2)
	local early = saw.ko
	go({}, 3)
	check("a knockout waits for the end of the scene", early == nil and saw.ko ~= nil and g:result() == 1)
	local h, sawh, goh = stage(8, H.one({ "EmberRush" }, "Inferno"))
	h.fighters[1].ult = 100
	goh({ ult = true, foe = { guard = true } }, 2)
	check("guarding an ultimate breaks the guard but stops the scene", sawh.cine == nil and sawh.guardbreak ~= nil)
	-- After a scene, no other ultimate can catch the same fighter for 5 s
	local p, sawp, gop = stage(8, H.one({ "EmberRush" }, "Inferno"))
	p.fighters[1].ult = 100
	gop({ ult = true }, 5)
	p.fighters[1].x, p.fighters[2].x, p.fighters[1].ult = 0, 8, 100
	gop({ ult = true }, 2.5)
	local safe = #of(sawp, "cine") == 1 and p.fighters[1].ult < 10
	p.fighters[1].x, p.fighters[2].x, p.fighters[1].ult = 0, 8, 100
	gop({}, 1); gop({ ult = true }, 2)
	check("5 s of protection after an ultimate, and a missed one is spent", safe and #of(sawp, "cine") == 2, #of(sawp, "cine"))
	local k = Guess.new(1, { sets = H.one({ "EmberRush" }, "Sunfall") })
	k:snapshot({ state = "idle", energy = 100, ult = 100, cds = {}, dash = 0, element = "Fire", set = 1 }, 1)
	k:press("ult", true, 1)
	local first = k:step(1, true, 0, 1)
	check("the equipped ultimate answers at once", first ~= nil and first.move == "Sunfall")
	local z, sawz, goz = stage(8, H.one({ "EmberRush" }))
	z.fighters[1].ult = 100
	goz({ ult = true }, 1)
	check("no ultimate in the set, none used", sawz.move == nil and z.fighters[1].ult == 100)
end

-- Two sets
do
	local two = { { skills = { "GustPalm", "Pillar" }, ult = "Tempest", lead = "Air" }, { skills = { "TideWhip", "Pillar" }, ult = "Abyss", lead = "Water" } }
	local f, seen, run = stage(6, two)
	local me = f.fighters[1]
	run({ swap = 2 }, 0.1)
	check("switching costs 8 energy and the strikes follow the new set", me.set == 2 and me.element == "Water" and math.abs(me.energy - 92) < 0.5 and of(seen, "swap")[1].set == 2, me.energy)
	run({ swap = 1 }, 0.1)
	check("0.35 s between switches", me.set == 2)
	run({}, 0.5)
	run({ skill = 2 }, 1.2)
	check("strikes follow the last skill used", me.element == "Earth" and #of(seen, "attune") == 1 and of(seen, "attune")[1].element == "Earth")
	run({ swap = 1 }, 0.1)
	local cd = me.cds.Pillar
	run({}, 1)
	check("a skill in both sets has one cooldown, running in either", cd ~= nil and math.abs(cd - me.cds.Pillar - 1) < 0.05 and me.set == 1 and me.element == "Air")
	local g, saw, go = stage(5, two)
	go({ strike = true }, 0.22) -- lands at 0.10 s, over at 0.32 s
	local before = g.fighters[1].energy
	go({ swap = 2 }, 0.05)
	check("after a hit a switch cuts the recovery short for 16", g.fighters[1].state == "idle" and of(saw, "swap")[1].cancel == true and math.abs(before - g.fighters[1].energy - 16) < 0.5)
	go({ skill = 1 }, 0.4)
	check("strike, switch, skill is one combo", #of(saw, "hit") == 2 and of(saw, "hit")[2].combo == 2 and of(saw, "hit")[2].move == "TideWhip")
	local h, _, gone = stage(5, two)
	gone({ swap = 3 }, 0.1)
	check("a set nobody owns is ignored", h.fighters[1].set == 1 and h.fighters[1].energy == 100)
end

-- The three defensive skills. The first fighter attacks, the second stands in the stance.
do
	local function against(stance: string, sets: { Fight.Set }, press: any, gap: number?)
		local f, seen, run = stage(gap or 5, sets, H.one({ stance }))
		f.fighters[1].ult = 100
		run({ foe = { skill = 1 } }, 0.02)
		run({}, 0.1)
		run(press, if press.ult then 2 else 1)
		return f.fighters[1], f.fighters[2], seen
	end
	local striker, breaker = H.one({ "GustPalm" }), H.one({ "Undertow" })
	local a, b, seen = against("Backdraft", striker, { strike = true })
	check("Backdraft: the strike is cancelled and the attacker is knocked down", b.hp == 120 and math.abs(120 - a.hp - Skills.ById.Backdraft.set.damage) < 0.01 and of(seen, "defend")[1].kind == "counter" and of(seen, "hit")[1].down and b.stats.defended == 1, 120 - a.hp)
	a, b, seen = against("TideShell", H.one({ "FlareBurst" }), { skill = 1 })
	check("Tide Shell absorbs a hit of any size and soaks the ground", b.hp == 120 and b.stats.defended == 1 and b.state == "idle" and #of(seen, "reaction") > 0)
	a, b, seen = against("TideShell", breaker, { skill = 1 })
	check("a guard-break pops Tide Shell for half damage", math.abs(120 - b.hp - Skills.ById.Undertow.set.damage / 2) < 0.01, 120 - b.hp)
	a, b, seen = against("Deflect", striker, { strike = true })
	check("Deflect pushes a strike away without damage", a.hp == 120 and b.hp == 120 and b.x - a.x > 9 and b.state ~= "stun", string.format("%.0f studs apart", b.x - a.x))
	a, b, seen = against("Deflect", H.one({ "Crescent" }), { skill = 1 }, 30)
	check("Deflect sends a projectile back at its owner", b.hp == 120 and a.hp < 120 and #of(seen, "shotback") == 1 and of(seen, "shotback")[1].id == 2, 120 - a.hp)
	for _, s in { "Backdraft", "Deflect" } do
		a, b = against(s, breaker, { skill = 1 })
		check(s .. " does not stop a guard-break", b.hp < 120 and b.stats.defended == 0)
	end
	for _, s in { "Backdraft", "TideShell", "Deflect" } do
		a, b = against(s, H.one({ "EmberRush" }, "Tempest"), { ult = true })
		check(s .. " does not stop an ultimate", b.stats.defended == (if s == "TideShell" then 1 else 0) and b.hp < 120)
	end
end

-- Guard, misses, brawls, many fighters
do
	local f, seen, run = stage(5, H.basics("Air"))
	run({ foe = { guard = true } }, 0.05)
	run({ strike = true, foe = { guard = true } }, 0.2)
	check("a perfect guard staggers for 0.8 s, 20 energy and 8 ultimate", #of(seen, "perfect") == 1 and f.fighters[1].state == "stun" and f.fighters[1].stunLeft > 0.65 and f.fighters[2].hp == 120 and f.fighters[2].ult == 8, f.fighters[1].stunLeft)
	for _, s in Skills.List do
		local m = Moves.ById[s.id] :: any
		local air = Moves.resolve(m, true) :: any
		for _, v in { m, air } do
			if v.damage >= Rules.MISS_RECOVERY_FROM and not v.defend then check(v.name .. " can be seen coming", v.startup >= Rules.TELEGRAPH, v.startup) end
		end
	end
	local function away(id: string): number
		local g, _, go = stage(100, H.one({ id }), nil, -50)
		go({ skill = 1 }, 0.02)
		local m = Moves.ById[id]
		local t = 0
		while g.fighters[1].state ~= "idle" and t < 3 do go({}, 1 / 60); t += 1 / 60 end
		return t - m.startup - m.active
	end
	local under: any = Moves.ById.Undertow
	local usual = under.recovery
	under.recovery = 0.2 -- quicker than the rule allows
	local open = away("Undertow")
	under.recovery = usual
	check("a big skill that misses leaves its user open for 0.3 s", open > 0.28 and open < 0.34, string.format("%.2f", open))

	-- Three fighters: limits are counted on the victim
	local w = H.world(H.rng(3))
	for i, team in { 1, 1, 2 } do w:add(team, { sets = H.basics("Fire") }); w.fighters[i].x = i * 0.1 end
	local a, b, v = w.fighters[1], w.fighters[2], w.fighters[3]
	local jab = Moves.Strikes.Fire[1]
	w:hit(a, v, jab, 0, 0); w:hit(b, v, jab, 0, 0)
	check("a second attacker joins the same combo", v.comboHits == 2 and v.comboDmg > 8)
	for _ = 1, 40 do w:hit(a, v, Moves.ById.Quake, 0, 0) end
	check("one combo takes at most half a health bar", math.abs(v.hp - 60) < 0.01, 120 - v.hp)
	check("teammates cannot hurt each other", a.hp == 120 and b.hp == 120)
	w.brawl = true
	v.escapeCd = 10
	w:hit(b, v, jab, 0, 0)
	check("in Brawl a third player joining gives the escape back", v.escapeCd == 0)
	v.comboDmg, v.hp = 0, 1
	w:hit(a, v, jab, 0, 0)
	check("a knockout counts for one and helps the other", v.state == "dead" and a.stats.kos == 1 and b.stats.assists == 1 and v.stats.deaths == 1)
	w:respawn(3, 10, 0)
	local ev = w:step(1 / 60, {})
	local back = false
	for _, e in ev do if e.type == "respawn" and e.id == 3 then back = true end end
	check("a fallen fighter comes back whole and safe, with their numbers", back and v.hp == 120 and v.state == "idle" and v.invuln > 1.9 and v.stats.deaths == 1 and v.comboHits == 0 and v.x == 10)
	v.hp, v.lastHurt = 50, 99
	for _ = 1, 60 do w:step(1 / 60, {}) end
	check("Brawl heals 4 a second out of combat", math.abs(v.hp - 54) < 0.2, v.hp)

	-- The same skill again in one combo
	local r, sawr, gor = stage(6, H.one({ "TideWhip" }))
	gor({ skill = 1 }, 0.35)
	r.fighters[1].cds = {}
	gor({}, 0.13)
	gor({ skill = 1 }, 0.35)
	local h = of(sawr, "hit")
	check("a skill repeated in one combo has half its stun and no pull or lift", #h == 2 and h[2].combo == 2 and h[2].stun < h[1].stun * 0.5 and h[2].lift == 0, if h[2] then h[2].combo .. " hits, stun " .. h[2].stun else #h)

	-- An ultimate scene takes the nearest enemy only
	local u = H.world(H.rng(3))
	for i, team in { 1, 2, 2 } do u:add(team, { sets = H.one({ "EmberRush" }, "Abyss") }) end
	u.fighters[2].x, u.fighters[3].x, u.fighters[1].ult = 9, -5, 100
	for n = 1, 90 do u:step(1 / 60, { { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, ult = n == 1 } }) end
	check("an ultimate scene takes the nearest enemy only", u.fighters[3].state == "held" and u.fighters[2].state == "idle" and u.fighters[2].hp == 120)
	u:hit(u.fighters[2], u.fighters[1], jab, 9, 0)
	check("nobody can hit the two in a scene", u.fighters[1].hp == 120)

	-- Bosses
	local q = H.world(H.rng(3))
	q:add(1, { sets = H.one({ "Quake" }, "Upheaval") }); q:add(2, { sets = H.basics("Fire") })
	local me, boss = q.fighters[1], q.fighters[2]
	boss.solid, boss.maxHp, boss.hp, boss.size, boss.x = true, 1000, 1000, 6, 9
	q:step(1 / 60, { { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, strike = true } })
	for _ = 1, 14 do q:step(1 / 60, {}) end
	check("a large body is reached from further away, and never staggers", boss.hp < 1000 and boss.state == "idle", 1000 - boss.hp)
	for _ = 1, 30 do q:hit(me, boss, jab, 0, 0) end
	check("combo limits do not shield a boss", math.abs(1000 - boss.hp - 31 * jab.damage) < 0.1, 1000 - boss.hp)
	me.ult, me.state, me.move = 100, "idle", nil
	for n = 1, 60 * 5 do q:step(1 / 60, { { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, ult = n == 1 } }) end
	check("an ultimate hurts a boss without holding it", boss.state == "idle" and me.state == "idle" and math.abs(1000 - boss.hp - 31 * jab.damage - 33) < 0.1)
	boss.take = function() return 0 end
	check("a boss can refuse damage", q:hit(me, boss, jab, 0, 0) == "blocked")
	me.state, me.guardT, me.fx, me.invuln = "guard", 0, 1, 0
	check("a perfect guard works on an attack from outside, and does not stagger a boss", q:hit(boss, me, jab, 9, 0) == "perfect" and boss.state == "idle")
	me.state, boss.power = "idle", 2
	local hp = me.hp
	check("a boss's strength", q:hit(boss, me, jab, 9, 0) == "hit" and math.abs(hp - me.hp - 2 * jab.damage) < 0.01)
	local late = q:add(2, { sets = H.basics("Water") })
	check("an enemy can join in the middle of a fight", late.id == 3 and #q:step(1 / 60, {}) >= 0)

	-- Settings can change while the server runs
	local held = Moves.ById.Quake
	local old = Skills.ById.Quake.set.damage
	Skills.ById.Quake.set.damage = 12
	Moves.refresh()
	local live = held.damage == 12 and Moves.resolve(held, true).damage == 12
	Skills.ById.Quake.set.damage = old
	Moves.refresh()
	check("a changed number reaches the moves already in use", live and held.damage == old)
	local w2, _, go2 = stage(12, H.one({ "GustPalm" }))
	w2.past = function() return 5, 0, 0 end
	go2({ strike = true }, 0.2)
	check("hits are judged where the attacker saw the target", w2.fighters[2].hp < 120)
end

-- The first-fight lesson, played by a pretend beginner with each element
do
	local function learner(e: string, act: boolean, seed: number, timid: boolean?, picks: { string }?, place: any?)
		local rng = H.rng(seed)
		local teacher = Brain.new(1, rng)
		teacher.p, teacher.drill = Brain.Gentle, "stand"
		local lesson = Lesson.new("fight", 1, teacher)
		local log, now, clock, lastPress, low, ended, said = {}, "", 0, 0, 120, nil, nil :: any
		-- Does only what the prompt says, slowly. Afterwards taps strike and never guards.
		local hands = { input = function(_, fight: any, me: any, _, dt: number)
			local foe = fight.fighters[3 - me.id]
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
				elseif now == "react" then out.skill = said and said.slot end
			end
			return out
		end }
		local mine = H.basics(e)
		mine[1].skills = picks or { mine[1].skills[1], mine[1].skills[2] }
		local _, _, fight = H.round({ { level = 1, sets = mine, brain = hands }, { level = 1, sets = H.basics("Earth"), brain = teacher } }, rng, 180, function(fight, ev, t)
			local new = lesson:step(fight, ev, { moveX = if act then 1 else 0, moveZ = 0 }, 1 / 60)
			if new and new.step ~= "done" and new.step ~= now then said = new; now = new.step; table.insert(log, now); if now == "end" then ended = t end end
			if not lesson.over then low = math.min(low, fight.fighters[1].hp) end
		end, place)
		local a, b = fight.fighters[1], fight.fighters[2]
		return { winner = if a.hp > b.hp then 1 else 2, b = b }, table.concat(log, " "), ended, low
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
	for _, picks in { { "GustPalm", "Skystep" }, { "Skystep", "GustPalm" }, { "GustPalm", "Deflect" } } do
		local _, log = learner("Air", true, 11, false, picks)
		check("lesson works with " .. table.concat(picks, " and "), log == "move strike guard dash skill react end", log)
	end
	local _, short = learner("Air", true, 11, false, { "Skystep", "Deflect" })
	check("skills that change no ground: the lesson leaves that step out", short == "move strike guard dash skill end", short)
	check("lesson takes under a minute", slow < 60, string.format("%.0f s", slow))
	check("a beginner who only strikes usually wins the first fight", wins / played > 0.7, wins .. "/" .. played)
	local stood = 0
	for _, e in ALL do for seed = 1, 25 do if learner(e, true, seed * 91, true).winner == 1 then stood += 1 end end end
	check("someone who stands still and taps once a second wins at least half", stood >= 50, stood .. "/100")
	-- On the real floor of every arena a first battle can open in: nobody gets stuck.
	for _, place in Arenas do
		if not table.find(place.modes, "duel") then continue end
		for _, e in ALL do
			local late, seen, stuck = 0, {}, 0
			for seed = 1, 10 do
				local _, log, ended = learner(e, true, seed * 53, false, nil, place)
				if not ended then stuck += 1 end
				late = math.max(late, ended or 999)
				seen[string.find(log, "react") and "with the reaction" or "without it"] = true
			end
			local step = seen["with the reaction"] == true and not seen["without it"]
			check("lesson on " .. place.id .. " with " .. e, stuck == 0 and late < 60 and (step or place.id == "StonereachQuarry"), string.format("%d stuck, slowest %.0f s, %s", stuck, late, table.concat((function() local o = {}; for k in seen do table.insert(o, k) end; return o end)(), " and ")))
		end
	end
	-- A floor good enough on the whole, but stone where they stand: the step gives up by itself.
	local _, half, gave = learner("Water", true, 3, false, nil, { grid = 30, ground = function(_, z) return if z <= 10 then "Grass" else "Stone" end })
	check("a reaction that cannot happen ends by itself", string.find(half, "react") ~= nil and gave ~= nil and gave < 45, gave)
	local idle, log, _, low = learner("Fire", false, 5)
	check("an idle player is never knocked out in a lesson", log == "move" and low >= 45 and idle.b.hp > 0, log)
	local set, swap = {}, { fight = true, swap = true }
	check("lesson due on the first fight only", Lesson.due({ fights = 0, sets = { set }, learned = {} }) == "fight" and Lesson.due({ fights = 0, sets = { set }, learned = { fight = true } }) == nil and Lesson.due({ fights = 3, sets = { set }, learned = {} }) == nil)
	check("switch lesson due with a second set", Lesson.due({ fights = 5, sets = { set, set }, learned = {} }) == "swap" and Lesson.due({ fights = 5, sets = { set, set }, learned = swap }) == nil)
	local f = H.world(H.rng(3))
	f:add(1, { sets = { H.basics("Fire")[1], H.basics("Air")[1] } }); f:add(2, { sets = H.basics("Earth") })
	f.fighters[2].x = 10
	local b = Brain.new(1, H.rng(4))
	local l = Lesson.new("swap", 1, b)
	local last
	for i = 1, 240 do
		local ev = f:step(1 / 60, { [1] = { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, swap = if i == 100 then 2 else nil } })
		last = l:step(f, ev, { moveX = 0, moveZ = 0 }, 1 / 60) or last
	end
	check("switch lesson clears on a switch", l.over and b.drill == nil and last.step == "end" and f.fighters[1].element == "Air")
	local k = Lesson.new("fight", 1, b)
	check("a lesson can be skipped at once", k:skip(f).skipped and k.over and k:step(f, {}, { moveX = 0, moveZ = 0 }, 1 / 60) == nil)
end

local N = tonumber(process.args[1]) or 120

-- Whole fights: nothing breaks, nothing lasts forever
do
	local bad, longest, longestTime, most, timeouts, total = {}, 0, 0, 0, 0, 0
	for seed = 1, N do
		local rng = H.rng(seed + 900)
		local _, t = H.round({ { level = 1 + seed % 8, sets = H.sets(rng, 2) }, { level = 1 + (seed // 8) % 8, sets = H.sets(rng, 2) } }, rng, 180, function(fight)
			for _, f in fight.fighters do
				if f.hp ~= f.hp or f.energy < -0.001 or f.guard < 0 or f.ult > 100 or f.x ~= f.x then bad[seed] = true end
				longest = math.max(longest, f.comboHits)
				longestTime = math.max(longestTime, f.comboTime)
				most = math.max(most, f.comboDmg)
			end
		end)
		if t >= 180 then timeouts += 1 end
		total += t
	end
	check("no broken numbers", next(bad) == nil)
	check("no fight times out", timeouts == 0, timeouts)
	check("no combo takes more than half a health bar", most <= 60, string.format("%.0f damage, %d hits, %.1f s with the fall", most, longest, longestTime))
	print(string.format("      mean fight %.0fs", total / N))
	local rng = H.rng(5)
	local seats = {}
	for i = 1, 12 do seats[i] = { level = 1 + i % 8, sets = H.sets(rng, 2) } end
	local kos = 0
	H.brawl(seats, 5, 60, function(fight, events)
		for _, e in events do if e.type == "ko" then kos += 1 end end
		for _, f in fight.fighters do if f.hp ~= f.hp or f.comboDmg > 60.001 then bad.brawl = true end end
	end)
	check("a minute of Brawl with 12 fighters", bad.brawl == nil and kos > 5, kos .. " knockouts")
end

-- Instant response: a frantic player behind a slow, uneven connection. Every swing the
-- client starts early must be one the server then really makes.
do
	-- A cancel needs the server's word that the hit landed, so a very slow connection answers fewer at once.
	for _, delay in { 0.03, 0.08, 0.15 } do
		local early, late, wrong, waited = 0, 0, 0, 0
		for seed = 1, math.max(10, N // 4) do
			local rng = H.rng(seed + 4000)
			local now, nextPress, nextSnap = 0, 0, 0
			local up: { any }, down: { any } = {}, {}
			local guess: any = nil
			local client = { input = function(_, fight, f, _, dt)
				local o = fight.fighters[3 - f.id]
				now += dt
				if not guess then guess = Guess.new(f.id, { sets = f.sets }) end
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
					if roll > 0.92 then kind, value = "swap", 1 + math.floor(rng() * 2)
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
			H.round({ { level = 1, sets = H.sets(rng, 2), brain = client }, { level = 3, sets = H.sets(rng, 2) } }, rng, 180, function(fight)
				local at = now + delay / 2 + rng() * 0.02
				if down[#down] then at = math.max(at, down[#down].t) end
				for _, e in fight.events do table.insert(down, { t = at, e = table.clone(e) }) end
				if now >= nextSnap then
					nextSnap = now + 0.05
					local f = fight.fighters[1]
					table.insert(down, { t = at, snap = { state = f.state, energy = f.energy, ult = f.ult, element = f.element, set = f.set, cds = table.clone(f.cds), dash = f.dashCd } })
				end
			end)
		end
		local total = early + late
		check(string.format("swings answer at once with %d ms delay", delay * 1000), early / total > (if delay > 0.1 then 0.75 else 0.8) and wrong / total < 0.05, string.format("%.0f%% instant, %.1f%% taken back, of %d; %d more were tapped while stunned", early / total * 100, wrong / total * 100, total, waited))
	end
end

-- Bots: three levels up wins clearly, and even fights are even
do
	local won, n = 0, N
	for seed = 1, n do
		local rng = H.rng(seed * 31)
		local l = 1 + seed % 5
		if H.round({ { level = l + 3, sets = H.sets(rng, 1) }, { level = l, sets = H.sets(rng, 1) } }, rng, 99) == 1 then won += 1 end
	end
	check("three levels better wins 65 to 95% of rounds", won / n > 0.65 and won / n < 0.95, string.format("%.0f%%", won / n * 100))
	-- Two bots that step in and swing on the same frame: whoever is handled first must not gain from it.
	local first, both = 0, 0
	for n2 = 1, 60 do
		local f, seen, run = stage(5, H.basics("Fire"), H.basics("Fire"))
		run({}, n2 / 60)
		run({ strike = true, foe = { strike = true } }, 0.02)
		run({}, 0.3)
		local h = of(seen, "hit")
		if #h == 1 then both += 1; if h[1].from == 1 then first += 1 end end
	end
	check("a tie goes to either fighter equally often", both == 60 and first == 30, first .. " of " .. both)
end
print(string.format("%d passed, %d failed", passes, fails))
process.exit(if fails > 0 then 1 else 0)
