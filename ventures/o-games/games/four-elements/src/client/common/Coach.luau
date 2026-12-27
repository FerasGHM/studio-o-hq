--!strict
-- One short prompt at a time during a lesson. It names the control for the
-- device in use, rings the matching button and clears when the player does it.
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Hud = require(script.Parent.Hud)
local Sfx = require(script.Parent.Parent.fx.Sfx)
local Ui = require(script.Parent.Ui)
local Coach = {}
local WIDE, HIGH = 480, 84 -- room for two lines and the step under them
Coach.at = nil :: Vector2? -- a fixed place for its top left corner, where other words share the strip

local REACT = { Fire = "%s your opponent to set the grass alight", Water = "%s the flames to make steam", Earth = "%s the wet ground to make mud", Air = "%s the flames to spread them" }
-- Words per step: touch, keyboard and mouse, gamepad. %s is the control.
local SAY: { [string]: { text: string, keys: { string }, point: string? } } = {
	move = { text = "%s to move", keys = { "Drag on the left", "Use W A S D", "Use the left stick" } },
	strike = { text = "Get close and %s for 3 hits in a row", keys = { "tap STRIKE", "click", "press X" }, point = "strike" },
	guard = { text = "%s to block a hit", keys = { "Hold GUARD", "Hold F", "Hold LT" }, point = "guard" },
	dash = { text = "%s to dodge", keys = { "Tap DASH", "Press Q", "Press B" }, point = "dash" },
	ult = { text = "Your ULTIMATE is ready! %s", keys = { "Tap it", "Press G", "Press the right stick" }, point = "ult" },
	escape = { text = "Caught in a combo? %s to break free", keys = { "Tap ESCAPE", "Press Q", "Press B" }, point = "dash" },
	swap = { text = "%s to switch your powers", keys = { "Tap the other set", "Press %s", "Press right on the D-pad" } },
}
local SKILL = { { "Tap %s to use a skill", "Press E to use %s", "Press Y to use %s" }, { "Tap %s to use a skill", "Press R to use %s", "Press RB to use %s" } }
local SKILL_ON = { { "Tap %s on", "Press E near", "Press Y near" }, { "Tap %s on", "Press R near", "Press RB near" } }

local gui: ScreenGui? = nil
local card: any, label: any, dots: any, tick: any = nil, nil, nil, nil
local now: any = nil
local onSkip: () -> () = function() end
function Coach.connect(fn: () -> ()) onSkip = fn end
function Coach.skip() if gui and now and now.step ~= "end" then onSkip() end end

local function device(): number
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch then 1 elseif p == Enum.PreferredInput.Gamepad then 3 else 2
end
local function words(m: any): string
	local d = device()
	if m.step == "skill" then return SKILL[m.slot][d]:format(m.skill) end
	if m.step == "react" then return REACT[m.element]:format((SKILL_ON[m.slot][d]:gsub("%%s", m.skill))) end
	local s = SAY[m.step]
	return s.text:format((s.keys[d]:gsub("%%s", m.other or "")))
end
local function write()
	if not gui or not now or not SAY[now.step] and now.step ~= "skill" and now.step ~= "react" then return end
	label.Text = words(now)
	if now.step == "swap" then Hud.point(nil, now.other)
	elseif now.slot then Hud.point("skill" .. now.slot)
	else Hud.point(SAY[now.step].point) end
end
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(write)

local function open()
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Coach", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 2, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets })
	gui = g
	card = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(WIDE, HIGH), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.08 })
	Ui.round(card, 16)
	Ui.scale(card, 0.7)
	label = Ui.text(card, "", 24, { Position = UDim2.fromOffset(20, 6), Size = UDim2.new(1, -124, 1, -32), TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = true, TextScaled = true })
	Ui.make("UITextSizeConstraint", label, { MaxTextSize = 23, MinTextSize = 14 })
	dots = Ui.text(card, "", 13, { Position = UDim2.new(0, 20, 1, -22), Size = UDim2.new(1, -124, 0, 14), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.GOLD })
	local b = Ui.button(card, "SKIP", Ui.INK, Coach.skip)
	b.AnchorPoint, b.Position, b.Size = Vector2.new(1, 0.5), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(84, 48)
	b.TextColor3, b.TextSize = Ui.PAPER, 16
	tick = b
end

function Coach.close()
	Hud.point(nil)
	if gui then gui:Destroy(); gui = nil end
	now = nil
end
-- Its right and lower edge in points; nil while no lesson is up.
function Coach.edge(): (number?, number?)
	if not gui then return nil, nil end
	local k = (card:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	return (if Coach.at then Coach.at.X else (gui :: ScreenGui).AbsoluteSize.X / 2 - WIDE * k / 2) + WIDE * k, (if Coach.at then Coach.at.Y else 104) + HIGH * k
end
function Coach.say(m: any)
	if m.step == "done" then
		if not gui then return end
		Hud.point(nil)
		label.Text = "Nice!"
		label.TextColor3 = Ui.GOLD
		Sfx.play("click", nil, 1.4)
		return
	end
	if m.step == "end" then
		if not gui then return end
		now = m
		Hud.point(nil)
		if m.skipped then Coach.close(); return end
		tick.Visible, dots.Text = false, ""
		label.TextColor3, label.TextXAlignment, label.Position, label.Size = Ui.PAPER, Enum.TextXAlignment.Center, UDim2.fromOffset(20, 10), UDim2.new(1, -40, 1, -20)
		label.Text = "You've got it. Now win the fight!"
		local mine = gui
		task.delay(2.6, function() if gui == mine then Coach.close() end end)
		return
	end
	local fresh = not now or now.step ~= m.step
	if not gui then open() end
	now = m
	label.TextColor3 = Ui.PAPER
	dots.Text = if m.need > 1 then m.got .. " / " .. m.need elseif m.of > 1 then "Step " .. m.n .. " of " .. m.of else ""
	write()
	if fresh then
		-- With two sets their buttons stand top right, and on a phone a card in the middle would cover the first.
		local hud = Players.LocalPlayer:WaitForChild("PlayerGui"):FindFirstChild("FightHud")
		local x = if m.step == "swap" or (hud and hud:FindFirstChild("Set1", true)) then 0.34 else 0.5
		local y, at = 104, Coach.at
		if at then x, y, card.AnchorPoint = 0, at.Y, Vector2.zero end
		local along = if at then at.X else 0
		card.Position = UDim2.new(x, along, 0, y - 20)
		TweenService:Create(card, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(x, along, 0, y) }):Play()
	end
end
return Coach
