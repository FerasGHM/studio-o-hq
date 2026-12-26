--!strict
-- The name over a head, for those who have more to show than a name: a title that was earned, or VIP's gold
-- letters and small crown. It takes the place of Roblox's own name while it is there. Lobby and winner's stage only.
--   local off = Tags.put(model, name, titleId?, vip)
local Shared = game:GetService("ReplicatedStorage").Shared
local Looks = require(Shared.content.Looks)
local Ui = require(script.Parent.Parent.common.Ui)
local Tags = {}
local C = Color3.fromRGB
local TITLE: { [string]: Color3 } = { Founder = C(255, 226, 160), VoiceOfTheTemples = C(150, 236, 216) }
local GOLD = ColorSequence.new({ ColorSequenceKeypoint.new(0, C(255, 244, 196)), ColorSequenceKeypoint.new(0.5, C(255, 206, 92)), ColorSequenceKeypoint.new(1, C(226, 148, 40)) })

-- Three points on a band, inside a square of its own.
local function crown(parent: Instance, at: UDim2, size: UDim2)
	local box = Ui.make("Frame", parent, { Name = "Crown", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = at, Size = size, SizeConstraint = Enum.SizeConstraint.RelativeYY })
	for i, x in { 0.2, 0.5, 0.8 } do
		local high = i == 2
		Ui.make("Frame", box, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, if high then 0.42 else 0.52), Size = UDim2.fromScale(0.3, 0.3), Rotation = 45, BackgroundColor3 = if high then C(255, 224, 130) else C(250, 194, 74) })
	end
	Ui.make("Frame", box, { Position = UDim2.fromScale(0.06, 0.6), Size = UDim2.fromScale(0.88, 0.3), BackgroundColor3 = C(244, 178, 58) })
	Ui.make("Frame", box, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.75), Size = UDim2.fromScale(0.13, 0.13), Rotation = 45, BackgroundColor3 = C(196, 60, 70) })
end

function Tags.put(model: Model, name: string, title: string?, vip: boolean): () -> ()
	local head = model:FindFirstChild("Head") :: BasePart?
	local hum = model:FindFirstChildOfClass("Humanoid")
	local look = title and Looks.ById[title]
	if not head or not (look or vip) then return function() end end
	local g = Ui.make("BillboardGui", head, { Name = "Tag", Size = UDim2.fromScale(7, 1.5), StudsOffsetWorldSpace = Vector3.new(0, 1.75, 0), MaxDistance = 90, LightInfluence = 0 })
	local label = { BackgroundTransparency = 1, TextScaled = true, Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.45, TextStrokeColor3 = Ui.INK }
	local function line(at: UDim2, size: UDim2, text: string, color: Color3): TextLabel
		local l = Ui.make("TextLabel", g, label)
		l.AnchorPoint, l.Position, l.Size, l.Text, l.TextColor3 = Vector2.new(0.5, 1), at, size, text, color
		return l
	end
	local who = line(UDim2.fromScale(0.5, 1), UDim2.fromScale(1, 0.44), name, if vip then Color3.new(1, 1, 1) else Ui.PAPER)
	who.Name = "Who"
	local top = 0.56
	if look then
		line(UDim2.fromScale(0.5, top), UDim2.fromScale(1, 0.27), look.name, TITLE[look.id] or Ui.GOLD).Name = "Title"
		top = 0.3
	end
	if vip then
		who.Font = Enum.Font.GothamBlack
		Ui.make("UIGradient", who, { Color = GOLD, Rotation = 90 })
		crown(g, UDim2.fromScale(0.5, top + 0.02), UDim2.fromScale(0.34, 0.34))
	end
	local was = hum and hum.DisplayDistanceType
	if hum then hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	return function()
		g:Destroy()
		if hum and was then hum.DisplayDistanceType = was end
	end
end
return Tags
