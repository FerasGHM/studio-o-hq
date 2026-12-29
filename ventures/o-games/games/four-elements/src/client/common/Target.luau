--!strict
-- Which enemy the player is facing. Pure. The nearest one in the direction you push the stick wins;
-- the present one is kept unless another is clearly better, so the view never flickers between two.
-- A locked enemy stays until it falls.
local Target = {}
export type Seen = { id: number, x: number, z: number, down: boolean } -- down: knocked out
Target.KEEP, Target.TURN = 6, 9 -- studs in favour of the present one; studs against one behind you
Target.NEW, Target.SETTLE = 16, 0.8 -- for the first seconds after a change the present one is favoured by more, so the view does not go back and forth in a crowd

-- since: seconds the present one has been faced.
function Target.pick(list: { Seen }, x: number, z: number, dirX: number, dirZ: number, now: number?, lock: number?, since: number?): number?
	local keep = if since and since < Target.SETTLE then Target.NEW else Target.KEEP
	local best: number?, least = nil, math.huge
	local fallen: number?, close = nil, math.huge
	for _, o in list do
		local dx, dz = o.x - x, o.z - z
		local d = math.sqrt(dx * dx + dz * dz)
		if o.down then
			if d - (if o.id == now then 1000 else 0) < close then fallen, close = o.id, d - (if o.id == now then 1000 else 0) end
			continue
		end
		if o.id == lock then return o.id end
		local ahead = if d > 0.1 then (dx * dirX + dz * dirZ) / d else 1
		local cost = d + (1 - ahead) * Target.TURN - (if o.id == now then keep else 0)
		if cost < least then best, least = o.id, cost end
	end
	return best or fallen
end
-- The next enemy after the present one, by angle, for the key that changes the lock.
function Target.next(list: { Seen }, x: number, z: number, now: number?): number?
	local ring: { { id: number, a: number } } = {}
	local from = 0
	for _, o in list do
		if o.down then continue end
		local a = math.atan2(o.z - z, o.x - x)
		if o.id == now then from = a end
		table.insert(ring, { id = o.id, a = a })
	end
	local best: number?, least = nil, math.huge
	for _, r in ring do
		if r.id == now then continue end
		local turn = (r.a - from) % (2 * math.pi)
		if turn < least then best, least = r.id, turn end
	end
	return best or now
end
return Target
