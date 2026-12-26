--!strict
-- The three large enemies of Stonereach: the Maze Keeper, the Burrower Queen and the Colossus.
-- Owner: the Earth temple's agent (stream 9). Source: plan/story.md. Bodies: client/story/bosses.
local Course = require("../../story/Course")
local Pattern = require("../../story/Pattern")
local Parts = require("./EarthParts")
local Bosses = {}
local dist = Parts.dist

local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end
local function ring(range: number, active: number, inner: number): (any, number) return { kind = "ring", range = range, width = 2.4, inner = inner }, active end
local function target(b: any): any
	local o = b.target and b.fight.fighters[b.target]
	if o and o.state ~= "dead" then return o end
	return b:living()[1]
end
local SMASH = { push = 34, lift = 20, stun = 0.8, down = true }

---------------------------------------------------------------- The Maze Keeper
-- Hurt only from behind. It turns slowly at first, so a quick player gets round it after a blow. Later it turns
-- fast, and only the walls help: when it loses sight of you it stops turning and walks to where you were.
local KEEPER = { turn = { 62, 118, 90 }, pace = { 8, 10, 10 } }
-- Where it looks. Pattern faces the target at once, so the Keeper keeps its own heading.
local function heading(b: any): (number, number) return math.sin(b.data.a), math.cos(b.data.a) end
local function ahead(b: any, reach: number, wide: number): boolean
	local o = target(b)
	if not o or dist(o.x, o.z, b.f.x, b.f.z) > reach or not Parts.sees(b.stage, b.f.x, b.f.z, o.x, o.z) then return false end
	local fx, fz = heading(b)
	return ((o.x - b.f.x) * fx + (o.z - b.f.z) * fz) / math.max(0.1, dist(o.x, o.z, b.f.x, b.f.z)) >= math.cos(math.rad(wide))
end
local function facing(b: any): { any }
	local fx, fz = heading(b)
	return { { x = b.f.x, z = b.f.z, fx = fx, fz = fz } }
end
local quake, quakeTime = ring(38, 1.5, 4)
local SLAM: any = { id = "Slam", aim = facing, hit = { kind = "cone", range = 17, angle = 48 }, delay = 1, opening = 2.4, damage = 24, guard = "perfect", knock = SMASH, when = function(b: any) return ahead(b, 17, 40) end }
-- How far it can run before a wall, and which wall.
local function run(b: any): (number, any)
	local fx, fz = heading(b)
	for n = 3, 44 do
		local x, z = b.f.x + fx * n, b.f.z + fz * n
		if math.abs(x) > 47 or math.abs(z) > 47 then return n - 2, nil end
		if b.stage.course:blocked(x, z, b.stage.t, 0) then
			for i, w in b.stage.course.solids do if w.id and b.stage.course.on[w.id] and math.abs(x - w.x) <= w.w / 2 + 1.5 and math.abs(z - w.z) <= w.d / 2 + 1.5 then return n - 1, w end end
			return n - 1, nil
		end
	end
	return 44, nil
end
local CHARGE: any = { id = "Charge", delay = 1.15, active = 0.7, opening = 2.6, damage = 20, travel = "lane", hit = { kind = "lane", range = 44, width = 3.4 }, knock = SMASH, guard = "perfect",
	when = function(b: any) return ahead(b, 70, 16) or (b.data.last ~= nil and select(2, run(b)) ~= nil and ahead(b, 70, 180)) end,
	aim = function(b: any): { any }
		local fx, fz = heading(b)
		local far, wall = run(b)
		b.data.wall = wall
		return { { x = b.f.x, z = b.f.z, fx = fx, fz = fz, shape = { kind = "lane", range = math.max(6, far), width = 3.4 } } }
	end,
	on = { done = function(b: any)
		local w = b.data.wall
		if not w then return end
		b.stage:solid(w.id, false)
		b:open(5, 1)
		b.stage:say("wallfall", { x = w.x, z = w.z })
	end } }
Bosses.Keeper = {
	id = "MazeKeeper", name = "story.Earth4.boss", element = "Earth", health = 560, size = 3.2,
	take = function(b: any, from: any, _move: any, k: number): number
		local fx, fz = heading(b)
		local d = math.max(0.1, dist(from.x, from.z, b.f.x, b.f.z))
		if ((from.x - b.f.x) * fx + (from.z - b.f.z) * fz) / d > -0.15 then return 0 end
		return if Parts.sees(b.stage, from.x, from.z, b.f.x, b.f.z) then k else 0
	end,
	phases = {
		{ untilHealth = 0.62, rest = 0.5, hint = "story.Earth4.hint1", attacks = {
			SLAM,
			-- Standing behind it for long is answered too.
			{ id = "Whirl", hit = circle(10), delay = 1.2, opening = 1.6, damage = 18, when = function(b: any) return b.data.behind > 2.6 end },
		} },
		{ untilHealth = 0.3, rest = 0.9, hint = "story.Earth4.hint2", attacks = {
			{ id = "Quake", hit = quake, active = quakeTime, delay = 1, opening = 1.6, damage = 9, jump = true, guard = "no", when = function(b: any) local o = target(b); return o ~= nil and dist(o.x, o.z, b.f.x, b.f.z) < 34 end },
			SLAM,
			{ id = "Whirl", hit = circle(10), delay = 1.2, opening = 1.8, damage = 14, when = function(b: any) return b.data.behind > 2.6 end },
		} },
		-- Now it runs you down. It cannot stop: behind a wall you are safe, and the wall falls on it.
		{ untilHealth = 0, rest = 0.7, hint = "story.Earth4.hint3", attacks = {
			CHARGE,
			SLAM,
			{ id = "Whirl", hit = circle(10), delay = 1.2, opening = 1.8, damage = 14, when = function(b: any) return b.data.behind > 2.6 end },
		} },
	},
} :: Pattern.Def
-- Runs after the pattern each step: turning, sight, walking.
function Bosses.keep(stage: any, dt: number)
	local b = stage.boss
	local f, d = b.f, b.data
	if not d.a then
		d.a, d.behind, d.far = 0, 0, 0
		f.x, f.z = Parts.mid(3), Parts.mid(2)
		-- A wall stops its blows. Shock waves run under it.
		b.strike = function(self: any, a: any, o: any, x: number, z: number): string
			if a.id ~= "Quake" and not Parts.sees(stage, f.x, f.z, o.x, o.z) then return "miss" end
			return Pattern.strike(self, a, o, x, z)
		end
	end
	if f.state == "dead" then return end
	local o = target(b)
	if o then
		local sees = Parts.sees(stage, f.x, f.z, o.x, o.z)
		if sees then d.last = { x = o.x, z = o.z } end
		local fx, fz = heading(b)
		local gap = math.max(0.1, dist(o.x, o.z, f.x, f.z))
		local behind = sees and gap < 13 and ((o.x - f.x) * fx + (o.z - f.z) * fz) / gap < 0
		if b.mode ~= "open" then d.behind = if behind then d.behind + dt else math.max(0, d.behind - dt) end
		if b.mode == "show" and b.attack and b.attack.id == "Whirl" then d.behind = 0 end
		if b.mode == "rest" then
			local goal = d.last
			local step = if goal then Parts.way(stage, f.x, f.z, goal.x, goal.z) else nil
			-- Having reached the place where it last saw you, it stands and listens, then comes after you.
			if goal and not sees and dist(goal.x, goal.z, f.x, f.z) < 4 then
				d.far += dt
				if d.far > 2.5 then d.far = 0; d.last = { x = o.x, z = o.z } end
				step = nil
			end
			if not goal then d.last = { x = o.x, z = o.z } end
			if sees then step = { x = o.x, z = o.z } end
			if step then
				local want = math.atan2(step.x - f.x, step.z - f.z)
				local diff = (want - d.a + math.pi) % (2 * math.pi) - math.pi
				local most = math.rad(KEEPER.turn[b.phase]) * dt
				d.a += math.clamp(diff, -most, most)
				if math.abs(diff) < 0.6 and (not sees or gap > 9) then
					local n = math.max(0.1, dist(step.x, step.z, f.x, f.z))
					local x, z = f.x + (step.x - f.x) / n * KEEPER.pace[b.phase] * dt, f.z + (step.z - f.z) / n * KEEPER.pace[b.phase] * dt
					if not stage.course:blocked(x, z, stage.t, 0) then f.x, f.z = x, z end
				end
			end
		end
	end
	f.fx, f.fz = heading(b)
end
-- For the test player: round to its back, through the passages when a wall is between.
function Bosses.behind(stage: any, me: any): any
	local b = stage.boss
	if not b then return nil end
	local f = b.f
	if not b.data.a or f.state == "dead" then return nil end
	if not Parts.sees(stage, me.x, me.z, f.x, f.z) then
		local p = Parts.way(stage, me.x, me.z, f.x, f.z)
		return if p then { x = p.x, z = p.z, act = "stand", now = true } else { x = me.x, z = me.z, act = "stand", now = true }
	end
	local fx, fz = heading(b)
	local d = math.max(0.1, dist(me.x, me.z, f.x, f.z))
	local ux, uz = (me.x - f.x) / d, (me.z - f.z) / d
	local dot = ux * fx + uz * fz
	if dot < -0.45 and d < 9 then return { x = f.x + ux * 6.5, z = f.z + uz * 6.5, act = "hit", fx = -ux, fz = -uz, now = true } end
	if d > 15 then return { x = f.x, z = f.z, act = "stand", now = true } end
	if b.mode == "rest" and dot > 0.3 and d > 11 then return { x = me.x, z = me.z, act = "stand", now = true } end -- wait for the blow
	local w = if ux * fz - uz * fx >= 0 then 1 else -1
	local a = math.atan2(ux, uz) + w * 0.7
	return { x = f.x + math.sin(a) * 8, z = f.z + math.cos(a) * 8, act = "stand", now = true }
end

---------------------------------------------------------------- The Burrower Queen
-- On sand she comes up under you. On a stone island she cannot, so she comes up beside it, or throws rock at it.
Bosses.ISLANDS = { { 0, 6, 9 }, { -26, 16, 7.5 }, { 26, 18, 7.5 }, { -34, -14, 7.5 }, { 32, -12, 7.5 }, { -10, -30, 7.5 }, { 14, -36, 7.5 } }
local function island(stage: any, x: number, z: number, more: number?): number?
	for i, s in Bosses.ISLANDS do if stage.course.on["island" .. i] and dist(x, z, s[1], s[2]) <= s[3] + (more or 0) then return i end end
	return nil
end
-- Where she comes up for a player: at their feet, or at the island's edge on the side they look from.
local function surface(b: any): { any }
	local o = target(b)
	if not o then return {} end
	local i = island(b.stage, o.x, o.z)
	if not i then return { { x = o.x, z = o.z, prey = o.id } } end
	local s = Bosses.ISLANDS[i]
	local dx, dz = b.f.x - s[1], b.f.z - s[2]
	local n = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	return { { x = s[1] + dx / n * (s[3] + 5.5), z = s[2] + dz / n * (s[3] + 5.5) } }
end
local BURST: any = { id = "Burst", aim = surface, follow = 0.6, travel = "mark", y = -20, hit = circle(8), delay = 1.5, opening = 3, damage = 19, knock = { lift = 44, push = 14, stun = 0.8 } }
local function burst(more: any): any
	local a = table.clone(BURST)
	for k, v in more do a[k] = v end
	return a
end
local function ridge(count: number): any
	return { id = "Ridge", y = -20, travel = "lane", hit = { kind = "lane", range = 90, width = 4 }, count = count, gap = 1.8, delay = 1.2, active = 0.4, opening = 5, damage = 11, jump = true, knock = { lift = 30, push = 20, stun = 0.6 },
		aim = function(b: any): { any }
			local o = target(b)
			if not o then return {} end
			local dx, dz = o.x - b.f.x, o.z - b.f.z
			local n = math.max(0.1, math.sqrt(dx * dx + dz * dz))
			dx, dz = dx / n, dz / n
			-- Past the player and on to the edge of the bowl.
			local far = 6
			while far < 90 and (b.f.x + dx * far) ^ 2 + (b.f.z + dz * far) ^ 2 < 44 ^ 2 do far += 1 end
			return { { x = b.f.x, z = b.f.z, fx = dx, fz = dz, shape = { kind = "lane", range = math.max(far, n + 4), width = 4 } } }
		end }
end
Bosses.Queen = {
	id = "BurrowerQueen", name = "story.Earth7.boss", element = "Earth", health = 560, size = 4,
	phases = {
		{ untilHealth = 0.62, rest = 1.2, y = -20, hint = "story.Earth7.hint1", attacks = {
			BURST,
			-- Rock thrown at one place after another: keep moving, on sand or stone.
			{ id = "Spit", aim = "target", hit = circle(5.5), y = 0, delay = 1.1, count = 3, gap = 0.7, opening = 2.4, damage = 10 },
			-- Three quick ones in a row, then she is tired.
			burst({ id = "Hunt", count = 3, delay = 1.15, opening = 5, damage = 14, follow = 0.55 }),
		} },
		{ untilHealth = 0.28, rest = 1, y = -20, hint = "story.Earth7.hint2", attacks = {
			-- She swallows the island you stand on, or the nearest one.
			{ id = "Swallow", travel = "mark", y = -20, delay = 2, opening = 3.4, damage = 22, guard = "no", hit = circle(9.5), knock = { lift = 50, push = 26, stun = 0.8 },
				aim = function(b: any): { any }
					local o = target(b)
					local best, near = nil, math.huge
					for i, s in Bosses.ISLANDS do
						local d = if o then dist(o.x, o.z, s[1], s[2]) else 0
						if b.stage.course.on["island" .. i] and d < near then best, near = i, d end
					end
					b.data.meal = best
					return if best then { { x = Bosses.ISLANDS[best][1], z = Bosses.ISLANDS[best][2] } } else {}
				end,
				when = function(b: any): boolean
					for i in Bosses.ISLANDS do if b.stage.course.on["island" .. i] then return true end end
					return false
				end,
				on = { land = function(b: any) if b.data.meal then b.stage:solid("island" .. b.data.meal, false) end end } },
			burst({ id = "Hunt", count = 3, delay = 1.1, opening = 4.4, damage = 14, follow = 0.5 }),
			{ id = "Spit", aim = "target", hit = circle(5.5), y = 0, delay = 1, count = 4, gap = 0.6, opening = 2.4, damage = 10 },
			BURST,
		} },
		-- Hurt, she stops hiding: a ridge of sand races across the whole bowl. Jump it, and she lies there spent.
		{ untilHealth = 0, rest = 1, y = -20, hint = "story.Earth7.hint3", attacks = { ridge(3), BURST, { id = "Spit", aim = "target", hit = circle(5.5), y = 0, delay = 1, count = 4, gap = 0.6, opening = 2.4, damage = 10 } },
			-- Two islands are left.
			enter = function(b: any) for i in Bosses.ISLANDS do b.stage:solid("island" .. i, i == 1 or i == 6) end end },
	},
} :: Pattern.Def
-- At the start of every attempt.
function Bosses.nest(stage: any)
	local b = stage.boss
	for i in Bosses.ISLANDS do stage:solid("island" .. i, true) end
	b.f.x, b.f.z = 0, -44
	b.strike = function(self: any, a: any, o: any, x: number, z: number): string
		if (a.id == "Burst" or a.id == "Hunt" or a.id == "Ridge") and island(stage, o.x, o.z, 0.5) then return "miss" end -- she breaks no stone
		return Pattern.strike(self, a, o, x, z)
	end
end

---------------------------------------------------------------- The Colossus
-- Phase 1: only the stones in its knees can be hurt. Phase 2: it hides them; a pillar broken beside it opens
-- its back. Phase 3: it falls to one hand; the arm is the way up to the stone on its brow.
Bosses.PILLARS = { { -27, -20 }, { 27, -20 }, { -27, 20 }, { 27, 20 } }
Bosses.BROW = { x = 0, y = 13.2, z = -26 }
local BROW = Bosses.BROW
-- The arm, hand to brow: { x, y, z, w, d }. Each piece is a step or a jump from the one before.
Bosses.ARM = {
	{ 26, 1.1, 20, 13, 13 }, { 27, 2.2, 11, 8, 9 }, { 28, 3.3, 4, 8, 8 }, { 29, 4.4, -3, 8, 8 }, { 29, 5.5, -10, 8, 8 }, { 28, 6.6, -16, 8, 8 }, { 17, 8.4, -22, 7, 7 }, { 1, 11, -17, 19, 9 },
}
local function knees(b: any): { { number } }
	local f = b.f
	local out = {}
	for _, s in { -1, 1 } do table.insert(out, { f.x + f.fx * 4 + f.fz * 4.5 * s, f.z + f.fz * 4 - f.fx * 4.5 * s }) end
	return out
end
Bosses.knees = knees
local stomp, stompTime = ring(54, 1.9, 5)
local FIST: any = { id = "Fist", aim = "target", follow = 0.5, hit = circle(7), delay = 1.15, count = 2, gap = 0.95, opening = 1.8, damage = 17, guard = "perfect", knock = SMASH }
local STOMP: any = { id = "Stomp", hit = stomp, active = stompTime, delay = 0.9, count = 2, gap = 1.35, opening = 1.8, damage = 8, jump = true, guard = "no", everyone = true, knock = { push = 26, lift = 18, stun = 0.6 } }
local HAMMER: any = { id = "Hammer", aim = "target", follow = 0.6, hit = circle(11), delay = 1.5, opening = 3.6, damage = 21, guard = "perfect", knock = SMASH }
local function with(a: any, more: any): any
	local out = table.clone(a)
	for k, v in more do out[k] = v end
	return out
end
local function onArm(o: any): boolean return o.y > 0.6 end
local function anyone(b: any, test: (any) -> boolean): boolean
	for _, o in b:living() do if test(o) then return true end end
	return false
end
local function arm(stage: any, there: boolean) for i in Bosses.ARM do stage:solid("arm" .. i, there) end end
local function pillar(stage: any, i: number, there: boolean)
	stage.data.cracks[i] = 0
	stage:solid("pillar" .. i, there)
	stage:set("post" .. i, there)
end
local RISE: any = { id = "Rise", hit = circle(5.5), delay = 1.4, opening = 0, damage = 14, element = "Earth", knock = { push = 30, lift = 26, stun = 0.5 }, on = { land = function(b: any, m: any)
	for i, p in Bosses.PILLARS do if p[1] == m.at.x and p[2] == m.at.z then pillar(b.stage, i, true) end end
end } }
local function raisePillars(stage: any)
	Parts.wire(stage)
	local frames = {}
	for _, p in Bosses.PILLARS do table.insert(frames, { x = p[1], z = p[2] }) end
	stage.nature:put(RISE, frames)
	stage.data.rising = 2
end
-- Puts the place in the state of a phase. Called when a phase begins and when an attempt starts in it.
local function enter(b: any)
	local stage = b.stage
	stage.data.cracks, stage.data.rising, stage.data.free = {}, 0, 0
	for i in Bosses.PILLARS do pillar(stage, i, false) end
	arm(stage, false)
	if b.phase == 2 then raisePillars(stage) end
end
Bosses.Colossus = {
	id = "Colossus", name = "guardian.Earth", element = "Earth", health = 680, size = 5,
	take = function(b: any, from: any, _move: any, k: number): number
		local f = b.f
		if b.phase == 1 then
			for _, p in knees(b) do if dist(from.x, from.z, p[1], p[2]) < 7.5 then return k end end
			return 0
		elseif b.phase == 2 then
			if not b.data.back or b.mode ~= "open" then return 0 end
			local d = math.max(0.1, dist(from.x, from.z, f.x, f.z))
			return if ((from.x - f.x) * f.fx + (from.z - f.z) * f.fz) / d < 0.1 then k else 0
		end
		return if from.y > 8 then k else 0
	end,
	phases = {
		{ untilHealth = 0.66, rest = 0.9, closed = 0.8, hint = "story.Earth9.hint1", enter = enter, attacks = { FIST, STOMP, with(FIST, { id = "FistThree", pose = "Fist", count = 3 }), HAMMER } },
		{ untilHealth = 0.34, rest = 0.9, closed = 0, hint = "story.Earth9.hint2", enter = enter, attacks = {
			with(HAMMER, { pose = "LowHammer", opening = 1.6 }), with(STOMP, { pose = "LowStomp", count = 2, opening = 1 }), with(FIST, { pose = "LowFist", count = 3, opening = 1.4 }),
		} },
		{ untilHealth = 0, rest = 1, y = BROW.y, closed = 0, hint = "story.Earth9.hint3", enter = enter, attacks = {
			-- The free hand hunts you. After the last blow it stays down, and the arm is a way up.
			{ id = "Palm", aim = "target", follow = 0.5, hit = circle(7), y = BROW.y, openY = BROW.y, delay = 1.1, count = 4, gap = 1, opening = 11, open = 1.9, damage = 16, guard = "perfect", knock = SMASH, on = { done = function(b: any) arm(b.stage, true); b.stage:line("story.Earth9.up") end } },
			-- Then it shakes itself: jump down in time, or be thrown.
			{ id = "Shrug", aim = "boss", hit = circle(40), y = BROW.y, openY = BROW.y, delay = 1.5, opening = 0.6, damage = 9, guard = "no", when = function(b: any) return b.stage.course.on.arm1 end,
				telegraph = circle(12), on = { done = function(b: any)
					arm(b.stage, false)
				end } },
			with(STOMP, { id = "Slap", count = 3, gap = 1.1, opening = 1, y = BROW.y, openY = BROW.y, aim = function() return { { x = 26, z = 20 } } end }),
		} },
	},
} :: Pattern.Def
-- After the pattern each step: walking, pillars, and where it kneels.
function Bosses.stride(stage: any, dt: number)
	local b, d = stage.boss, stage.data
	local f = b.f
	if f.state == "dead" then return end
	if not b.wired then
		b.wired = true
		b.strike = function(self: any, a: any, o: any, x: number, z: number): string
			if a.id == "Shrug" then if not onArm(o) then return "miss" end
			elseif b.phase == 3 and onArm(o) and o.grounded and a.id ~= "Slap" then return "miss" end
			return Pattern.strike(self, a, o, x, z)
		end
	end
	if b.phase == 3 then
		-- It has fallen forward; its brow is where its target stone is.
		local k = math.min(1, dt * 3)
		f.x += (BROW.x - f.x) * k; f.z += (BROW.z - f.z) * k
		f.fx, f.fz = 0, 1
		return
	end
	if b.mode == "rest" then
		local o = target(b)
		if o and dist(o.x, o.z, f.x, f.z) > 9 then
			local n = dist(o.x, o.z, f.x, f.z)
			local vx, vz = (o.x - f.x) / n * 13 * dt, (o.z - f.z) / n * 13 * dt
			local function free(x: number, z: number): boolean
				for i, p in Bosses.PILLARS do if stage.course.on["pillar" .. i] and dist(x, z, p[1], p[2]) < 9 then return false end end
				return true
			end
			-- Round a pillar rather than through it.
			for _, s in { { vx, vz }, { vx, 0 }, { 0, vz }, { -vz, vx } } do
				if free(f.x + s[1], f.z + s[2]) then f.x += s[1]; f.z += s[2]; break end
			end
		end
	end
	if b.mode ~= "open" then b.data.back = false end
	if b.phase == 2 then
		if d.rising > 0 then d.rising -= dt; return end
		for i in Bosses.PILLARS do if stage.course.on["pillar" .. i] then d.free = 0; return end end
		d.free += dt
		if d.free > 3 and b.mode ~= "open" then d.free = 0; raisePillars(stage) end
	end
end
Bosses.CRACKS, Bosses.FALL = 4, 21 -- strikes that break a pillar; how near the Colossus must stand
function Bosses.crack(stage: any, device: any)
	local i = tonumber(string.sub(device.id, 5))
	if not i or string.sub(device.id, 1, 4) ~= "post" then return end
	if not stage.course.on["pillar" .. i] then stage:set(device.id, false); return end
	local d = stage.data
	d.cracks[i] += 1
	stage:say("crack", { id = "pillar" .. i, n = d.cracks[i], of = Bosses.CRACKS })
	if d.cracks[i] < Bosses.CRACKS then return end
	pillar(stage, i, false)
	local b, p = stage.boss, Bosses.PILLARS[i]
	stage:say("pillarfall", { x = p[1], z = p[2], tx = b.f.x, tz = b.f.z })
	if b.phase == 2 and b.mode ~= "shift" and dist(b.f.x, b.f.z, p[1], p[2]) < Bosses.FALL then
		b.data.back = true
		b:open(6.5, 1.5)
	elseif not d.missed then d.missed = true; stage:line("story.Earth9.far") end
end
-- For the test player.
function Bosses.climb(stage: any, me: any): any
	local b = stage.boss
	if not b then return nil end
	local f = b.f
	if f.state == "dead" then return nil end
	if b.phase == 1 then
		local best, d0 = nil, math.huge
		for _, p in knees(b) do local d = dist(me.x, me.z, p[1], p[2]); if d < d0 then best, d0 = p, d end end
		local n = math.max(0.1, dist(f.x, f.z, best[1], best[2]))
		local x, z = best[1] + (best[1] - f.x) / n * 3, best[2] + (best[2] - f.z) / n * 3
		local m = math.max(0.1, dist(me.x, me.z, f.x, f.z))
		return { x = x, z = z, act = "hit", fx = (f.x - me.x) / m, fz = (f.z - me.z) / m, now = true }
	elseif b.phase == 2 then
		local m = math.max(0.1, dist(me.x, me.z, f.x, f.z))
		if b.data.back and b.mode == "open" then
			local x, z = f.x - f.fx * 8, f.z - f.fz * 8
			local dot = ((me.x - f.x) * f.fx + (me.z - f.z) * f.fz) / m
			if dot > 0 and m < 12 then
				local w = if (me.x - f.x) * f.fz - (me.z - f.z) * f.fx >= 0 then 1 else -1
				return { x = f.x + f.fz * 10 * w - f.fx * 5, z = f.z - f.fx * 10 * w - f.fz * 5, act = "stand", now = true }
			end
			return { x = x, z = z, act = "hit", fx = (f.x - me.x) / m, fz = (f.z - me.z) / m, now = true }
		end
		local best, d0 = nil, math.huge
		for i, p in Bosses.PILLARS do
			local d = dist(me.x, me.z, p[1], p[2])
			if stage.course.on["pillar" .. i] and d < d0 then best, d0 = p, d end
		end
		if not best then return { x = me.x, z = me.z, act = "stand", now = true } end
		-- Wait beside it until the Colossus has come.
		local ux, uz = (best[1] - f.x), (best[2] - f.z)
		local n = math.max(0.1, math.sqrt(ux * ux + uz * uz))
		local near = n < Bosses.FALL - 2
		local x, z = best[1] - uz / n * 7, best[2] + ux / n * 7
		if near then return { x = x, z = z, act = "hit", fx = (best[1] - me.x) / math.max(0.1, d0), fz = (best[2] - me.z) / math.max(0.1, d0), now = true } end
		return { x = x, z = z, act = "stand", now = true }
	end
	if not stage.course.on.arm1 then return { x = 30, z = 32, act = "stand", now = true } end
	if b.attack and b.attack.id == "Shrug" and b.mode == "show" then
		return if onArm(me) then { x = me.x - 12, z = me.z + 14, act = "stand", now = true } else { x = me.x, z = me.z, act = "stand", now = true }
	end
	if me.grounded and me.y > 10.5 then
		local m = math.max(0.1, dist(me.x, me.z, f.x, f.z))
		return { x = 0, z = -19, act = "hit", fx = (f.x - me.x) / m, fz = (f.z - me.z) / m, now = true }
	end
	if me.y < 0.6 and me.grounded and dist(me.x, me.z, 26, 30) > 4 and dist(me.x, me.z, 26, 20) > 12 then return { x = 26, z = 30, act = "stand", now = true } end
	return nil -- up the step's route
end
-- The way up the arm, from the ground to the brow.
function Bosses.route(): { Course.Point }
	local out = { { x = 26, y = 0, z = 31 } }
	for _, s in Bosses.ARM do table.insert(out, { x = s[1], y = s[2], z = s[3] }) end
	return out
end
-- The solids of the last fight.
function Bosses.body(): { Course.Solid }
	local out: { any } = {}
	for i, p in Bosses.PILLARS do table.insert(out, { id = "pillar" .. i, off = true, x = p[1], y = 22, z = p[2], w = 6, d = 6, h = 22, look = "slate" }) end
	for i, s in Bosses.ARM do table.insert(out, { id = "arm" .. i, off = true, x = s[1], y = s[2], z = s[3], w = s[4], d = s[5], h = 3, look = "stone" }) end
	return out
end
return Bosses
