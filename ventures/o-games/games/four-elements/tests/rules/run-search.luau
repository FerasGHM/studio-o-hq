--!strict
-- Looks for combos nobody designed: evolves button sequences for one or two attackers against a
-- victim who does nothing, and against one who escapes the moment it is possible. Fails when a
-- combo lands hits for more than 6.5 s (ultimate scenes come on top) or takes more than half a
-- health bar.
--   lune run tests/rules/run-search [rounds of evolution, 25] [seed]
local process = require("@lune/process")
local Arena = require("../../src/shared/rules/Arena")
local Fight = require("../../src/shared/rules/Fight")
local Rules = require("../../src/shared/content/FightRules")
local C = require("../lib/check")
local H = require("./harness")
local ROUNDS = tonumber(process.args[1]) or 25
local rng = H.rng(tonumber(process.args[2]) or 1)
local ACTS = { "strike", "strike", "strike", "s1", "s2", "s3", "swap", "dash", "ult", "wait" }
local LENGTH = 22

type Plan = { sets: { Fight.Set }, seq: { { string } } }
local function fresh(attackers: number): Plan
	local seq = {}
	for a = 1, attackers do
		seq[a] = {}
		for i = 1, LENGTH do seq[a][i] = H.any(rng, ACTS) end
	end
	return { sets = H.sets(rng, 2), seq = seq }
end
local function mutate(p: Plan): Plan
	local q: Plan = { sets = if rng() < 0.15 then H.sets(rng, 2) else p.sets, seq = {} }
	for a, s in p.seq do
		q.seq[a] = table.clone(s)
		for _ = 1, 1 + math.floor(rng() * 4) do q.seq[a][1 + math.floor(rng() * LENGTH)] = H.any(rng, ACTS) end
	end
	return q
end

-- Plays one plan. The longest string of hits without a quarter second of control between them,
-- scenes not counted; the longest time without control with everything counted; the most damage.
local function try(p: Plan, escapes: boolean): (number, number, number)
	local fight: any = Fight.new(Arena.new(30, 30, function() return "Stone" end), function() return 0.5 end)
	local n = #p.seq
	for a = 1, n do
		local f = fight:add(1, { sets = p.sets })
		f.x, f.z, f.ult = -5, (a - 1) * 4, 100
	end
	local v = fight:add(2, { sets = H.basics("Fire") })
	v.hp = 1e6
	local vel, at, wait, made = {}, table.create(n, 1), table.create(n, 0), table.create(n, 0)
	local held, locked, free, start = 0, 0, 9, v.hp
	local longest, longestLock, most = 0, 0, 0
	for _ = 1, 14 * 60 do
		local inputs = {}
		for a = 1, n do
			local f = fight.fighters[a]
			local dx, dz = v.x - f.x, v.z - f.z
			local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
			local i: any = { moveX = if d > 4.5 then dx / d else 0, moveZ = if d > 4.5 then dz / d else 0, faceX = dx / d, faceZ = dz / d }
			local what = p.seq[a][at[a]]
			if what then
				wait[a] += 1 / 60
				if what == "strike" or what == "dash" or what == "ult" then i[what] = true
				elseif what == "swap" then i.swap = f.set % 2 + 1
				elseif what ~= "wait" then i.skill = tonumber(string.sub(what, 2)) end
			end
			inputs[a] = i
		end
		if escapes and (v.state == "stun" or v.state == "knocked") and v.comboHits >= 2 and v.escapeCd <= 0 then
			inputs[v.id] = { moveX = 1, moveZ = 0, faceX = -1, faceZ = 0, dash = true }
		end
		local events = fight:step(H.DT, inputs)
		local struck = false
		for a = 1, n do made[a] = 0 end
		for _, e in events do
			if e.id and e.id <= n and (e.type == "move" or e.type == "swap" or e.type == "dash" or e.type == "chase") then made[e.id] = 1 end
			if e.type == "hit" and e.id == v.id then struck = true end
		end
		for a = 1, n do
			local limit = if p.seq[a][at[a]] == "wait" then 0.15 else 0.7
			if p.seq[a][at[a]] and (made[a] == 1 or wait[a] > limit) then at[a] += 1; wait[a] = 0; fight.fighters[a].buffer = nil end
		end
		H.physics(fight, vel, inputs, events)
		if v.state == "idle" or v.state == "guard" or v.state == "dash" then
			free += H.DT
		else
			if free > 0.25 then locked, held, start = 0, 0, v.hp end
			free = 0
		end
		if free <= 0.25 then
			locked += H.DT
			if v.state == "held" then held += H.DT end
			most = math.max(most, start - v.hp)
			longestLock = math.max(longestLock, locked)
			if struck then longest = math.max(longest, locked - held) end
		end
	end
	return longest, longestLock, most
end

local LIMIT, HALF = Rules.COMBO_MAX_TIME + 0.05, Rules.HP / 2 + 0.01
for attackers = 1, 2 do
	for _, goal in { "time", "damage" } do
		for _, escapes in { false, true } do
			local pool, tried, longest, lock, most = {}, 0, 0, 0, 0
			local worst: Plan? = nil
			local function add(p: Plan)
				local t, l, d = try(p, escapes)
				tried += 1
				if t > longest or d > most then worst = p end
				longest, lock, most = math.max(longest, t), math.max(lock, l), math.max(most, d)
				table.insert(pool, { p = p, score = if goal == "time" then t else d })
			end
			for _ = 1, 60 do add(fresh(attackers)) end
			for _ = 1, ROUNDS do
				table.sort(pool, function(a, b) return a.score > b.score end)
				while #pool > 15 do table.remove(pool) end
				for i = 1, 15 do add(mutate(pool[i].p)) end
				for _ = 1, 5 do add(fresh(attackers)) end
			end
			local ok = longest <= LIMIT and most <= HALF
			C.that(string.format("%d attacker%s, looking for %s, victim %s", attackers, if attackers > 1 then "s" else "", goal, if escapes then "escapes" else "does nothing"), ok,
				string.format("hits for %.1f s, %.0f damage, no control for %.1f s with scenes and the fall, %d tried", longest, most, lock, tried))
			if not ok and worst then
				for _, s in worst.sets do print("      " .. table.concat(s.skills, " ") .. " / " .. s.ult .. " / " .. s.lead) end
				for _, s in worst.seq do print("      " .. table.concat(s, " ")) end
			end
		end
	end
end
C.done()
