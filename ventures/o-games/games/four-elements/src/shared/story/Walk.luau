--!strict
-- How a body without a Roblox character moves: enemies, rivals, allies, and everybody in the tests. The
-- speeds are the ones the characters use (walk 22, jump 58, gravity 196), so both kinds fight alike.
-- Pure. The server steps this for each of them after every fight step; clients only draw the result.
local Walk = {}
Walk.SPEED, Walk.GRAVITY, Walk.JUMP, Walk.HOLD, Walk.APART = 22, 196, 58, 0.22, 3.4
Walk.TURNS = { math.rad(35), math.rad(65), math.rad(92), math.rad(125) }
export type Body = { x: number, y: number, z: number, t: number, jumped: boolean, side: number, along: number } -- velocity; t: seconds a push still holds; side: which way round a wall, along: for how long already
export type Room = { fight: any, stage: any?, half: number? } -- stage: shared/story/Stage or anything with floor, drift, lift, speed, course; half: distance to the walls

function Walk.new(): Body return { x = 0, y = 0, z = 0, t = 0, jumped = false, side = 1, along = 0 } end
-- The rules threw it: fight event "impulse".
function Walk.push(v: Body, x: number, y: number, z: number)
	v.x, v.z, v.t = x, z, Walk.HOLD
	if y ~= 0 then v.y = y end
end
local function blocked(room: Room, f: any, x: number, z: number): boolean
	if room.fight.arena:wallBetween(f.x, f.z, x, z) then return true end
	return room.stage ~= nil and room.stage.course ~= nil and room.stage.course:blocked(x, z, room.stage.t, f.y)
end
-- f = the fighter, i = its buttons this step. npc = not a player: it keeps a step away from the others and
-- does not walk off an edge by itself (a push or its own lunge still carries it over).
function Walk.step(room: Room, f: any, v: Body, i: any, dt: number, npc: boolean?)
	if f.aboard then return end -- it rides on a player's cart; the stage places it
	local fight, stage = room.fight, room.stage
	v.t -= dt
	if v.t <= 0 and (f.grounded or v.jumped) then
		local sp = fight:speed(f) * Walk.SPEED
		local l = if i then math.max(1, math.sqrt(i.moveX ^ 2 + i.moveZ ^ 2)) else 1
		v.x, v.z = if i then i.moveX / l * sp else 0, if i then i.moveZ / l * sp else 0
		if v.round and v.round ~= 0 then -- on its way around something it ran into
			local c, s = 0.17, if v.round > 0 then 0.98 else -0.98
			v.x, v.z = v.x * c - v.z * s, v.x * s + v.z * c
			v.round = if math.abs(v.round) <= dt then 0 else v.round - math.sign(v.round) * dt
		end
	end
	if i and i.jump and f.grounded and f.state == "idle" then v.y, v.jumped = Walk.JUMP, true end
	local ax, az = 0, 0
	for _, o in fight.fighters do
		if o == f or o.state == "dead" or o.gone then continue end
		local gx, gz = o.x - f.x, o.z - f.z
		if o.solid then -- lunges stop at a boss's body
			if v.t > 0 and math.abs(o.y - f.y) < 8 and gx * gx + gz * gz < ((o.size or 0) + 3) ^ 2 and v.x * gx + v.z * gz > 0 then v.x, v.z = 0, 0 end
		elseif npc and v.t <= 0 and math.abs(o.y - f.y) < 5 then
			local d = math.sqrt(gx * gx + gz * gz)
			if d < Walk.APART then
				local k = (Walk.APART - d) * 6 / math.max(d, 0.05)
				ax -= if d < 0.05 then f.id % 2 * 2 - 1 else gx * k
				az -= gz * k
			end
		end
	end
	v.y -= Walk.GRAVITY * fight:gravity(f) * dt
	local dx, dz = 0, 0
	if stage and stage.drift then
		dx, dz = stage:drift(f)
		v.y = stage:lift(f) or v.y
	end
	local mx, mz = (v.x + dx + ax) * dt, (v.z + dz + az) * dt
	local careful = npc and v.t <= 0 and f.grounded and not v.jumped and stage and stage.floor and stage:floor(f.x, f.z, f.y) ~= nil
	local function free(x: number, z: number): boolean
		if blocked(room, f, x, z) then return false end
		if not careful then return true end
		local there = (stage :: any):floor(x, z, f.y)
		return there ~= nil and there >= f.y - 6
	end
	-- Someone a lunge has put inside a wall may still walk out of it.
	if free(f.x + mx, f.z + mz) or blocked(room, f, f.x, f.z) then
		f.x += mx; f.z += mz
		v.along = math.max(0, v.along - dt)
	elseif mx ~= 0 or mz ~= 0 then
		-- Along the wall and around it, always the same way; after a while the other way.
		v.along += dt
		if v.along > 4 then v.along, v.side = 0, -v.side end
		for _, turn in Walk.TURNS do
			local c, s = math.cos(turn), math.sin(turn) * v.side
			local x, z = f.x + mx * c - mz * s, f.z + mx * s + mz * c
			if free(x, z) then f.x, f.z = x, z; break end
		end
	end
	if room.half then f.x, f.z = math.clamp(f.x, -room.half, room.half), math.clamp(f.z, -room.half, room.half) end
	local y = f.y + v.y * dt
	local floor = 0
	if stage and stage.floor then floor = stage:floor(f.x, f.z, f.y) or -math.huge end
	if y <= floor and v.y <= 0 then y, v.y, v.jumped = floor, 0, false end
	f.y, f.grounded = y, y <= floor + 0.05
end
return Walk
