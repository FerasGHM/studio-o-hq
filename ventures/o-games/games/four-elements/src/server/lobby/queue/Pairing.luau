--!strict
-- Who fights whom in Quick Match. Pure: takes the people waiting in one queue, returns the matches to
-- start now. Rules: plan/modes.md "Quick Match". Numbers: content/Modes.Queue.
local Pairing = {}
export type Person = { id: number, sets: number }
-- One party (or one player) waiting. sets = the highest set count in it, skill = its average number.
export type Entry = {
	key: string, bucket: string, mode: string, people: { Person }, sets: number, skill: number,
	new: boolean, -- someone in it is still in their first ten Quick Matches
	at: number, -- when the wait began
	hold: string?, till: number?, gone: boolean?, -- see Search
}
export type Group = { mode: string, teams: { { Entry } }, bots: { { number } }, level: number } -- bots: set count of each bot, per team
export type Rules = { widenEvery: number, mixTeamsAfter: number, botsAfter: number }
export type Mode = { id: string, size: number }

Pairing.MAX_SETS = 2
local START, STEP = 0.75, 0.5 -- skill gap allowed at first, and what each widening adds (as simulated in sim/queues.py)
local NEAREST = 4 -- candidates looked at, per party size and set count
local PREFER_NEW = 10 -- seconds a newcomer waits for other newcomers only

local function sum(list: { any }, f: (any) -> number): number
	local n = 0
	for _, v in list do n += f(v) end
	return n
end
local function count(e: Entry): number return #e.people end
local function setsOf(e: Entry): number return sum(e.people, function(p) return p.sets end) end
local function weight(e: Entry): number return e.skill * #e.people end

-- How many sets each bot brings so both teams end up with the same total, or as close as bots can make it.
-- `most`: aim for the highest shared total rather than the lowest. Second value: whether the totals are equal.
function Pairing.botSets(sums: { number }, bots: { number }, most: boolean): ({ { number } }, boolean)
	local low = math.max(sums[1] + bots[1], sums[2] + bots[2])
	local high = math.min(sums[1] + bots[1] * Pairing.MAX_SETS, sums[2] + bots[2] * Pairing.MAX_SETS)
	local goal = if most then high else low
	local out: { { number } } = { {}, {} }
	for team = 1, 2 do
		local left = goal - sums[team] - bots[team]
		for i = 1, bots[team] do
			local extra = math.clamp(left, 0, Pairing.MAX_SETS - 1)
			left -= extra
			out[team][i] = 1 + extra
		end
	end
	return out, low <= high
end

local function reach(e: Entry, now: number, rules: Rules): number
	return START + STEP * math.max(0, (now - e.at) // rules.widenEvery)
end
local function fits(a: Entry, b: Entry, now: number, rules: Rules, mode: Mode): boolean
	if math.abs(a.skill - b.skill) > math.max(reach(a, now, rules), reach(b, now, rules)) then return false end
	return a.sets == b.sets or (mode.size > 1 and now - a.at >= rules.mixTeamsAfter)
end

-- The best match around `seed`, or nil when it should keep waiting.
local function around(seed: Entry, waiting: { Entry }, taken: { [Entry]: boolean }, now: number, rules: Rules, mode: Mode): Group?
	local fill = now - seed.at >= rules.botsAfter
	local near: { Entry } = {}
	for _, e in waiting do if e ~= seed and not taken[e] and #e.people <= mode.size and fits(seed, e, now, rules, mode) then table.insert(near, e) end end
	table.sort(near, function(a, b)
		local da, db = math.abs(a.skill - seed.skill), math.abs(b.skill - seed.skill)
		return if da ~= db then da < db else a.at < b.at
	end)
	local pool: { Entry }, kinds = {}, {} :: { [number]: number }
	for _, e in near do
		local kind = #e.people * 10 + e.sets
		-- Newcomers are looked at first by newcomers, so they get their own share of the places.
		if e.new == seed.new then kind += 100 end
		kinds[kind] = (kinds[kind] or 0) + 1
		if kinds[kind] <= NEAREST then table.insert(pool, e) end
	end

	local teams: { { Entry } } = { { seed }, {} }
	local free = { mode.size - #seed.people, mode.size }
	local best: Group?, bestScore = nil, math.huge
	local function judge()
		local bots = free[1] + free[2]
		if bots > 0 and not fill then return end
		local all = table.clone(teams[1])
		table.move(teams[2], 1, #teams[2], #all + 1, all)
		local mixed, veteran, protected = false, false, false
		for _, e in all do
			if e.sets ~= seed.sets then mixed = true end
			if not e.new then veteran = true elseif now - e.at < PREFER_NEW then protected = true end
		end
		if veteran and protected then return end
		local people = sum(all, count)
		local mean = sum(all, weight) / people
		local function strength(team: number): number return (sum(teams[team], weight) + free[team] * mean) / mode.size end
		-- People before bots, then even teams, then someone close to the one who has waited longest.
		local score = bots * 1000 + math.abs(strength(1) - strength(2)) + 0.1 * sum(all, function(e) return math.abs(e.skill - seed.skill) end)
		if score >= bestScore then return end
		local sets, equal = Pairing.botSets({ sum(teams[1], setsOf), sum(teams[2], setsOf) }, free, seed.sets > 1)
		if mixed and not equal then return end
		bestScore = score
		best = { mode = mode.id, teams = { table.clone(teams[1]), table.clone(teams[2]) }, bots = sets, level = math.clamp(math.round(mean), 1, 8) }
	end
	local function try(from: number)
		judge()
		if free[1] + free[2] == 0 then return end
		for i = from, #pool do
			local e = pool[i]
			for team = 1, 2 do
				if #e.people <= free[team] then
					table.insert(teams[team], e)
					free[team] -= #e.people
					try(i + 1)
					table.remove(teams[team])
					free[team] += #e.people
				end
			end
		end
	end
	try(1)
	return best
end

-- Matches that can start now. Whoever has waited longest is served first.
function Pairing.find(waiting: { Entry }, now: number, rules: Rules, mode: Mode): { Group }
	local list = table.clone(waiting)
	table.sort(list, function(a, b) return if a.at ~= b.at then a.at < b.at else a.key < b.key end)
	local taken: { [Entry]: boolean }, out = {}, {} :: { Group }
	for _, seed in list do
		if taken[seed] or #seed.people > mode.size then continue end
		local g = around(seed, list, taken, now, rules, mode)
		if g then
			for _, team in g.teams do for _, e in team do taken[e] = true end end
			table.insert(out, g)
		end
	end
	return out
end
-- One party and bots, for when nobody could be found.
function Pairing.alone(e: Entry, mode: Mode): Group
	local bots, _ = Pairing.botSets({ setsOf(e), 0 }, { mode.size - #e.people, mode.size }, e.sets > 1)
	return { mode = mode.id, teams = { { e }, {} }, bots = bots, level = math.clamp(math.round(e.skill), 1, 8) }
end
return Pairing
