--!strict
-- What several chapters of Skyhaven share: ways of floating platforms, gusts, and the working parts of
-- its puzzles and bosses. Numbers the screens need too (the calm circle) are functions of the clock.
local Parts = {}

export type Point = { x: number, y: number, z: number }
-- A way of platforms. Each entry is a step from the one before: { dx, dy, dz, w, d, extra fields of a solid }.
-- Returns the solids and the route over their middles, starting at `from`. A step may leave the route (skip).
function Parts.way(from: Point, list: { { any } }, solids: { any }): { Point }
	local x, y, z = from.x, from.y, from.z
	local route: { Point } = { { x = x, y = y, z = z } }
	for _, p in list do
		x += p[1]; y += p[2]; z += p[3]
		local s: any = { x = x, y = y, z = z, w = p[4], d = p[5], h = 3, look = "grass" }
		for k, v in p[6] or {} do s[k] = v end
		if s.move then -- the route passes through the middle of its movement
			s.x -= (s.move.x or 0) / 2; s.y -= (s.move.y or 0) / 2; s.z -= (s.move.z or 0) / 2
		end
		table.insert(solids, s)
		table.insert(route, { x = x, y = y, z = z })
	end
	return route
end
function Parts.last(route: { Point }): Point return route[#route] end
-- The point of a route as a safe spot.
function Parts.spot(route: { Point }, n: number, r: number?): any return { x = route[n].x, y = route[n].y, z = route[n].z, r = r or 5 } end

-- Gusts that swell and die: one push every `every` seconds, from a new side each time. sides = degrees.
function Parts.gusts(strength: number, every: number, sides: { number }): (number, number, number) -> (number, number)
	return function(t)
		local n = math.floor(t / every)
		local k = math.max(0, math.sin((t / every - n) * math.pi * 2)) * strength -- half of the time it is still
		local a = math.rad(sides[n % #sides + 1])
		return math.sin(a) * k, math.cos(a) * k
	end
end
-- A steady wind that turns to a new side every `every` seconds, easing over within a second and a half.
function Parts.turning(strength: number, every: number, sides: { number }): (number, number, number) -> (number, number)
	return function(t)
		local n = math.floor(t / every)
		local a, b = math.rad(sides[(n - 1) % #sides + 1]), math.rad(sides[n % #sides + 1])
		local k = if n == 0 then 1 else math.clamp((t - n * every) / 1.5, 0, 1)
		return (math.sin(a) * (1 - k) + math.sin(b) * k) * strength, (math.cos(a) * (1 - k) + math.cos(b) * k) * strength
	end
end

-- The Storm Eye's calm circle: where its middle is at the chapter's time t. It drifts round the core, now
-- slower, now faster. The screens draw it from the same function.
Parts.CALM = 9
function Parts.calm(t: number): (number, number)
	local a = t * 0.3 + 1.1 * math.sin(t * 0.17)
	local r = 14 + 3 * math.sin(t * 0.29)
	return math.cos(a) * r, math.sin(a) * r
end

-- For a fight on an island: whoever is thrown onto a stone beyond its edge is out, as if they had fallen,
-- so nobody has to go and look for the last one.
function Parts.within(p: Point, w: number, d: number): (any, number) -> ()
	return function(stage)
		for _, e in stage.foes do
			local f = e.f
			if f.state ~= "dead" and f.grounded and (math.abs(f.x - p.x) > w / 2 + 2 or math.abs(f.z - p.z) > d / 2 + 2) then f.hp, f.state, f.t = 0, "dead", 0; stage:say("fell", { id = f.id }) end
		end
	end
end

-- A chapter's finishing touch: a step with `at` makes that place the safe spot, also when it is reached
-- on foot. landing = true: the step comes after a flight, so everyone is set down there.
function Parts.settle(chapter: any): any
	for _, st in chapter.steps do
		local at, start = st.at, st.start
		if not at then continue end
		st.start = function(stage: any)
			for i, f in stage.players do
				local s = at[(i - 1) % #at + 1]
				stage.safe[f.id] = { x = s.x, y = s.y or 0, z = s.z }
				if st.landing then stage.world.place(f.id, s.x, s.y or 0, s.z) end
			end
			if start then start(stage) end
		end
	end
	return chapter
end
return Parts
