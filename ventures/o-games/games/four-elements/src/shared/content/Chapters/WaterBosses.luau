--!strict
-- The Crab King, the Bell Diver and the Leviathan: their attacks. Owner: the water temple's agent.
-- Bodies and effects are in client/story/bosses under the same ids. Format: shared/story/Pattern.luau.
local Pattern = require("../../story/Pattern")
local Stage = require("../../story/Stage")
local Bosses = {}

local function far(b: any): number
	local best = math.huge
	for _, o in b:living() do best = math.min(best, math.sqrt((o.x - b.f.x) ^ 2 + (o.z - b.f.z) ^ 2)) end
	return best
end
local function within(d: number): (any) -> boolean return function(b) return far(b) < d end end
local function prey(b: any): any return b.target and b.fight.fighters[b.target] or b:living()[1] end
local function turned(x: number, z: number, degrees: number): (number, number)
	local a = math.rad(degrees)
	return x * math.cos(a) - z * math.sin(a), x * math.sin(a) + z * math.cos(a)
end
local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end

---------------------------------------------------------------- The Crab King
-- Nothing gets through the front of his shell and little through the rest. A charge into one of the four
-- posts puts him on his back.
Bosses.POSTS = { { x = -21, z = -18 }, { x = 21, z = -18 }, { x = -21, z = 18 }, { x = 21, z = 18 } }
local FLIP, FLIPPED = 7, 1.5 -- seconds on his back, and what blows count then
local function posts(b: any)
	local f = b.f
	if b.data.flipped and b.mode ~= "open" then b.data.flipped = false; b:say("flip", { on = false }) end
	local m = b.marks[1]
	if b.mode ~= "show" or not m or not m.landed or m.attack.id ~= "Charge" then return end
	for i, p in Bosses.POSTS do
		if (p.x - f.x) ^ 2 + (p.z - f.z) ^ 2 < 9 ^ 2 then
			b.data.flipped, b.data.flips = true, (b.data.flips or 0) + 1
			b:open(FLIP, FLIPPED)
			b:say("flip", { on = true, post = i, x = p.x, z = p.z, time = FLIP })
			return
		end
	end
end
local function charge(delay: number): Pattern.Attack
	return { id = "Charge", hit = { kind = "lane", range = 76, width = 6 }, delay = delay, active = 1.05, travel = "lane", opening = 1.4, damage = 26, guard = "perfect", knock = { down = true, push = 40, lift = 30 }, on = { show = function(b) b.data.dug = false end } }
end
local function dig(b: any) if not b.data.dug then b.data.dug = true; b:say("dig", { x = b.f.x, z = b.f.z }) end end
Bosses.CrabKing = {
	id = "CrabKing", name = "story.Water4.boss", element = "Water", health = 640, size = 6, walk = 8, near = 12,
	take = function(b, from, _, k)
		if b.data.flipped then return k end
		if b.data.dug then return 0 end
		local f = b.f
		local dx, dz = from.x - f.x, from.z - f.z
		return if (dx * f.fx + dz * f.fz) / math.max(0.1, math.sqrt(dx * dx + dz * dz)) > 0.1 then 0 else 0.3 * k
	end,
	phases = {
		{
			untilHealth = 0.5, hint = "story.Water4.hint1", rest = 1, each = posts,
			attacks = {
				{ id = "Snap", hit = { kind = "cone", range = 21, angle = 50 }, delay = 0.9, opening = 0, damage = 20, when = within(24) },
				charge(1.35),
				{ id = "Spin", hit = circle(15), delay = 1.1, opening = 0, damage = 18, knock = { push = 50, lift = 16 }, when = within(20) },
			},
		},
		{
			untilHealth = 0, hint = "story.Water4.hint2", rest = 0.9, each = posts,
			attacks = {
				-- Dug in: rings to jump, then three waves side by side.
				{ id = "Wave", hit = { kind = "ring", range = 62, width = 2.2, inner = 7 }, delay = 1.1, active = 1.9, count = 2, gap = 1.5, opening = 0, damage = 15, jump = true, everyone = true, on = { show = dig } },
				{ id = "Breakers", hit = { kind = "lane", range = 66, width = 4 }, delay = 1.15, active = 0.6, opening = 0, damage = 18, on = { show = dig },
					aim = function(b)
						local o, f = prey(b), b.f
						local dx, dz = o.x - f.x, o.z - f.z
						local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
						local out = {}
						for _, a in { -26, 0, 26 } do local x, z = turned(dx / d, dz / d, a); table.insert(out, { x = f.x, z = f.z, fx = x, fz = z }) end
						return out
					end },
				charge(1.15),
			},
		},
	},
} :: Pattern.Def

---------------------------------------------------------------- The Bell Diver
-- Four bells; one that nobody stands by falls silent after ten seconds. All four at once stun him.
Bosses.BELLS = { { x = -19, z = -19 }, { x = 19, z = -19 }, { x = 19, z = 19 }, { x = -19, z = 19 } }
Bosses.SILENT = 10
local STUN = 8
local function bells(b: any)
	local s = b.stage
	local all = true
	for i, p in Bosses.BELLS do
		local d = s.byId["bell" .. i]
		if d.on then
			for _, o in b:living() do if (o.x - p.x) ^ 2 + (o.z - p.z) ^ 2 < 10 ^ 2 then d.left = Bosses.SILENT end end
		else all = false end
	end
	if all and b.mode ~= "shift" then
		for i in Bosses.BELLS do s:set("bell" .. i, false) end
		b:open(STUN, 1.5)
		b:say("bells", { time = STUN })
	end
end
local function bombs(marks: number): Pattern.Attack
	return { id = "Bombs", aim = "target", hit = circle(6.5), delay = 1.15, count = marks, gap = 0.65, opening = 0.6, damage = 16 }
end
Bosses.BellDiver = {
	id = "BellDiver", name = "story.Water7.boss", element = "Water", health = 580, size = 2.5, walk = 11, near = 7,
	phases = {
		{
			untilHealth = 0.5, closed = 0.12, hint = "story.Water7.hint1", rest = 1.1, each = bells,
			attacks = {
				{ id = "Hook", hit = { kind = "lane", range = 44, width = 2.6 }, delay = 0.85, active = 0.25, opening = 1, damage = 16, knock = { push = -34, lift = 14, stun = 0.7 } },
				bombs(2),
				{ id = "Stomp", hit = circle(12), delay = 0.95, opening = 0.8, damage = 20, knock = { down = true, lift = 26, push = 34 }, when = within(16) },
			},
		},
		{
			untilHealth = 0, closed = 0.12, hint = "story.Water7.hint2", rest = 0.8, each = bells,
			attacks = {
				-- He goes under and comes up where you are heading.
				{ id = "Dive", aim = "target", follow = 0.6, hit = circle(9), delay = 1.4, travel = "mark", y = -20, opening = 1, damage = 22, knock = { down = true, lift = 40, push = 20 } },
				{ id = "Toll", hit = { kind = "ring", range = 50, width = 2.2, inner = 4 }, delay = 0.95, active = 1.5, opening = 0.8, damage = 16, jump = true, everyone = true },
				{ id = "Hook", hit = { kind = "lane", range = 48, width = 2.6 }, delay = 0.8, active = 0.25, opening = 0.8, damage = 16, knock = { push = -34, lift = 14, stun = 0.7 } },
				bombs(3),
			},
		},
	},
} :: Pattern.Def

---------------------------------------------------------------- The Leviathan
Bosses.POOLS = { { x = 0, z = 0, r = 11 }, { x = -32, z = -26, r = 9 }, { x = 32, z = -26, r = 9 }, { x = 32, z = 26, r = 9 }, { x = -32, z = 26, r = 9 } }
Bosses.HIGH = { { x = 0, z = -30 }, { x = 32, z = 0 }, { x = 0, z = 30 }, { x = -32, z = 0 } } -- the four stone platforms, 14 wide and 3 high
Bosses.TIDE = { wave = { low = -3, high = 2.4, every = 20 }, slow = 0.45 }
local PULL = 7
local function onStone(x: number, z: number): boolean
	for _, p in Bosses.HIGH do if math.abs(x - p.x) < 7.5 and math.abs(z - p.z) < 7.5 then return true end end
	return false
end
-- The tide drags whoever stands in it toward the whirlpool in the middle.
local function drag(t: number, x: number, z: number): (number, number)
	if onStone(x, z) or Stage.tide(Bosses.TIDE, 0, t) < 0.8 then return 0, 0 end
	local d = math.sqrt(x * x + z * z)
	if d < 3 then return 0, 0 end
	return -x / d * PULL, -z / d * PULL
end
local function high(b: any): boolean return Stage.tide(Bosses.TIDE, 0, b.stage.t) > 0.8 end
local function platforms(b: any, there: boolean)
	for i in Bosses.HIGH do b.stage:solid("high" .. i, there) end
end
-- The outer pool nearest to its prey, or the n-th from there.
local function pool(b: any, n: number): any
	local o = prey(b)
	local list = table.clone(Bosses.POOLS)
	table.sort(list, function(p, q) return (p.x - o.x) ^ 2 + (p.z - o.z) ^ 2 < (q.x - o.x) ^ 2 + (q.z - o.z) ^ 2 end)
	return list[n]
end
local HEAD = { x = 0, z = -42 } -- where it rests its head in the last phase
Bosses.Leviathan = {
	id = "Leviathan", name = "story.guardian.Water", element = "Water", health = 1050, size = 6,
	phases = {
		{
			untilHealth = 0.62, closed = 0, y = -20, rest = 1, hint = "story.Water9.hint1", enter = function(b) platforms(b, true) end,
			attacks = {
				{ id = "Surface", aim = function(b) local p = pool(b, 1); return { { x = p.x, z = p.z } } end, hit = circle(14), delay = 1.5, travel = "mark", y = -20, opening = 5, damage = 26, knock = { down = true, lift = 44, push = 40 } },
				-- Water shot from all the outer pools at once, crossing where you stand.
				{ id = "Jets", y = -20, hit = { kind = "lane", range = 74, width = 3 }, delay = 1.3, active = 0.4, opening = 0, damage = 18, everyone = true,
					aim = function(b)
						local o, out = prey(b), {}
						for i, p in Bosses.POOLS do
							if i == 1 then continue end
							local dx, dz = o.x - p.x, o.z - p.z
							local d = math.max(1, math.sqrt(dx * dx + dz * dz))
							table.insert(out, { x = p.x, z = p.z, fx = dx / d, fz = dz / d })
						end
						return out
					end },
				-- Through three pools in a row; the third time it stays up.
				{ id = "Leaps", aim = function(b, n) local p = pool(b, if n == 1 then 2 elseif n == 2 then 1 else 3); return { { x = p.x, z = p.z } } end, hit = circle(14), delay = 1.1, count = 3, travel = "mark", y = -20, opening = 5, damage = 22, knock = { lift = 34, push = 40 } },
				{ id = "Breach", aim = "target", follow = 0.75, hit = circle(9), delay = 1.7, travel = "mark", y = -20, opening = 4, damage = 28, guard = "perfect", knock = { down = true, lift = 30, push = 40 } },
			},
		},
		{
			untilHealth = 0.28, closed = 0.1, rest = 0.9, hint = "story.Water9.hint2", flood = Bosses.TIDE, wind = drag,
			enter = function(b) platforms(b, true); b.f.x, b.f.z = 0, 0 end,
			attacks = {
				{ id = "Bite", hit = { kind = "lane", range = 46, width = 5 }, delay = 1.05, active = 0.3, opening = 4.5, open = 1.4, damage = 26, guard = "perfect", knock = { down = true, lift = 26, push = 44 } },
				{ id = "Spouts", aim = function(b, n)
					local o = prey(b)
					local out = { { x = o.x, z = o.z } }
					for i = 1, 4 do local x, z = turned(0, 16, i * 90 + n * 45); table.insert(out, { x = o.x + x, z = o.z + z }) end
					return out
				end, hit = circle(5.5), delay = 1.2, count = 2, gap = 1.5, opening = 0, damage = 15 },
				{ id = "Swallow", aim = { { x = 0, z = 0, fx = 0, fz = 1 } }, hit = circle(21), delay = 1.7, active = 0.5, opening = 4.5, open = 1.4, damage = 32, guard = "no", when = high, knock = { down = true, lift = 40, push = 50 } },
				{ id = "Lash", aim = { { x = 0, z = 0, fx = 0, fz = 1 } }, hit = { kind = "ring", range = 56, width = 2.4, inner = 8 }, delay = 1, active = 1.8, opening = 4, open = 1.4, damage = 17, jump = true, everyone = true, when = function(b) return not high(b) end },
			},
		},
		{
			untilHealth = 0, closed = 0, rest = 0.9, hint = "story.Water9.hint3",
			enter = function(b) platforms(b, false); b.f.x, b.f.z, b.f.fx, b.f.fz = HEAD.x, HEAD.z, 0, 1; b:say("coil", { on = true }) end,
			each = function(b) if b.mode ~= "dead" then b.f.x, b.f.z = HEAD.x, HEAD.z end end,
			attacks = {
				{ id = "Tail", y = 10, aim = { { x = 0, z = 0, fx = 0, fz = -1 } }, hit = { kind = "sweep", range = 58, width = 2.6, turn = 360 }, delay = 1.3, active = 3.2, opening = 0, damage = 18, jump = true, everyone = true, knock = { down = true, lift = 30, push = 40 } },
				{ id = "Rain", y = 10, aim = "target", hit = circle(7), delay = 1, count = 3, gap = 0.75, opening = 0, damage = 16 },
				{ id = "TailBack", y = 10, aim = { { x = 0, z = 0, fx = 0, fz = -1 } }, hit = { kind = "sweep", range = 58, width = 2.6, turn = -360 }, delay = 1.2, active = 2.4, opening = 0, damage = 18, jump = true, everyone = true, knock = { down = true, lift = 30, push = 40 } },
				{ id = "Slam", y = 10, aim = function(b) local o = prey(b); local dx, dz = o.x - HEAD.x, o.z - HEAD.z; local d = math.max(1, math.sqrt(dx * dx + dz * dz)); return { { x = HEAD.x, z = HEAD.z, fx = dx / d, fz = dz / d } } end,
					hit = { kind = "lane", range = 70, width = 7 }, delay = 1.15, active = 0.35, opening = 8, open = 1.8, damage = 30, guard = "perfect", knock = { down = true, lift = 30, push = 50 } },
			},
		},
	},
} :: Pattern.Def
return Bosses
