--!strict
-- How far a fighter may really have moved. A player's own device moves their character, so the
-- server checks it: distance is earned at the speed the rules allow, with room for a short
-- connection hiccup, and a body that claims more is followed no faster than it could have run.
-- An honest player behind a bad connection catches up smoothly and is never punished for it.
-- Pure.
local Motion = {}
Motion.ROOM = 1.25 -- of the allowed speed
Motion.HICCUP = 0.35 -- seconds of movement that may arrive at once
Motion.SLACK = 3 -- studs, for rounding and for stops that happen between two looks
Motion.AIR = 3.5 -- seconds in the air without being lifted
Motion.EASE = 0.5 -- seconds a stop or slow-down may take to reach the device
local HOLD, LONGEST, LATE = 0.22, 1.6, 0.5 -- as in shared/body/Push, and the longest delay

export type Track = {
	x: number, z: number, -- where the rules see the fighter
	spare: number, fast: number, -- studs that may still be moved; the speed in force, eased down
	burst: number, burstT: number, -- speed and age of the last push
	air: number, gap: number, -- seconds in the air; studs between claim and x, z
}
function Motion.new(x: number, z: number): Track
	return { x = x, z = z, spare = Motion.SLACK, fast = 0, burst = 0, burstT = math.huge, air = 0, gap = 0 }
end
-- The rules threw, dashed or lunged the fighter at this speed.
function Motion.push(t: Track, vx: number, vy: number, vz: number)
	t.burst = math.max(if t.burstT < HOLD + LATE then t.burst else 0, math.sqrt(vx * vx + vz * vz))
	t.burstT = 0
	if vy > 4 then t.air = 0 end
end
-- `speed`: the ground speed the rules allow now. Returns how many studs were claimed that
-- could not have been moved, and whether the fighter hangs in the air longer than anyone can.
function Motion.step(t: Track, x: number, z: number, grounded: boolean, speed: number, dt: number): (number, boolean)
	local before = t.gap
	t.fast = math.max(speed, t.fast - 22 / Motion.EASE * dt)
	t.burstT += dt
	t.air = if grounded then 0 else t.air + dt
	local pushed = t.burstT < HOLD + LATE or (not grounded and t.burstT < LONGEST + LATE)
	local rate = math.max(t.fast, if pushed then t.burst else 0) * Motion.ROOM
	t.spare = math.min(t.spare + rate * dt, rate * Motion.HICCUP + Motion.SLACK)
	local dx, dz = x - t.x, z - t.z
	local d = math.sqrt(dx * dx + dz * dz)
	if d <= t.spare then
		t.x, t.z = x, z
		t.spare -= d
		t.gap = 0
	else
		local go = math.max(0, t.spare)
		t.x += dx / d * go
		t.z += dz / d * go
		t.spare = 0
		t.gap = d - go
	end
	return math.max(0, t.gap - before), t.air > Motion.AIR
end
return Motion
