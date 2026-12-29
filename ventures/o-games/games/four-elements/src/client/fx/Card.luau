--!strict
-- The name of a great move, thrown across the picture for a breath.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Card = {}
local gui: ScreenGui? = nil
function Card.show(name: string, color: Color3, time: number)
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return end
	if gui then gui:Destroy() end
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder = "MoveCard", true, false, 21
	local box = Instance.new("CanvasGroup")
	box.BackgroundTransparency, box.AnchorPoint, box.Size, box.Position = 1, Vector2.new(0, 1), UDim2.fromScale(0.62, 0.24), UDim2.fromScale(-0.1, 0.87)
	box.Parent = g
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Size, l.Position, l.TextScaled, l.TextXAlignment = 1, UDim2.fromScale(0.94, 0.8), UDim2.fromScale(0.06, 0), true, Enum.TextXAlignment.Left
	l.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
	l.Text, l.TextColor3 = string.upper(name), Color3.new(1, 1, 1)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Parent = Color3.fromRGB(16, 20, 30), 4, l
	l.Parent = box
	local bar = Instance.new("Frame")
	bar.BorderSizePixel, bar.BackgroundColor3, bar.Size, bar.Position, bar.Parent = 0, color, UDim2.fromScale(0.9, 0.05), UDim2.fromScale(0, 0.86), box
	g.Parent = pg
	gui = g
	TweenService:Create(box, TweenInfo.new(0.1, Enum.EasingStyle.Quad), { Position = UDim2.fromScale(0.03, 0.87) }):Play()
	task.delay(0.1, function() TweenService:Create(box, TweenInfo.new(time, Enum.EasingStyle.Linear), { Position = UDim2.fromScale(0.055, 0.87) }):Play() end)
	task.delay(time, function() TweenService:Create(box, TweenInfo.new(0.14), { GroupTransparency = 1 }):Play() end)
	task.delay(time + 0.2, function() if gui == g then gui = nil end; g:Destroy() end)
end
return Card
