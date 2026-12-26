--!strict
-- The Guardian of Skyhaven: the Storm Eye, a living storm with a bright core, over a floating platform.
-- Phase 1: the wind blows outward; the core can only be struck from inside the calm circle drifting round it.
-- Phase 2: lightning marks circles, strikes a second later, and leaves the ground charged for 5 seconds.
-- Phase 3: the platform breaks into four pieces that drift apart, and the core flees from one to another.
local Parts = require("./AirParts")
local Y, BOTTOM = 40, 18
local SIDE = 34 -- of one quarter of the platform
local SIGNS = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local solids: { any } = {}
for i, s in SIGNS do table.insert(solids, { id = "whole" .. i, x = s[1] * SIDE / 2, y = Y, z = s[2] * SIDE / 2, w = SIDE, d = SIDE, h = 7, look = "marble" }) end
-- Broken, each quarter drifts out and back; at the widest a gap is 6 studs, a level jump carries 13.
for i, s in SIGNS do table.insert(solids, { id = "piece" .. i, off = true, x = s[1] * (SIDE / 2 + 0.5), y = Y, z = s[2] * (SIDE / 2 + 0.5), w = SIDE, d = SIDE, h = 7, look = "marble", move = { x = s[1] * 2.5, z = s[2] * 2.5, time = 18 } }) end
local PIECE = #SIGNS -- solids after this one are the drifting pieces

local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end
local function crack(b: any, broken: boolean)
	for i in SIGNS do
		b.stage:solid("whole" .. i, not broken)
		b.stage:solid("piece" .. i, broken)
	end
end
local function piece(stage: any, n: number): any return (stage.course:at(PIECE + n, stage.t)) end
local function nearest(stage: any, x: number, z: number): number
	local best, d0 = 1, math.huge
	for n in SIGNS do
		local p = piece(stage, n)
		local d = (p.x - x) ^ 2 + (p.z - z) ^ 2
		if d < d0 then best, d0 = n, d end
	end
	return best
end
-- A fall brings the player back to ground that is safe now.
local function catch(b: any, where: (any) -> (number, number))
	for _, p in b.stage.players do
		if p.grounded and p.y > Y - 3 then
			local x, z = where(p)
			b.stage.safe[p.id] = { x = x, y = Y, z = z }
		end
	end
end
local function calm(b: any, x: number, z: number, grow: number): boolean
	local cx, cz = Parts.calm(b.stage.t)
	return (x - cx) ^ 2 + (z - cz) ^ 2 <= (Parts.CALM + grow) ^ 2
end
local function outward(t: number, x: number, z: number): (number, number)
	local cx, cz = Parts.calm(t)
	if (x - cx) ^ 2 + (z - cz) ^ 2 <= Parts.CALM ^ 2 then return 0, 0 end
	local d = math.max(1, math.sqrt(x * x + z * z))
	return x / d * 7, z / d * 7
end
local CHARGED = { time = 5, dps = 2, element = "Air" }

local eye: any = {
	id = "StormEye", name = "story.guardian.Air", element = "Air", health = 1800, size = 5, walk = 0, floor = Y,
	-- Phase 1: only a blow from inside the calm circle reaches the core.
	-- In a third temple it already hits harder and faster; there each blow counts a little more, so the fight does not also drag.
	take = function(b, from, _move, k) return if b.phase == 1 and not calm(b, from.x, from.z, 1.5) then 0 elseif b.stage.rank >= 3 then k * 1.25 else k end,
	phases = {
		{
			untilHealth = 0.67, rest = 0.9, closed = 0.8, hint = "story.Air9.hint1", wind = outward,
			enter = function(b) crack(b, false); b.reach, b.f.x, b.f.z = 30, 0, 0 end,
			each = function(b) catch(b, function() return Parts.calm(b.stage.t) end) end,
			attacks = {
				{ id = "Lance", delay = 0.95, active = 0.25, opening = 2.6, damage = 7, hit = { kind = "lane", range = 46, width = 4 }, knock = { push = 30, lift = 12, stun = 0.6 } },
				{ id = "Shock", aim = "target", follow = 0.45, count = 3, gap = 0.75, delay = 1.05, opening = 3, damage = 5.5, hit = circle(6) },
				{ id = "Squall", delay = 1, active = 1.1, opening = 2.6, damage = 6, jump = true, guard = "no", everyone = true, hit = { kind = "ring", range = 42, width = 2.4 } },
			},
		},
		{
			untilHealth = 0.36, rest = 0.9, closed = 0.6, hint = "story.Air9.hint2",
			enter = function(b) crack(b, false); b.reach, b.f.x, b.f.z = 32, 0, 0 end,
			each = function(b) catch(b, function(p) return math.clamp(p.x, -24, 24), math.clamp(p.z, -24, 24) end) end,
			attacks = {
				{ id = "Bolts", aim = "target", follow = 0.5, count = 4, gap = 0.7, delay = 1, opening = 3, damage = 4.5, hit = circle(6), leave = CHARGED },
				-- A ring of bolts round the core: stand close, or well away.
				{ id = "Crown", delay = 1.15, opening = 3.4, damage = 5, everyone = true, hit = circle(5.5), leave = CHARGED, aim = function()
					local out = {}
					for i = 0, 8 do local a = i / 9 * math.pi * 2; table.insert(out, { x = math.cos(a) * 18, z = math.sin(a) * 18 }) end
					return out
				end },
				{ id = "Rain", aim = "random", marks = 6, count = 3, gap = 1.1, delay = 1, opening = 3.4, damage = 4.5, hit = circle(7), leave = CHARGED },
				{ id = "Gale", delay = 0.9, active = 0.25, opening = 2.6, damage = 6, hit = { kind = "cone", range = 34, angle = 38 }, knock = { push = 26, lift = 10, stun = 0.5 } },
			},
		},
		{
			untilHealth = 0, rest = 1.2, closed = 0.6, hint = "story.Air9.hint3",
			enter = function(b) crack(b, true); b.reach = 40; b.data.piece = 1 end,
			each = function(b, dt)
				local d, f = b.data, b.f
				if b.mode == "open" then d.tired = true
				elseif b.mode == "rest" and d.tired then
					-- The opening is over: it flees to another piece.
					d.tired = false
					d.piece = (d.piece - 1 + 1 + math.floor(b.rng() * 3)) % 4 + 1
				end
				local p = piece(b.stage, d.piece)
				local dx, dz = p.x - f.x, p.z - f.z
				local k = math.min(1, 55 * dt / math.max(0.01, math.sqrt(dx * dx + dz * dz)))
				f.x += dx * k; f.z += dz * k
				catch(b, function(o) local q = piece(b.stage, nearest(b.stage, o.x, o.z)); return q.x, q.z end)
			end,
			attacks = {
				{ id = "Bolt", aim = "target", follow = 0.5, count = 3, gap = 0.75, delay = 0.95, opening = 4, damage = 6, hit = circle(6), leave = CHARGED },
				-- One whole piece is struck: the one the player stands on. Jump to another.
				{ id = "Doom", delay = 2.1, opening = 4.5, damage = 12, guard = "perfect", hit = circle(15), knock = { down = true, lift = 40, push = 20 }, aim = function(b)
					local out = {}
					for _, o in b:living() do local q = piece(b.stage, nearest(b.stage, o.x, o.z)); table.insert(out, { x = q.x, z = q.z }) end
					return out
				end },
				{ id = "Arm", delay = 1.1, active = 2.2, opening = 5, damage = 7, jump = true, guard = "no", everyone = true, hit = { kind = "sweep", range = 60, width = 2.4, turn = 330 } },
			},
		},
	},
}

local START = { { x = -4, y = Y, z = 24 }, { x = 4, y = Y, z = 24 } }
return {
	id = "Air9", temple = "Air", index = 9, kind = "guardian", name = "story.Air9.name", map = "Air/StormEye", sky = "storm", bottom = BOTTOM, reach = 34, solids = solids,
	start = START, goal = {}, lines = {}, reward = { essence = 1500, items = {} },
	steps = {
		{
			objective = "story.Air9.1", say = { { who = "story.mentor.Air", key = "story.Air9.a" }, "story.Air9.b" }, boss = eye,
			solve = function(stage, me)
				local b = stage.boss
				if not b then return nil end
				if b.phase == 1 then
					local x, z = Parts.calm(stage.t + 0.3)
					x, z = x * 0.75, z * 0.75
					return if (me.x - x) ^ 2 + (me.z - z) ^ 2 > 4 ^ 2 then { x = x, z = z, act = "stand", now = true } else nil
				elseif b.phase == 3 then
					local here, there = nearest(stage, me.x, me.z), nearest(stage, b.f.x, b.f.z)
					if here == there then return nil end
					-- Over one gap at a time, straight across.
					local a, c = SIGNS[here], SIGNS[there]
					local p = piece(stage, here)
					if a[1] ~= c[1] then return { x = -a[1] * 12, z = math.clamp(me.z, p.z - 12, p.z + 12), act = "jump", now = true } end
					return { x = math.clamp(me.x, p.x - 12, p.x + 12), z = -a[2] * 12, act = "jump", now = true }
				end
				return nil
			end,
			after = { { who = "guardian", key = "story.Air9.c" }, { who = "story.mentor.Air", key = "story.Air9.d" }, "story.Air9.e" },
		},
	},
}
