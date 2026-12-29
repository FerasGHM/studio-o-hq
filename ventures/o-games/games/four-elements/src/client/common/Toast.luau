--!strict
-- One line on screen for a few seconds, in the places with fights. The lobby draws its own, in the
-- same look (client/lobby/Home). Owner: match (stream 4).
--   Toast.start()     once when the client starts: shows what the server sends with Net.Toast
--   Toast.show(text, seconds?)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Text = require(Shared.api.Text)
local Ui = require(script.Parent.Ui)
local Toast = {}
local SECONDS, MOST = 4, 3
local column: Frame? = nil
local lines: { TextLabel } = {}

local function make(): Frame
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Toasts", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 20 })
	-- Below the clock and the knockout feed, above the fighters.
	local f = Ui.make("Frame", g, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 138), Size = UDim2.fromOffset(700, 160) })
	Ui.scale(f)
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	column = f
	return f
end
local function drop(t: TextLabel)
	local n = table.find(lines, t)
	if not n then return end
	table.remove(lines, n)
	t:Destroy()
end
local order = 0
function Toast.show(text: string, seconds: number?)
	if #lines >= MOST then drop(lines[1]) end
	order += 1
	local t = Ui.make("TextLabel", column or make(), { Text = text, Font = Enum.Font.GothamMedium, TextSize = 20, TextColor3 = Ui.PAPER, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.12, Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = order })
	Ui.round(t, 23)
	Ui.make("UIPadding", t, { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) })
	table.insert(lines, t)
	task.delay(seconds or SECONDS, function()
		if not t.Parent then return end
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.35)
		drop(t)
	end)
end
function Toast.start()
	Net.Toast.OnClientEvent:Connect(function(key, args) Toast.show(Text.get(key, args)) end)
end
return Toast
