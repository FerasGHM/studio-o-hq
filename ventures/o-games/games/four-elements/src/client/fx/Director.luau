--!strict
-- Decides when the camera leaves the duel view. A shot blends in over the duel camera and
-- always hands control back; the strongest shot wins. Kept off with "reduced camera motion".
local Anim = require(script.Parent.Anim)
local Quality = require(script.Parent.Quality)
local Tempo = require(script.Parent.Tempo)
local Director = { fov = 0, roll = 0, reach = 74 } -- reach: how far from the arena's middle a camera may stand; Ground sets it

export type Stage = { me: Vector3, foe: Vector3, dir: Vector3, side: Vector3, gap: number, origin: Vector3 }
-- Returns camera position, look-at point, extra field of view, roll in degrees.
export type Path = (k: number, s: Stage) -> (Vector3, Vector3, number?, number?)
type Shot = { path: Path, time: number, t: number, fade: number, back: number, rank: number, axis: Vector3?, flip: boolean?, at: Vector3?, look: Vector3? }
local shot: Shot? = nil
-- A shot that takes over from another, or from one on its way home, starts from the picture on
-- screen and crosses to its own over CROSS seconds. Shots that fade in at once are cuts and stay cuts.
local CROSS, GAP = 0.2, 0.45
-- Only an ultimate may cut to another side. The shot of an ordinary move stays on the side of the two
-- where the view stands, turns it at most TURN degrees away and glides there and back; and they
-- keep a REST between them, so the fight is seen from one place most of the time.
local ORDINARY, TURN, REST = 5, 38, 1.4
local ended = -10 -- when the last shot of an ordinary move began to go home
local shown: CFrame? = nil -- what was on screen last
local crossFrom: CFrame?, crossT = nil, 0
local began = -10 -- when the last shot started
local weight = 0
local last: CFrame? = nil
local lastFov, lastRoll = 0, 0
local UP = Vector3.yAxis

local function ease(k: number): number return k * k * (3 - 2 * k) end
-- When you are the one who is hit, the close-up is your own: the view pushes in from where it stands,
-- stays on your body (the duel view follows it) and does not turn to the attacker's angle.
local struckUntil = -10
function Director.struck(time: number) struckUntil = os.clock() + time end
local function own(time: number): Path
	return function(k, s)
		local base = (s :: any).base :: CFrame
		local t = k * time
		local a = math.min(1, t / 0.1) * (1 - ease(math.clamp((k - 0.55) / 0.45, 0, 1)))
		local at = base.Position + base.LookVector * (3.4 * a)
		return at, at + base.LookVector * 30, -8 * a, 2.5 * a
	end
end
function Director.play(path: Path, time: number, rank: number, fade: number?, back: number?, always: boolean?)
	if (Quality.calm and not always) or Tempo.quiet() then return end
	if shot and shot.rank > rank then return end
	-- The small shots of ordinary blows keep a breath between them; a stronger shot may always take over.
	local now = os.clock()
	if rank <= 4 and now - began < GAP and not (shot and rank > shot.rank) then return end
	if rank <= ORDINARY then
		if not shot and now - ended < REST then return end
		fade, back = math.max(fade or 0.12, 0.16), math.max(back or 0.26, 0.4)
		if now < struckUntil then path = own(time) end
	end
	began = now
	if weight > 0.02 and shown and (fade or 0.12) > 0.05 then crossFrom, crossT = shown, 0 end
	shot = { path = path, time = time, t = 0, fade = fade or 0.12, back = back or 0.26, rank = rank }
end
function Director.stop() if shot then shot.t = math.max(shot.t, shot.time) end end
function Director.busy(): boolean return shot ~= nil end

-- The same shot, from the side of the two where the view already stands and not far round from it.
-- Which side that is gets settled with the first picture: two who pass each other do not flip it.
function Director.near(now: Shot, base: CFrame, s: Stage, at: Vector3, look: Vector3, roll: number): (Vector3, Vector3, number)
	local axis = now.axis or s.side
	if not now.axis then now.axis, now.flip = axis, (at - s.me):Dot(axis) * (base.Position - s.me):Dot(axis) < 0 end
	if now.flip then
		local mid = (s.me + s.foe) / 2
		at -= axis * 2 * (at - mid):Dot(axis)
		look -= axis * 2 * (look - mid):Dot(axis)
		roll = -roll
	end
	local flat = Vector3.new(1, 0, 1)
	local want, is = (at - look) * flat, (base.Position - look) * flat
	if want.Magnitude < 0.1 or is.Magnitude < 0.1 then return at, look, roll end
	local angle = math.atan2(is:Cross(want).Y, is:Dot(want))
	local most = math.rad(TURN)
	if math.abs(angle) > most then
		at = look + CFrame.fromAxisAngle(UP, math.sign(angle) * most - angle):VectorToWorldSpace(at - look)
	end
	return at, look, roll
end

-- Called once a frame with the duel camera's own answer.
function Director.frame(base: CFrame, s: Stage, dt: number): CFrame
	(s :: any).base = base
	local now = shot
	if now then
		now.t += dt
		local k = math.min(1, now.t / now.time)
		local at, look, fov, roll = now.path(k, s)
		if now.rank <= ORDINARY then
			at, look, roll = Director.near(now, base, s, at, look, roll or 0)
			-- It glides from one framing to the next instead of cutting.
			local e = 1 - math.exp(-dt * 13)
			if now.at and now.look then at, look = now.at:Lerp(at, e), now.look:Lerp(look, e) end
			now.at, now.look = at, look
		end
		-- Stay inside the arena and above the floor.
		local flat = (at - s.origin) * Vector3.new(1, 0, 1)
		if flat.Magnitude > Director.reach then at = s.origin + flat.Unit * Director.reach + Vector3.new(0, at.Y - s.origin.Y, 0) end
		at = Vector3.new(at.X, math.max(at.Y, s.origin.Y + 0.9), at.Z)
		if (look - at).Magnitude < 0.1 then look = at + s.dir end
		last, lastFov, lastRoll = CFrame.lookAt(at, look), fov or 0, roll or 0
		if now.t >= now.time then
			weight = math.max(0, weight - dt / now.back)
			if now.rank <= ORDINARY then ended = os.clock() end
			if weight <= 0 then shot = nil end
		else
			weight = math.min(1, weight + dt / now.fade)
		end
	else
		weight = 0
	end
	local w = ease(weight)
	Director.fov, Director.roll = lastFov * w, lastRoll * w
	local out = if w <= 0 or not last then base else base:Lerp(last, w) * CFrame.Angles(0, 0, math.rad(Director.roll))
	if crossFrom then
		crossT += dt
		local c = ease(math.min(1, crossT / CROSS))
		if c >= 1 or w <= 0 then crossFrom = nil else out = crossFrom:Lerp(out, c) end
	end
	shown = out
	return out
end

---------------------------------------------------------------- Keeping both in the clear
local turn, tilt, pull = 0, 0, 0
-- While the buttons are up: turn, tilt and back away just enough that both bodies stand whole
-- in the open part of the screen. `right` and `top` are where that part ends, 0 to 1.
function Director.fit(cf: CFrame, bodies: { Vector3 }, right: number, top: number, origin: Vector3, dt: number, on: boolean): CFrame
	local cam = workspace.CurrentCamera
	local th = math.tan(math.rad(cam.FieldOfView) / 2)
	local tw = th * cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y)
	local L, R, U, D = -tw * 0.9, tw * (right * 2 - 1), th * (1 - 2 * top), -th * 0.93
	local yaw, pitch, away = 0, 0, 0
	if on then
		for _ = 1, 6 do
			local now = cf * CFrame.new(0, 0, away) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
			local x0, x1, y0, y1, near = math.huge, -math.huge, math.huge, -math.huge, math.huge
			for _, b in bodies do
				for _, y in { -3.3, 2.8 } do
					local p = now:PointToObjectSpace(b + UP * y)
					local z = math.max(1.5, -p.Z)
					near = math.min(near, -p.Z)
					x0, x1 = math.min(x0, (p.X - 2.9) / z), math.max(x1, (p.X + 2.9) / z)
					y0, y1 = math.min(y0, p.Y / z), math.max(y1, p.Y / z)
				end
			end
			-- Too wide for the gap at this distance: step back until it is not.
			local over = math.max((x1 - x0) / (R - L), (y1 - y0) / (U - D))
			if over > 1 then away = math.min(20, away + math.max(3, near) * math.min(1.2, over - 1) * 0.9 + 0.3) end
			local dx = if x1 - x0 > R - L then (x0 + x1 - L - R) / 2 elseif x1 > R then x1 - R elseif x0 < L then x0 - L else 0
			local dy = if y1 - y0 > U - D then (y0 + y1 - U - D) / 2 elseif y0 < D then y0 - D elseif y1 > U then y1 - U else 0
			yaw = math.clamp(yaw - math.atan(dx) * 0.9, -0.9, 0.9)
			pitch = math.clamp(pitch + math.atan(dy) * 0.9, -0.5, 0.5)
		end
	end
	local a = 1 - math.exp(-dt * (if on then 34 else 30))
	-- Quick, but with a top speed: a body that leaves the picture must not throw the view about.
	local function follow(v: number, to: number, most: number): number return v + math.clamp((to - v) * a, -most * dt, most * dt) end
	turn, tilt, pull = follow(turn, yaw, 2.2), follow(tilt, pitch, 1.6), follow(pull, away, 45)
	local new = cf * CFrame.new(0, 0, pull)
	local flat = (new.Position - origin) * Vector3.new(1, 0, 1)
	if flat.Magnitude > Director.reach + 4 then flat = flat.Unit * (Director.reach + 4) end
	local at = Vector3.new(origin.X + flat.X, math.max(new.Position.Y, origin.Y + 0.9), origin.Z + flat.Z)
	-- Turning about the world's up keeps the horizon level.
	local face = CFrame.fromAxisAngle(UP, turn) * cf.Rotation * CFrame.Angles(tilt, 0, 0)
	return CFrame.new(at) * face
end

---------------------------------------------------------------- The vocabulary
-- `mine` is true when the local player is the one doing it: the camera then favours them.
local function out(k: number): number return 1 - (1 - k) ^ 3 end

-- A body has just been thrown into the air: the view sinks and tips up after it, from where it stands.
-- It does not leave the duel side, so nothing swings round and back.
function Director.launch(mine: boolean)
	Director.play(function(k, s)
		local base = (s :: any).base :: CFrame
		local mid = (s.me + s.foe) / 2
		local a = math.sin(math.min(1, k * 1.6) * math.pi / 2)
		return base.Position - base.LookVector * (2.5 * a) - UP * (1.6 * a), mid + UP * (2 + 2.5 * a), 7 * a, 0
	end, 0.5, 3, 0.1, 0.28)
end
-- The blow itself: a short push in from where the view stands. No sideways move.
function Director.contact()
	Director.play(function(k, s)
		local base = (s :: any).base :: CFrame
		local a = math.sin(k * math.pi)
		return base.Position + base.LookVector * (1.8 * a), base.Position + base.LookVector * 20, -7 * a, 0
	end, 0.2, 2, 0.05, 0.16)
end
-- Far back and low, so a blast fills the frame.
function Director.wide(time: number?)
	Director.play(function(k, s)
		local mid = s.me:Lerp(s.foe, 0.5)
		return mid - s.dir * (15 + 9 * out(k)) + s.side * 9 + UP * (4 + 3 * k), mid + UP * 4, 12
	end, time or 0.5, 4, 0.12, 0.3)
end
-- Half a turn round the one gathering power.
-- Sets off gently and stands still for the last tenth of a second.
local function turn(k: number): number
	local x = math.clamp(k / 0.88, 0, 1)
	return x * x * (3 - 2 * x)
end
function Director.orbit(mine: boolean, time: number)
	local from: number?, dist, high = nil, 0, 0
	Director.play(function(k, s)
		local who, face = if mine then s.me else s.foe, if mine then s.dir else -s.dir
		-- Sets off from where the view stands and draws in while it comes round to the side of their face:
		-- no flight across the arena to a new side.
		if not from then
			local base = (s :: any).base :: CFrame
			local o = (base.Position - who) * Vector3.new(1, 0, 1)
			from, dist, high = math.atan2(face:Cross(o).Y, face:Dot(o)), o.Magnitude, base.Position.Y - who.Y
		end
		local t = turn(k)
		local to = math.rad(if mine then 85 else 50) * (if from >= 0 then 1 else -1)
		local a = CFrame.fromAxisAngle(UP, from + (to - from) * t)
		return who + a:VectorToWorldSpace(face) * (dist + (10 - dist) * t) + UP * (high + (0.8 - high) * t), who + UP * (1.4 + 2 * k), 6 * t, 5 * k * (1 - k)
	end, time, 6, 0.14, 0.28)
end
-- A quick lash of the view to one side and back.
function Director.whip()
	Director.play(function(k, s)
		-- A swap happens often: the view only pushes in and tilts, it does not swing aside.
		local base = (s :: any).base :: CFrame?
		local w = math.sin(k * math.pi)
		if base then return base.Position + base.LookVector * 2.2 * w, base.Position + base.LookVector * 30, 5 * w, 5 * w end
		return s.me - s.dir * 8.5 + s.side * 5 + UP * 2, s.me:Lerp(s.foe, 0.35) + UP, 5, 6 * w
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
-- Low and close behind the one who winds up, creeping in. It follows where the body stands, not the chest:
-- that swings with the wind-up and would swing the view along.
function Director.coil(by: Model, dir: Vector3, time: number)
	local side = dir:Cross(UP)
	Director.play(function(k)
		local root = by:FindFirstChild("HumanoidRootPart") :: BasePart?
		local at = if root then root.Position + Anim.ahead(by) + UP * 0.2 else Anim.where(by)
		return at - dir * (5.4 - k) + side * (5.2 - 0.8 * k) + UP * (-1.5 + 0.2 * k), at + dir * 3 + UP * 0.2, -4 * k, -4 * k
	end, time + 0.12, 4, math.min(0.08, time * 0.5), 0.25)
end
-- What may stand between a lens and a face.
type Block = { cf: CFrame, half: Vector3 }
local function cuts(b: Block, from: Vector3, to: Vector3): boolean
	local a, c = b.cf:PointToObjectSpace(from), b.cf:PointToObjectSpace(to)
	local way, enter, leave = c - a, 0, 1
	for _, x in { { a.X, way.X, b.half.X }, { a.Y, way.Y, b.half.Y }, { a.Z, way.Z, b.half.Z } } do
		if math.abs(x[2]) < 1e-4 then
			if math.abs(x[1]) > x[3] then return false end
		else
			local p, q = (-x[3] - x[1]) / x[2], (x[3] - x[1]) / x[2]
			enter, leave = math.max(enter, math.min(p, q)), math.min(leave, math.max(p, q))
		end
	end
	return enter <= leave
end
local function touching(b: Block, at: Vector3): boolean -- a body this close to the lens fills the picture
	local p = b.cf:PointToObjectSpace(at)
	return Vector3.new(math.max(0, math.abs(p.X) - b.half.X), math.max(0, math.abs(p.Y) - b.half.Y), math.max(0, math.abs(p.Z) - b.half.Z)).Magnitude < 1.3
end
-- Places to see a face from: degrees round from straight ahead, studs above the eyes, studs away. The first is the usual one.
local ROUND, OVER, FAR = { 18, -18, 0, 34, -34, 50, -50, 66, -66 }, { -0.35, 0.8, -1.3 }, { 4.8, 3.6 }
local EYES = { Vector3.new(0, 0.1, -0.62), Vector3.new(0.4, 0.1, -0.5), Vector3.new(-0.4, 0.1, -0.5) }
-- The one place from which the face is seen best for the whole of the next `time` seconds: not behind the arms
-- that are about to come up or the fire in the hands (`burning`), and not turned away.
local function clearest(by: Model, head: BasePart, dir: Vector3, time: number, burning: boolean): (number, number, number)
	local side = dir:Cross(UP)
	local moments: { { face: CFrame, blocks: { Block } } } = {}
	for i = 1, 4 do
		local places: { [BasePart]: CFrame } = Anim.foresee(by, time * (i - 0.5) / 4) or {}
		if not places[head] then -- no act to tell what comes: as it stands now
			for _, p in by:GetChildren() do if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then places[p] = p.CFrame end end
		end
		local blocks: { Block } = {}
		for p, cf in places do
			if p == head then continue end
			table.insert(blocks, { cf = cf, half = p.Size / 2 + Vector3.one * 0.1 })
			if burning and string.find(p.Name, "Hand") then table.insert(blocks, { cf = CFrame.new(cf.Position + UP * 1.5), half = Vector3.new(0.5, 1.5, 0.5) }) end
		end
		table.insert(moments, { face = places[head], blocks = blocks })
	end
	local best, round, over, far = math.huge, ROUND[1], OVER[1], FAR[1]
	for _, away in FAR do
		for _, angle in ROUND do
			for _, high in OVER do
				local a = math.rad(angle)
				local off = (dir * math.cos(a) + side * math.sin(a)) * away + UP * high
				local cost = math.abs(angle - ROUND[1]) * 0.3 + math.abs(high - OVER[1]) * 6 + (FAR[1] - away) * 8
				for _, m in moments do
					local lens = m.face.Position + off
					local turned = math.deg(math.acos(math.clamp(m.face.LookVector:Dot(off.Unit), -1, 1)))
					cost += math.max(0, turned - 40) * 0.8
					for _, b in m.blocks do if touching(b, lens) then cost += 100; break end end
					for _, eye in EYES do
						local from, hid = m.face * eye, false
						for _, b in m.blocks do if cuts(b, from, lens) then hid = true; break end end
						if hid then cost += 25 end
					end
				end
				if cost < best then best, round, over, far = cost, angle, high, away end
			end
		end
		if best < 40 then break end -- free enough: no need to come closer
	end
	return round, over, far
end
-- Whoever stands between the lens and the face is left out of the close-up, as on a film set: at three studs
-- there is no place in front of a face that the other body does not fill.
local aside: { Instance }? = nil
local off: { Instance } = {} -- what glows or smokes on them: glowing eyes and fire smoke would float there alone
local function back()
	for _, d in aside or {} do (d :: any).LocalTransparencyModifier = 0 end
	for _, d in off do if d.Parent then (d :: any).Enabled = true end end
	aside = nil
	table.clear(off)
end
local function leaveOut(by: Model, face: Vector3, lens: Vector3)
	back()
	local list: { Instance } = {}
	local way = lens - face
	for _, m in Anim.bodies() do
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if m == by or not root then continue end
		local k = math.clamp((root.Position - face):Dot(way) / way:Dot(way), 0, 1)
		if ((root.Position - face - way * k) * Vector3.new(1, 0.5, 1)).Magnitude > 3.6 then continue end
		for _, d in m:GetDescendants() do
			if (d:IsA("BasePart") or d:IsA("Decal")) and (d :: any).LocalTransparencyModifier == 0 then
				(d :: any).LocalTransparencyModifier = 1
				table.insert(list, d)
			elseif (d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("Fire") or d:IsA("Smoke")) and (d :: any).Enabled then
				(d :: any).Enabled = false
				if d:IsA("ParticleEmitter") then d:Clear() end
				table.insert(off, d)
			end
		end
	end
	aside = list
end
-- The eyes of the one about to let go, then a cut to the floor behind them. The lens chooses its place once and
-- stays there, only drawing in a little. `burning`: flames stand on both hands.
function Director.face(by: Model, dir: Vector3, time: number, insert: number, burning: boolean?)
	local side = dir:Cross(UP)
	local round: number?, over, far, left = nil, OVER[1], FAR[1], nil :: { Instance }?
	Director.play(function(k)
		local t = k * time
		local head = by:FindFirstChild("Head") :: BasePart?
		local at = if head then head.Position else Anim.where(by) + UP * 1.5
		if t < insert then
			if not round then
				round = ROUND[1]
				if head then round, over, far = clearest(by, head, dir, insert, burning == true) end
				local a = math.rad(round :: number)
				leaveOut(by, at, at + (dir * math.cos(a) + side * math.sin(a)) * far + UP * over)
				left = aside
				task.delay(insert + 0.1, function() if aside == left then back() end end) -- also when nobody asks this shot any more
			end
			local x, a = t / insert, math.rad(round :: number)
			return at + (dir * math.cos(a) + side * math.sin(a)) * (far * (1 - 0.23 * x)) + UP * over, at + side * 0.25 - UP * 0.1, -18, -7 + 3 * x
		end
		if left and aside == left then back() end
		return at - dir * 7 + side * 4 - UP * 2.4, at + dir * 8 + UP * 1.5, 12, 5
	end, time, 8, 0.01, 0.12)
end
-- On the blow, then after the body it threw, then easing back.
function Director.thrown(by: Model, to: Model, dir: Vector3, hold: number)
	local side = dir:Cross(UP)
	local time = hold + 1.3
	Director.play(function(k)
		local t, a, b = k * time, Anim.where(by), Anim.where(to)
		if t < hold then
			local mid = a:Lerp(b, 0.6)
			return mid + side * (6.4 - 5 * t) - dir * 2.6 + UP * -0.9, mid + UP * 0.3, -9, -6
		end
		-- Slides alongside at half the body's pace, so it is seen to outrun the lens.
		-- It stays close for the release and only then lets the body outrun it.
		local q = out(math.clamp((t - hold - 0.3) / 0.75, 0, 1))
		local far = math.max(0, (b - a):Dot(dir))
		local at = a + dir * (far * 0.42 * q - 3.4) + side * (5.2 + 5.3 * q) + UP * (-0.8 + 2.4 * q)
		-- Still narrow at the release; it widens as the body leaves and comes home after.
		return at, a:Lerp(b, 0.62 + 0.2 * (1 - q)) + UP * 0.2, -8 * (1 - q) + 11 * math.sin(q * math.pi), 5 * (1 - q)
	end, time, 5, 0.03, 0.4)
end
return Director