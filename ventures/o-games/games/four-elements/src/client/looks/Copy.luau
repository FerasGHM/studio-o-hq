--!strict
-- A copy of the player's own body, for showing looks on: the try-on stage and the lobby's show stage.
--   Copy.of(cf, parent)      it stands on `cf`, anchored; nil while the player has no body
--   Copy.track(model, name, fallback)     plays one of the body's own animations ("idle", "run") on it
local Players = game:GetService("Players")
local Copy = {}
-- A copy of the player, standing at `cf` (feet on the floor).
function Copy.of(cf: CFrame, parent: Instance): Model?
	local body = Players.LocalPlayer.Character
	local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
	local hum = body and body:FindFirstChildOfClass("Humanoid")
	if not body or not root or not hum then return nil end
	local was = body.Archivable
	body.Archivable = true
	local m = body:Clone()
	body.Archivable = was
	for _, d in m:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("ForceField") then d:Destroy() end
	end
	local h = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	h.DisplayDistanceType, h.BreakJointsOnDeath = Enum.HumanoidDisplayDistanceType.None, false
	local r = m:FindFirstChild("HumanoidRootPart") :: BasePart
	r.Anchored = true
	m.Name = "Copy"
	m:PivotTo(cf * CFrame.new(0, r.Size.Y / 2 + hum.HipHeight, 0))
	m.Parent = parent
	return m
end
-- One of the body's own animations, by its name in Roblox's Animate script.
function Copy.track(m: Model, name: string, fallback: string)
	local own_ = Players.LocalPlayer.Character
	local script_ = own_ and own_:FindFirstChild("Animate")
	local own = script_ and script_:FindFirstChild(name)
	own = own and own:FindFirstChildOfClass("Animation")
	local a = Instance.new("Animation")
	a.AnimationId = if own then (own :: Animation).AnimationId else fallback
	local hum = m:FindFirstChildOfClass("Humanoid")
	local animator = hum and (hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum))
	if not animator then return end
	task.spawn(function()
		local good, t = pcall(function() return (animator :: Animator):LoadAnimation(a) end)
		if good then t.Looped = true; t:Play(0) end
	end)
end
return Copy
