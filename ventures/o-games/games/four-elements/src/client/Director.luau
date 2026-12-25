--!strict
-- Decides when the camera leaves the duel view. A shot blends in over the duel camera and
-- always hands control back; the strongest shot wins. Kept off with "reduced camera motion".
local Quality = require(script.Parent.Quality)
local Director = { fov = 0, roll = 0 }

export type Stage = { me: Vector3, foe: Vector3, dir: Vector3, side: Vector3, gap: number, origin: Vector3 }
-- Returns camera position, look-at point, extra field of view, roll in degrees.
export type Path = (k: number, s: Stage) -> (Vector3, Vector3, number?, number?)
type Shot = { path: Path, time: number, t: number, fade: number, back: number, rank: number }
local shot: Shot? = nil
local weight = 0
local last: CFrame? = nil
local lastFov, lastRoll = 0, 0
local UP = Vector3.yAxis

local function ease(k: number): number return k * k * (3 - 2 * k) end
function Director.play(path: Path, time: number, rank: number, fade: number?, back: number?)
	if Quality.calm then return end
	if shot and shot.rank > rank then return end
	shot = { path = path, time = time, t = 0, fade = fade or 0.12, back = back or 0.26, rank = rank }
end
function Director.stop() if shot then shot.t = math.max(shot.t, shot.time) end end
function Director.busy(): boolean return shot ~= nil end

-- Called once a frame with the duel camera's own answer.
function Director.frame(base: CFrame, s: Stage, dt: number): CFrame
	local now = shot
	if now then
		now.t += dt
		local k = math.min(1, now.t / now.time)
		local at, look, fov, roll = now.path(k, s)
		-- Stay inside the arena and above the floor.
		local flat = (at - s.origin) * Vector3.new(1, 0, 1)
		if flat.Magnitude > 74 then at = s.origin + flat.Unit * 74 + Vector3.new(0, at.Y - s.origin.Y, 0) end
		at = Vector3.new(at.X, math.max(at.Y, s.origin.Y + 0.9), at.Z)
		if (look - at).Magnitude < 0.1 then look = at + s.dir end
		last, lastFov, lastRoll = CFrame.lookAt(at, look), fov or 0, roll or 0
		if now.t >= now.time then
			weight = math.max(0, weight - dt / now.back)
			if weight <= 0 then shot = nil end
		else
			weight = math.min(1, weight + dt / now.fade)
		end
	else
		weight = 0
	end
	local w = ease(weight)
	Director.fov, Director.roll = lastFov * w, lastRoll * w
	if w <= 0 or not last then return base end
	return base:Lerp(last, w) * CFrame.Angles(0, 0, math.rad(Director.roll))
end

---------------------------------------------------------------- The vocabulary
-- `mine` is true when the local player is the one doing it: the camera then favours them.
local function out(k: number): number return 1 - (1 - k) ^ 3 end

-- From the floor, looking up at a body that has just been thrown into the air.
function Director.launch(mine: boolean)
	Director.play(function(k, s)
		local up, low = if mine then s.foe else s.me, if mine then s.me else s.foe
		local mid = (up + low) / 2
		return Vector3.new(low.X, s.origin.Y + 1.2, low.Z) - s.dir * (if mine then 6 else -6) + s.side * (5 + k * 2), mid + UP * 2.5, 8, 4
	end, 0.5, 3, 0.1, 0.28)
end
-- Close and tight on the blow itself.
function Director.contact()
	Director.play(function(k, s)
		local mid = s.me:Lerp(s.foe, 0.6)
		return mid + s.side * (7.5 - k * 1.2) - s.dir * 3 + UP * 0.6, mid + UP * 0.4, -10, -3
	end, 0.2, 2, 0.07, 0.24)
end
-- Far back and low, so a blast fills the frame.
function Director.wide(time: number?)
	Director.play(function(k, s)
		local mid = s.me:Lerp(s.foe, 0.5)
		return mid - s.dir * (15 + 9 * out(k)) + s.side * 9 + UP * (4 + 3 * k), mid + UP * 4, 12
	end, time or 0.5, 4, 0.12, 0.3)
end
-- Half a turn round the one gathering power.
function Director.orbit(mine: boolean, time: number)
	Director.play(function(k, s)
		local who, face = if mine then s.me else s.foe, if mine then s.dir else -s.dir
		-- Starts beside their face and swings round behind, on the side away from the opponent.
		local a = CFrame.fromAxisAngle(UP, math.rad(-62 - 100 * ease(k)))
		return who + a:VectorToWorldSpace(face) * (8.5 + 3 * k) + UP * (-1.6 + 2.4 * k), who + UP * (1.4 + 2 * k), 6, 5 * (1 - k)
	end, time, 6, 0.14, 0.28)
end
-- A quick lash of the view to one side and back.
function Director.whip()
	Director.play(function(k, s)
		local a = CFrame.fromAxisAngle(UP, math.rad(26 * math.sin(k * math.pi)))
		return s.me - a:VectorToWorldSpace(s.dir) * 8.5 + s.side * 5 + UP * 2, s.me:Lerp(s.foe, 0.35) + UP, 5, 6 * math.sin(k * math.pi)
	end, 0.24, 1, 0.08, 0.2)
end
-- The last blow: slow turn round the falling body.
function Director.finish(mineWon: boolean)
	Director.play(function(k, s)
		local mid = s.me:Lerp(s.foe, 0.5)
		local a = CFrame.fromAxisAngle(UP, math.rad((if mineWon then 40 else -40) + 80 * k))
		return mid + a:VectorToWorldSpace(s.side) * (9 + s.gap * 0.35) + UP * (0.4 + 2.2 * k), mid + UP * 1.2, -4 + 8 * k, 4 * (1 - k)
	end, 1.9, 7, 0.1, 0.5)
end
return Director
