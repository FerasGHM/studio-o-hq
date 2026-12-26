--!strict
-- lune run run <job> <first seed> <count> [rule=value ...]   one JSON line per match on stdout
-- Rules: any key of config.fight, or Move.field=value, e.g. ENERGY_REGEN=11 EmberRush.startup=0.35
local process = require("@lune/process")
local serde = require("@lune/serde")
local stdio = require("@lune/stdio")
local C = require("./config")
local job, first, count = process.args[1], tonumber(process.args[2]) :: number, tonumber(process.args[3]) :: number
for i = 4, #process.args do
	local k, v = string.match(process.args[i], "^(.-)=(.*)$")
	local value: any = if v == "true" then true elseif v == "false" then false else tonumber(v)
	local id, field = string.match(k :: string, "^(%w+)%.(%w+)$")
	if id then C.moves[id] = C.moves[id] or {}; C.moves[id][field] = value
	elseif (C.fight :: any)[k] ~= nil then (C.fight :: any)[k] = value
	else error("unknown rule " .. tostring(k)) end
end
local Moves = require("./moves")
local M = require("./match")
local STYLES = { "balanced", "balanced", "rusher", "turtle", "sniper", "striker" }
local ALL = Moves.ELEMENTS
local KEEP = { "damage", "skills", "skillHits", "swaps", "energy", "low", "waiting", "escapes", "perfect", "defended", "blocked", "guardbreaks", "ults", "ultHits", "maxCombo", "maxComboDmg", "maxComboTime", "locked", "reactions", "kos" }
local function out(t: any) stdio.write(serde.encode("json", t) .. "\n") end
local function seat(s: any, tot: any, by: boolean?): any
	local o: any = { l = s.level, s = s.style, sets = s.sets }
	if tot then for _, k in KEEP do o[k] = math.floor((tot[k] or 0) * 100 + 0.5) / 100 end end
	if by and tot then o.by = tot.by end
	return o
end
local function duel(a: any, b: any, seed: number, tag: any, by: boolean?)
	a.team, b.team = 1, 2
	local r = M.best({ a, b }, seed, C.match.ROUND)
	out({ tag = tag, w = r.winner, t = r.time, r = r.rounds, to = r.timeouts, a = seat(a, r.seats[1], by), b = seat(b, r.seats[2], by) })
end
local function basics(e: string): any
	return { { skills = table.clone(Moves.Basic[e]), ult = Moves.BasicUlts[e][1], lead = e } }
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
	duel({ level = l, sets = basics(e) }, { level = l, sets = M.sets(rng, 1) }, seed, e)
end
function jobs.elements(seed: number, rng: any)
	local i, j = seed % 4, seed // 4 % 4
	if i == j then return end
	local l = 3 + 2 * (seed // 16 % 3)
	duel({ level = l, sets = basics(ALL[i + 1]) }, { level = l, sets = basics(ALL[j + 1]) }, seed, ALL[i + 1] .. ">" .. ALL[j + 1])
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
-- All 1,140 possible sets of three skills, each against random ones. SET list from out/top.json narrows it.
local combos: { { string } } = {}
for i = 1, 18 do for j = i + 1, 19 do for k = j + 1, 20 do table.insert(combos, { Moves.Launch[i], Moves.Launch[j], Moves.Launch[k] }) end end end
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
	return each(serde.decode("json", fs.readFile("out/top.json")))(seed, rng)
end
-- The best sets against each other, as when players have learned the game.
function jobs.field(seed: number, rng: any)
	local list = serde.decode("json", require("@lune/fs").readFile("out/top.json"))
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
		own = { skills = table.clone(Moves.Basic[e]), ults = Moves.BasicUlts[e] }
		if l > 2 then for _, id in Moves.Advanced[e] do table.insert(own.skills, id) end end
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
-- The same at 2v2: strangers on a spot, or a matched queue.
local function meet2(quick: boolean)
	return function(seed: number, rng: any)
		local first = visitor(rng)
		local seats = { first }
		while #seats < 4 do
			local v = visitor(rng)
			if not quick or (#v.sets == #first.sets and math.abs(v.level - first.level) <= 1) then table.insert(seats, v) end
		end
		for i, s in seats do s.team = if i <= 2 then 1 else 2 end
		local r = M.best(seats, seed, C.match.TEAM_ROUND)
		local x, y = r.seats[1].damage + r.seats[2].damage, r.seats[3].damage + r.seats[4].damage
		out({ tag = if quick then "quick2" else "open2", w = r.winner, r = r.rounds, x = x, y = y, l = { seats[1].level, seats[2].level, seats[3].level, seats[4].level } })
	end
end
jobs.quick2, jobs.open2 = meet2(true), meet2(false)
local function team(n: number)
	return function(seed: number, rng: any)
		local l = 1 + seed % 8
		local seats, ko = {}, 0
		for i = 1, n * 2 do seats[i] = { team = if i <= n then 1 else 2, level = math.clamp(l + math.floor(rng() * 3) - 1, 1, 8), style = M.any(rng, STYLES), sets = M.sets(rng, 1) } end
		local firstKo, kept, down, watched, alone = 0, 0, 0, 0, 0
		local seen: any, who, at = nil, 0, 0
		local life = {}
		local r = M.best(seats, seed, C.match.TEAM_ROUND, function(fight: any, t: number, w: number)
			-- first KO of the round and whether that team went on to win
			local best, bt = 0, 1e9
			for i, f in fight.fighters do
				local d = (f :: any).diedAt
				if d then watched += t - d; if d < bt then best, bt = f.team, d end end
			end
			if best > 0 and w > 0 then firstKo += 1; if w ~= best then kept += 1 end end
			alone += t
		end)
		local locked, dmg, ct = 0, 0, 0
		for _, s in r.seats do locked += s.locked; dmg = math.max(dmg, s.maxComboDmg); ct = math.max(ct, s.maxComboTime) end
		out({ tag = n, w = r.winner, t = r.time, r = r.rounds, to = r.timeouts, l = l, firstKo = firstKo, kept = kept, watched = watched / (n * 2), locked = locked / (n * 2) / r.time, dmg = dmg, ct = ct })
	end
end
jobs.team2, jobs.team3 = team(2), team(3)
function jobs.brawl(seed: number, rng: any)
	local seats = {}
	local spread = rng() < 0.5 -- half the servers mix all levels, half hold neighbours
	local c = 1 + math.floor(rng() * 8)
	for i = 1, 12 do
		seats[i] = { team = i, level = if spread then 1 + math.floor(rng() * 8) else math.clamp(c + math.floor(rng() * 3) - 1, 1, 8), style = M.any(rng, STYLES), sets = M.sets(rng, 1) }
	end
	local r = M.brawl(seats, seed, C.match.BRAWL)
	local rows = {}
	for i, x in r.info do
		local m = 0
		for _ in x.minutes do m += 1 end
		local f = r.fight.fighters[i]
		rows[i] = { l = seats[i].level, s = seats[i].style, kos = x.kos, deaths = x.deaths, points = x.points, minutes = m, ganged = x.ganged, locked = f.stats.locked, assists = f.stats.assists }
	end
	out({ tag = spread, rows = rows })
end
local run = jobs[job] or error("unknown job")
for seed = first, first + count - 1 do run(seed, M.rng(seed * 31 + 7)) end
