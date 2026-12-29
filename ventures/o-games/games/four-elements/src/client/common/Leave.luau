--!strict
-- The way out of a running battle: a small LEAVE button at the left edge, and one question before it
-- happens that says what leaving costs. The fight goes on behind the question.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Modes = require(Shared.content.Modes)
local Text = require(Shared.api.Text)
local Ui = require(script.Parent.Ui)
local Leave = {}
local card: Frame? = nil
local function say(key: string, args: any?): string return Text.get("match." .. key, args) end

-- A lesson's card steps aside for the question; both stand in the middle of a phone.
local function lesson(on: boolean)
	local g = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("Coach")
	if g then (g :: ScreenGui).Enabled = on end
end
function Leave.close()
	if card then card:Destroy(); card = nil; lesson(true) end
end
-- What leaving this kind of battle means, in one or two lines.
local function cost(mode: string): string
	if mode == "pc" then return say("leavePc") elseif mode == "brawl" then return say("leaveBrawl") end
	return say("leaveMatch", { n = Modes.Queue.leaves, minutes = Modes.Queue.leavePause // 60 })
end
local function ask(g: Instance, mode: string, go: () -> ())
	if card then Leave.close(); return end
	local f = Ui.make("Frame", g, { Name = "Leave", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(400, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.04, Active = true, ZIndex = 10 })
	card = f
	lesson(false)
	Ui.round(f, 18)
	Ui.scale(f, 0.8)
	Ui.make("UIPadding", f, { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 22) })
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Ui.text(f, say("leaveAsk"), 24, { Font = Enum.Font.GothamBlack, ZIndex = 11, LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 28) })
	Ui.text(f, cost(mode), 16, { Font = Enum.Font.GothamMedium, ZIndex = 11, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local row = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 3, ZIndex = 11 })
	local stay = Ui.button(row, say("stay"), Ui.GOLD, Leave.close)
	stay.Name, stay.Size, stay.Position, stay.AnchorPoint, stay.TextSize, stay.ZIndex = "Stay", UDim2.new(0.48, 0, 1, 0), UDim2.new(), Vector2.zero, 17, 11
	local out = Ui.button(row, say("leave"), Ui.INK, function() Leave.close(); go() end)
	out.Name, out.Size, out.Position, out.AnchorPoint, out.TextSize, out.TextColor3, out.ZIndex = "Go", UDim2.new(0.48, 0, 1, 0), UDim2.fromScale(1, 0), Vector2.new(1, 0), 17, Ui.PAPER, 11
end
-- `plain` leaves without asking: the training dummy, where nothing counts.
function Leave.button(g: Instance, mode: string, plain: boolean, go: () -> ())
	local b = Ui.button(g, say("leave"), Ui.INK, function() if plain then go() else ask(g, mode, go) end end)
	b.Name, b.AnchorPoint, b.Position, b.Size = "LeaveButton", Vector2.zero, UDim2.fromOffset(6, 76), UDim2.fromOffset(50, 44)
	b.TextSize, b.TextColor3, b.BackgroundTransparency = 12, Ui.PAPER, 0.25
end
return Leave
