--!strict
-- One kind of match many times, on the game's own rules. Prints one line of JSON per match.
--   lune run tests/rules/jobs <job> <first seed> <count> [rule=value ...]
-- Rules: a key of content/FightRules, Move.field for a number in content/Skills, or for any other
-- field of a move: Quake.damage=16  GustPalm.push=70  AirStrike.last=5  ENERGY_REGEN=4
-- The jobs and their seeds are the same as in sim/run.luau, so results can be laid side by side.
local process = require("@lune/process")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local Skills = require("../../src/shared/content/Skills")
local Rules = require("../../src/shared/content/FightRules") :: any
local Moves = require("../../src/shared/rules/Moves")
local M = require("./harness")
local job, first, count = process.args[1], tonumber(process.args[2]) :: number, tonumber(process.args[3]) :: number
local function change(k: string, v: any)
	local id, field = string.match(k, "^(%w+)%.(%w+)$")
	local e = id and string.match(id, "^(%w+)Strike$")
	if e then
		(Skills.Strikes :: any)[e][if field == "last" then 2 else 1] = v
	elseif id then
		local m = Moves.ById[id] :: any
		if Skills.ById[id :: string] and Skills.ById[id :: string].set[field :: string] then Skills.ById[id :: string].set[field :: string] = v
		elseif m and field == "range" or field == "radius" or field == "angle" or field == "speed" or field == "width" then m.shape[field :: string] = v
		elseif m then m[field :: string] = v
		else error("unknown move " .. k) end
	else
		assert(Rules[k] ~= nil, "unknown rule " .. k)
		Rules[k] = v
	end
end
for i = 4, #process.args do
	local k, v = string.match(process.args[i], "^(.-)=(.*)$")
	change(k :: string, if v == "true" then true elseif v == "false" then false else tonumber(v))
end
Moves.refresh()
local LIMIT, TEAM_LIMIT, BRAWL = 99, 120, 480
local STYLES = { "balanced", "balanced", "rusher", "turtle", "sniper", "striker" }
local ALL = Moves.ELEMENTS
local function out(t: any) stdio.write(serde.encode("json", t) .. "\n") end

-- What happened to each fighter, read from the events.
local function tally(n: number): (M.Watch, { any })
	local seats = {}
	for i = 1, n do seats[i] = { by = {}, locked = 0, maxComboDmg = 0, maxComboTime = 0, skills = 0, swaps = 0, waiting = 0 } end
	local function of(id: number, move: string): any
		local b = seats[id].by
		b[move] = b[move] or { casts = 0, hits = 0, dmg = 0 }
		return b[move]
	end
	return function(fight, events)
		for _, e in events do
			if e.type == "move" then of(e.id, e.move).casts += 1; if Skills.ById[e.move] then seats[e.id].skills += 1 end
			elseif e.type == "hit" then local b = of(e.from, e.move); b.hits += 1; b.dmg += e.damage
			elseif e.type == "beat" then of(e.from, e.move).dmg += e.damage
			elseif e.type == "cine" then of(e.from, e.move).hits += 1
			elseif e.type == "defend" then of(e.id, e.move).hits += 1
			elseif e.type == "swap" then seats[e.id].swaps += 1 end
		end
		for i, f in fight.fighters do
			local s = seats[i]
			if f.state == "stun" or f.state == "knocked" or f.state == "down" or f.state == "held" then s.locked += M.DT end
			s.maxComboDmg = math.max(s.maxComboDmg, f.comboDmg) -- taken by this fighter
			s.maxComboTime = math.max(s.maxComboTime, f.comboTime)
			local ready, paid = false, false
			for _, id in f.sets[f.set].skills do
				if not f.cds[id] then ready = true; if f.energy >= Moves.ById[id].energy then paid = true end end
			end
			if ready and not paid and f.state ~= "dead" then s.waiting += M.DT end
		end
	end, seats
end
local function duel(a: any, b: any, seed: number, tag: any, detail: boolean?)
	local watch, seats
	if detail then watch, seats = tally(2) end
	local r = M.best({ a, b }, seed, LIMIT, watch)
	local function side(s: any, i: number): any
		local o: any = { l = s.level, s = s.style, sets = s.sets }
		if seats then for k, v in seats[i] do o[k] = v end end
		return o
	end
	out({ tag = tag, w = r.winner, t = r.time, r = r.rounds, to = r.timeouts, a = side(a, 1), b = side(b, 2) })
end

local jobs: any = {}
-- Players of every level and style; mostly close matches, as matchmaking would make them.
function jobs.pop(seed: number, rng: any)
	local l = 1 + math.floor(rng() * 8)
	local g = if rng() < 0.7 then 0 else math.floor(rng() * 7) - 3
	local n = if rng() < 0.4 then 1 else 2
	duel({ level = l, style = M.any(rng, STYLES), sets = M.sets(rng, n) }, { level = math.clamp(l + g, 1, 8), style = M.any(rng, STYLES), sets = M.sets(rng, n) }, seed, n, true)
end
-- One set against two at the same level.
function jobs.sets(seed: number, rng: any)
	local l = 1 + seed % 8
	duel({ level = l, sets = M.sets(rng, 2) }, { level = l, sets = M.sets(rng, 1) }, seed, "2v1")
end
-- Every bot level against every other.
function jobs.ladder(seed: number, rng: any)
	local i, j = seed % 8 + 1, seed // 8 % 8 + 1
	if i <= j then return end
	duel({ level = i, sets = M.sets(rng, 1) }, { level = j, sets = M.sets(rng, 1) }, seed, i .. ">" .. j)
end
-- The kit a new player can own (one element's three basics) against anything on sale.
function jobs.basic(seed: number, rng: any)
	local e = ALL[1 + seed % 4]
	local l = 2 + 2 * (seed // 4 % 4)
	duel({ level = l, sets = M.basics(e) }, { level = l, sets = M.sets(rng, 1) }, seed, e)
end
for i, e in ALL do -- one element only: basicFire, basicWater, ...
	jobs["basic" .. e] = function(seed: number, rng: any) jobs.basic(seed * 4 + i - 1, rng) end
end
function jobs.elements(seed: number, rng: any)
	local i, j = seed % 4, seed // 4 % 4
	if i == j then return end
	local l = 3 + 2 * (seed // 16 % 3)
	duel({ level = l, sets = M.basics(ALL[i + 1]) }, { level = l, sets = M.basics(ALL[j + 1]) }, seed, ALL[i + 1] .. ">" .. ALL[j + 1])
end
-- Every play style against every other at the same level.
function jobs.styles(seed: number, rng: any)
	local S = { "balanced", "rusher", "turtle", "sniper", "striker" }
	local i, j = seed % 5 + 1, seed // 5 % 5 + 1
	if i == j then return end
	local l = 2 + 2 * (seed // 25 % 4)
	duel({ level = l, style = S[i], sets = M.sets(rng, 1) }, { level = l, style = S[j], sets = M.sets(rng, 1) }, seed, S[i] .. ">" .. S[j])
end
-- Themed sets against random ones.
local THEME = {
	guardbreak = { "CometDrive", "Undertow", "Quake" }, defend = { "Backdraft", "TideShell", "Deflect" },
	ranged = { "StoneShot", "Crescent", "FaultLine" }, launch = { "Geyser", "Pillar", "CinderKick" }, rush = { "EmberRush", "Slipstream", "Skystep" },
}
function jobs.theme(seed: number, rng: any)
	local names = { "guardbreak", "defend", "ranged", "launch", "rush" }
	local n = names[1 + seed % 5]
	local l = 2 + 2 * (seed // 5 % 4)
	local e = M.any(rng, ALL)
	duel({ level = l, sets = { { skills = table.clone((THEME :: any)[n]), ult = M.any(rng, Moves.Ultimates[e]).id, lead = Moves.ById[M.any(rng, (THEME :: any)[n])].element } } }, { level = l, sets = M.sets(rng, 1) }, seed, n)
end
-- Two equal players with the same set: the seat must not matter.
function jobs.mirror(seed: number, rng: any)
	local l, sets = 1 + seed % 8, M.sets(rng, 1)
	duel({ level = l, sets = sets }, { level = l, sets = sets }, seed, "seat 1")
end
-- Fighting from a distance with a set made for it, and with any set, against ordinary opponents.
local FAR = { "StoneShot", "Crescent", "FaultLine", "TideWhip", "Geyser" }
function jobs.far(seed: number, rng: any)
	local l = 2 + 2 * (seed // 2 % 4)
	local mine = if seed % 2 == 0 then M.sets(rng, 1) else M.sets(rng, 1, { skills = FAR, ults = { "GreatWave", "Inferno", "Mountainfall", "Sunfall" } })
	duel({ level = l, style = "sniper", sets = mine }, { level = l, sets = M.sets(rng, 1) }, seed, if seed % 2 == 0 then "any set" else "made for it")
end
-- All 1,140 possible sets of three skills, each against random ones. SET list from build/balance/top.json narrows it.
local combos: { { string } } = {}
for i = 1, 18 do for j = i + 1, 19 do for k = j + 1, 20 do table.insert(combos, { M.All[i], M.All[j], M.All[k] }) end end end
local function each(list: { { string } })
	return function(seed: number, rng: any)
		local ids = table.clone(list[seed % #list + 1])
		local l = 3 + math.floor(rng() * 6)
		duel({ level = l, sets = { { skills = ids, ult = M.any(rng, Moves.Ultimates[M.any(rng, ALL)]).id, lead = Moves.ById[M.any(rng, ids)].element } } }, { level = l, sets = M.sets(rng, 1) }, seed, table.concat(ids, "+"))
	end
end
jobs.every = each(combos)
function jobs.top(seed: number, rng: any)
	local fs = require("@lune/fs")
	return each(serde.decode("json", fs.readFile("build/balance/top.json")))(seed, rng)
end
-- The best sets against each other, as when players have learned the game.
function jobs.field(seed: number, rng: any)
	local list = serde.decode("json", require("@lune/fs").readFile("build/balance/top.json"))
	local ids, foe = table.clone(list[seed % #list + 1]), table.clone(M.any(rng, list))
	local function one(x: any): any return { { skills = x, ult = M.any(rng, Moves.Ultimates[M.any(rng, ALL)]).id, lead = Moves.ById[M.any(rng, x)].element } } end
	local l = 3 + math.floor(rng() * 6)
	duel({ level = l, sets = one(ids) }, { level = l, sets = one(foe) }, seed, table.concat(ids, "+"))
end
-- Same skills and ultimate, only the lead element (strike style) differs.
function jobs.lead(seed: number, rng: any)
	local i, j = seed % 4, seed // 4 % 4
	if i == j then return end
	local l = 2 + 2 * (seed // 16 % 4)
	local s = M.sets(rng, 1)[1]
	local function with(e: string) return { { skills = {}, ult = s.ult, lead = e } } end -- strikes, guard, dash and one ultimate only
	duel({ level = l, style = "striker", sets = with(ALL[i + 1]) }, { level = l, style = "striker", sets = with(ALL[j + 1]) }, seed, ALL[i + 1] .. ">" .. ALL[j + 1])
end
-- Who turns up: many beginners, few experts, and what each is likely to own.
local function visitor(rng: any): any
	local l = math.clamp(math.floor(3.5 + 1.7 * math.sqrt(-2 * math.log(math.max(1e-6, rng()))) * math.cos(2 * math.pi * rng()) + 0.5), 1, 8)
	local two = rng() < math.clamp(0.1 + 0.12 * l, 0, 1)
	local own = nil
	if not two then -- one set: the first element's skills, sometimes a few more
		local e = M.any(rng, ALL)
		own = { skills = Skills.of("skill", e, "basic"), ults = Skills.of("ult", e, "basic") }
		if l > 2 then for _, id in Skills.of("skill", e, "advanced") do table.insert(own.skills, id) end end
	end
	return { level = l, style = M.any(rng, STYLES), sets = M.sets(rng, if two then 2 else 1, own) }
end
local function meet(quick: boolean)
	return function(seed: number, rng: any)
		local a, b = visitor(rng), nil
		repeat b = visitor(rng) until not quick or (#a.sets == #b.sets and math.abs(a.level - b.level) <= 1)
		duel(a, b, seed, if quick then "quick" else "open")
	end
end
jobs.quick, jobs.open = meet(true), meet(false)
local function team(n: number)
	return function(seed: number, rng: any)
		local l = 1 + seed % 8
		local seats: { any } = {}
		for i = 1, n * 2 do seats[i] = { team = if i <= n then 1 else 2, level = math.clamp(l + math.floor(rng() * 3) - 1, 1, 8), style = M.any(rng, STYLES), sets = M.sets(rng, 1) } end
		local firstKo, kept, fallen = 0, 0, nil :: number?
		local watch, tot = tally(n * 2)
		local r = M.best(seats, seed, TEAM_LIMIT, function(fight, events, t)
			watch(fight, events, t)
			for _, e in events do if e.type == "ko" and not fallen then fallen = fight.fighters[e.id].team end end
		end, function(_, _, w)
			if fallen and w > 0 then firstKo += 1; if w ~= fallen then kept += 1 end end
			fallen = nil
		end)
		local locked, dmg, ct = 0, 0, 0
		for _, s in tot do locked += s.locked; dmg = math.max(dmg, s.maxComboDmg); ct = math.max(ct, s.maxComboTime) end
		out({ tag = n, w = r.winner, t = r.time, r = r.rounds, to = r.timeouts, firstKo = firstKo, kept = kept, locked = locked / (n * 2) / r.time, dmg = dmg, ct = ct })
	end
end
jobs.team2, jobs.team3 = team(2), team(3)
function jobs.brawl(seed: number, rng: any)
	local seats = {}
	local spread = rng() < 0.5 -- half the servers mix all levels, half hold neighbours
	local c = 1 + math.floor(rng() * 8)
	for i = 1, 12 do
		seats[i] = { level = if spread then 1 + math.floor(rng() * 8) else math.clamp(c + math.floor(rng() * 3) - 1, 1, 8), style = M.any(rng, STYLES), sets = M.sets(rng, 1) }
	end
	local watch, tot = tally(12)
	local fight = M.brawl(seats, seed, BRAWL, watch)
	local rows = {}
	for i, f in fight.fighters do rows[i] = { l = seats[i].level, kos = f.stats.kos, deaths = f.stats.deaths, assists = f.stats.assists, locked = tot[i].locked / BRAWL } end
	out({ tag = spread, rows = rows })
end
local run = jobs[job] or error("unknown job")
for seed = first, first + count - 1 do run(seed, M.rng(seed * 31 + 7)) end
