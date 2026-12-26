--!strict
-- The fight camera: behind you, always framing the opponent, so thumbs never aim.
-- Owner: animation and feel (stream 8). Director adds the special shots on top.
local Director = require(script.Parent.Director)
local Quality = require(script.Parent.Quality)
local Camera = {}
local camPos: Vector3? = nil

-- Behind menus the camera circles the arena.
function Camera.idle(centre: Vector3)
	camPos = nil
	local a = if Quality.calm then 2.4 else os.clock() * 0.06
	workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
	workspace.CurrentCamera.CFrame = CFrame.lookAt(centre + Vector3.new(math.cos(a) * 50, 15, math.sin(a) * 50), centre + Vector3.new(0, 13, 0))
end
-- right, top, shown: where the open part of the screen ends (Hud.clear). Returns the direction to the opponent.
function Camera.fight(me: BasePart, foe: BasePart, origin: Vector3, dt: number, right: number, top: number, shown: boolean): Vector3
	local flat = (foe.Position - me.Position) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.5 then flat.Unit else me.CFrame.LookVector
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
	cam.CFrame = CFrame.lookAt(camPos :: Vector3, me.Position:Lerp(foe.Position, 0.45) + Vector3.new(0, 1, 0) + side * 2) -- a little left of centre, clear of the buttons
	cam.CFrame = Director.frame(cam.CFrame, { me = me.Position, foe = foe.Position, dir = dir, side = side, gap = flat.Magnitude, origin = origin }, dt)
	cam.CFrame = Director.fit(cam.CFrame, { me.Position, foe.Position }, right, top, origin, dt, shown)
	return dir
end
return Camera
