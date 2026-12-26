--!strict
-- What a chapter's players stand on besides the arena floor: platforms, ledges, walls and doors, some
-- of them moving or crumbling. Plain data, so the server, the client and the tests agree on every spot.
-- Positions are functions of the chapter's clock, so nothing has to be sent while a platform moves.
export type Solid = {
	x: number, y: number, z: number, -- the middle of the TOP face
	w: number, d: number, h: number?, -- size along x and z, and thickness (default 4)
	turn: number?, -- degrees about the vertical
	id: string?, -- named solids can be switched on and off: doors, bridges, pillars
	off: boolean?, -- starts switched off
	move: { x: number?, y: number?, z: number?, time: number, at: number? }?, -- goes there and back in `time` seconds; at = 0 to 1, where it starts
	crumble: number?, -- falls this many seconds after someone steps on it, and returns 4 s later
	water: number?, -- a body of water: nobody stands on it or is stopped by it, and it takes this share of speed (0 to 1) from whoever is in it
	look: string?, -- material and colour, see places/story/maps/common/Kit
}
export type Point = { x: number, y: number, z: number }
local Course = {}
Course.__index = Course
Course.BACK = 4 -- seconds until a crumbled ledge returns
Course.STEP = 1.2 -- a ledge this much higher can be walked onto

-- floor: height of the arena ground at x, z, or nil where there is none.
function Course.new(solids: { Solid }, floor: ((number, number) -> number?)?)
	local self = setmetatable({ solids = solids, ground = floor, on = {} :: { [string]: boolean }, broken = {} :: { [number]: number } }, Course)
	for _, s in solids do if s.id then self.on[s.id] = not s.off end end
	return self
end
export type Course = typeof(Course.new({}))

-- Where solid number i is at time t. Second value: false while it is not there.
function Course.at(self: Course, i: number, t: number): (Point, boolean)
	local s = self.solids[i]
	local x, y, z = s.x, s.y, s.z
	local m = s.move
	if m then
		local k = 0.5 - 0.5 * math.cos(math.pi * 2 * (t / m.time + (m.at or 0)))
		x += (m.x or 0) * k; y += (m.y or 0) * k; z += (m.z or 0) * k
	end
	local there = s.id == nil or self.on[s.id] == true
	local b = self.broken[i]
	if b and s.crumble and t >= b + s.crumble then there = t >= b + s.crumble + Course.BACK end
	return { x = x, y = y, z = z }, there
end
function Course.over(s: Solid, at: Point, x: number, z: number, grow: number): boolean
	local dx, dz = x - at.x, z - at.z
	if s.turn then
		local a = math.rad(s.turn)
		local c, n = math.cos(a), math.sin(a)
		dx, dz = dx * c - dz * n, dx * n + dz * c
	end
	return math.abs(dx) <= s.w / 2 + grow and math.abs(dz) <= s.d / 2 + grow
end
-- The highest ground under someone whose feet are at height y. Second value: which solid, if any.
function Course.floor(self: Course, x: number, z: number, t: number, y: number): (number?, number?)
	local best: number?, which: number? = if self.ground then self.ground(x, z) else nil, nil
	if best and best > y + Course.STEP then best = nil end
	for i, s in self.solids do
		local at, there = self:at(i, t)
		if there and not s.water and at.y <= y + Course.STEP and (not best or at.y > best) and Course.over(s, at, x, z, 0.5) then best, which = at.y, i end
	end
	return best, which
end
-- True when a wall or a platform's side is in the way at this spot.
function Course.blocked(self: Course, x: number, z: number, t: number, y: number): boolean return self:depth(x, z, t, y) > 0 end
-- How deep inside a solid's side that spot is, with a margin of 0.8; 0 = free. Whoever got inside may
-- only move toward the nearest way out, so nobody passes through a thin wall.
function Course.depth(self: Course, x: number, z: number, t: number, y: number): number
	local most = 0
	for i, s in self.solids do
		if s.water then continue end
		local at, there = self:at(i, t)
		if there and at.y > y + Course.STEP and at.y - (s.h or 4) < y + 4 and Course.over(s, at, x, z, 0.8) then
			local dx, dz = x - at.x, z - at.z
			if s.turn then
				local a = math.rad(s.turn)
				local c, n = math.cos(a), math.sin(a)
				dx, dz = dx * c - dz * n, dx * n + dz * c
			end
			most = math.max(most, math.min(s.w / 2 + 0.8 - math.abs(dx), s.d / 2 + 0.8 - math.abs(dz)))
		end
	end
	return most
end
-- The share of speed the water takes from someone whose feet are at height y.
function Course.wade(self: Course, x: number, z: number, t: number, y: number): number
	local most = 0
	for i, s in self.solids do
		if not s.water then continue end
		local at, there = self:at(i, t)
		if there and y < at.y - 0.5 and y > at.y - (s.h or 4) - 1 and Course.over(s, at, x, z, 0) then most = math.max(most, s.water) end
	end
	return most
end
-- Someone stands on solid i.
function Course.tread(self: Course, i: number, t: number)
	local s, b = self.solids[i], self.broken[i]
	if s.crumble and (not b or t >= b + s.crumble + Course.BACK) then self.broken[i] = t end
end
function Course.set(self: Course, id: string, on: boolean) self.on[id] = on end

---------------------------------------------------------------- Routes: the way through a run, as a line of points
function Course.length(route: { Point }): number
	local n = 0
	for i = 2, #route do n += math.sqrt((route[i].x - route[i - 1].x) ^ 2 + (route[i].y - route[i - 1].y) ^ 2 + (route[i].z - route[i - 1].z) ^ 2) end
	return n
end
-- How far along the route a position is.
function Course.along(route: { Point }, x: number, y: number, z: number): number
	local best, d0, from = 0, math.huge, 0
	for i = 2, #route do
		local a, b = route[i - 1], route[i]
		local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
		local l = math.sqrt(dx * dx + dy * dy + dz * dz)
		local k = math.clamp(((x - a.x) * dx + (y - a.y) * dy + (z - a.z) * dz) / math.max(0.01, l * l), 0, 1)
		local d = (a.x + dx * k - x) ^ 2 + (a.y + dy * k - y) ^ 2 + (a.z + dz * k - z) ^ 2
		if d < d0 then best, d0 = from + l * k, d end
		from += l
	end
	return best
end
-- The point at distance s, and the level direction there.
function Course.point(route: { Point }, s: number): (Point, number, number)
	for i = 2, #route do
		local a, b = route[i - 1], route[i]
		local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
		local l = math.sqrt(dx * dx + dy * dy + dz * dz)
		if s <= l or i == #route then
			local k = math.clamp(s / math.max(0.01, l), 0, 1)
			local flat = math.max(0.01, math.sqrt(dx * dx + dz * dz))
			return { x = a.x + dx * k, y = a.y + dy * k, z = a.z + dz * k }, dx / flat, dz / flat
		end
		s -= l
	end
	return route[1], 0, 1
end
return Course
