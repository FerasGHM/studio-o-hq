--!strict
-- The fight camera: behind you, always framing the opponent, so thumbs never aim.
-- Owner: animation and feel (stream 8). Director adds the special shots on top.
local Anim = require(script.Parent.Anim)
local Director = require(script.Parent.Director)
local Quality = require(script.Parent.Quality)
local Camera = {}
local camPos: Vector3? = nil
local lastFoe: BasePart?, lastAt: Vector3? = nil, nil
local TURN = math.rad(225) -- a second, at most
local shift, shiftT = Vector3.zero, 1
local lastMe: Vector3? = nil
local aim: Vector3? = nil -- the direction the view is built on; it follows the true one

-- Behind menus the camera circles the arena.
function Camera.idle(centre: Vector3)
	camPos, lastFoe, lastAt, aim = nil, nil, nil, nil
	local a = if Quality.calm then 2.4 else os.clock() * 0.06
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	workspace.CurrentCamera.CFrame = CFrame.lookAt(centre + Vector3.new(math.cos(a) * 50, 15, math.sin(a) * 50), centre + Vector3.new(0, 13, 0))
end
-- right, top, shown: where the open part of the screen ends (Hud.clear). Returns the direction to the opponent.
function Camera.fight(me: BasePart, foe: BasePart, origin: Vector3, dt: number, right: number, top: number, shown: boolean): Vector3
	-- Put somewhere else (back after a knockout): cut there, a sweep across the arena reads as a fault.
	if lastMe and (me.Position - lastMe).Magnitude > 20 then camPos, aim, lastFoe, lastAt = nil, nil, nil, nil end
	lastMe = me.Position
	-- A new opponent: the view turns to them over a third of a second instead of snapping round.
	if lastFoe and lastFoe ~= foe and lastAt then shift, shiftT = lastAt - foe.Position - Anim.ahead(foe.Parent :: Model?), 0 end
	shiftT += dt
	local k = math.clamp(shiftT / 0.32, 0, 1)
	-- Look at the opponent where the screen draws them, not where a late body still is.
	local foeAt = foe.Position + Anim.ahead(foe.Parent :: Model?) + shift * (1 - k * k * (3 - 2 * k))
	lastFoe, lastAt = foe, foeAt
	-- An opponent far overhead (a flying Guardian) must not tip the view until the player leaves the picture:
	-- above 12 studs it follows them only a quarter as much.
	local over = foeAt.Y - me.Position.Y - 12
	if over > 0 then foeAt -= Vector3.new(0, over * 0.75, 0) end
	local flat = (foeAt - me.Position) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.5 then flat.Unit else me.CFrame.LookVector
	local facing = dir -- what the caller turns the body to
	-- Up close the two pass each other and the true direction flips; the view follows that slowly,
	-- so it does not whirl round and back while they are tangled.
	if aim then
		local rate = if flat.Magnitude < 5 then 2.5 elseif flat.Magnitude < 10 then 6 else 14
		-- Turned by an angle, not blended: blending towards the exact opposite never turns at all.
		local angle = math.atan2(aim:Cross(dir).Y, aim:Dot(dir))
		-- Never faster than half a turn in 0.8 s: an opponent who runs past must not whip the view round.
		local step = math.clamp(angle * (1 - math.exp(-dt * rate)), -TURN * dt, TURN * dt)
		dir = CFrame.Angles(0, step, 0):VectorToWorldSpace(aim)
		dir = (dir * Vector3.new(1, 0, 1)).Unit
	end
	aim = dir
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local side = dir:Cross(Vector3.yAxis)
	local back = math.clamp(6 + flat.Magnitude * 0.7, 8.4, 27)
	-- Up close it swings out to the side, so your own back never hides the opponent.
	local out = 7.5 + 4.5 * math.clamp(1 - (flat.Magnitude - 4) / 14, 0, 1)
	local want = me.Position - dir * back + side * out + Vector3.new(0, 2.6 + flat.Magnitude * 0.14, 0)
	want -= origin
	local far = Director.reach - 2
	want = Vector3.new(math.clamp(want.X, -far, far), want.Y, math.clamp(want.Z, -far, far)) + origin
	camPos = if camPos then camPos:Lerp(want, 1 - math.exp(-dt * 7)) else want
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, me.Position:Lerp(foeAt, 0.45) + Vector3.new(0, 1, 0) + side * 2) -- a little left of centre, clear of the buttons
	cam.CFrame = Director.frame(cam.CFrame, { me = me.Position, foe = foeAt, dir = dir, side = side, gap = flat.Magnitude, origin = origin }, dt)
	cam.CFrame = Director.fit(cam.CFrame, { me.Position, foeAt }, right, top, origin, dt, shown)
	return facing
end
return Camera
