--!strict
-- Knockback, dashes and lunges. A plain velocity change is cancelled by the walk
-- controller within a frame, so a constraint holds the speed for HOLD seconds, or
-- until landing when airborne. tests/harness.luau uses the same rules.
-- Whoever simulates the character runs this: the player's client, or the server for bots.
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Push = {}
Push.HOLD, Push.NEAR, Push.APART = 0.22, 4, 3.6

type Body = { root: BasePart, hum: Humanoid, drive: LinearVelocity, t: number, on: boolean, foe: BasePart?, stop: BasePart?, crowd: { BasePart }, weight: VectorForce? }
local bodies: { [Model]: Body } = {}

if RunService:IsServer() then
	PhysicsService:RegisterCollisionGroup("Fighters")
	PhysicsService:CollisionGroupSetCollidable("Fighters", "Fighters", false)
	PhysicsService:RegisterCollisionGroup("Scenery")
	PhysicsService:CollisionGroupSetCollidable("Fighters", "Scenery", false)
end
-- Fighters never block or climb each other; they are kept apart by step() instead.
function Push.group(model: Model)
	local function set(d: Instance) if d:IsA("BasePart") then d.CollisionGroup = "Fighters" end end
	for _, d in model:GetDescendants() do set(d) end
	model.DescendantAdded:Connect(set)
end

local function flat(v: Vector3): Vector3 return Vector3.new(v.X, 0, v.Z) end

function Push.attach(model: Model, foe: Model?)
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	local at = Instance.new("Attachment")
	at.Name = "PushAt"
	at.Parent = root
	local d = Instance.new("LinearVelocity")
	d.Attachment0, d.RelativeTo = at, Enum.ActuatorRelativeTo.World
	d.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	d.PrimaryTangentAxis, d.SecondaryTangentAxis = Vector3.xAxis, Vector3.zAxis
	d.ForceLimitsEnabled, d.Enabled = false, false
	d.Parent = root
	Push.detach(model)
	bodies[model] = { root = root, hum = model:FindFirstChildOfClass("Humanoid") :: Humanoid, drive = d, t = 0, on = false, foe = if foe then foe:FindFirstChild("HumanoidRootPart") :: BasePart? else nil, stop = nil, crowd = {}, weight = nil }
end
-- Everyone in the fight. This body keeps a step away from each of them, not only from its opponent.
function Push.crowd(model: Model, all: { Model })
	local b = bodies[model]
	if not b then return end
	b.crowd = {}
	for _, m in all do
		local root = m ~= model and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then table.insert(b.crowd, root) end
	end
end
-- 1 = ordinary. More makes a body fall faster: a long juggle comes down (rules/Fight.gravity).
function Push.gravity(model: Model, times: number)
	local b = bodies[model]
	if not b then return end
	local w = b.weight
	if not w then
		if times == 1 then return end
		w = Instance.new("VectorForce")
		w.Attachment0, w.RelativeTo, w.ApplyAtCenterOfMass = b.drive.Attachment0, Enum.ActuatorRelativeTo.World, true
		w.Parent = b.root
		b.weight = w
	end
	(w :: VectorForce).Force = Vector3.new(0, -workspace.Gravity * (times - 1) * b.root.AssemblyMass, 0)
end
-- Changes which opponent this body's lunges stop in front of.
function Push.aim(model: Model, foe: Model?)
	local b = bodies[model]
	if b then b.foe = if foe then foe:FindFirstChild("HumanoidRootPart") :: BasePart? else nil end
end
function Push.detach(model: Model)
	local b = bodies[model]
	if not b then return end
	bodies[model] = nil
	if b.weight then b.weight:Destroy() end
	if b.drive.Attachment0 then b.drive.Attachment0:Destroy() end
	b.drive:Destroy()
end
function Push.active(model: Model): boolean return bodies[model] ~= nil and bodies[model].on end

-- Moves a body. Its own lunge or dash (no `by`) stops in front of the opponent it faces. A blow is
-- stopped by nobody, whoever stands in the way; only a pull ends in front of the fighter who pulls.
function Push.hit(model: Model, x: number, y: number, z: number, by: Model?, pull: boolean?)
	local b = bodies[model]
	if not b then return end
	b.stop = if not by then b.foe elseif pull then by:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
	b.drive.PlaneVelocity = Vector2.new(x, z)
	b.drive.Enabled, b.on, b.t = true, true, 0
	local v = b.root.AssemblyLinearVelocity
	b.root.AssemblyLinearVelocity = Vector3.new(x, if y ~= 0 then y else v.Y, z)
	if y > 4 then b.hum:ChangeState(Enum.HumanoidStateType.Freefall) end -- lets go of the floor
end

-- The drive never gives way, so a body driven into a wall was spun by it and shot back across the
-- arena. It goes up to the wall and along it instead, and is not turned while it is thrown.
local solid = RaycastParams.new()
solid.CollisionGroup, solid.RespectCanCollide = "Fighters", true
local function meet(b: Body, dt: number)
	local v = Vector3.new(b.drive.PlaneVelocity.X, 0, b.drive.PlaneVelocity.Y)
	b.root.AssemblyAngularVelocity = Vector3.zero
	if v.Magnitude < 20 then return end
	local model = b.root.Parent :: Instance
	solid.FilterDescendantsInstances = { model }
	local dir = v.Unit
	local size = b.root.Size * 0.9
	local hit = workspace:Blockcast(b.root.CFrame - dir * 0.5, size, dir * (v.Magnitude * math.max(dt, 1 / 60) + 1), solid)
	if not hit or hit.Normal.Y > 0.6 then return end
	local n = flat(hit.Normal)
	if n.Magnitude < 0.1 then return end
	n = n.Unit
	local into = -v:Dot(n)
	if into <= 0 then return end
	-- What is left of the way this step, then only along the wall.
	local rest = math.max(0, hit.Distance - 0.5) / math.max(dt, 1 / 60)
	v += n * (into - math.min(into, rest))
	b.drive.PlaneVelocity = Vector2.new(v.X, v.Z)
	b.root.AssemblyLinearVelocity = Vector3.new(v.X, b.root.AssemblyLinearVelocity.Y, v.Z)
end

RunService.PreSimulation:Connect(function(dt)
	for model, b in bodies do
		if not model.Parent or not b.root.Parent then bodies[model] = nil; continue end
		if b.on then
			b.t += dt
			local v = Vector3.new(b.drive.PlaneVelocity.X, 0, b.drive.PlaneVelocity.Y)
			local gap = if b.stop and b.stop.Parent then flat(b.stop.Position - b.root.Position) else nil
			if gap and gap.Magnitude < Push.NEAR and v:Dot(gap) > 0 then b.drive.PlaneVelocity = Vector2.zero end
			meet(b, dt)
			if b.t >= Push.HOLD and (b.hum.FloorMaterial ~= Enum.Material.Air or b.t > 1.6) then
				b.on, b.drive.Enabled = false, false
				b.root.AssemblyLinearVelocity = Vector3.new(0, b.root.AssemblyLinearVelocity.Y, 0)
			end
		else
			for _, other in b.crowd do
				if not other.Parent or math.abs(other.Position.Y - b.root.Position.Y) >= 5 then continue end
				local to = flat(other.Position - b.root.Position)
				local near = to.Magnitude
				if near < Push.APART then b.root.CFrame += (if near > 0.05 then -to.Unit else Vector3.xAxis) * math.min(Push.APART - near, dt * 18) end
			end
		end
	end
end)
return Push
