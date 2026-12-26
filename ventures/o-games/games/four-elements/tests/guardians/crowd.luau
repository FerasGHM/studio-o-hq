--!strict
-- The simulation's Guardian Fight (sim/guardian.py) played with the game's own team rules, so the real code has to
-- give the simulation's clear rates. Average players, attacks every few seconds, no movement.
local Run = require("../../src/server/story/guardians/Run")
local Scaling = require("../../src/shared/content/Guardians/Scaling")
local Crowd = {}
Crowd.BOSS, Crowd.DAMAGE = 1933, 20 -- calibrated in the simulation: 7% of average first tries alone
local TICK = 0.5
local GROUP = { 0, 0.1, 0.2, 0.28 } -- the simulation's extra share of attacks that threaten everyone

local function player(skill: number, tries: number): (number, number)
	local know = 1 - 0.8 ^ tries
	return math.min(0.95, 0.42 + 0.035 * skill + 0.2 * know), (3.2 + 0.45 * skill) * (1 + 0.25 * know)
end
-- One attempt. Returns won, seconds.
function Crowd.fight(level: string, n: number, skill: number, tries: number, rng: () -> number, scaling: any?): (boolean, number)
	local rules = Run.rules(scaling or Scaling, level, n)
	local ids, dodge, dps, hp, at = {}, {}, {}, {}, {} :: { [number]: Run.Place }
	for i = 1, n do
		local s = math.clamp(skill + 0.7 * math.sqrt(-2 * math.log(1 - rng())) * math.cos(6.28318 * rng()), 1, 8)
		ids[i] = i
		dodge[i], dps[i] = player(s, tries)
		hp[i] = 120 * rules.player
		at[i] = { x = i * 100, z = 0, still = true }
	end
	local run = Run.new(rules, ids)
	local gap = if level == "Legend" then 4.8 else 6
	local boss, due = Crowd.BOSS * rules.health, gap
	local helper, target, arrive = 0, 0, 0
	while not run.result do
		for _, e in run:step(TICK, at) do hp[e.id] = 120 * rules.player * e.health end
		-- The first player who can walks to a fallen teammate and leaves the Guardian alone meanwhile.
		if helper > 0 and (run.team[helper].state ~= "up" or run.team[target].state ~= "out") then at[helper].x = helper * 100; helper = 0 end
		if helper == 0 and run.revives > 0 then
			for i, m in run.team do
				if m.state == "out" then
					for j = 1, n do if run.team[j].state == "up" then helper, target, arrive = j, i, run.time + rng() * (gap - 3) / 0.55; break end end
					break
				end
			end
		end
		if helper > 0 and run.time >= arrive then at[helper].x = at[target].x end
		for i = 1, n do if run.team[i].state == "up" and i ~= helper then boss -= dps[i] * TICK * (0.7 + 0.6 * rng()) end end
		if boss <= 0 then run:won(); break end
		if run.time >= due then
			due += gap
			local up = {}
			for i = 1, n do if run.team[i].state == "up" then table.insert(up, i) end end
			if #up == 0 then continue end
			local aimed = if rng() < Scaling.EveryoneShare + GROUP[n] then up else { up[math.floor(rng() * #up) + 1] }
			for _, i in aimed do
				if rng() > dodge[i] then
					run:hit(i)
					if i == helper then arrive = run.time + rng() * (gap - 3) / 0.55; at[i].x = i * 100 end
					hp[i] -= Crowd.DAMAGE * (0.7 + 0.6 * rng())
					if hp[i] <= 0 then run:knocked(i) end
				end
			end
		end
	end
	return run.result == "won", run.time
end
function Crowd.rate(level: string, n: number, skill: number, tries: number, fights: number, scaling: any?): number
	math.randomseed(n * 7 + tries)
	local rng, won = math.random :: () -> number, 0
	for _ = 1, fights do if Crowd.fight(level, n, skill, tries, rng, scaling) then won += 1 end end
	return 100 * won / fights
end
return Crowd
