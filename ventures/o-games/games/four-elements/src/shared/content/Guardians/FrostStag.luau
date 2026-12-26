--!strict
-- The Frost Stag: charges in straight lines that crack the ice, and cracked ice breaks under anyone who stays on
-- it. Its antlers shield its front: hit it from the side, or after a charge that missed. Source: plan/modes.md.
-- Owner: Guardian Fights (stream 10).
local SHIELD = 0.15 -- share of the damage that gets through from the front
local FRONT = 0.35 -- how far to the side counts as the front (cosine)
local HOLD = 1.1 -- seconds cracked ice carries a fighter
local plunge = { id = "Plunge", damage = 12, guard = "no", knock = { push = 0, lift = 20, stun = 0.7 }, hit = { kind = "circle", range = 0, radius = 5 }, delay = 1, opening = 0 }

local function shield(b: any, from: any, _move: any, k: number): number
	if b.mode == "open" or not from then return k end
	local dx, dz = from.x - b.f.x, from.z - b.f.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	return if (dx * b.f.fx + dz * b.f.fz) / d > FRONT then k * SHIELD else k
end
local function crack(b: any, m: any)
	for d = 6, m.shape.range, 9 do
		local x, z = m.at.x + m.at.fx * d, m.at.z + m.at.fz * d
		if math.max(math.abs(x), math.abs(z)) > b.reach then break end
		local ice = b:zone(x, z, 5.5, { time = 12, element = "Water" })
		ice.crack = true
		b:say("crack", { id = ice.id })
	end
end
local function ice(b: any, dt: number)
	local stood = b.data.stood or {}
	b.data.stood = stood
	for _, o in b:living() do
		local on = nil
		if o.grounded then for _, z in b.zones do if z.crack and (o.x - z.x) ^ 2 + (o.z - z.z) ^ 2 <= z.radius ^ 2 then on = z; break end end end
		stood[o.id] = if on then (stood[o.id] or 0) + dt else 0
		if on and stood[o.id] >= HOLD then
			stood[o.id] = 0
			table.remove(b.zones, table.find(b.zones, on) :: number)
			b:say("zoneend", { id = on.id })
			b:say("plunge", { id = o.id, x = on.x, z = on.z })
			b:strike(plunge, o, on.x, on.z)
			b:zone(on.x, on.z, 5.5, { time = 6, slow = 0.5, element = "Water" }) -- open water
		end
	end
end
-- Only a charge that hits nobody leaves it stuck.
local function missed(b: any, hits: number) if hits > 0 then b:open(1.2) end end

local charge = { id = "Charge", hit = { kind = "lane", range = 72, width = 5 }, travel = "lane", delay = 1.05, active = 0.6, opening = 4.6, damage = 22, knock = { push = 45, down = true }, on = { land = crack, done = missed } }
local toss = { id = "AntlerToss", hit = { kind = "cone", range = 17, angle = 55 }, delay = 0.8, guard = "perfect", opening = 1.8, damage = 20, knock = { push = 20, lift = 45 } }
local kick = { id = "BackKick", hit = { kind = "circle", range = 0, radius = 12 }, delay = 0.7, opening = 1.6, damage = 16 }
local shards = { id = "IceShards", hit = { kind = "circle", range = 0, radius = 6 }, aim = "target", follow = 0.5, delay = 1, count = 3, gap = 0.7, opening = 1.6, damage = 14 }
local stomp = { id = "Stomp", hit = { kind = "ring", range = 50, width = 2.5 }, delay = 1, active = 1.3, jump = true, guard = "no", everyone = true, opening = 2, damage = 18 }
local hail = { id = "Hail", hit = { kind = "circle", range = 0, radius = 7 }, aim = "random", marks = 6, delay = 1.1, count = 2, gap = 0.8, opening = 2, damage = 14, leave = { time = 7, slow = 0.4 } }
local whiteout = { id = "Whiteout", hit = { kind = "all", range = 90 }, delay = 2.4, guard = "no", everyone = true, opening = 3, damage = 24, aim = function(b: any): { any }
	-- Two places behind drifts of snow stay safe, on opposite sides.
	local a = b.rng() * math.pi * 2
	local x, z = math.cos(a) * 24, math.sin(a) * 24
	return { { x = 0, z = 0, shape = { kind = "all", range = 90, safe = { { x = x, z = z, radius = 9 }, { x = -x, z = -z, radius = 9 } } } } }
end }
local function with(a: any, more: any): any
	local out = table.clone(a)
	for k, v in more do out[k] = v end
	return out
end

local sweep = { id = "AntlerSweep", hit = { kind = "sweep", range = 54, width = 2.4, turn = 360 }, delay = 1.2, active = 2.1, jump = true, guard = "no", everyone = true, opening = 2.2, damage = 18 }
local part = { id = "FrostBond", hit = { kind = "circle", range = 0, radius = 13 }, aim = "pair", delay = 2.1, guard = "no", opening = 1.8, damage = 20 }
local hunt = with(charge, { id = "ChargeTheFar", aim = "far", delay = 1.2 })

return {
	id = "FrostStag", name = "Frost Stag", element = "Water", size = 5, walk = 8, near = 9, reach = 50, 
	health = { Challenger = { 870, 1110, 1720, 2210 }, Champion = { 950, 1140, 1850, 2400 }, Legend = { 840, 850, 1180, 1420 } }, take = shield,
	-- A frozen lake: hard ice to walk on (Stone in the rules, nothing burns), open water at two corners of the shore.
	ground = function(x: number, z: number): string return if (x - 6) ^ 2 + (z - 24) ^ 2 < 6 or (x - 25) ^ 2 + (z - 7) ^ 2 < 6 then "Pool" else "Stone" end,
	phases = {
		{ untilHealth = 0.66, hint = "guardians.FrostStag1", attacks = { charge, toss, shards, kick }, champion = { with(charge, { id = "TurnAndCharge", count = 2, delay = 0.85 }) }, group = { hunt, sweep }, each = ice },
		{ untilHealth = 0.33, hint = "guardians.FrostStag2", attacks = { with(charge, { count = 2 }), stomp, toss, hail }, champion = { with(shards, { id = "IceLine", aim = "every", count = 2, gap = 0.9 }) }, group = { part, hunt }, each = ice },
		{ untilHealth = 0, hint = "guardians.FrostStag3", rest = 0.6, attacks = { with(charge, { count = 3, delay = 0.95 }), whiteout, kick, shards, stomp, toss }, champion = { with(hail, { id = "HeavyHail", marks = 9 }) }, group = { sweep, part }, each = ice },
	},
}
