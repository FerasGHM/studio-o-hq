--!strict
-- Unlock path and loadout rules. Player data in, player data out.
local Moves = require("./Moves")
local Progress = {}

export type Data = { v: number, level: number, xp: number, start: string, elements: { string }, skills: { [string]: boolean }, loadout: { [string]: { string } }, ults: { [string]: boolean }, ult: { [string]: string }, mute: { [string]: boolean }?, learned: { [string]: boolean }? }

-- What each level grants. New tools arrive often early, then slow down.
Progress.Grants = {
	[2] = "skill", [3] = "skill", [4] = "ultimate", [5] = "element", [6] = "choice", [7] = "skill", [8] = "skill", [9] = "choice",
	[10] = "element", [11] = "skill", [12] = "skill", [13] = "skill", [14] = "choice", [15] = "element", [16] = "choice", [17] = "skill", [18] = "skill",
	[19] = "skill", [20] = "choice", [21] = "skill", [22] = "choice", [23] = "skill", [24] = "skill", [25] = "choice",
	[26] = "skill", [28] = "choice", [29] = "skill", [30] = "skill",
} -- "ultimate" opens the meter with each element's first ultimate; "choice" is one more ultimate of the player's choosing
Progress.MAX = 50

function Progress.new(start: string): Data
	local s, u = Moves.Skills[start], Moves.Ultimates[start][1].id
	return {
		v = 2, level = 1, xp = 0, start = start, elements = { start },
		skills = { [s[1].id] = true, [s[2].id] = true },
		loadout = { [start] = { s[1].id, s[2].id } },
		ults = { [u] = true }, ult = { [start] = u },
	}
end

-- Saves from before there were ultimates to choose from get each element's first one.
function Progress.migrate(d: Data): Data
	d.ults, d.ult = d.ults or {}, d.ult or {}
	for _, e in d.elements do
		local first = Moves.Ultimates[e][1].id
		d.ults[first] = true
		if not d.ult[e] or not d.ults[d.ult[e]] then d.ult[e] = first end
	end
	d.v = 2
	return d
end

function Progress.need(level: number): number
	return 60 + 35 * (level - 1)
end

-- Unspent choices are derived from the level, so data can never drift.
function Progress.pending(d: Data): { skill: number, element: number, ultimate: number }
	local skill, element, ultimate = 0, 0, 0
	for l = 2, d.level do
		local g = Progress.Grants[l]
		if g == "skill" then skill += 1 elseif g == "element" then element += 1 elseif g == "choice" then ultimate += 1 end
	end
	local owned = 0
	for _ in d.skills do owned += 1 end
	local scenes = 0
	for _ in d.ults do scenes += 1 end
	-- Every element arrives with two skills and one ultimate.
	return { ultimate = math.max(0, ultimate - (scenes - #d.elements)), skill = math.max(0, skill - (owned - 2 * #d.elements)), element = math.max(0, element - (#d.elements - 1)) }
end

function Progress.hasUltimate(d: Data): boolean return d.level >= 4 end

function Progress.addXp(d: Data, amount: number): number
	local gained = 0
	d.xp += math.max(0, math.floor(amount))
	while d.level < Progress.MAX and d.xp >= Progress.need(d.level) do
		d.xp -= Progress.need(d.level)
		d.level += 1
		gained += 1
	end
	return gained
end

function Progress.unlockElement(d: Data, e: string): boolean
	if not Moves.Skills[e] or table.find(d.elements, e) or Progress.pending(d).element < 1 then return false end
	local s = Moves.Skills[e]
	table.insert(d.elements, e)
	d.skills[s[1].id], d.skills[s[2].id] = true, true
	d.loadout[e] = { s[1].id, s[2].id }
	local u = Moves.Ultimates[e][1].id
	d.ults[u], d.ult[e] = true, u
	return true
end

function Progress.unlockSkill(d: Data, id: string): boolean
	local m = Moves.ById[id]
	if not m or m.ultimate or d.skills[id] or not table.find(d.elements, m.element) or Progress.pending(d).skill < 1 then return false end
	d.skills[id] = true
	local l = d.loadout[m.element]
	if #l < 3 then table.insert(l, id) end
	return true
end

function Progress.unlockUltimate(d: Data, id: string): boolean
	local m = Moves.ById[id]
	if not m or not m.ultimate or d.ults[id] or not table.find(d.elements, m.element) or Progress.pending(d).ultimate < 1 then return false end
	d.ults[id] = true
	d.ult[m.element] = id -- a new ultimate is equipped at once: everyone wants to try it
	return true
end

function Progress.setUltimate(d: Data, id: string): boolean
	local m = Moves.ById[id]
	if not m or not m.ultimate or not d.ults[id] then return false end
	d.ult[m.element] = id
	return true
end

function Progress.setLoadout(d: Data, e: string, ids: { string }): boolean
	if not table.find(d.elements, e) or #ids < 1 or #ids > 3 then return false end
	local seen: { [string]: boolean } = {}
	for _, id in ids do
		local m = Moves.ById[id]
		if type(id) ~= "string" or not m or m.element ~= e or not d.skills[id] or seen[id] then return false end
		seen[id] = true
	end
	d.loadout[e] = table.clone(ids)
	return true
end

-- Rewards effort and variety, not only winning.
function Progress.reward(won: boolean, stats: { [string]: number }, botLevel: number): number
	return 30 + (if won then 40 + 8 * botLevel else 0) + math.min(20, stats.maxCombo * 2) + math.min(15, stats.reactions * 1.5) + math.min(15, stats.perfect * 5)
end

return Progress
