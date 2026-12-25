--!strict
-- Code-driven fight animation for R15 rigs. Each clip is a wind-up pose, a hit
-- pose and an optional follow-through, timed to the move's own startup and
-- recovery so what you see is exactly when it hits. No uploaded assets needed.
local RunService = game:GetService("RunService")
local Anim = {}

-- Joint keys, degrees as {x, y, z}. Arms: +x raises forward. Hips: +x lifts the leg.
local JOINT = { Rt = "Root", W = "Waist", N = "Neck", RS = "RightShoulder", RE = "RightElbow", RW = "RightWrist", LS = "LeftShoulder", LE = "LeftElbow", LW = "LeftWrist", RH = "RightHip", RK = "RightKnee", RA = "RightAnkle", LH = "LeftHip", LK = "LeftKnee", LA = "LeftAnkle" }
type Pose = { [string]: { number } }
type Clip = { wind: Pose, hit: Pose, follow: Pose?, spin: number?, floor: boolean? }

local STANCE: { [string]: Pose } = {
	Fire = { Rt = { 0, 24, 0 }, W = { -6, -10, 0 }, RS = { 48, 0, 12 }, RE = { 88, 0, 0 }, LS = { 66, 0, -8 }, LE = { 74, 0, 0 }, RH = { -14, 0, 8 }, RK = { -18, 0, 0 }, LH = { 24, 0, -6 }, LK = { -26, 0, 0 } },
	Water = { Rt = { 0, 34, 0 }, W = { 0, -18, 0 }, RS = { 34, 0, 34 }, RE = { 46, 0, 0 }, LS = { 74, 0, -20 }, LE = { 30, 0, 0 }, RH = { -20, 0, 10 }, RK = { -24, 0, 0 }, LH = { 26, 0, -8 }, LK = { -34, 0, 0 } },
	Earth = { Rt = { -4, 0, 0 }, W = { -4, 0, 0 }, RS = { 58, 0, 24 }, RE = { 96, 0, 0 }, LS = { 58, 0, -24 }, LE = { 96, 0, 0 }, RH = { 30, 0, 24 }, RK = { -52, 0, 0 }, LH = { 30, 0, -24 }, LK = { -52, 0, 0 } },
	Air = { Rt = { 0, 44, 0 }, W = { 4, -26, 0 }, RS = { 22, 0, 44 }, RE = { 62, 0, 0 }, LS = { 88, 0, -10 }, LE = { 18, 0, 0 }, RH = { -6, 0, 6 }, RK = { -10, 0, 0 }, LH = { 34, 0, -4 }, LK = { -58, 0, 0 } },
}
local CLIPS: { [string]: Clip } = {
	jabR = { wind = { Rt = { 0, -34, 0 }, W = { 0, -26, 0 }, RS = { 10, 0, 34 }, RE = { 128, 0, 0 }, LS = { 74, 0, -10 }, LE = { 64, 0, 0 }, RH = { -26, 0, 6 }, RK = { -20, 0, 0 }, LH = { 18, 0, 0 }, LK = { -20, 0, 0 } },
		hit = { Rt = { -8, 38, 0 }, W = { -8, 30, 0 }, N = { 0, -40, 0 }, RS = { 94, 0, -8 }, RE = { 4, 0, 0 }, LS = { 16, 0, -28 }, LE = { 118, 0, 0 }, RH = { -36, 0, 4 }, RK = { -6, 0, 0 }, LH = { 44, 0, 0 }, LK = { -44, 0, 0 } } },
	hook = { wind = { Rt = { 0, 40, 6 }, W = { 0, 38, 0 }, LS = { 58, 0, -74 }, LE = { 78, 0, 0 }, RS = { 60, 0, 10 }, RE = { 90, 0, 0 }, LH = { -18, 0, -8 }, RH = { 22, 0, 6 }, RK = { -26, 0, 0 } },
		hit = { Rt = { -4, -48, -6 }, W = { -4, -42, 0 }, N = { 0, 50, 0 }, LS = { 92, 0, 36 }, LE = { 62, 0, 0 }, RS = { 20, 0, 34 }, RE = { 110, 0, 0 }, LH = { -30, 0, -6 }, LK = { -8, 0, 0 }, RH = { 40, 0, 4 }, RK = { -42, 0, 0 } } },
	upper = { wind = { Rt = { -24, -30, 0 }, W = { -26, -20, 0 }, RS = { -24, 0, 18 }, RE = { 74, 0, 0 }, LS = { 60, 0, -10 }, LE = { 84, 0, 0 }, RH = { 52, 0, 8 }, RK = { -84, 0, 0 }, LH = { 58, 0, -8 }, LK = { -78, 0, 0 } },
		hit = { Rt = { 14, 26, 0 }, W = { 22, 22, 0 }, N = { 22, 0, 0 }, RS = { 172, 0, -6 }, RE = { 24, 0, 0 }, LS = { -28, 0, -26 }, LE = { 58, 0, 0 }, RH = { -24, 0, 4 }, RK = { -4, 0, 0 }, LH = { 34, 0, 0 }, LK = { -64, 0, 0 } } },
	kick = { wind = { Rt = { 8, -40, 0 }, W = { -14, -18, 0 }, RH = { 84, 0, 16 }, RK = { -118, 0, 0 }, LH = { 6, 0, 0 }, LK = { -18, 0, 0 }, RS = { -20, 0, 50 }, RE = { 58, 0, 0 }, LS = { 70, 0, -30 }, LE = { 58, 0, 0 } },
		hit = { Rt = { 24, 30, 0 }, W = { 14, 22, 0 }, RH = { 106, 0, 4 }, RK = { -2, 0, 0 }, RA = { -34, 0, 0 }, LH = { -20, 0, 0 }, LK = { -12, 0, 0 }, RS = { -46, 0, 46 }, RE = { 28, 0, 0 }, LS = { 40, 0, -64 }, LE = { 40, 0, 0 } } },
	heel = { wind = { Rt = { 26, 0, 0 }, W = { 14, 0, 0 }, RH = { 148, 0, 0 }, RK = { -10, 0, 0 }, LH = { -10, 0, 0 }, LK = { -52, 0, 0 }, RS = { 40, 0, 86 }, LS = { 40, 0, -86 } },
		hit = { Rt = { -30, 0, 0 }, W = { -26, 0, 0 }, RH = { 26, 0, 0 }, RK = { 0, 0, 0 }, LH = { 66, 0, 0 }, LK = { -104, 0, 0 }, RS = { -52, 0, 40 }, LS = { -52, 0, -40 } } },
	palms = { wind = { Rt = { 4, 0, 0 }, W = { 12, 0, 0 }, RS = { 44, 0, 34 }, RE = { 132, 0, 0 }, RW = { -50, 0, 0 }, LS = { 44, 0, -34 }, LE = { 132, 0, 0 }, LW = { -50, 0, 0 }, RH = { -22, 0, 8 }, RK = { -12, 0, 0 }, LH = { 22, 0, -8 }, LK = { -30, 0, 0 } },
		hit = { Rt = { -18, 0, 0 }, W = { -16, 0, 0 }, N = { 20, 0, 0 }, RS = { 98, 0, 6 }, RE = { 4, 0, 0 }, RW = { 62, 0, 0 }, LS = { 98, 0, -6 }, LE = { 4, 0, 0 }, LW = { 62, 0, 0 }, RH = { -40, 0, 8 }, RK = { -4, 0, 0 }, LH = { 52, 0, -6 }, LK = { -54, 0, 0 } } },
	sweep = { wind = { Rt = { 0, -58, 0 }, W = { 4, -46, 0 }, N = { 0, 60, 0 }, RS = { 60, 0, 98 }, RE = { 30, 0, 0 }, LS = { 84, 0, 46 }, LE = { 48, 0, 0 }, RH = { 20, 0, 16 }, RK = { -48, 0, 0 }, LH = { 10, 0, -14 }, LK = { -26, 0, 0 } },
		hit = { Rt = { -10, 54, 0 }, W = { -8, 48, 0 }, N = { 0, -60, 0 }, RS = { 88, 0, -44 }, RE = { 8, 0, 0 }, LS = { 34, 0, -94 }, LE = { 14, 0, 0 }, RH = { -26, 0, 10 }, RK = { -10, 0, 0 }, LH = { 48, 0, -10 }, LK = { -56, 0, 0 } } },
	lift = { wind = { Rt = { -34, 0, 0 }, W = { -34, 0, 0 }, N = { 40, 0, 0 }, RS = { 34, 0, 16 }, RE = { 18, 0, 0 }, LS = { 34, 0, -16 }, LE = { 18, 0, 0 }, RH = { 78, 0, 18 }, RK = { -104, 0, 0 }, LH = { 78, 0, -18 }, LK = { -104, 0, 0 } },
		hit = { Rt = { 12, 0, 0 }, W = { 18, 0, 0 }, N = { 14, 0, 0 }, RS = { 158, 0, 26 }, RE = { 22, 0, 0 }, LS = { 158, 0, -26 }, LE = { 22, 0, 0 }, RH = { 8, 0, 18 }, RK = { -16, 0, 0 }, LH = { 8, 0, -18 }, LK = { -16, 0, 0 } } },
	stomp = { wind = { Rt = { 8, 0, 0 }, W = { 12, 0, 0 }, RH = { 104, 0, 22 }, RK = { -92, 0, 0 }, LH = { 10, 0, -8 }, LK = { -22, 0, 0 }, RS = { 150, 0, 34 }, RE = { 58, 0, 0 }, LS = { 150, 0, -34 }, LE = { 58, 0, 0 } },
		hit = { Rt = { -22, 0, 0 }, W = { -30, 0, 0 }, N = { 34, 0, 0 }, RH = { 62, 0, 30 }, RK = { -84, 0, 0 }, LH = { 62, 0, -30 }, LK = { -84, 0, 0 }, RS = { 22, 0, 14 }, RE = { 8, 0, 0 }, LS = { 22, 0, -14 }, LE = { 8, 0, 0 } } },
	rush = { wind = { Rt = { -20, -20, 0 }, W = { -16, 0, 0 }, RS = { -40, 0, 20 }, RE = { 96, 0, 0 }, LS = { 44, 0, 0 }, LE = { 108, 0, 0 }, RH = { 62, 0, 0 }, RK = { -96, 0, 0 }, LH = { 24, 0, 0 }, LK = { -72, 0, 0 } },
		hit = { Rt = { -52, 14, 0 }, W = { -10, 20, 0 }, N = { 48, 0, 0 }, RS = { 128, 0, 0 }, RE = { 6, 0, 0 }, LS = { -34, 0, -20 }, LE = { 30, 0, 0 }, RH = { -36, 0, 0 }, RK = { -14, 0, 0 }, LH = { 50, 0, 0 }, LK = { -88, 0, 0 } } },
	spin = { spin = 720, wind = { Rt = { 0, -60, 0 }, W = { 0, -34, 0 }, RS = { 70, 0, 30 }, RE = { 88, 0, 0 }, LS = { 70, 0, -30 }, LE = { 88, 0, 0 }, RH = { 40, 0, 0 }, RK = { -70, 0, 0 }, LH = { 24, 0, 0 }, LK = { -46, 0, 0 } },
		hit = { Rt = { 0, 0, 0 }, W = { 0, 24, 0 }, RS = { 40, 0, 96 }, RE = { 8, 0, 0 }, LS = { 40, 0, -96 }, LE = { 8, 0, 0 }, RH = { 26, 0, 14 }, RK = { -40, 0, 0 }, LH = { -14, 0, -10 }, LK = { -34, 0, 0 } } },
	hurt = { wind = { Rt = { 18, 14, 0 }, W = { 26, 16, 0 }, N = { 30, 0, 0 }, RS = { -30, 0, 40 }, RE = { 40, 0, 0 }, LS = { -16, 0, -46 }, LE = { 52, 0, 0 }, RH = { 26, 0, 0 }, RK = { -34, 0, 0 }, LH = { -8, 0, 0 }, LK = { -20, 0, 0 } },
		hit = { Rt = { 10, 8, 0 }, W = { 12, 8, 0 }, N = { -10, 0, 0 }, RS = { 20, 0, 24 }, RE = { 54, 0, 0 }, LS = { 24, 0, -24 }, LE = { 60, 0, 0 }, RH = { 14, 0, 0 }, RK = { -30, 0, 0 }, LH = { 4, 0, 0 }, LK = { -26, 0, 0 } } },
	fly = { wind = { Rt = { 74, 0, 10 }, W = { -14, 0, 0 }, N = { -24, 0, 0 }, RS = { 96, 0, 40 }, RE = { 18, 0, 0 }, LS = { 96, 0, -40 }, LE = { 18, 0, 0 }, RH = { 62, 0, 8 }, RK = { -34, 0, 0 }, LH = { 44, 0, -8 }, LK = { -56, 0, 0 } },
		hit = { Rt = { 88, 0, 0 }, W = { 0, 0, 0 }, RS = { 60, 0, 70 }, RE = { 20, 0, 0 }, LS = { 60, 0, -70 }, LE = { 20, 0, 0 }, RH = { 18, 0, 12 }, RK = { -22, 0, 0 }, LH = { 10, 0, -12 }, LK = { -30, 0, 0 } } },
	-- Flat on the back, then rolling up to the feet.
	lie = { floor = true, wind = { Rt = { 88, 0, 0 }, RS = { 40, 0, 66 }, RE = { 24, 0, 0 }, LS = { 40, 0, -66 }, LE = { 24, 0, 0 }, RH = { 14, 0, 12 }, RK = { -20, 0, 0 }, LH = { 8, 0, -12 }, LK = { -14, 0, 0 } },
		hit = { Rt = { 90, 0, 0 }, N = { -6, 0, 0 }, RS = { 24, 0, 74 }, RE = { 14, 0, 0 }, LS = { 24, 0, -74 }, LE = { 14, 0, 0 }, RH = { 6, 0, 12 }, RK = { -12, 0, 0 }, LH = { 28, 0, -10 }, LK = { -52, 0, 0 } } },
	rise = { wind = { Rt = { 34, 0, 0 }, W = { -30, 0, 0 }, N = { -14, 0, 0 }, RS = { -34, 0, 26 }, RE = { 16, 0, 0 }, LS = { 40, 0, -20 }, LE = { 60, 0, 0 }, RH = { 96, 0, 10 }, RK = { -120, 0, 0 }, LH = { 74, 0, -10 }, LK = { -116, 0, 0 } },
		hit = { Rt = { -20, 0, 0 }, W = { -14, 0, 0 }, N = { 20, 0, 0 }, RS = { 30, 0, 16 }, RE = { 70, 0, 0 }, LS = { 30, 0, -16 }, LE = { 70, 0, 0 }, RH = { 78, 0, 10 }, RK = { -96, 0, 0 }, LH = { 60, 0, -10 }, LK = { -84, 0, 0 } } },
	guard = { wind = { W = { -8, 0, 0 }, RS = { 92, 0, -18 }, RE = { 104, 0, 0 }, LS = { 92, 0, 18 }, LE = { 104, 0, 0 } }, hit = { Rt = { -6, 0, 0 }, W = { -12, 0, 0 }, N = { -8, 0, 0 }, RS = { 96, 0, -26 }, RE = { 112, 0, 0 }, LS = { 96, 0, 26 }, LE = { 112, 0, 0 }, RH = { 24, 0, 10 }, RK = { -44, 0, 0 }, LH = { 34, 0, -10 }, LK = { -50, 0, 0 } } },
	win = { wind = { Rt = { -10, 0, 0 }, W = { -14, 0, 0 }, RS = { 30, 0, 20 }, RE = { 110, 0, 0 }, LS = { 30, 0, -20 }, LE = { 110, 0, 0 } }, hit = { W = { 14, 0, 0 }, N = { 16, 0, 0 }, RS = { 176, 0, 16 }, RE = { 10, 0, 0 }, LS = { 10, 0, -30 }, LE = { 96, 0, 0 } } },
}
local USE: { [string]: string } = {
	FireStrike1 = "jabR", FireStrike2 = "hook", FireStrike3 = "kick", FireStrike4 = "palms",
	WaterStrike1 = "sweep", WaterStrike2 = "hook", WaterStrike3 = "sweep", WaterStrike4 = "lift",
	EarthStrike1 = "palms", EarthStrike2 = "jabR", EarthStrike3 = "stomp", EarthStrike4 = "upper",
	AirStrike1 = "kick", AirStrike2 = "spin", AirStrike3 = "jabR", AirStrike4 = "upper",
	EmberRush = "rush", FlareBurst = "palms", CinderKick = "upper", Firebomb = "sweep", Inferno = "palms",
	TideWhip = "sweep", Geyser = "lift", Slipstream = "rush", Undertow = "stomp", GreatWave = "sweep",
	StoneShot = "palms", Pillar = "lift", Bulwark = "lift", Quake = "stomp", Upheaval = "stomp",
	GustPalm = "palms", Cyclone = "spin", Skystep = "rush", Crescent = "sweep", Tempest = "spin",
}
local AIR_USE: { [string]: string } = { EmberRush = "heel", CinderKick = "spin", Quake = "heel" }

type Rig = {
	model: Model, joints: { [string]: any }, element: string, stance: number, guard: boolean,
	clip: Clip?, t: number, a: number, b: number, c: number, hold: boolean, freeze: number, drop: number, cur: { [string]: CFrame },
}
local rigs: { [Model]: Rig } = {}

function Anim.attach(model: Model, element: string)
	local joints: { [string]: any } = {}
	for key, name in JOINT do
		for _, d in model:GetDescendants() do
			if d.Name == name and (d:IsA("Motor6D") or d:IsA("AnimationConstraint")) then joints[key] = d end
		end
	end
	rigs[model] = { model = model, joints = joints, element = element, stance = 0, guard = false, clip = nil, t = 0, a = 0, b = 0, c = 0, hold = false, freeze = 0, drop = 0, cur = {} }
end
function Anim.detach(model: Model) rigs[model] = nil end
function Anim.element(model: Model, e: string) if rigs[model] then rigs[model].element = e end end
function Anim.guard(model: Model, on: boolean) if rigs[model] then rigs[model].guard = on end end
-- Hit-stop: hold the pose for a moment so contact has weight.
function Anim.freeze(model: Model, t: number) if rigs[model] then rigs[model].freeze = math.max(rigs[model].freeze, t) end end

function Anim.play(model: Model, name: string, startup: number, active: number, recovery: number, hold: boolean?)
	local r = rigs[model]
	if not r or not CLIPS[name] then return end
	r.clip, r.t, r.a, r.b, r.c, r.hold = CLIPS[name], 0, startup, active, recovery, hold == true
end
function Anim.move(model: Model, id: string, air: boolean, startup: number, active: number, recovery: number)
	Anim.play(model, (air and AIR_USE[id]) or USE[id] or "jabR", startup, active, recovery)
end
function Anim.stop(model: Model) if rigs[model] then rigs[model].clip = nil end end

local function cf(v: { number }?): CFrame
	return if v then CFrame.Angles(math.rad(v[1]), math.rad(v[2]), math.rad(v[3])) else CFrame.identity
end
local function outBack(x: number): number
	local k = x - 1
	return 1 + 2.4 * k ^ 3 + 1.4 * k ^ 2
end

-- How far the hips must sink so the feet, or a body lying down, touch the ground.
local THIGH, SHIN, FOOT = 1.18, 1.0, 0.55
local function sink(cur: { [string]: CFrame }): number
	local root = cur.Rt
	if not root then return 0 end
	local low = 0.75 * math.abs(root.LookVector.Y) -- back or chest thickness when lying
	for _, side in { "R", "L" } do
		local hip, knee, ankle = cur[side .. "H"], cur[side .. "K"], cur[side .. "A"]
		if hip and knee then
			local thigh = root * hip
			local shin = thigh * knee
			local foot = shin * (ankle or CFrame.identity)
			low = math.max(low, THIGH * thigh.UpVector.Y + SHIN * shin.UpVector.Y + FOOT * foot.UpVector.Y)
		end
	end
	return math.max(0, THIGH + SHIN + FOOT - low)
end

RunService.PreSimulation:Connect(function(dt)
	for model, r in rigs do
		if not model.Parent then rigs[model] = nil; continue end
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then continue end
		if r.freeze > 0 then
			r.freeze -= dt
			for key, j in r.joints do if r.cur[key] then j.Transform = if key == "Rt" then CFrame.new(0, -r.drop, 0) * r.cur[key] else r.cur[key] end end
			continue
		end
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		-- Stance shows when nearly still; running keeps the legs on the walk cycle.
		r.stance += ((if speed < 3 then 1 else 0.35) - r.stance) * math.min(1, dt * 10)
		local clip = r.clip
		local pose: Pose, from: Pose?, mix, weight, spin = {}, nil, 1, 1, 0
		if clip then
			r.t += dt
			local t = r.t
			if t < r.a * 0.7 then
				pose, mix = clip.wind, 1 - (1 - t / (r.a * 0.7)) ^ 3
				weight = math.min(1, t / 0.05)
			elseif t < r.a + 0.03 then
				from, pose = clip.wind, clip.hit
				mix = outBack(math.clamp((t - r.a * 0.7) / (r.a * 0.3 + 0.03), 0, 1))
			elseif t < r.a + r.b + r.c * 0.3 or r.hold then
				pose = clip.follow or clip.hit
			else
				pose = clip.follow or clip.hit
				weight = 1 - math.clamp((t - r.a - r.b - r.c * 0.3) / math.max(0.05, r.c * 0.7), 0, 1)
				if weight <= 0 then r.clip = nil end
			end
			if clip.spin and t > r.a * 0.7 then
				local s = math.clamp((t - r.a * 0.7) / (r.a * 0.3 + r.b), 0, 1)
				spin = clip.spin * (1 - (1 - s) ^ 2)
			end
		end
		local stance = if r.guard then CLIPS.guard.hit else STANCE[r.element]
		local breathe = math.sin(os.clock() * 2.6) * 1.6
		for key, j in r.joints do
			local leg = key == "RH" or key == "RK" or key == "RA" or key == "LH" or key == "LK" or key == "LA" or key == "Rt"
			local base: CFrame = j.Transform -- what the walk cycle wants
			local k = if r.guard and not leg then 1 elseif leg then math.clamp((r.stance - 0.35) / 0.65, 0, 1) else r.stance
			local target = base:Lerp(cf(stance[key]) * (if key == "W" then CFrame.Angles(math.rad(breathe), 0, 0) else CFrame.identity), k)
			if clip then
				local to = cf(pose[key])
				if from then to = cf(from[key]):Lerp(to, mix) end
				if key == "Rt" and spin ~= 0 then to = CFrame.Angles(0, math.rad(spin), 0) * to end
				target = target:Lerp(to, weight)
			end
			-- Fast poses snap, everything else eases, so motion never pops.
			local prev = r.cur[key]
			if prev and spin == 0 then target = prev:Lerp(target, math.min(1, dt * (if clip then 34 else 14))) end
			r.cur[key] = target
			j.Transform = target
		end
		-- Only while the feet should be planted, not in the air or running.
		local hum = model:FindFirstChildOfClass("Humanoid")
		local planted = hum ~= nil and (root.Anchored or hum.FloorMaterial ~= Enum.Material.Air or (clip ~= nil and clip.floor == true)) and (clip ~= nil or r.stance > 0.9)
		r.drop += ((if planted then sink(r.cur) else 0) - r.drop) * math.min(1, dt * 22)
		if r.joints.Rt and r.cur.Rt then r.joints.Rt.Transform = CFrame.new(0, -r.drop, 0) * r.cur.Rt end
	end
end)
return Anim
