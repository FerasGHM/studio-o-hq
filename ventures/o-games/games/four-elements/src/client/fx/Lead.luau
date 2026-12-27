--!strict
-- A player's body is moved by that player's own device, so on every other screen the push of a blow
-- arrives a whole trip late: the hurt pose would play on the spot and the body slide afterwards.
-- A Lead draws the body ahead along the push it is about to take (the same shape as body/Push) and
-- lets go once the real body has caught up. Pure maths, no Roblox services; times in seconds.
--   Lead.new(at, v, drop, room, now)  at: where the body is drawn now; v: the push; drop: studs down
--                                     to the floor; room: studs free along the push
--   Lead.off(l, body, now)            how far from the real body to draw it; nil once it is over
local Lead = {}
Lead.HOLD = 0.22 -- as Push.HOLD
Lead.PATIENCE = 0.8 -- a body that has not followed by then is not going to
Lead.LATE = 0.5 -- the longest a push takes to reach a body another machine moves
local LONGEST = 1 -- never away from the real body longer than this
local EASE = 9 -- how quickly it lets go
local FAR, HIGH, FALL = 20, 10, 196.2 -- most studs ahead, level and up; gravity
local REACH = 26 -- the longest throw

export type Lead = { at: Vector3, v: Vector3, drop: number, stop: number, from: number, went: boolean, wentAt: number?, first: Vector3?, let: number?, quick: boolean?, patience: number? }

function Lead.new(at: Vector3, v: Vector3, drop: number, room: number, now: number): Lead
	local flat = Vector3.new(v.X, 0, v.Z).Magnitude
	-- In the air a push lasts until the landing.
	local fly = (v.Y + math.sqrt(v.Y * v.Y + 2 * FALL * math.max(0, drop))) / FALL
	local stop = math.max(Lead.HOLD, if v.Y > 4 or drop > 1 then fly else 0)
	if flat > 0.1 then stop = math.min(stop, math.min(REACH, math.max(0, room)) / flat) end
	return { at = at, v = v, drop = math.max(0, drop), stop = stop, from = now, went = false, first = nil, let = nil }
end
-- How far the push has carried a body after `t` seconds.
function Lead.path(l: Lead, t: number): Vector3
	local go = math.min(t, l.stop)
	local y = math.clamp(l.v.Y * t - (if l.v.Y ~= 0 or l.drop > 1 then FALL / 2 * t * t else 0), -l.drop, HIGH)
	return Vector3.new(l.v.X * go, y, l.v.Z * go)
end
function Lead.off(l: Lead, body: Vector3, now: number): Vector3?
	local t = now - l.from
	local first = l.first or body
	l.first = first
	if (body - first).Magnitude > 0.6 and not l.went then l.went, l.wentAt = true, now end
	-- A body that walks off some other way is not following this push: it was held (a wall, a guard) or is
	-- free again, and would otherwise be drawn standing still while it walks. (Before LATE it may still be
	-- finishing what it did before the blow.)
	local gone = (body - first) * Vector3.new(1, 0, 1)
	local along = Vector3.new(l.v.X, 0, l.v.Z)
	if not l.let and t > Lead.LATE and gone.Magnitude > 1.5 and gone:Dot(along) < 0.3 * gone.Magnitude * along.Magnitude then l.let = now end
	local off = l.at + Lead.path(l, t) - body
	if off.Magnitude > REACH * 1.5 then return nil end -- put somewhere else meanwhile
	local flat = Vector3.new(off.X, 0, off.Z)
	if flat.Magnitude > FAR then off = flat.Unit * FAR + Vector3.new(0, off.Y, 0) end
	if not l.let and ((l.went and t > Lead.HOLD and off.Magnitude < 0.8) or t > (if l.went then LONGEST else l.patience or Lead.PATIENCE) or (l.wentAt and now - l.wentAt > l.stop + 0.05)) then l.let = now end
	if l.let then
		off *= math.exp(-(now - l.let) * (if l.quick then 24 else EASE))
		if off.Magnitude < 0.05 or now - l.let > (if l.quick then 0.18 else 0.5) then return nil end
	end
	return off
end
return Lead
