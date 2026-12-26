--!strict
-- How a body without a Roblox character moves: enemies, rivals, allies, and everybody in the tests. The
-- speeds are the ones the characters use (walk 22, jump 58, gravity 196), so both kinds fight alike.
-- Pure. The server steps this for each of them after every fight step; clients only draw the result.
local Walk = {}
Walk.SPEED, Walk.GRAVITY, Walk.JUMP, Walk.HOLD, Walk.APART = 22, 196, 58, 0.22, 3.4
export type Body = { x: number, y: number, z: number, t: number, jumped: boolean, round: number?, way: number?, tried: number? } -- velocity; t: seconds a push still holds
export type Room = { fight: any, stage: any?, half: number? } -- stage: shared/story/Stage or anything with floor, drift, lift, speed, course; half: distance to the walls

function Walk.new(): Body return { x = 0, y = 0, z = 0, t = 0, jumped = false } end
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
	local nx, nz = f.x + (v.x + dx + ax) * dt, f.z + (v.z + dz + az) * dt
	local stop = blocked(room, f, nx, nz) and not blocked(room, f, f.x, f.z)
	if not stop and npc and v.t <= 0 and f.grounded and not v.jumped and stage and stage.floor then
		local there = stage:floor(nx, nz, f.y)
		stop = (not there or there < f.y - 6) and stage:floor(f.x, f.z, f.y) ~= nil
	end
	if stop and v.t <= 0 and f.grounded and stage and stage.floor then
		-- Slide along what is in the way; straight against it, walk around it for a moment.
		local function free(x: number, z: number): boolean
			local there = stage:floor(x, z, f.y)
			return not blocked(room, f, x, z) and there ~= nil and there > f.y - 6
		end
		local wide = math.max(math.abs(nx - f.x), math.abs(nz - f.z))
		if math.abs(nx - f.x) > wide * 0.4 and free(nx, f.z) then nz, stop = f.z, false
		elseif math.abs(nz - f.z) > wide * 0.4 and free(f.x, nz) then nx, stop = f.x, false
		elseif wide > 0.01 then
			-- The other way round when this way was tried a moment ago.
			v.way = if (v.tried or 0) > 0 then -(v.way or 1) else v.way or (if f.id % 2 == 0 then 1 else -1)
			v.round, v.tried = 0.9 * v.way, 2
		end
	end
	v.tried = math.max(0, (v.tried or 0) - dt)
	if not stop then f.x, f.z = nx, nz end
	if room.half then f.x, f.z = math.clamp(f.x, -room.half, room.half), math.clamp(f.z, -room.half, room.half) end
	local y = f.y + v.y * dt
	local floor = 0
	if stage and stage.floor then floor = stage:floor(f.x, f.z, f.y) or -math.huge end
	if y <= floor and v.y <= 0 then y, v.y, v.jumped = floor, 0, false end
	f.y, f.grounded = y, y <= floor + 0.05
end
return Walk
