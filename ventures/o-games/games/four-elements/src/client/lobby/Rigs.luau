--!strict
-- The people the lobby adds for this player alone: practice dummies, the fighters who show each element,
-- and the four mentors. The server keeps one plain body in ReplicatedStorage; each device copies and dresses it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rigs = {}
local C, M = Color3.fromRGB, Enum.Material
local CLOTH: { [string]: Color3 } = { Fire = C(196, 62, 40), Water = C(40, 104, 178), Earth = C(110, 118, 58), Air = C(72, 158, 164) }
local SKIN: { [string]: Color3 } = { Fire = C(141, 85, 54), Water = C(198, 134, 94), Earth = C(92, 56, 40), Air = C(241, 194, 158) }
local IDLE = "rbxassetid://507766388" -- Roblox's own standing animation

local function paint(m: Model, skin: Color3, top: Color3, legs: Color3)
	for _, p in m:GetChildren() do
		if not p:IsA("BasePart") then continue end
		p.Color = if string.find(p.Name, "Torso") then top elseif string.find(p.Name, "Leg") or string.find(p.Name, "Foot") then legs else skin
	end
	local old = m:FindFirstChildOfClass("BodyColors")
	if old then old:Destroy() end
end
-- One piece of clothing, fixed to a limb.
local function piece(m: Model, on: string, size: Vector3, at: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?)
	local limb = m:FindFirstChild(on) :: BasePart?
	if not limb then return end
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, material or M.Fabric
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
	if shape then p.Shape = shape end
	p.CFrame = limb.CFrame * at
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1, w.Parent = limb, p, p
	p.Parent = m
end
local function trained(m: Model, tint: Color3)
	local bright, dark = tint:Lerp(Color3.new(1, 1, 1), 0.25), tint:Lerp(Color3.new(), 0.6)
	piece(m, "Head", Vector3.new(1.28, 0.26, 1.28), CFrame.new(0, 0.26, 0), dark)
	piece(m, "Head", Vector3.new(0.2, 0.9, 0.08), CFrame.new(0.16, -0.05, 0.7) * CFrame.Angles(0.35, 0, 0.2), dark)
	piece(m, "Head", Vector3.new(0.2, 0.7, 0.08), CFrame.new(-0.12, 0.02, 0.7) * CFrame.Angles(0.45, 0, -0.25), dark)
	piece(m, "LowerTorso", Vector3.new(2.08, 0.36, 1.08), CFrame.new(0, 0.12, 0), bright)
	piece(m, "LowerTorso", Vector3.new(0.4, 1.1, 0.1), CFrame.new(0.4, -0.45, -0.58), bright)
end
local UP = CFrame.Angles(0, 0, math.pi / 2)
local MENTOR: { [string]: (Model) -> () } = {
	Fire = function(m) -- Brannoc, blacksmith: beard, leather apron, one iron shoulder
		piece(m, "Head", Vector3.new(1.1, 0.7, 0.4), CFrame.new(0, -0.5, -0.5), C(120, 52, 30))
		piece(m, "Head", Vector3.new(0.7, 0.4, 0.34), CFrame.new(0, -0.95, -0.46), C(120, 52, 30))
		piece(m, "UpperTorso", Vector3.new(1.7, 1.5, 0.14), CFrame.new(0, -0.1, -0.6), C(104, 66, 44), M.Leather)
		piece(m, "LowerTorso", Vector3.new(1.7, 1.5, 0.14), CFrame.new(0, -0.6, -0.62), C(104, 66, 44), M.Leather)
		piece(m, "RightUpperArm", Vector3.new(1.3, 0.6, 1.3), CFrame.new(0, 0.5, 0), C(92, 88, 96), M.Metal)
	end,
	Water = function(m) -- Sela, ferry pilot: wide straw hat, long sash
		piece(m, "Head", Vector3.new(0.16, 3, 3), CFrame.new(0, 0.62, 0) * UP, C(222, 190, 124), nil, Enum.PartType.Cylinder)
		piece(m, "Head", Vector3.new(0.5, 1.7, 1.7), CFrame.new(0, 0.9, 0) * UP, C(222, 190, 124), nil, Enum.PartType.Cylinder)
		piece(m, "Head", Vector3.new(0.18, 1.76, 1.76), CFrame.new(0, 0.76, 0) * UP, CLOTH.Water, nil, Enum.PartType.Cylinder)
		piece(m, "UpperTorso", Vector3.new(0.5, 2.3, 1.16), CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, 0.7), C(226, 240, 246))
	end,
	Earth = function(m) -- Odo, stonemason: flat cap, moustache, heavy shoulders, tool belt
		piece(m, "Head", Vector3.new(1.4, 0.34, 1.5), CFrame.new(0, 0.62, -0.1), C(92, 84, 70))
		piece(m, "Head", Vector3.new(0.9, 0.22, 0.24), CFrame.new(0, -0.24, -0.6), C(206, 200, 188))
		for _, arm in { "RightUpperArm", "LeftUpperArm" } do piece(m, arm, Vector3.new(1.34, 0.7, 1.34), CFrame.new(0, 0.46, 0), C(150, 128, 98), M.Slate) end
		piece(m, "LowerTorso", Vector3.new(2.1, 0.4, 1.1), CFrame.new(0, 0.14, 0), C(104, 66, 44), M.Leather)
	end,
	Air = function(m) -- Wren, kite maker: goggles, long scarf, a rolled kite on the back
		piece(m, "Head", Vector3.new(1.3, 0.34, 0.3), CFrame.new(0, 0.42, -0.52), C(236, 190, 90), M.Metal)
		piece(m, "UpperTorso", Vector3.new(1.5, 0.44, 1.3), CFrame.new(0, 0.86, 0), C(244, 236, 220))
		piece(m, "UpperTorso", Vector3.new(0.44, 2.1, 0.12), CFrame.new(-0.4, -0.2, 0.68) * CFrame.Angles(0.2, 0, 0.12), C(244, 236, 220))
		piece(m, "UpperTorso", Vector3.new(3, 0.6, 0.6), CFrame.new(0, 0.1, 0.9) * CFrame.Angles(0, 0, 0.8), C(236, 122, 120), nil, Enum.PartType.Cylinder)
	end,
}

-- kind: "dummy" | "fighter" | "mentor". Waits for the server's body; nil when it never comes.
function Rigs.make(kind: string, element: string, at: CFrame, parent: Instance): Model?
	local folder = ReplicatedStorage:WaitForChild("Rigs", 15)
	local body = folder and folder:WaitForChild("Body", 15)
	if not body then return nil end
	local m = body:Clone() :: Model
	m.Name = kind .. element
	local tint = CLOTH[element]
	if kind == "dummy" then
		paint(m, C(214, 178, 130), C(186, 144, 98), C(150, 112, 78))
		for _, p in m:GetChildren() do if p:IsA("BasePart") then p.Material = M.Wood end end
		piece(m, "UpperTorso", Vector3.new(0.2, 1.3, 1.3), CFrame.new(0, 0.1, -0.55) * CFrame.Angles(0, math.pi / 2, 0), C(236, 236, 226), M.SmoothPlastic, Enum.PartType.Cylinder)
		piece(m, "UpperTorso", Vector3.new(0.22, 0.6, 0.6), CFrame.new(0, 0.1, -0.56) * CFrame.Angles(0, math.pi / 2, 0), C(206, 66, 54), M.SmoothPlastic, Enum.PartType.Cylinder)
		local face = m:FindFirstChild("Head") and (m:FindFirstChild("Head") :: Instance):FindFirstChildWhichIsA("Decal")
		if face then face:Destroy() end
	else
		paint(m, SKIN[element], tint, tint:Lerp(Color3.new(), 0.55))
		if kind == "mentor" then MENTOR[element](m) else trained(m, tint) end
	end
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType, hum.BreakJointsOnDeath = Enum.HumanoidDisplayDistanceType.None, false
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	m:PivotTo(at)
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart
	root.Anchored = kind ~= "dummy"
	m.Parent = parent
	if kind == "mentor" then
		local a = Instance.new("Animation")
		a.AnimationId = IDLE
		local animator = hum:FindFirstChildOfClass("Animator") or Instance.new("Animator", hum)
		task.spawn(function()
			local good, track = pcall(function() return (animator :: Animator):LoadAnimation(a) end)
			if good then track.Looped = true; track:Play() end
		end)
	end
	return m
end
return Rigs
