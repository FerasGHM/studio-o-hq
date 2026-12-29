--!strict
-- What the Earth chapters share: falling rock, burrowers that dig at pillars, the shifting maze, rolling
-- boulders, paths for the runs and the cart. Owner: the Earth temple's agent (stream 9).
local Course = require("../../story/Course")
local Parts = {}

local function circle(r: number): any return { kind = "circle", range = 0, radius = r } end
local function dist(ax: number, az: number, bx: number, bz: number): number return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2) end
Parts.dist = dist
-- The room's attacks need the chapter; call it when a step starts.
function Parts.wire(stage: any) stage.nature.stage = stage end
-- Players now belong here: after a ride, or on a new ledge.
function Parts.arrive(stage: any, spots: { any })
	for i, f in stage.players do stage.safe[f.id] = stage:spot(spots, i) end
end

-- The way behind them is gone a few seconds after a step begins, so nobody goes back or stays there.
function Parts.behind(stage: any, ids: { string })
	if stage.since < 4 or not stage.course.on[ids[1]] then return end
	for _, id in ids do stage:solid(id, false) end
end

-- On a high place: whoever is thrown over the side is out.
function Parts.fence(stage: any, x: number, z: number, w: number, d: number)
	for _, e in stage.foes do
		local f = e.f
		if f.state ~= "dead" and not e.hidden and (math.abs(f.x - x) > w / 2 or math.abs(f.z - z) > d / 2) then f.hp, f.state, f.t, f.move = 0, "dead", 0, nil end
	end
end

---------------------------------------------------------------- Things to break with blows
-- ids name both a device (kind "none") and the solid that stands there. stand() puts them up, beat() counts blows.
function Parts.stand(stage: any, ids: { string })
	stage.data.blows = {}
	for _, id in ids do stage:set(id, false); stage:solid(id, true) end
end
function Parts.beat(ids: { string }, blows: number, line: string?): (any, any) -> ()
	return function(stage, d)
		if not table.find(ids, d.id) then return end
		local all = stage.data.blows
		all[d.id] = (all[d.id] or 0) + 1
		if all[d.id] < blows then stage:set(d.id, false); return end
		stage:solid(d.id, false)
		if line and not stage.data["said" .. line] then stage.data["said" .. line] = true; stage:line(line) end
	end
end
-- For the test player: to the nearest one that stands.
function Parts.nearest(ids: { string }): (any, any) -> any
	return function(stage, me)
		local best, far = nil, math.huge
		for _, id in ids do local d = stage.byId[id]; if not d.on and dist(me.x, me.z, d.x, d.z) < far then best, far = d, dist(me.x, me.z, d.x, d.z) end end
		return if best then { x = best.x, z = best.z, act = "strike" } else nil
	end
end

---------------------------------------------------------------- Falling rock
-- A boulder does not choose sides: Hushed under it are hit as well.
local function crush(b: any, m: any)
	b.fight.arena:apply("Earth", m.at.x, m.at.z, m.shape.radius, 1)
	if not b.stage then return end
	for _, e in b.stage.foes do
		local f = e.f
		if f.state ~= "dead" and not e.hidden and dist(f.x, f.z, m.at.x, m.at.z) <= m.shape.radius + 1 then
			f.hp = math.max(0, f.hp - 26)
			if f.hp <= 0 then f.state, f.t, f.move = "dead", 0, nil end
		end
	end
end
function Parts.rock(more: any?): any
	local a: any = { id = "Rock", aim = "target", follow = 0.8, hit = circle(6), delay = 1.3, opening = 0, damage = 11, element = "Earth", knock = { push = 14, lift = 10, stun = 0.5 }, on = { land = crush } }
	for k, v in more or {} do a[k] = v end
	return a
end
-- The cliff gives way from one end of the canyon to the other, row after row, with one gap to stand in.
function Parts.rows(count: number, gap: number): any
	return Parts.rock({
		id = "RockRow", count = count, gap = gap, follow = 0, damage = 14, hit = circle(7.5),
		aim = function(b: any, n: number): { any }
			local d = b.data
			if n == 1 then d.way, d.hole = if b.rng() < 0.5 then 1 else -1, math.floor(b.rng() * 6) end
			-- The gap moves by one place at most, so it can be followed.
			if n > 1 then d.hole = math.clamp(d.hole + math.floor(b.rng() * 3) - 1, 0, 5) end
			local out = {}
			for i = 0, 6 do if i ~= d.hole and i ~= d.hole + 1 then table.insert(out, { x = (i - 3) * 15, z = d.way * (-44 + (n - 1) * 88 / math.max(1, count - 1)) }) end end
			return out
		end,
	})
end

---------------------------------------------------------------- Plates that raise pillars, and what digs at them
-- Burrowers go for a raised pillar nobody is near; standing at its plate as they come up saves it.
Parts.GUARD = 10
function Parts.dig(stage: any)
	for _, e in stage.foes do
		if e.kind ~= "Burrower" or e.digs then continue end
		e.digs = true
		local p = e.pattern.def.phases[1]
		local bite = table.clone(p.attacks[1])
		local function left(): any
			local best, far = nil, Parts.GUARD
			for _, id in stage.step.data and stage.step.data.pillars or stage.step.order or stage.step.all or {} do
				local d = stage.byId[id]
				if d.on then
					local near = math.huge
					for _, f in stage:living() do near = math.min(near, dist(f.x, f.z, d.x, d.z)) end
					if near > far then best, far = d, near end
				end
			end
			return best
		end
		local dig: any = {
			id = "Dig", hit = circle(6), delay = 3, opening = 3, damage = 16, element = "Earth", knock = { lift = 40, push = 12, stun = 0.7 },
			aim = function(): { any }
				local d = left()
				e.prey = d
				return if d then { { x = d.x, z = d.z } } else {}
			end,
			when = function() return left() ~= nil end,
			on = { land = function(_: any, m: any)
				e:appear(m.at.x, m.at.z)
				local d = e.prey
				if not d or not d.on then return end
				for _, f in stage:living() do if dist(f.x, f.z, d.x, d.z) <= Parts.GUARD then return end end
				stage:set(d.id, false)
				if not stage.data.told then stage.data.told = true; stage:line("story.Earth2.fallen") end
			end },
		}
		bite.when = function(b: any) return left() == nil and b.data.foe:mayAttack() end
		e.pattern.def.phases[1] = { untilHealth = 0, rest = 5.5, attacks = { dig, bite } }
	end
end
-- For the test player: a person looks at a new problem before acting. key names the problem.
function Parts.think(stage: any, me: any, key: string, seconds: number): any
	local d = stage.data
	if d.thought ~= key then d.thought, d.thinkTill = key, stage.t + seconds end
	return if stage.t < d.thinkTill then { x = me.x, z = me.z, act = "stand" } else nil
end
-- For the test player: the way to a plate without stepping on the wrong ones.
function Parts.toPlate(stage: any, me: any, id: string, others: { string }): any
	local d = stage.byId[id]
	local dx, dz = d.x - me.x, d.z - me.z
	local long = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	dx, dz = dx / long, dz / long
	for _, o in others do
		local p = stage.byId[o]
		if o == id or p.on then continue end
		local along = (p.x - me.x) * dx + (p.z - me.z) * dz
		local side = (p.x - me.x) * dz - (p.z - me.z) * dx
		if along > 0 and along < long - 1 and math.abs(side) < 4.6 then
			local s = if side > 0 then -1 else 1
			return { x = p.x + dz * 7 * s, z = p.z - dx * 7 * s, act = "stand" }
		end
	end
	return { x = d.x, z = d.z, act = "stand" }
end
function Parts.inOrder(order: { string }): (any, any) -> any
	return function(stage, me)
		-- Something is coming for a pillar: be there when it comes up.
		for _, e in stage.foes do
			if e.f.state == "dead" or not e.digs then continue end
			if not e.hidden then return { x = e.f.x, z = e.f.z, act = "fight" } end
			if e.pattern.mode == "show" and e.prey and e.prey.on then return { x = e.prey.x + 4, z = e.prey.z, act = "stand" } end
		end
		for _, id in order do if not stage.byId[id].on then return Parts.think(stage, me, id, 3) or Parts.toPlate(stage, me, id, order) end end
		return nil
	end
end

---------------------------------------------------------------- Paths: ledges written as steps from the last one
-- path:go(dx, dy, dz, w, d, opts) puts the next ledge that far from the last (middle to middle) and adds it to the route.
-- opts: any field of a solid, spot = true for a safe spot, via = false to leave it out of the route.
function Parts.path(x: number, y: number, z: number, w: number, d: number, look: string): any
	local p: any = { solids = { { x = x, y = y, z = z, w = w, d = d, h = 6, look = look } }, route = { { x = x, y = y, z = z } }, spots = {}, x = x, y = y, z = z, look = look }
	function p.go(self: any, dx: number, dy: number, dz: number, sw: number, sd: number, opts: any?)
		self.x += dx; self.y += dy; self.z += dz
		local s: any = { x = self.x, y = self.y, z = self.z, w = sw, d = sd, h = 4, look = self.look }
		for k, v in opts or {} do if k ~= "spot" and k ~= "via" then s[k] = v end end
		table.insert(self.solids, s)
		if not opts or opts.via ~= false then table.insert(self.route, { x = self.x, y = self.y, z = self.z }) end
		if opts and opts.spot then table.insert(self.spots, { x = self.x, y = self.y, z = self.z, r = math.min(sw, sd) / 2 }) end
		return self
	end
	-- Starts the route of the next step where this one ends.
	function p.cut(self: any): (any, any)
		local route, spots = self.route, self.spots
		self.route, self.spots = { { x = self.x, y = self.y, z = self.z } }, { { x = self.x, y = self.y, z = self.z, r = 7 } }
		return route, spots
	end
	return p
end

---------------------------------------------------------------- The mine cart
-- A track of straight pieces from a function of 0 to 1.
function Parts.track(n: number, at: (number) -> (number, number, number)): { Course.Point }
	local out = {}
	for i = 0, n do
		local x, y, z = at(i / n)
		table.insert(out, { x = x, y = y, z = z })
	end
	return out
end
-- list: { distance to the one before, kind, side }. side: -1 left, 1 right, 0 middle, nil = the whole track.
function Parts.obstacles(first: number, half: number, list: { any }): { any }
	local out, s = {}, first
	for i, o in list do
		if i > 1 then s += o[1] end
		local side = o[3]
		table.insert(out, { s = s, kind = o[2], from = if side == 1 then 0.5 elseif side == 0 then -2.2 else nil, to = if side == -1 then -0.5 elseif side == 0 then 2.2 else nil })
	end
	return out
end

---------------------------------------------------------------- The maze: six by six rooms, walls between them
Parts.CELL = 17
local N, CELL = 6, Parts.CELL
local function mid(i: number): number return (i - (N + 1) / 2) * CELL end
Parts.mid = mid
-- Wall ids: "v3.2" stands between columns 3 and 4 in row 2; "h3.2" between rows 2 and 3 in column 3.
function Parts.maze(plans: { { string } }): any
	local solids, used = {}, {}
	for _, plan in plans do for _, id in plan do used[id] = true end end
	for i = 1, N do
		for j = 1, N do
			for _, k in { "v", "h" } do
				local id = k .. i .. "." .. j
				if not used[id] then continue end
				table.insert(solids, if k == "v" then { id = id, x = mid(i) + CELL / 2, y = 13, z = mid(j), w = 3, d = CELL, h = 13, look = "stone", off = true } else { id = id, x = mid(i), y = 13, z = mid(j) + CELL / 2, w = CELL, d = 3, h = 13, look = "stone", off = true })
			end
		end
	end
	return solids
end
local function cell(v: number): number return math.clamp(math.floor(v / CELL + N / 2) + 1, 1, N) end
local function open(on: { [string]: boolean }, i: number, j: number, di: number, dj: number): boolean
	if di ~= 0 then return not on["v" .. math.min(i, i + di) .. "." .. j] end
	return not on["h" .. i .. "." .. math.min(j, j + dj)]
end
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
-- The next point on the shortest way through the open passages, and how many rooms it is. nil = closed in.
function Parts.way(stage: any, ax: number, az: number, bx: number, bz: number): ({ x: number, z: number }?, number)
	local on = stage.course.on
	local gi, gj = cell(bx), cell(bz)
	local si, sj = cell(ax), cell(az)
	if si == gi and sj == gj then return { x = bx, z = bz }, 0 end
	-- From the goal outward, so the first room reached beside the start is the next one.
	local far, queue = { [gi * 10 + gj] = 0 }, { { gi, gj } }
	local n = 1
	while queue[n] do
		local c = queue[n]
		n += 1
		for _, s in SIDES do
			local i, j = c[1] + s[1], c[2] + s[2]
			if i < 1 or j < 1 or i > N or j > N or far[i * 10 + j] or not open(on, c[1], c[2], s[1], s[2]) then continue end
			far[i * 10 + j] = far[c[1] * 10 + c[2]] + 1
			if i == si and j == sj then return { x = mid(c[1]), z = mid(c[2]) }, far[i * 10 + j] end
			table.insert(queue, { i, j })
		end
	end
	return nil, 99
end
function Parts.sees(stage: any, ax: number, az: number, bx: number, bz: number): boolean
	local n = math.ceil(dist(ax, az, bx, bz) / 1.5)
	for i = 1, n - 1 do if stage.course:blocked(ax + (bx - ax) * i / n, az + (bz - az) * i / n, stage.t, 0) then return false end end
	return true
end
-- How far one can see from here in a direction, up to 50 studs.
function Parts.far(stage: any, x: number, z: number, fx: number, fz: number): number
	for n = 3, 50 do
		local px, pz = x + fx * n, z + fz * n
		if math.abs(px) > 50 or math.abs(pz) > 50 or stage.course:blocked(px, pz, stage.t, 0) then return n end
	end
	return 50
end
-- Stone heads that turn slowly and strike along their look. Walls stop it. posts = { { x, z } }.
function Parts.gaze(ids: { string }): any
	return { id = "Gaze", hit = { kind = "lane", range = 50, width = 2.4 }, travel = "lane", delay = 1.3, active = 0.4, opening = 0, damage = 10, element = "Earth", guard = "perfect", knock = { push = 26, lift = 12, stun = 0.5 },
		aim = function(b: any): { any }
			local stage, out = b.stage, {}
			for i, id in ids do
				local d = stage.byId[id]
				if d.on then continue end
				local a = stage.t * 0.55 + i * 2.1
				local fx, fz = math.sin(a), math.cos(a)
				table.insert(out, { x = d.x, z = d.z, fx = fx, fz = fz, shape = { kind = "lane", range = Parts.far(stage, d.x, d.z, fx, fz), width = 2.4 } })
			end
			return out
		end }
end
local WALL: any = { id = "Wall", hit = { kind = "lane", range = CELL, width = 1.6 }, delay = 1.8, opening = 0, damage = 10, element = "Earth", knock = { push = 24, lift = 16, stun = 0.4 } }
-- Sets one plan of walls. Anyone in a wall's place is moved aside. keep(x, z) = a wall there stays down.
local function raise(stage: any, plan: { string }, keep: ((number, number) -> boolean)?)
	local want = {}
	for _, id in plan do want[id] = true end
	for _, s in stage.chapter.solids do
		if not s.id or s.stays then continue end
		local up = want[s.id] == true and not (keep and keep(s.x, s.z))
		stage:solid(s.id, up)
		if not up then continue end
		local function aside(f: any)
			if f.y > 12 or math.abs(f.x - s.x) > s.w / 2 + 1.4 or math.abs(f.z - s.z) > s.d / 2 + 1.4 then return end
			local x, z = f.x, f.z
			if s.w < s.d then x = s.x + (if f.x >= s.x then 1 else -1) * (s.w / 2 + 2.2) else z = s.z + (if f.z >= s.z then 1 else -1) * (s.d / 2 + 2.2) end
			stage.world.place(f.id, x, 0, z)
		end
		for _, f in stage:living() do aside(f) end
		for _, e in stage.foes do aside(e.f) end
	end
end
Parts.raise = raise
-- Every `every` seconds the walls sink and others rise; the ground shows where, 1.8 s before.
function Parts.shift(stage: any, plans: { { string } }, every: number, keep: ((number, number) -> boolean)?)
	local d = stage.data
	if d.plan == nil then d.plan, d.shiftIn, d.warned = 1, every, false; raise(stage, plans[1], keep) end
	d.shiftIn -= 1 / 60
	if d.shiftIn <= WALL.delay and not d.warned then
		d.warned = true
		local frames = {}
		for _, id in plans[d.plan % #plans + 1] do
			if stage.course.on[id] then continue end
			for _, s in stage.chapter.solids do
				if s.id == id then table.insert(frames, if s.w < s.d then { x = s.x, z = s.z - CELL / 2, fx = 0, fz = 1 } else { x = s.x - CELL / 2, z = s.z, fx = 1, fz = 0 }) end
			end
		end
		stage.nature:put(WALL, frames)
	end
	if d.shiftIn <= 0 then
		d.plan = d.plan % #plans + 1
		d.shiftIn, d.warned = every, false
		raise(stage, plans[d.plan], keep)
	end
end

---------------------------------------------------------------- Boulders that roll
Parts.PUSH, Parts.DRY, Parts.WET, Parts.GRAVEL = 34, 26, 8, 120
Parts.CATCH = 26 -- a scale's bowl holds anything slower than this
-- room: { x0, x1, z0, z1, gravel = { { x0, x1, z0, z1 } }, posts = { { x, z, r } }, scales = { id }, balls = { id }, wet = lever id }
-- A scale's `weight` ("big" or "small") must match the ball's.
function Parts.roll(stage: any, room: any, dt: number)
	local d = stage.data
	d.v = d.v or {}
	local wet = room.wet ~= nil and stage:on(room.wet)
	for _, id in room.balls do
		local b, v = stage.byId[id], d.v[id]
		if not v or b.done then continue end
		local speed = math.sqrt(v.x * v.x + v.z * v.z)
		if speed < 0.5 then
			d.v[id] = nil
			-- Stuck in the gravel: it goes back to where it lay.
			for _, g in room.gravel or {} do if b.x > g[1] and b.x < g[2] and b.z > g[3] and b.z < g[4] then b.x, b.z = b.home.x, b.home.z end end
			stage:move(id, b.x, b.z)
			continue
		end
		local drag = if wet then Parts.WET else Parts.DRY
		if not wet then for _, g in room.gravel or {} do if b.x > g[1] and b.x < g[2] and b.z > g[3] and b.z < g[4] then drag = Parts.GRAVEL end end end
		local k = math.max(0, speed - drag * dt) / speed
		v.x *= k; v.z *= k
		b.x += v.x * dt; b.z += v.z * dt
		-- Walls and posts throw it back. It never lies so close to a wall that nobody fits behind it.
		if b.x < room[1] + 6 then b.x = room[1] + 6; v.x = math.abs(v.x) * 0.6 + 3 elseif b.x > room[2] - 6 then b.x = room[2] - 6; v.x = -math.abs(v.x) * 0.6 - 3 end
		if b.z < room[3] + 6 then b.z = room[3] + 6; v.z = math.abs(v.z) * 0.6 + 3 elseif b.z > room[4] - 6 then b.z = room[4] - 6; v.z = -math.abs(v.z) * 0.6 - 3 end
		for _, p in room.posts or {} do
			local dx, dz = b.x - p[1], b.z - p[2]
			local n, r = math.max(0.01, math.sqrt(dx * dx + dz * dz)), p[3] + b.radius
			if n < r then
				dx, dz = dx / n, dz / n
				b.x, b.z = p[1] + dx * r, p[2] + dz * r
				local into = v.x * dx + v.z * dz
				if into < 0 then v.x -= 1.6 * into * dx; v.z -= 1.6 * into * dz end
			end
		end
		for _, sid in room.scales do
			local s = stage.byId[sid]
			if s.on or dist(b.x, b.z, s.x, s.z) > 4.5 or speed > Parts.CATCH then continue end
			if s.need then
				-- The great scale: boulders gather in it. Too much, and it throws all of them out.
				local w = if b.weight == "big" then 2 else 1
				d.v[id] = nil
				if s.load + w > s.need then
					s.load = 0
					if not s.told then s.told = true; stage:line("story.Earth6.heavy") end
					for _, other in room.balls do local o = stage.byId[other]; if o.done or o == b then o.done = nil; stage:move(other, o.home.x, o.home.z) end end
					break
				end
				s.load += w
				b.done = true
				local a = s.load * 2.1
				stage:move(id, s.x + math.sin(a) * 2, s.z + math.cos(a) * 2)
				if s.load == s.need then stage:set(sid, true) else stage:set(sid, false, s.load / s.need) end
				break
			elseif s.weight and s.weight ~= b.weight then
				-- The pan tips the wrong stone out again.
				if not s.told then s.told = true; stage:line("story.Earth6.tips") end
				local dx, dz = b.home.x - s.x, b.home.z - s.z
				local n = math.max(1, math.sqrt(dx * dx + dz * dz))
				b.x, b.z, v.x, v.z = s.x + dx / n * 5, s.z + dz / n * 5, dx / n * 16, dz / n * 16
			else
				b.x, b.z, d.v[id] = s.x, s.z, nil
				b.done = true
				stage:set(sid, true)
				stage:move(id, b.x, b.z)
				break
			end
		end
		if d.v[id] then
			v.t = (v.t or 0) + dt
			if v.t >= 0.1 then v.t = 0; stage:move(id, b.x, b.z) end
		end
	end
end
-- For the test player: a scale that swings along a rail (s.path(t) = its x). Lay the boulder below the rail, then
-- wait for the pan.
function Parts.lead(stage: any, me: any, id: string, s: any, z: number): any
	local b = stage.byId[id]
	if stage.data.v and stage.data.v[b.id] then stage.data.aimTill = stage.t + 1.5; return { x = me.x, z = me.z, act = "stand" } end
	if (stage.data.aimTill or 0) > stage.t then return { x = me.x, z = me.z, act = "stand" } end
	local under = math.abs(b.x - s.mid) < s.far * 0.8 and math.abs(b.z - s.z) > 6 and math.abs(b.z - s.z) < 15
	local gx, gz = if under then b.x else s.mid, if under then s.z else z
	local dx, dz = gx - b.x, gz - b.z
	local n = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	dx, dz = dx / n, dz / n
	local bx, bz = b.x - dx * 4.6, b.z - dz * 4.6
	local side, along = (me.x - b.x) * dz - (me.z - b.z) * dx, (me.x - b.x) * dx + (me.z - b.z) * dz
	if along > -2.5 and math.abs(side) < 5 then local w = if side >= 0 then 1 else -1; return { x = b.x + dz * 7 * w - dx * 2, z = b.z - dx * 7 * w - dz * 2, act = "stand" } end
	if dist(me.x, me.z, bx, bz) > 1.1 then return { x = bx, z = bz, act = "stand" } end
	if under and math.abs(s.path(stage.t + 0.5) - b.x) > 2.6 then return { x = bx, z = bz, act = "stand" } end
	return { x = b.x, z = b.z, act = "strike" }
end
-- When a room starts: boulders whose scale is still empty lie where they belong.
function Parts.lay(stage: any, room: any, homes: { [string]: { number } })
	stage.data.v = {}
	for _, id in room.balls do
		local b = stage.byId[id]
		b.home, b.passed = { x = homes[id][1], z = homes[id][2] }, nil
		b.done = nil
		stage:move(id, b.home.x, b.home.z, 0)
	end
end
-- A struck ball leaves the player who struck it.
function Parts.push(stage: any, b: any, f: any)
	if b.kind ~= "ball" then return end
	stage:set(b.id, false) -- a ball is never "on": it can be struck again and again
	if b.done then -- it lies in a scale: the blow goes to a loose one beside it
		local loose, far = nil, 7.5
		for _, d in stage.devices do
			if d.kind == "ball" and d.home and not d.done and dist(d.x, d.z, f.x, f.z) < far then loose, far = d, dist(d.x, d.z, f.x, f.z) end
		end
		if not loose then return end
		b = loose
	end
	local dx, dz = b.x - f.x, b.z - f.z
	local n = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	local k = Parts.PUSH * (if b.weight == "big" then 0.75 else 1)
	stage.data.v = stage.data.v or {}
	stage.data.v[b.id] = { x = dx / n * k, z = dz / n * k }
end
-- For the test player: get behind the ball, wet the floor when gravel is in the way, strike.
function Parts.shoot(stage: any, me: any, room: any, pairs_: { any }): any
	if me.z > room[4] - 1 then return { x = 0, z = if math.abs(me.x) > 4 then room[4] + 5 else room[4] - 5, act = "stand" } end -- through the door
	for _, p in pairs_ do
		local b, s = stage.byId[p[1]], stage.byId[p[2]]
		if s.on or (s.need and b.done) then continue end
		local first = Parts.think(stage, me, p[1], 8) -- which boulder goes where?
		if first then return first end
		if stage.data.v and stage.data.v[b.id] then stage.data.aimTill = stage.t + 3; return { x = me.x, z = me.z, act = "stand" } end
		if (stage.data.aimTill or 0) > stage.t then return { x = me.x, z = me.z, act = "stand" } end -- a look at where it lies now
		local gx, gz = s.x, s.z
		-- Around a post or a gravel bed: p[3], p[4] is a point to pass first.
		if p[3] and (b.x - p[3]) ^ 2 + (b.z - p[4]) ^ 2 > 100 and not b.passed then gx, gz = p[3], p[4] elseif p[3] then b.passed = true end
		local dx, dz = gx - b.x, gz - b.z
		local far = math.max(0.1, math.sqrt(dx * dx + dz * dz))
		dx, dz = dx / far, dz / far
		local gravel = false
		for i = 0, 20 do
			local x, z = b.x + dx * far * i / 20, b.z + dz * far * i / 20
			for _, g in room.gravel or {} do if x > g[1] and x < g[2] and z > g[3] and z < g[4] then gravel = true end end
		end
		local wet = room.wet and stage.byId[room.wet]
		if gravel and wet and (not wet.on or wet.left < 2.5) and dist(me.x, me.z, wet.x, wet.z) > 0 then
			if not wet.on or wet.left < 2.5 then return { x = wet.x, z = wet.z, act = "strike" } end
		end
		if not gravel and wet and wet.on and far < 30 then return { x = me.x, z = me.z, act = "stand" } end -- let it dry
		local bx, bz = b.x - dx * 4.6, b.z - dz * 4.6
		if bx < room[1] + 1.5 or bx > room[2] - 1.5 or bz < room[3] + 1.8 or bz > room[4] - 1.8 then -- no place behind it: bring it back to the open first
			dx, dz = (room[1] + room[2]) / 2 - b.x, (room[3] + room[4]) / 2 - b.z
			local n = math.max(0.1, math.sqrt(dx * dx + dz * dz))
			dx, dz = dx / n, dz / n
			bx, bz = math.clamp(b.x - dx * 4.6, room[1] + 1.8, room[2] - 1.8), math.clamp(b.z - dz * 4.6, room[3] + 2, room[4] - 2)
		end
		local side = (me.x - b.x) * dz - (me.z - b.z) * dx
		local along = (me.x - b.x) * dx + (me.z - b.z) * dz
		if along > -2.5 and math.abs(side) < 5 then local w = if side >= 0 then 1 else -1; return { x = b.x + dz * 7 * w - dx * 2, z = b.z - dx * 7 * w - dz * 2, act = "stand" } end
		if dist(me.x, me.z, bx, bz) > 1.1 then return { x = bx, z = bz, act = "stand" } end
		return { x = b.x, z = b.z, act = "strike" }
	end
	return nil
end
return Parts
