--!strict
-- The characters a fight is played with: a player's own avatar, or a bot dressed as a trained fighter.
-- Owner: match (stream 4). Both calls wait for Roblox, so make several at once with task.spawn.
local Players = game:GetService("Players")
local Bodies = {}

-- Roblox's avatar service can stall. Wait a few seconds for the player's look, then fight in a plain one.
local looks: { [Player]: HumanoidDescription } = {}
local function lookOf(p: Player): HumanoidDescription
	if looks[p] then return looks[p] end
	task.spawn(function()
		local good, d = pcall(Players.GetHumanoidDescriptionFromUserIdAsync, Players, math.max(1, p.UserId))
		if good and d and p.Parent then looks[p] = d end
	end)
	local t = os.clock()
	while not looks[p] and os.clock() - t < 4 do task.wait(0.05) end
	if looks[p] then return looks[p] end
	local plain = Instance.new("HumanoidDescription")
	local skin = Color3.fromRGB(226, 176, 140)
	plain.HeadColor, plain.LeftArmColor, plain.RightArmColor = skin, skin, skin
	plain.TorsoColor = Color3.fromRGB(38, 120, 150)
	plain.LeftLegColor, plain.RightLegColor = Color3.fromRGB(44, 42, 54), Color3.fromRGB(44, 42, 54)
	return plain
end

-- The player's own character, fresh. nil when Roblox did not make one in time.
function Bodies.player(p: Player): Model?
	p:LoadCharacterWithHumanoidDescriptionAsync(lookOf(p))
	local c = p.Character
	if not c then return nil end
	local hum = c:WaitForChild("Humanoid", 10) :: Humanoid?
	if not hum then return nil end
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	c:WaitForChild("HumanoidRootPart", 10)
	return c
end

Players.PlayerRemoving:Connect(function(p) looks[p] = nil end)

local TINT = { Fire = Color3.fromRGB(196, 62, 40), Water = Color3.fromRGB(40, 104, 178), Earth = Color3.fromRGB(110, 118, 58), Air = Color3.fromRGB(72, 158, 164) }
-- Headband and sash in the element's colour, so a bot reads as a trained fighter.
local function dress(m: Model, tint: Color3)
	local function piece(on: string, size: Vector3, at: CFrame, color: Color3)
		local limb = m:FindFirstChild(on) :: BasePart?
		if not limb then return end
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = size, color, Enum.Material.Fabric
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = limb.CFrame * at
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = limb, p, p
		p.Parent = m
	end
	local bright, dark = tint:Lerp(Color3.new(1, 1, 1), 0.25), tint:Lerp(Color3.new(), 0.6)
	piece("Head", Vector3.new(1.28, 0.26, 1.28), CFrame.new(0, 0.26, 0), dark)
	piece("Head", Vector3.new(0.2, 0.9, 0.08), CFrame.new(0.16, -0.05, 0.7) * CFrame.Angles(0.35, 0, 0.2), dark)
	piece("Head", Vector3.new(0.2, 0.7, 0.08), CFrame.new(-0.12, 0.02, 0.7) * CFrame.Angles(0.45, 0, -0.25), dark)
	piece("LowerTorso", Vector3.new(2.08, 0.36, 1.08), CFrame.new(0, 0.12, 0), bright)
	piece("LowerTorso", Vector3.new(0.4, 1.1, 0.1), CFrame.new(0.4, -0.45, -0.58), bright)
end
-- A fighter driven by the server, standing in the workspace. `name` is what players read.
function Bodies.bot(lead: string, name: string, rng: Random): Model
	local d = Instance.new("HumanoidDescription")
	local skins = { Color3.fromRGB(241, 194, 158), Color3.fromRGB(198, 134, 94), Color3.fromRGB(141, 85, 54), Color3.fromRGB(92, 56, 40) }
	local skin = skins[rng:NextInteger(1, #skins)]
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	local tint = TINT[lead]
	d.TorsoColor = tint
	d.LeftLegColor, d.RightLegColor = tint:Lerp(Color3.new(), 0.55), tint:Lerp(Color3.new(), 0.55)
	local m = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	dress(m, tint)
	m.Name = name
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	m.Parent = workspace
	local root = m:WaitForChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)
	return m
end

return Bodies
