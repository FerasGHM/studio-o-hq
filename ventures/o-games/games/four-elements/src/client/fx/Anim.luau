--!strict
-- Plays the key poses in Clips on R15 rigs, by code, locked to each move's own timing.
-- The hips lead and the hands arrive last, so a hit travels through the body.
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Acts = require(script.Parent.Acts)
local Clips = require(script.Parent.Clips)
local Lead = require(script.Parent.Lead)
local Tempo = require(script.Parent.Tempo)
local Anim = {}

local JOINT = { Rt = "Root", W = "Waist", N = "Neck", RS = "RightShoulder", RE = "RightElbow", RW = "RightWrist", LS = "LeftShoulder", LE = "LeftElbow", LW = "LeftWrist", RH = "RightHip", RK = "RightKnee", RA = "RightAnkle", LH = "LeftHip", LK = "LeftKnee", LA = "LeftAnkle" }
local LEG = { RH = true, RK = true, RA = true, LH = true, LK = true, LA = true, Rt = true }
-- Seconds each part runs ahead of (+) or behind (-) the clip.
local LEAD_ROOT, LEAD_WAIST, LAG_ELBOW, LAG_WRIST = 0.024, 0.014, 0.008, 0.024
local ANKLE = 5

type Rig = {
	model: Model, joints: { [string]: any }, element: string, stance: number, guard: boolean,
	clip: Clips.Clip?, t: number, a: number, b: number, c: number, hold: boolean, freeze: number, shake: number, wait: number,
	drop: number, cur: { [string]: CFrame }, wrote: { [string]: CFrame }, from: { [string]: CFrame }, seed: number, paused: boolean?,
	name: string?, snap: boolean, wide: number, -- clip playing; an attack, played with a sharp wind-up and a held hit; hip turn
	act: Acts.Act?, pinAt: Vector3?, pin: number, slip: Vector3, turn: number, swing: Vector3, ran: number, -- see Acts
	lead: Lead.Lead?, led: Vector3, jolt: Vector3, recoil: number, dashed: number, rush: number, -- see Anim.push, Anim.jolt, Anim.recoil
	held: { any }?, -- the root joint's attachment moved for one picture, and where it belongs (see PreRender)
	seen: Vector3?, stood: Vector3, -- where the body was drawn and where it really was one picture ago, see QUICKEST
	offset: Vector3, lean: Vector3, air: number, -- drawn away from the real body; tilt into the run; how airborne
}
local rigs: { [Model]: Rig } = {}
-- A body drawn away from its real place goes back at most this fast (studs a second), or as fast as the real
-- one moves: let go from ten studs ahead it would otherwise cross half of them in one picture.
local LEAP, LEAPING = 2.5, 220 -- studs in one picture, and studs a second, from which a step is a leap
local QUICKEST, ELSEWHERE = 105, 12 -- a real body further away than ELSEWHERE one picture later was put there

local function jointsOf(model: Model): { [string]: any }
	local joints: { [string]: any } = {}
	for key, name in JOINT do
		for _, d in model:GetDescendants() do
			if d.Name == name and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then joints[key] = d end
		end
	end
	return joints
end
function Anim.attach(model: Model, element: string)
	local joints = jointsOf(model)
	rigs[model] = { model = model, joints = joints, element = element, stance = 0, guard = false, clip = nil, t = 0, a = 0, b = 0, c = 0, hold = false, freeze = 0, shake = 0, wait = 0, drop = 0, cur = {}, wrote = {}, from = {}, seed = math.random() * 10, name = nil, snap = false, wide = 1, offset = Vector3.zero, lean = Vector3.zero, air = 0, act = nil, pinAt = nil, pin = 0, slip = Vector3.zero, turn = 0, swing = Vector3.zero, ran = 0, lead = nil, led = Vector3.zero, seen = nil, stood = Vector3.zero, jolt = Vector3.zero, recoil = 0, dashed = -9, rush = 0 }
end
function Anim.detach(model: Model) rigs[model] = nil end
function Anim.element(model: Model, e: string) if rigs[model] then rigs[model].element = e end end
function Anim.elementOf(model: Model): string return if rigs[model] then rigs[model].element else "Air" end
function Anim.guard(model: Model, on: boolean) if rigs[model] then rigs[model].guard = on end end
-- Draw the body away from where it really is (cinematics lift fighters this way).
function Anim.offset(model: Model, by: Vector3) if rigs[model] then rigs[model].offset = by end end
-- A blow pushes a body that another machine moves: draw it along the push now, ahead of the real one.
-- `room`: studs it may travel; `drop`: studs down to the floor.
-- `own`: the body's own dash rather than a blow; it is given up as soon as the body does something else.
function Anim.push(model: Model, v: Vector3, drop: number, room: number, own: boolean?)
	local r = rigs[model]
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r or not root or root.Anchored then return end
	-- A second push the same way before the body has answered the first (two blows a moment apart): the
	-- stronger one stands, the body is not thrown twice on screen. Another way: the body obeys the last one.
	local old = r.lead
	if old and not old.went and not old.let and os.clock() - old.from < 0.35 and v.Magnitude <= old.v.Magnitude * 1.15 and v:Dot(old.v) > 0.7 * v.Magnitude * old.v.Magnitude then return end
	r.lead = Lead.new(root.Position + r.led, v, drop + r.led.Y, room, os.clock()) -- the floor is that much further below a body still drawn above itself
	if own then r.lead.patience = 0.3 end
end
-- The body is where it is: nothing drawn ahead any more.
function Anim.settle(model: Model)
	local r = rigs[model]
	if not r then return end
	r.jolt = Vector3.zero
	-- Let go quickly but not in one picture, or the body jumps.
	if r.lead and not r.lead.quick then r.lead.let, r.lead.quick = os.clock(), true end
end
-- The body has just dashed (told by the dash event). Another player's body sets off late, when the
-- dash pose may already have given way to an attack: its legs then keep the dash while it travels.
function Anim.dashed(model: Model)
	local r = rigs[model]
	if r then r.dashed = os.clock() end
end
-- A blow knocks the drawn body aside for an instant, whatever pose it is in.
function Anim.jolt(model: Model, by: Vector3)
	local r = rigs[model]
	if r and r.pin <= 0 then r.jolt = by end
end
-- Rocks the upper body back over any pose, 0 to 1: a blow caught on the guard, a burn.
function Anim.recoil(model: Model, much: number)
	local r = rigs[model]
	if r then r.recoil = math.max(r.recoil, much) end
end
-- Hit-stop: hold the pose for a moment so contact has weight. The victim also trembles.
-- `wait` lets the victim start to recoil before the pose is held.
function Anim.freeze(model: Model, t: number, shake: number?, wait: number?)
	local r = rigs[model]
	if not r then return end
	-- An act knows how long its own contact is held, and is already posed for it.
	if r.act then
		if r.pin > 0 then return end
		if r.act.stop then t, wait = math.max(t, r.act.stop), 0 end
	end
	r.freeze, r.shake, r.wait = math.max(r.freeze, t), shake or 0, wait or 0
end

---------------------------------------------------------------- Acts
local function free(r: Rig) r.act, r.pinAt, r.pin = nil, nil, 0 end
-- Whose act is landing on `at` right now, if anyone's: its name and the body doing it.
function Anim.striking(at: Vector3, not_: Model?, only: Model?): (string?, Model?)
	local best, name, who = math.huge, nil, nil -- each act reaches 20 studs unless it says `far`
	for model, r in rigs do
		if model == not_ or (only and model ~= only) or not r.act or not r.act.foe or not r.name then continue end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		-- When the blow's event names the striker, the server has already said it hit: allow a slow connection
		-- its time, and do not ask again where the victim stands.
		if not root or r.t < r.a - 0.1 or r.t > r.a + math.max(r.act.late or 0.3, if only then 0.6 else 0) then continue end
		if only then return r.name, model end
		local to = (at - root.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude < math.min(best, r.act.far or 20) and (to.Magnitude < 4 or r.act.round or to.Unit:Dot(root.CFrame.LookVector) > 0.2) then best, name, who = to.Magnitude, r.name, model end
	end
	return name, who
end
function Anim.bodies(): { Model }
	local list = {}
	for m in rigs do table.insert(list, m) end
	return list
end
-- How far from its real place a body is drawn just now (a push shown ahead of a late body).
function Anim.ahead(model: Model?): Vector3
	local r = model and rigs[model]
	return if r then r.led else Vector3.zero
end
-- Where a body is seen, which is not always where the rules have it.
function Anim.where(model: Model): Vector3
	local p = (model:FindFirstChild("UpperTorso") or model:FindFirstChild("HumanoidRootPart")) :: BasePart?
	return if p then p.Position else Vector3.zero
end
-- Which act a body is in, and the seconds since its contact.
function Anim.acting(model: Model): (string?, number)
	local r = rigs[model]
	if not r or not r.act then return nil, 0 end
	return r.name, r.t - r.a
end
-- Where a body is drawn now fades into where it really is.
local function perform(r: Rig, name: string, startup: number)
	if r.act and r.act.way then free(r) end
	r.act, r.clip, r.name, r.t, r.a, r.snap, r.hold = Acts.All[name], nil, name, 0, startup, false, false
	r.from, r.turn, r.pinAt, r.pin, r.ran = table.clone(r.cur), 0, nil, 0, 0
end
-- Play an act outside the rules' own events: `lead` seconds until its contact, facing `to`.
function Anim.act(model: Model, name: string, lead: number, to: Vector3?)
	local r = rigs[model]
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r or not root or not Acts.All[name] then return end
	perform(r, name, lead)
	if to then
		local d = root.CFrame:VectorToObjectSpace((to - root.Position) * Vector3.new(1, 0, 1))
		if d.Magnitude > 0.1 then r.turn = math.atan2(-d.X, -d.Z) end
	end
end
-- The body that was hit: turned to face the blow, and drawn stuck on it for `stop` seconds
-- while the rules already move it, then let go so it catches up in one burst.
-- Who struck, when the caller knows (the hit event names them): only their act may shape the reaction.
Anim.by = nil :: Model?
local HURTS = { hurtR = true, hurtL = true, gut = true, launch = true, fly = true }
local function react(model: Model, r: Rig): boolean
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return false end
	local by, who = Anim.striking(root.Position, model, Anim.by)
	local act = if by then Acts.All[by] else nil
	local from = who and who:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not act or not act.foe or not from then return false end
	perform(r, act.foe, 0.02)
	local to = root.CFrame:VectorToObjectSpace((from.Position - root.Position) * Vector3.new(1, 0, 1))
	if to.Magnitude > 0.1 then r.turn = math.atan2(-to.X, -to.Z) end
	-- Held where it is drawn, which in the middle of another throw is not where that throw would end.
	r.pinAt, r.pin = root.Position + r.led + r.slip, act.stop or 0.1
	return true
end

function Anim.play(model: Model, name: string, startup: number, active: number, recovery: number, hold: boolean?)
	local r = rigs[model]
	local clip = Clips.Moves[name]
	if not r or not clip then return end
	if HURTS[name] and react(model, r) then return end
	if name == "lie" and r.act and r.act.lies then return end -- it is on its way to the floor by itself
	free(r)
	r.clip, r.t, r.a, r.b, r.c, r.hold = clip, 0, math.max(0.01, startup), math.max(0.01, active), math.max(0.01, recovery), hold == true
	r.from, r.name, r.snap = table.clone(r.cur), name, false
end
-- The clip being played and how far it is (0 to 3), or nil.
function Anim.doing(model: Model): (string?, number)
	local r = rigs[model]
	if r and r.act then return r.name, if r.t < r.a then r.t / r.a elseif r.t < r.a + 0.3 then 1.5 else 2.5 end
	if not r or not r.clip then return nil, 0 end
	return r.name, if r.t < r.a then r.t / r.a elseif r.t < r.a + r.b then 1 + (r.t - r.a) / r.b else 2 + (r.t - r.a - r.b) / r.c
end
function Anim.move(model: Model, id: string, air: boolean, startup: number, active: number, recovery: number)
	local was = rigs[model]
	if was and was.lead then Anim.settle(model) end -- whoever strikes is where they are, no longer on the way a blow sent them
	local r = rigs[model]
	-- In the air a move plays the act called <Move>Air, if it has one; without it, its old clip.
	local own = if air then id .. "Air" else id
	if r and Acts.All[own] then perform(r, own, startup); return end
	Anim.play(model, Clips.name(id, air), startup, active, recovery)
	if r and r.clip and not r.clip.spin then
		r.snap, r.wide = true, 1.15
		for _, key in r.clip.keys do if math.abs(key.g[1][2]) > 95 then r.wide = 1 end end
	end
end
-- Show one frozen moment of a clip (0 to 3), for looking at poses.
function Anim.still(model: Model, name: string, p: number)
	Anim.play(model, name, 1, 1, 1)
	local r = rigs[model]
	if r then r.t, r.paused = p, true end
end
function Anim.stop(model: Model)
	local r = rigs[model]
	if r and r.act and r.act.keep then return end -- it ends itself
	if r then free(r); r.clip = nil end
end

-- Clip time (0 to 3) at `t` seconds.
local function phase(r: Rig, t: number): number
	if t <= 0 then return 0 end
	if t < r.a then
		local x = t / r.a
		if not r.snap then return x end
		-- Swing back at once, hang there, then let go all in the last quarter.
		if x < 0.34 then return 0.5 * (1 - (1 - x / 0.34) ^ 2) end
		if x < 0.74 then return 0.5 + 0.34 * (x - 0.34) / 0.4 end
		return 0.84 + 0.16 * (x - 0.74) / 0.26
	end
	if t < r.a + r.b then
		local x = (t - r.a) / r.b
		if r.snap and r.b < 0.34 then x = if x < 0.45 then x * 0.1 else 0.045 + 0.955 * (x - 0.45) / 0.55 end -- the hit is held
		return 1 + x
	end
	return math.min(3, 2 + (t - r.a - r.b) / r.c)
end
local EASE: { [string]: (number) -> number } = {
	lin = function(x) return x end,
	["in"] = function(x) return x * x * x end, -- gathers speed and stops dead: contact
	out = function(x) return 1 - (1 - x) ^ 3 end,
	io = function(x) return x * x * (3 - 2 * x) end,
	snap = function(x) return x ^ 5 end, -- nothing, nothing, everything
}
-- One number of one body part. Numbers, not rotations, are blended so spins and arcs survive.
local function at(keys: { Clips.Key }, p: number, g: number, n: number): number
	local k = #keys
	for i, key in keys do if key.t >= p then k = i; break end end
	local b = keys[k]
	if k == 1 or p >= b.t then return b.g[g][n] end
	local a = keys[k - 1]
	return a.g[g][n] + (b.g[g][n] - a.g[g][n]) * EASE[b.ease]((p - a.t) / (b.t - a.t))
end

-- Past the mark and back: how far a body part carries on after the blow, by its own swing.
local function carry(keys: { Clips.Key }, g: number, n: number): number
	for i, key in keys do
		if key.t >= 1 then return if i > 1 then math.clamp(key.g[g][n] - keys[i - 1].g[g][n], -120, 120) else 0 end
	end
	return 0
end
local rad = math.rad
local function limb(raise: number, out: number, twist: number, side: number): CFrame
	return CFrame.Angles(rad(raise), 0, 0) * CFrame.Angles(0, 0, rad(out * side)) * CFrame.Angles(0, rad(twist * side), 0)
end
type Get = (number, number, number) -> number -- group, number, seconds of lead
-- Everything is aimed from the opponent's point of view: the body leans towards them
-- whichever way it is turned, and an arm raised to 90 points at them. In a spin the
-- limbs ride along with the body instead.
local dashLegs: () -> { [string]: CFrame }
local function build(get: Get, spin: boolean?): { [string]: CFrame }
	local yaw, wy = get(1, 2, LEAD_ROOT), get(2, 2, LEAD_WAIST)
	local pitch, wp = get(1, 1, LEAD_ROOT), get(2, 1, LEAD_WAIST)
	local lean = CFrame.Angles(rad(pitch), 0, 0) * CFrame.Angles(0, 0, rad(get(1, 3, LEAD_ROOT)))
	local bow = CFrame.Angles(rad(wp), 0, 0) * CFrame.Angles(0, 0, rad(get(2, 3, LEAD_WAIST)))
	local unhip = CFrame.Angles(0, -rad(yaw), 0)
	local o: { [string]: CFrame } = {}
	o.Rt = CFrame.new(get(1, 4, LEAD_ROOT), get(1, 5, LEAD_ROOT), get(1, 6, LEAD_ROOT)) * lean * CFrame.Angles(0, rad(yaw), 0)
	o.W = unhip * bow * CFrame.Angles(0, rad(yaw + wy), 0)
	-- Eyes on the opponent: the neck undoes what the hips and chest did, within reason.
	local turn = ((yaw + wy + 180) % 360) - 180
	local tip = ((pitch + wp + 180) % 360) - 180
	o.N = CFrame.Angles(0, rad(math.clamp(-turn * 0.9 + get(3, 2, 0), -78, 78)), 0) * CFrame.Angles(rad(math.clamp(-tip * 0.6 + get(3, 1, 0), -45, 45)), 0, rad(get(3, 3, 0)))
	local armFrame = if spin then CFrame.identity else CFrame.Angles(0, -rad(yaw + wy), 0)
	local legFrame = if spin then CFrame.identity else unhip
	for side, s in { R = 1, L = -1 } do
		local arm, leg = if s == 1 then 4 else 5, if s == 1 then 6 else 7
		o[side .. "S"] = armFrame * limb(get(arm, 1, 0), get(arm, 2, 0), get(arm, 4, 0), s)
		o[side .. "E"] = CFrame.Angles(rad(get(arm, 3, -LAG_ELBOW)), 0, 0)
		o[side .. "W"] = CFrame.Angles(rad(get(arm, 5, -LAG_WRIST)), 0, 0)
		o[side .. "H"] = legFrame * limb(get(leg, 1, LEAD_WAIST), get(leg, 2, LEAD_WAIST), get(leg, 4, LEAD_WAIST), s)
		o[side .. "K"] = CFrame.Angles(-rad(get(leg, 3, 0)), 0, 0)
		-- The foot also rolls level when the leg is set wide.
		o[side .. "A"] = CFrame.Angles(rad(get(leg, ANKLE, 0)), 0, rad(-get(leg, 2, 0) * s * 0.6))
	end
	return o
end
local dashPose: { [string]: CFrame }? = nil
function dashLegs(): { [string]: CFrame }
	local made = dashPose or build(function(g, n) return at(Clips.Moves.dash.keys, 1.6, g, n) end, false)
	dashPose = made
	return made
end
local function still(key: Clips.Key): { [string]: CFrame }
	return build(function(g, n) return key.g[g][n] end)
end
local STANCE: { [string]: { [string]: CFrame } } = {}
for e, key in Clips.Stance do STANCE[e] = still(key) end
local GUARD = still(Clips.Guard)
local RISING: { [string]: { [string]: CFrame } }, FALLING: { [string]: { [string]: CFrame } } = {}, {}
for e, pair in Clips.Air do RISING[e], FALLING[e] = still(pair[1]), still(pair[2]) end
-- For whoever poses a body outside a fight (client/looks/Play).
Anim.Tools = { joints = jointsOf, at = at, build = build }
local function clip0(r: Rig): boolean return r.clip ~= nil or r.act ~= nil end

-- How far the hips must sink so the feet, or a body lying down, touch the ground.
local THIGH, SHIN, FOOT = 1.18, 1.0, 0.55
local function sink(cur: { [string]: CFrame }): number
	local root = cur.Rt.Rotation
	-- Back or chest when lying, head when upside down.
	local low = math.max(0.75 * math.abs(root.LookVector.Y), -2.6 * root.UpVector.Y)
	for _, side in { "R", "L" } do
		local thigh = root * cur[side .. "H"]
		local shin = thigh * cur[side .. "K"]
		local foot = shin * cur[side .. "A"]
		low = math.max(low, THIGH * thigh.UpVector.Y + SHIN * shin.UpVector.Y + FOOT * foot.UpVector.Y)
	end
	return math.max(0, THIGH + SHIN + FOOT - low)
end
(Anim.Tools :: any).sink = sink

-- Where the spine, the head and the arms of a body will stand `after` seconds from now, by the act it is in:
-- a shot can so be placed once and need not move on when an arm comes up. Nil without an act.
local UPPER = { "Rt", "W", "N", "RS", "RE", "RW", "LS", "LE", "LW" }
function Anim.foresee(model: Model, after: number): { [BasePart]: CFrame }?
	local r = rigs[model]
	local act = r and r.act
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not r or not act or not root then return nil end
	local keys, then_ = act.keys, r.t + after
	local function when(t: number): number return if t < r.a then keys[1].t * (1 - t / r.a) else t - r.a end
	local now = when(then_)
	local pose = build(function(g, n, lead) return at(keys, when(math.max(0, then_ + lead)), g, n) end, act.spin ~= nil and now > act.spin[1] and now < act.spin[2])
	if r.turn ~= 0 then pose.Rt = CFrame.Angles(0, r.turn, 0) * pose.Rt end
	local intro = EASE.out(math.clamp(then_ / math.max(0.02, r.a * 0.45), 0, 1))
	for key, to in pose do if r.from[key] then pose[key] = r.from[key]:Lerp(to, intro) end end
	pose.Rt = CFrame.new(0, -sink(pose) * (1 - at(keys, now, 1, 7)), 0) * pose.Rt
	local places: { [BasePart]: CFrame } = {}
	for _, key in UPPER do
		local j = r.joints[key]
		if not j then continue end
		local motor = j:IsA("Motor6D")
		local on = if motor then j.Part0 else j.Attachment0 and j.Attachment0.Parent
		local part = if motor then j.Part1 else j.Attachment1 and j.Attachment1.Parent
		if not on or not part then continue end
		local c0, c1 = if motor then j.C0 else j.Attachment0.CFrame, if motor then j.C1 else j.Attachment1.CFrame
		places[part] = (places[on] or on.CFrame) * c0 * pose[key] * c1:Inverse()
	end
	return places
end

RunService.PreSimulation:Connect(function(dt)
	local real = dt
	for _, r in rigs do
		if r.held then r.held[1].CFrame, r.held = r.held[2], nil end
	end
	dt *= Tempo.rate
	for model, r in rigs do
		if not model.Parent then rigs[model] = nil; continue end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = model:FindFirstChildOfClass("Humanoid")
		if not root or not hum then continue end
		r.wait -= dt
		-- An avatar that finishes loading late swaps its body parts, joints included.
		for _, key in { "Rt", "W", "RS", "LS", "RH", "LH" } do
			local j = r.joints[key]
			if not j or not j:IsDescendantOf(model) then r.joints = jointsOf(model); break end
		end
		r.jolt *= math.exp(-dt * 13)
		r.recoil = math.max(0, r.recoil - dt * 4.5)
		local ahead = if r.lead then Lead.off(r.lead, root.Position, os.clock()) else nil
		if not ahead then r.lead = nil end
		r.led = ahead or Vector3.zero
		local stands = root.Position + r.led -- where the body would be drawn, but for a hold on the blow
		-- Held on the blow while the rules already carry the body off, then released.
		local way = r.act and r.act.way
		if way and r.pinAt then
			local now, share = r.t - r.a, 1
			for i = 2, #way do
				if now < way[i][1] then
					local a, b = way[i - 1], way[i]
					share = a[2] + (b[2] - a[2]) * math.clamp((now - a[1]) / (b[1] - a[1]), 0, 1)
					break
				end
			end
			r.pin = math.max(0, r.pin - dt)
			r.slip = (r.pinAt - stands) * Vector3.new(1 - share, 1 - math.min(1, share * 3), 1 - share)
		elseif r.pin > 0 and r.pinAt then
			r.pin -= dt
			r.slip = r.pinAt - stands
			if r.pin <= 0 then r.pinAt = nil end
		elseif r.slip ~= Vector3.zero then
			r.slip *= math.exp(-dt * 17)
			if r.slip.Magnitude < 0.05 then r.slip = Vector3.zero end
		end
		local drawn, late = root.Position + r.slip + r.led, Vector3.zero
		local moved = (root.Position - r.stood).Magnitude
		-- Another player's or a bot's body can arrive in one leap: it stood still while its dash was on the way
		-- to this device, and then stands 5 to 16 studs further on. That leap is drawn as a quick run instead.
		local leap = moved > LEAP and moved < ELSEWHERE * 1.7 and moved / math.max(real, 1 / 240) > LEAPING and model ~= Players.LocalPlayer.Character and not r.lead and r.led == Vector3.zero and r.slip == Vector3.zero -- a pushed body is drawn ahead already
		if r.seen and (moved < ELSEWHERE or leap) then
			local go, most = drawn - r.seen, if leap then QUICKEST * real else math.max(QUICKEST * real, moved * 1.1)
			if go.Magnitude > most then late = go.Unit * most - go end
		end
		r.seen, r.stood = drawn + late, root.Position
		-- A body moved elsewhere takes its next step after the pose is set: allow for it, or the lead
		-- would run ahead by that step. (Moving the root itself instead stops Roblox from updating it.)
		local step = if ahead then root.AssemblyLinearVelocity * Vector3.new(1, 0, 1) * math.min(dt, 1 / 30) else Vector3.zero
		local away = root.CFrame:VectorToObjectSpace(r.offset + r.slip + r.led + late + r.jolt - step)
		if r.freeze > 0 and r.wait <= 0 then
			r.freeze -= dt
			for key, j in r.joints do if r.cur[key] then j.Transform = r.cur[key] end end
			if r.joints.Rt and r.cur.Rt then
				r.joints.Rt.Transform = CFrame.new(away) * CFrame.new((math.random() - 0.5) * r.shake, -r.drop, (math.random() - 0.5) * r.shake) * r.cur.Rt
			end
			continue
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		-- Throw the weight into the run: forward and sideways, more with speed.
		local go = root.CFrame:VectorToObjectSpace(Vector3.new(v.X, 0, v.Z))
		local lean = if clip0(r) or r.guard then Vector3.zero else Vector3.new(math.clamp(go.Z * 1.25, -24, 14), 0, math.clamp(-go.X * 0.95, -17, 17))
		r.lean = r.lean:Lerp(lean, math.min(1, dt * 9))
		local flying = hum.FloorMaterial == Enum.Material.Air and not root.Anchored
		r.air += ((if flying and not clip0(r) then 1 else 0) - r.air) * math.min(1, dt * (if flying then 9 else 16))
		-- Stance shows when nearly still; running keeps the legs on the walk cycle.
		r.stance += ((if speed < 3 then 1 else 0.35) - r.stance) * math.min(1, dt * 10)
		if r.clip and r.clip.land and r.t > 0.3 and v.Y < 2 and hum.FloorMaterial ~= Enum.Material.Air and r.led.Y < 1 then -- not while it is still drawn in the air
			Anim.play(model, r.clip.land, 0.06, 0.14, 0.26)
		end
		-- A body thrown forward late, when its dash or rush has already played out, still needs the pose:
		-- on the ground or in the air, and also when it already guards or has just swapped its element.
		if speed > 48 and not r.clip and not r.act and not HURTS[r.name or ""] then Anim.play(model, "dash", 0.05, 0.12, 0.14) end
		local clip = r.clip
		-- A strike's own legs lunge wider than a dash's: from just before its contact on they are the ones to show.
		local lunging = r.act ~= nil and string.find(r.name or "", "Strike") ~= nil and r.t > r.a * 0.6
		local rushing = speed > 40 and os.clock() - r.dashed < 0.6 and not lunging and r.name ~= "dash" and (r.clip ~= nil or r.act ~= nil) and not HURTS[r.name or ""]
		r.rush += ((if rushing then 1 else 0) - r.rush) * math.min(1, dt * 22)
		local pose: { [string]: CFrame }? = nil
		local intro, melt, off = 1, 0, 0
		if clip then
			if not r.paused then r.t += dt end
			local t, keys = r.t, clip.keys
			local p = phase(r, t)
			if r.hold then p = math.min(p, keys[#keys].t) end
			pose = build(function(g, n, lead)
				local v = at(keys, if r.hold and p >= keys[#keys].t then p else phase(r, t + lead), g, n)
				if r.snap and n <= 2 then
					local s = (t + lead - r.a) / 0.1
					if s > 0 and s < 2.4 then v += carry(keys, g, n) * 0.13 * math.sin(s * math.pi / 1.2) * math.exp(-s) * 1.8 end
					if n == 2 then v *= if g == 1 then r.wide elseif g == 2 then 1.25 else 1 end
				end
				return v
			end, clip.spin)
			off = at(keys, p, 1, 7)
			-- Arrive at the first key from wherever the body was.
			intro = EASE[keys[1].ease](math.clamp(p / keys[1].t, 0, 1))
			if not r.hold and p > clip.out then melt = EASE.io((p - clip.out) / (3 - clip.out)) end
			if not r.hold and p >= 3 then r.clip = nil end
		end
		local act = r.act
		if act then
			if not r.paused then r.t += dt end
			local keys = act.keys
			-- Seconds from contact; the wind-up is squeezed into the startup.
			local function when(t: number): number return if t < r.a then keys[1].t * (1 - t / r.a) else t - r.a end
			local now = when(r.t)
			local raw = build(function(g, n, lead) return at(keys, when(math.max(0, r.t + lead)), g, n) end, act.spin ~= nil and now > act.spin[1] and now < act.spin[2])
			off = at(keys, now, 1, 7)
			-- Limbs trail: they are pushed against the way the body is swinging.
			local loose = act.loose or 0
			local start = act.limp or 0.1
			if loose > 0 and now > start then
				local wave, hit = r.t * 21, math.max(0, 1 - (now - start) / (act.limp and 1.2 or 0.6)) * loose
				raw.RS *= CFrame.Angles(rad(26 * math.sin(wave) * hit), 0, rad(16 * math.sin(wave * 0.7) * hit))
				raw.LS *= CFrame.Angles(rad(26 * math.sin(wave + 1.9) * hit), 0, rad(16 * math.sin(wave * 0.8 + 1) * hit))
				raw.RE *= CFrame.Angles(rad(22 * (1 + math.sin(wave - 0.9)) * hit), 0, 0)
				raw.LE *= CFrame.Angles(rad(22 * (1 + math.sin(wave + 0.7)) * hit), 0, 0)
				raw.RK *= CFrame.Angles(rad(-20 * (1 + math.sin(wave * 0.9)) * hit), 0, 0)
				raw.LK *= CFrame.Angles(rad(-20 * (1 + math.sin(wave * 0.9 + 2)) * hit), 0, 0)
				raw.N *= CFrame.Angles(rad(18 * math.sin(wave - 1.4) * hit), 0, rad(12 * math.sin(wave * 0.6) * hit))
			end
			if r.turn ~= 0 then raw.Rt = CFrame.Angles(0, r.turn, 0) * raw.Rt end
			pose = raw
			-- The first key is reached from wherever the body was, in the first third of the startup.
			intro = EASE.out(math.clamp(r.t / math.max(0.02, r.a * 0.45), 0, 1))
			-- Walking off ends the performance early.
			if not act.lies and now > (if act.loose then 0.7 else 0.25) and speed > 6 then r.ran += dt end
			-- An act that ends lying down holds its last pose until the body rises or is struck again.
			melt = if act.lies then 0 else EASE.io(math.clamp(math.max((now - act.melt) / act.over, r.ran / 0.2), 0, 1))
			if melt >= 1 then free(r) end
		end
		local stance = if r.guard then GUARD else STANCE[r.element]
		local idle = Clips.Idle[r.element]
		local beat = (os.clock() + r.seed) * idle[3]
		local bob = (math.sin(beat) * 0.5 - 0.5) * idle[1]
		for key, j in r.joints do
			-- What the walk cycle wants. If it wrote nothing this frame, the joint still holds
			-- our own last pose, and building on that would sink the body into the floor.
			local base: CFrame = j.Transform
			if base == r.wrote[key] then base = CFrame.identity end
			local leg = LEG[key]
			local k = if r.guard and not leg then 1 elseif leg then math.clamp((r.stance - 0.35) / 0.65, 0, 1) else r.stance
			local rest = stance[key]
			if key == "W" then rest *= CFrame.Angles(rad(math.sin(beat) * 1.6), rad(math.sin(beat * 0.5) * idle[2]), 0)
			elseif key == "RS" or key == "LS" then rest *= CFrame.Angles(rad(math.sin(beat - 0.7) * (1.5 + idle[2] * 0.8)), 0, 0) end
			local target = base:Lerp(rest, k)
			if r.air > 0.02 and not r.guard then target = target:Lerp((if v.Y > 4 then RISING else FALLING)[r.element][key], r.air) end
			if key == "Rt" then target *= CFrame.Angles(rad(r.lean.X), 0, rad(r.lean.Z)) elseif key == "W" then target *= CFrame.Angles(rad(r.lean.X * 0.4), 0, rad(r.lean.Z * 0.3)) elseif key == "N" then target *= CFrame.Angles(rad(-r.lean.X * 0.9), 0, 0) end
			local prev = r.cur[key]
			if pose then
				local to = pose[key]
				if intro < 1 then to = (r.from[key] or base):Lerp(to, intro) end
				target = if melt > 0 then to:Lerp(target, melt) else to
				if r.rush > 0.02 and leg and key ~= "Rt" then target = target:Lerp(dashLegs()[key] or target, r.rush * 0.85) end
			elseif prev then
				target = prev:Lerp(target, math.min(1, dt * 14)) -- stances ease, attacks snap
			end
			r.cur[key] = target
			if r.recoil > 0 then
				local back = r.recoil * r.recoil * (3 - 2 * r.recoil)
				if key == "W" then target *= CFrame.Angles(rad(24 * back), rad(10 * back), 0)
				elseif key == "N" then target *= CFrame.Angles(rad(14 * back), 0, 0)
				elseif key == "RS" or key == "LS" then target *= CFrame.Angles(rad(26 * back), 0, 0)
				elseif key == "RE" or key == "LE" then target *= CFrame.Angles(rad(18 * back), 0, 0) end
			end
			j.Transform = target
		end
		-- Plant the feet: not in the air, and not while the walk cycle has the legs.
		local grounded = root.Anchored or hum.FloorMaterial ~= Enum.Material.Air or (clip ~= nil and clip.floor == true) or act ~= nil
		local want = if grounded and (clip ~= nil or act ~= nil or r.stance > 0.9) and r.cur.RH and r.cur.LH then sink(r.cur) * (1 - off * (1 - melt)) else 0
		if grounded and not clip and not act and r.stance > 0.9 then want -= bob end
		r.drop += (want - r.drop) * math.min(1, dt * (if clip or act then 45 else 16))
		if r.joints.Rt then r.joints.Rt.Transform = CFrame.new(away) * CFrame.new(0, -r.drop, 0) * r.cur.Rt end
		for key, j in r.joints do r.wrote[key] = j.Transform end
	end
end)
-- The picture is drawn from where the body stands now and the pose set one step ago. A body that has
-- just arrived in one leap (see LEAP) would so be seen at its new place for one picture and then pulled
-- back to run there: hold it where it was drawn until the pose above takes the run over.
RunService.PreRender:Connect(function(dt)
	local mine = Players.LocalPlayer.Character
	for model, r in rigs do
		if model == mine or not r.seen then continue end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local rt = r.joints.Rt
		if not root or not rt then continue end
		local step = root.Position - r.stood
		local moved = step.Magnitude
		if moved > LEAP and moved < ELSEWHERE * 1.7 and moved / math.max(dt, 1 / 240) > LEAPING and not r.lead and r.led == Vector3.zero and r.slip == Vector3.zero then
			-- Roblox does not use a Transform set now for the picture about to be drawn (seen in Studio);
			-- the joint's attachment in the root it does use. It is put back at the next PreSimulation.
			local back = CFrame.new(root.CFrame:VectorToObjectSpace(-step))
			local a = (rt :: any):IsA("AnimationConstraint") and (rt :: any).Attachment0
			if a then
				if not r.held then r.held = { a, a.CFrame } end
				a.CFrame = back * a.CFrame
			else
				rt.Transform = back * rt.Transform
				if r.wrote then r.wrote.Rt = rt.Transform end
			end
		end
	end
end)
return Anim
