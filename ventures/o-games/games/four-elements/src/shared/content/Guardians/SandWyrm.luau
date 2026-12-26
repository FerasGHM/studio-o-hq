--!strict
-- The Sand Wyrm: travels under the sand and comes up where the sand ripples. Its eruptions cannot reach anyone on
-- the stone islands, and it swallows one of the four islands in each phase. It can be hit only while it is up.
-- Source: plan/modes.md. Owner: Guardian Fights (stream 10).
local ISLANDS = { { x = 24, z = 24, radius = 9 }, { x = -24, z = 24, radius = 9 }, { x = -24, z = -24, radius = 9 }, { x = 24, z = -24, radius = 9 } }

local function islands(b: any): { any }
	if not b.data.islands then b.data.islands = table.clone(ISLANDS); b.data.eaten = 0 end
	return b.data.islands
end
local function onStone(b: any, o: any): boolean
	for _, i in islands(b) do if (o.x - i.x) ^ 2 + (o.z - i.z) ^ 2 <= i.radius ^ 2 then return true end end
	return false
end
-- Whoever stands on stone is out of its reach.
local function spare(b: any, m: any) for _, o in b:living() do if onStone(b, o) then m.struck[o.id] = true end end end

local erupt = { id = "Erupt", hit = { kind = "circle", range = 0, radius = 8 }, aim = "target", follow = 0.6, travel = "mark", y = -20, delay = 1.2, count = 2, opening = 4.4, damage = 22, knock = { lift = 50, push = 18 }, on = { land = spare } }
local spit = { id = "SandSpit", hit = { kind = "circle", range = 0, radius = 6 }, aim = "target", follow = 0.5, delay = 1, count = 3, gap = 0.75, y = 0, opening = 2.4, damage = 14, leave = { time = 6, slow = 0.4 } }
local lash = { id = "TailLash", hit = { kind = "cone", range = 20, angle = 60 }, delay = 0.85, y = 0, guard = "perfect", opening = 2.4, damage = 20 }
local furrow = { id = "Furrow", hit = { kind = "lane", range = 70, width = 5 }, travel = "lane", y = -20, delay = 1.1, active = 0.7, count = 2, opening = 3.6, damage = 20, on = { land = spare } }
local tide = { id = "SandTide", hit = { kind = "all", range = 90 }, y = -20, delay = 2.8, guard = "no", everyone = true, opening = 4, damage = 24, aim = function(b: any): { any }
	return { { x = 0, z = 0, shape = { kind = "all", range = 90, safe = islands(b) } } }
end }
local ripple = { id = "Ripple", hit = { kind = "ring", range = 52, width = 2.5 }, y = 0, delay = 1, active = 1.4, jump = true, guard = "no", everyone = true, opening = 2.4, damage = 18 }
-- The island nearest its target goes. Never the last one.
local swallow = {
	id = "Swallow", hit = { kind = "circle", range = 0, radius = 11 }, travel = "mark", y = -20, delay = 2.4, guard = "no", opening = 4.4, damage = 26, knock = { lift = 50, push = 30 },
	when = function(b: any) islands(b); return b.data.eaten < b.phase end,
	aim = function(b: any): { any }
		local best, d0 = 1, math.huge
		local o = b.target and b.fight.fighters[b.target]
		for n, i in islands(b) do
			local d = if o then (o.x - i.x) ^ 2 + (o.z - i.z) ^ 2 else n
			if d < d0 then best, d0 = n, d end
		end
		b.data.chosen = best
		local i = islands(b)[best]
		return { { x = i.x, z = i.z } }
	end,
	on = { land = function(b: any)
		local i = table.remove(islands(b), b.data.chosen) :: any
		b.data.eaten += 1
		b:say("island", { x = i.x, z = i.z, radius = i.radius })
	end },
}
local function with(a: any, more: any): any
	local out = table.clone(a)
	for k, v in more do out[k] = v end
	return out
end

local sweep = { id = "LongCoil", hit = { kind = "sweep", range = 54, width = 2.6, turn = 360 }, y = 0, delay = 1.3, active = 2.2, jump = true, guard = "no", everyone = true, opening = 3, damage = 18 }
local part = { id = "Quicksand", hit = { kind = "circle", range = 0, radius = 12 }, aim = "pair", y = -20, delay = 2.1, guard = "no", opening = 0, damage = 20 }
local hunt = with(furrow, { id = "FurrowTheFar", aim = "far", count = 1, delay = 1.2 })

return {
	id = "SandWyrm", name = "Sand Wyrm", element = "Earth", size = 5, walk = 0, reach = 50, 
	health = { Challenger = { 920, 1360, 1960, 2270 }, Champion = { 1110, 1650, 2520, 3090 }, Legend = { 1000, 1230, 1810, 2150 } },
	-- Dunes with four stone islands.
	ground = function(x: number, z: number): string
		local px, pz = (x - 15.5) * 4, (z - 15.5) * 4
		for _, i in ISLANDS do if (px - i.x) ^ 2 + (pz - i.z) ^ 2 <= i.radius ^ 2 then return "Stone" end end
		return "Sand"
	end,
	phases = {
		{ untilHealth = 0.66, hint = "guardians.SandWyrm1", y = -20, attacks = { erupt, spit, swallow, lash }, champion = { with(erupt, { id = "FalseRipple", count = 3, delay = 0.95 }) }, group = { hunt, sweep } },
		{ untilHealth = 0.33, hint = "guardians.SandWyrm2", y = -20, attacks = { furrow, tide, erupt, spit, swallow }, champion = { with(spit, { id = "SandRain", aim = "random", marks = 7, count = 2, follow = nil }) }, group = { part, hunt } },
		{ untilHealth = 0, hint = "guardians.SandWyrm3", y = -20, rest = 0.6, attacks = { with(erupt, { count = 3, delay = 1.05 }), ripple, swallow, tide, furrow, lash }, champion = { with(lash, { id = "Backlash", hit = { kind = "circle", range = 0, radius = 15 } }) }, group = { sweep, part } },
	},
}
