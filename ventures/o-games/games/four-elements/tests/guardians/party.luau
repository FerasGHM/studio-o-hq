--!strict
-- Whole Guardian Fights without Roblox: the real Guardian, the real team rules (Stage) and 1 to 4 bot players who
-- learn the attacks and revive each other.
local Host = require("../story/host")
local Pupil = require("../story/pupil")
local Pattern = require("../../src/shared/story/Pattern")
local Build = require("../../src/shared/content/Guardians/Build")
local Scaling = require("../../src/shared/content/Guardians/Scaling")
local Stage = require("../../src/server/story/guardians/Stage")
local Party = {}
local LIB = { Scaling = Scaling, Build = Build, Pattern = Pattern }
local Skills = require("../../src/shared/content/Skills")
-- One set: an element's three basic skills and a basic ultimate.
local function kit(e: string): any return { sets = { { skills = Skills.of("skill", e, "basic"), ult = Skills.of("ult", e, "basic")[1], lead = e, name = "" } } } end
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }

-- What a player knows of the attacks after some earlier attempts, as in the simulation: it grows from one attempt to
-- the next, not within one. Pupil divides by 3, so t attempts count as 3 t.
local function memory(tries: number): any
	return setmetatable({}, { __index = function() return tries * 3 end, __newindex = function() end })
end

-- Walks off ground that burns or breaks, half a second after stepping on it.
local function step(self: any, stage: any, me: any, out: any, dt: number): boolean
	local on = nil
	for _, z in stage.boss.zones do if (z.dps > 0 or z.crack) and (me.x - z.x) ^ 2 + (me.z - z.z) ^ 2 <= z.radius ^ 2 then on = z; break end end
	self.stood = if on then (self.stood or 0) + dt else 0
	if not on or self.stood < 0.5 then return false end
	local dx, dz = me.x - on.x, me.z - on.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d < 0.1 then dx, dz, d = 1, 0, 1 end
	out.moveX, out.moveZ = dx / d, dz / d
	return true
end
-- Goes round a shield to the Guardian's side.
local function flank(self: any, stage: any, me: any, out: any): boolean
	local b = stage.boss
	if not b.def.take or b.mode == "open" then return false end
	local dx, dz = me.x - b.f.x, me.z - b.f.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	if (dx * b.f.fx + dz * b.f.fz) / d < 0.25 then return false end
	local side = if dx * b.f.fz - dz * b.f.fx > 0 then 1 else -1
	local tx, tz = b.f.x + b.f.fz * side * 9 - me.x, b.f.z - b.f.fx * side * 9 - me.z
	local l = math.max(0.1, math.sqrt(tx * tx + tz * tz))
	out.moveX, out.moveZ = tx / l, tz / l
	return true
end

-- Before it attacks, a player here helps a teammate when nobody nearer can, leaves bad ground, and goes round shields.
local function duty(self: any, me: any, out: any, dt: number): boolean
	local stage = self.guardians
	if stage.run.revives > 0 then
		for id, m in stage.run.team do
			if m.state ~= "out" then continue end
			local down = self.host.fight.fighters[id]
			local helper, d0 = 0, math.huge
			for other, mate in stage.run.team do
				local o = self.host.fight.fighters[other]
				local d = (o.x - down.x) ^ 2 + (o.z - down.z) ^ 2
				if mate.state == "up" and d < d0 then helper, d0 = other, d end
			end
			if helper ~= me.id then continue end
			local d = math.sqrt(d0)
			if d > 4 then out.moveX, out.moveZ = (down.x - me.x) / d, (down.z - me.z) / d end
			return true
		end
	end
	return step(self, stage, me, out, dt) or flank(self, stage, me, out)
end
local attack = Pupil.fight
function Pupil.fight(self: any, me: any, foe: any, gap: number, out: any, dt: number)
	if self.guardians and duty(self, me, out, dt) then return end
	attack(self, me, foe, gap, out, dt)
end

-- One attempt by players of these skill levels, after `tries` earlier attempts. `tap` sees every message.
function Party.fight(guardian: string, level: string, skills: { number }, tries: number, seed: number, tap: ((any) -> ())?): (any, any)
	local h = Host.new({ seed = seed, ground = Build.ById[guardian].ground })
	local team = {}
	for i, skill in skills do
		local brain = Pupil.new(skill, h.rng, memory(tries))
		local f = h:add(1, kit(ELEMENTS[(seed + i) % 4 + 1]), brain, { -22, (i - (#skills + 1) / 2) * 9 })
		f.power = 1 + 0.25 * (1 - 0.8 ^ tries) -- knowing the openings: the simulation's number
		table.insert(team, f.id)
	end
	local f = h:add(2, kit(Build.ById[guardian].element), nil, { 20, 0 })
	local stage = Stage.new(LIB, { fight = h.fight, rng = h.rng, id = f.id, team = team, level = level, guardian = guardian })
	for _, id in team do h.brains[id].guardians = stage end
	table.insert(h.bosses, { f = f, marks = stage.boss.marks, step = function(_, dt)
		local said = stage:step(h.events, dt)
		if tap then for _, m in said do tap(m) end end
		return said
	end })
	while not stage.run.result do h:step() end
	return stage, h
end
-- One attempt by n players around one skill level (3 beginner, 4.5 average, 6 good).
function Party.attempt(guardian: string, level: string, n: number, skill: number, tries: number, seed: number): any
	local rng = Host.rng(seed * 31 + n)
	local skills = {}
	for i = 1, n do skills[i] = math.clamp(skill + 0.7 * math.sqrt(-2 * math.log(1 - rng() * 0.999)) * math.cos(6.28318 * rng()), 1, 8) end
	return (Party.fight(guardian, level, skills, tries, seed))
end
-- Percent of attempts won.
function Party.rate(guardian: string, level: string, n: number, skill: number, tries: number, fights: number): (number, number)
	local won, seconds = 0, 0
	for seed = 1, fights do
		local s = Party.attempt(guardian, level, n, skill, tries, seed)
		if s.run.result == "won" then won += 1 end
		seconds += s.run.time
	end
	return 100 * won / fights, seconds / fights
end
return Party
