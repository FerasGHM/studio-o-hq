--!nocheck
-- The player's side of a film: does what server/Film decides, through the same controls a player has,
-- and turns the camera the way a player would. Only film.project.json contains this.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Net = require(ReplicatedStorage.Shared.api.Net)
local player = Players.LocalPlayer
local FEET, BACK, TILT = 3, 17, math.rad(-17)

local want: any = nil
local down, look, back = false, nil :: Vector3?, BACK
local function body(): (BasePart?, Humanoid?)
	local c = player.Character
	return c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end

local line = ReplicatedStorage:WaitForChild("Film")
line.OnClientEvent:Connect(function(out: any)
	want = out
	local root, hum = body()
	if not out or not root or not hum then return end
	local acts = out.strike or out.skill or out.ult or out.guard
	local still = math.abs(out.x) + math.abs(out.z) < 0.1
	if not out.ride and out.fx and math.abs(out.fx) + math.abs(out.fz) > 0.1 and (acts or still) then
		local to = Vector3.new(out.fx, 0, out.fz).Unit
		if root.CFrame.LookVector:Dot(to) < 0.9 then root.CFrame = CFrame.lookAt(root.Position, root.Position + to) end
	end
	if out.jump and hum.FloorMaterial ~= Enum.Material.Air then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
	if out.guard ~= down then down = out.guard; Net.Press:FireServer("guard", down) end
	if out.strike then Net.Press:FireServer("strike", true) end
	if out.dash then Net.Press:FireServer("dash", true) end
	if out.skill then Net.Press:FireServer("skill", out.skill) end
	if out.ult then Net.Press:FireServer("ult", true) end
	if out.swap then Net.Press:FireServer("swap", out.swap) end
end)

-- The keyboard would hold the stick at rest.
task.spawn(function()
	local module = player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
	if module then require(module):GetControls():Disable() end
end)

RunService:BindToRenderStep("FilmMove", Enum.RenderPriority.Input.Value + 5, function()
	local root, hum = body()
	if not root or not hum then return end
	local go = if want then Vector3.new(want.x, 0, want.z) else Vector3.zero
	hum:Move(if go.Magnitude > 1 then go.Unit else go)
	line:FireServer(root.Position - Vector3.new(0, FEET, 0), root.AssemblyLinearVelocity, hum.FloorMaterial ~= Enum.Material.Air, want and want.t)
end)
-- After Roblox's own camera, before the story's camera for rides and the fight camera's next frame.
RunService:BindToRenderStep("FilmLook", Enum.RenderPriority.Camera.Value + 1, function(dt: number)
	local cam = workspace.CurrentCamera
	local root = body()
	if not root or cam.CameraType ~= Enum.CameraType.Custom then look = nil; return end
	local flat = cam.CFrame.LookVector * Vector3.new(1, 0, 1)
	local now: Vector3 = look or (if flat.Magnitude > 0.01 then flat.Unit else root.CFrame.LookVector)
	local go = if want then Vector3.new(want.x, 0, want.z) else Vector3.zero
	if go.Magnitude > 0.3 then
		local mixed = now:Lerp(go.Unit, 1 - math.exp(-dt * 1.8))
		if mixed.Magnitude > 0.05 then now = mixed.Unit end
	end
	look = now
	local eye = root.Position + Vector3.new(0, 2.5, 0)
	-- Closer when something solid stands between the player and the view.
	local turned = CFrame.lookAt(eye, eye + now) * CFrame.Angles(TILT, 0, 0)
	local rules = RaycastParams.new()
	rules.FilterDescendantsInstances = { root.Parent, workspace:FindFirstChild("StoryBodies") }
	rules.RespectCanCollide = true
	local wall = workspace:Raycast(eye, turned.LookVector * -(BACK + 1), rules)
	local free = if wall then math.max(4, wall.Distance - 1) else BACK
	back += (free - back) * (if free < back then 1 else 1 - math.exp(-dt * 3))
	cam.CFrame = turned * CFrame.new(0, 0, back)
	cam.Focus = CFrame.new(eye)
end)
