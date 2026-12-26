--!strict
-- Joins the three parts of a Guardian Fight: the fight rules, the Guardian's pattern and the team's Run.
-- Pure, so the tests play exactly what the server plays. Owner: Guardian Fights (stream 10).
local Run = require("./Run")
local Stage = {}
Stage.__index = Stage
local RING = 54

-- opts: fight, rng, id = the Guardian's fighter, team = the players' fighter ids, level.
-- lib = { Scaling, Build, Pattern }, handed in because this folder and shared are apart in Roblox.
function Stage.new(lib: any, opts: any)
	local fight, players = opts.fight, #opts.team
	local rules = Run.rules(lib.Scaling, opts.level, players)
	for _, id in opts.team do
		local f = fight.fighters[id]
		f.maxHp = fight.K.HP * rules.player
		f.hp = f.maxHp
	end
	local def = lib.Build.def(opts.guardian, opts.level, players)
	local boss = lib.Pattern.new(fight, fight.fighters[opts.id], def, { rng = opts.rng, players = players, speed = lib.Scaling[opts.level].speed, reach = lib.Build.ById[opts.guardian].reach })
	return setmetatable({ fight = fight, boss = boss, run = Run.new(rules, opts.team), shown = 0 }, Stage)
end

-- After every fight step, with that step's events. Returns messages for the screens: { kind, info }.
function Stage.step(self: any, events: { any }, dt: number): { any }
	local fight, run, boss = self.fight, self.run, self.boss
	if run.result then return {} end
	local out = boss:step(dt)
	-- The arena is round and the pattern's limits are square: never outside the ring, where nobody can follow.
	local far = math.sqrt(boss.f.x ^ 2 + boss.f.z ^ 2)
	if far > RING then boss.f.x *= RING / far; boss.f.z *= RING / far end
	local seen = {}
	-- The pattern's own blows are appended to the fight's list after the step.
	for _, list in if fight.events == events then { events } else { events, fight.events } do
		for _, e in list do
			if e.type == "ko" and not seen[e.id] then seen[e.id] = true; run:knocked(e.id)
			elseif e.type == "hit" or e.type == "guardbreak" then run:hit(e.id) end
		end
	end
	if boss.f.state == "dead" then run:won() end
	local at = {}
	for id in run.team do
		local f = fight.fighters[id]
		at[id] = { x = f.x, z = f.z, still = f.state == "idle" or f.state == "guard" }
	end
	for _, e in run:step(dt, at) do
		local f = fight.fighters[e.id]
		fight:respawn(e.id, f.x, f.z, f.maxHp * e.health)
		seen[e.id] = true
	end
	self.shown -= dt
	if self.shown <= 0 or next(seen) then
		self.shown = 0.25
		table.insert(out, { kind = "team", info = run:view() })
	end
	if run.result then table.insert(out, { kind = "end", info = { won = run.result == "won", why = run.why, seconds = run.time } }) end
	return out
end
return Stage
