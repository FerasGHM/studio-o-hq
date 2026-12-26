--!strict
-- Small helpers and the shared look for every screen.
local Sfx = require(script.Parent.Parent.fx.Sfx)
local Ui = {}
Ui.INK, Ui.PANEL, Ui.PAPER, Ui.MUTE = Color3.fromRGB(20, 18, 28), Color3.fromRGB(34, 31, 46), Color3.fromRGB(246, 241, 230), Color3.fromRGB(168, 162, 182)
Ui.GOLD = Color3.fromRGB(255, 205, 96)
Ui.TINT = { Fire = Color3.fromRGB(255, 110, 58), Water = Color3.fromRGB(66, 164, 255), Earth = Color3.fromRGB(150, 186, 84), Air = Color3.fromRGB(196, 232, 240) } :: { [string]: Color3 }

function Ui.make(class: string, parent: Instance?, props: { [string]: any }): any
	local o: any = Instance.new(class :: any)
	if o:IsA("GuiObject") then o.BorderSizePixel = 0 end
	for k, v in props do o[k] = v end
	o.Parent = parent
	return o
end
function Ui.round(o: Instance, r: number) Ui.make("UICorner", o, { CornerRadius = if r >= 1 then UDim.new(0, r) else UDim.new(r, 0) }) end
function Ui.line(o: Instance, c: Color3, t: number): UIStroke
	return Ui.make("UIStroke", o, { Color = c, Thickness = t, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end
function Ui.text(parent: Instance, text: string, size: number, props: { [string]: any }?): TextLabel
	local l = Ui.make("TextLabel", parent, { BackgroundTransparency = 1, Text = text, TextSize = size, Font = Enum.Font.GothamBold, TextColor3 = Ui.PAPER, Size = UDim2.new(1, 0, 0, size + 6), TextWrapped = true })
	for k, v in props or {} do (l :: any)[k] = v end
	return l
end
function Ui.button(parent: Instance, text: string, color: Color3, onClick: () -> ()): TextButton
	local b = Ui.make("TextButton", parent, { Text = text, Font = Enum.Font.GothamBlack, TextSize = 18, TextColor3 = Ui.INK, BackgroundColor3 = color, Size = UDim2.new(1, 0, 0, 48), AutoButtonColor = true })
	Ui.round(b, 12)
	b.Activated:Connect(function() Sfx.play("click"); onClick() end)
	return b
end
-- Scales a design made for 760 px of height, never below readable on phones.
function Ui.scale(o: Instance, least: number?): UIScale
	local s = Ui.make("UIScale", o, {})
	local cam = workspace.CurrentCamera
	local function fit()
		local v = cam.ViewportSize
		s.Scale = math.clamp(math.min(v.Y / 760, v.X / 1000), least or 0.62, 1.5)
	end
	fit()
	cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	return s
end
return Ui
