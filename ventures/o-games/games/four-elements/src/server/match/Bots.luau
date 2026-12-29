--!strict
-- The Trainees: what a bot brings when nobody chose it for it, and which level suits a player.
local Shared = game:GetService("ReplicatedStorage").Shared
local Skills = require(Shared.content.Skills)
local Types = require(Shared.api.Types)
local Bots = {}
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }
local NAMES = { "Ash", "Marlow", "Tarn", "Wren", "Sorrel", "Flint", "Isla", "Juno", "Koa", "Brisk", "Pell", "Rowan", "Sable", "Teo", "Vesper", "Lark" }

-- A name nobody in the match has.
function Bots.name(taken: { [string]: boolean }, rng: Random): string
	local free = {}
	for _, n in NAMES do if not taken[n] then table.insert(free, n) end end
	local n = free[rng:NextInteger(1, math.max(1, #free))] or "Trainee"
	taken[n] = true
	return n
end

-- The same number of sets as the player it meets. Gentle bots keep to one element's basic skills;
-- from level 4 a set mixes two elements. No two skills of a set do the same job.
function Bots.kit(level: number, count: number, rng: Random): Types.Kit
	local order = table.clone(ELEMENTS)
	rng:Shuffle(order)
	local sets: { Types.Set } = {}
	for i = 1, math.clamp(count, 1, 2) do
		local lead = order[i]
		local pool = {}
		for _, s in Skills.List do
			if s.element == lead and (s.tier == "basic" or level >= 3) or level >= 4 and s.element == order[i + 2] then table.insert(pool, s) end
		end
		rng:Shuffle(pool)
		local ids, jobs = {}, {}
		for _, own in { true, false } do -- first one of the lead element, then anything
			for _, s in pool do
				if #ids < (if own then 1 else 3) and not jobs[s.job] and (not own or s.element == lead) then table.insert(ids, s.id); jobs[s.job] = true end
			end
		end
		local ults = Skills.of("ult", lead, "basic")
		if level >= 6 then table.insert(ults, Skills.of("ult", lead, "guardian")[1]) end
		sets[i] = { skills = ids, ult = ults[rng:NextInteger(1, #ults)], lead = lead, name = "" }
	end
	return { sets = sets }
end
-- Used when no level was given: matchmaking normally sends one.
function Bots.level(fights: number): number
	return if fights < 4 then 1 elseif fights < 10 then 2 elseif fights < 20 then 3 elseif fights < 40 then 4 elseif fights < 80 then 5 else 6
end
return Bots
