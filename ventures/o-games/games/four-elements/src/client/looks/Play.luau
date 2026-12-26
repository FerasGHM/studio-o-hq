--!strict
-- Plays the Dances on R15 bodies outside a fight, on top of whatever Roblox's own animations do.
--   Play.start(model, name, element?)   an emote ends by itself or when its owner walks off; a win pose stays
--   Play.stop(model)                    lets go over a quarter of a second
-- In a fight the bodies belong to fx/Anim; it is told to let go before anything here starts.
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Anim = require(Client.fx.Anim)
local Dances = require(script.Parent.Dances)
local Props = require(script.Parent.Props)
local Play = {}
type On = { model: Model, dance: Dances.Dance, joints: { [string]: any }, t: number, life: number, k: number, out: boolean, held: boolean, wrote: { [string]: CFrame }, prop: Props.Prop? }
local on: { [Model]: On } = {}
local IN, OUT, WALK = 0.18, 0.25, 4 -- seconds to take hold and to let go; studs a second that count as walking off
local FLAT = Vector3.new(1, 0, 1)

local function drop(o: On)
	if o.prop then o.prop.stop(); o.prop = nil end
end
function Play.start(model: Model, name: string, element: string?): boolean
	local dance = Dances[name]
	if not dance or not model:FindFirstChild("HumanoidRootPart") then return false end
	local was = on[model]
	if was then drop(was) end
	Anim.detach(model)
	on[model] = {
		model = model, dance = dance, joints = Anim.Tools.joints(model), t = 0, life = 0, k = if was then was.k else 0, out = false, held = false,
		wrote = if was then was.wrote else {}, prop = if dance.prop then Props.make(dance.prop, model, element or "Fire") else nil,
	}
	return true
end
function Play.stop(model: Model)
	local o = on[model]
	if o then o.out = true; drop(o) end
end
function Play.now(model: Model): boolean return on[model] ~= nil and not on[model].out end

local function clock(d: Dances.Dance, t: number): number
	local loop = d.loop
	return if loop and t > loop[2] then loop[1] + (t - loop[2]) % (loop[2] - loop[1]) else t
end
local function step(o: On, dt: number)
	local d = o.dance
	local root = o.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not o.model.Parent or not root then drop(o); on[o.model] = nil; return end
	o.t += dt
	o.life += dt
	local v = root.AssemblyLinearVelocity
	if not d.walk and o.life > 0.2 and ((v * FLAT).Magnitude > WALK or math.abs(v.Y) > 12) then Play.stop(o.model) end
	if d.time and o.life > d.time then Play.stop(o.model) end
	o.k = math.clamp(o.k + dt / (if o.out then -OUT else IN), 0, 1)
	if o.out and o.k <= 0 then
		for _, j in o.joints do j.Transform = CFrame.identity end
		on[o.model] = nil
		return
	end
	-- Walking keeps the legs on Roblox's own cycle.
	local free = d.walk and (v * FLAT).Magnitude > WALK
	local keys, k = d.keys, o.k * o.k * (3 - 2 * o.k)
	local pose = Anim.Tools.build(function(g, n, lead) return Anim.Tools.at(keys, clock(d, math.max(0, o.t + lead)), g, n) end, d.spin)
	local now = clock(d, o.t)
	-- Before the first key the body is still on its way there.
	local hips = CFrame.new(0, -Anim.Tools.sink(pose) * (1 - Anim.Tools.at(keys, now, 1, 7)), 0) * pose.Rt
	for key, j in o.joints do
		local base: CFrame = j.Transform
		if base == o.wrote[key] then base = CFrame.identity end
		local leg = string.sub(key, 2) == "H" or string.sub(key, 2) == "K" or string.sub(key, 2) == "A"
		local to = if key == "Rt" then (if free then CFrame.new(0, -0.7, 0) else hips) else pose[key]
		j.Transform = if to and not (free and leg) then base:Lerp(to, k) else base
		o.wrote[key] = j.Transform
	end
	if o.prop then o.prop.step(o.t, now, o.k) end
end
RunService.PreSimulation:Connect(function(dt)
	for _, o in on do step(o, math.min(dt, 0.1)) end
end)
return Play
