--!strict
-- Fight HUD: health, energy, element switch and the action buttons. The same
-- buttons serve touch, mouse and as a key reminder.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Moves = require(ReplicatedStorage.Shared.rules.Moves)
local Ui = require(script.Parent.Ui)
local Hud = {}
local KEYS = { strike = "Click", guard = "F", dash = "Q", jump = "Space", skill1 = "E", skill2 = "R", skill3 = "C", ult = "G" }

local gui: ScreenGui? = nil
local ref: { [string]: any } = {}
local onPress: (string, any) -> () = function() end
function Hud.connect(fn: (string, any) -> ()) onPress = fn end

local function bar(parent: Instance, pos: UDim2, size: UDim2, color: Color3, right: boolean): (Frame, Frame)
	local back = Ui.make("Frame", parent, { Position = pos, Size = size, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.25 })
	Ui.round(back, 6)
	local anchor, at = if right then Vector2.new(1, 0) else Vector2.zero, if right then UDim2.fromScale(1, 0) else UDim2.new()
	local ghost = Ui.make("Frame", back, { AnchorPoint = anchor, Position = at, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.PAPER, BackgroundTransparency = 0.35 })
	Ui.round(ghost, 6)
	local fill = Ui.make("Frame", back, { AnchorPoint = anchor, Position = at, Size = UDim2.fromScale(1, 1), BackgroundColor3 = color })
	Ui.round(fill, 6)
	return fill, ghost
end

-- Condensed letters, sized so the longest word always fits the circle on one line.
local CONDENSED = Font.new("rbxasset://fonts/families/RobotoCondensed.json", Enum.FontWeight.Bold)
local function fit(l: TextLabel, name: string, d: number)
	local longest = 1
	for word in name:gmatch("%S+") do longest = math.max(longest, #word) end
	l.Text, l.TextSize = name:gsub(" ", "\n"), math.min(d * 0.23, (d - 12) / (longest * 0.5))
end

-- Darkens the bottom share `k` of a round button.
local function cover(g: UIGradient, k: number)
	local at = math.clamp(1 - k, 0.002, 0.997)
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, if k >= 0.997 then 0.4 else 1), NumberSequenceKeypoint.new(at, if k >= 0.997 then 0.4 else 1), NumberSequenceKeypoint.new(at + 0.002, if k <= 0.003 then 1 else 0.4), NumberSequenceKeypoint.new(1, if k <= 0.003 then 1 else 0.4) })
end

local function action(root: Instance, name: string, x: number, y: number, d: number, label: string, kind: string, value: any)
	local touch = UserInputService.TouchEnabled
	local b = Ui.make("TextButton", root, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -x, 1, -y), Size = UDim2.fromOffset(d, d), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.15, Text = "", AutoButtonColor = true })
	Ui.round(b, 0.5)
	local stroke = Ui.line(b, Ui.PAPER, 2.5)
	local shade = Ui.make("Frame", b, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), ZIndex = 2 })
	Ui.round(shade, 0.5)
	local fade = Ui.make("UIGradient", shade, { Rotation = 90 })
	cover(fade, 0)
	local text = Ui.text(b, label, 16, { Size = UDim2.fromScale(1, 1), ZIndex = 3, TextWrapped = false, FontFace = CONDENSED })
	fit(text, label, d)
	if not touch then Ui.text(b, KEYS[name] or "", 11, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0.95), TextColor3 = Ui.MUTE, ZIndex = 3 }) end
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			b.Size = UDim2.fromOffset(d * 0.9, d * 0.9)
			-- Follow this exact finger, so sliding off or using a second finger never sticks a hold.
			local done: RBXScriptConnection
			done = i:GetPropertyChangedSignal("UserInputState"):Connect(function()
				if i.UserInputState ~= Enum.UserInputState.End and i.UserInputState ~= Enum.UserInputState.Cancel then return end
				done:Disconnect()
				b.Size = UDim2.fromOffset(d, d)
				if kind == "guard" then onPress("guard", false) end
			end)
			onPress(kind, if value == nil then true else value)
		end
	end)
	ref[name] = { button = b, stroke = stroke, shade = fade, text = text, d = d }
end

-- `foeId` = the opponent whose bars are shown first.
function Hud.open(info: any, foeId: number?)
	Hud.close()
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "FightHud", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets })
	gui = g
	local top = Ui.make("Frame", g, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 14) })
	local you, foe = info.fighters[info.you], info.fighters[foeId or 3 - info.you]
	for i, f in { you, foe } do
		local right = i == 2
		local side = Ui.make("Frame", top, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(if right then 0 else 1, 0), Position = UDim2.new(0.5, if right then 34 else -34, 0, 0), Size = UDim2.new(0.36, 0, 1, 0) })
		Ui.text(side, f.name, 16, { TextStrokeTransparency = 0.6, TextXAlignment = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left })
		local hp, ghost = bar(side, UDim2.fromOffset(0, 24), UDim2.new(1, 0, 0, 20), Ui.PAPER, right)
		local guard, guardGhost = bar(side, UDim2.new(if right then 0.5 else 0, 0, 0, 49), UDim2.new(0.5, 0, 0, 6), Color3.fromRGB(196, 178, 255), right)
		guardGhost.Visible = false
		ref[if right then "foe" else "me"] = { hp = hp, ghost = ghost, guard = guard }
	end
	ref.combo = Ui.text(g, "", 44, { Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 34, 0.3, 0), Size = UDim2.fromOffset(300, 60), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5 })
	ref.banner = Ui.text(g, "", 74, { Font = Enum.Font.GothamBlack, Position = UDim2.fromScale(0, 0.32), Size = UDim2.new(1, 0, 0, 90), TextStrokeTransparency = 0.4 })
	ref.move = Ui.text(g, "", 26, { Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 0, 0.72, 0) })
	Ui.make("UIStroke", ref.move, { Color = Color3.fromRGB(18, 14, 20), Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round })

	-- Strike under the thumb, movement beside it, skills in an arc above. Sizes hold 44 points or more on a phone.
	local pad = Ui.make("Frame", g, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(440, 420) })
	Ui.scale(pad, 0.74)
	action(pad, "strike", 98, 98, 124, "STRIKE", "strike", nil)
	action(pad, "guard", 232, 60, 80, "GUARD", "guard", nil)
	action(pad, "jump", 322, 60, 76, "JUMP", "jump", nil)
	action(pad, "dash", 226, 150, 80, "DASH", "dash", nil)
	action(pad, "skill1", 172, 242, 94, "", "skill", 1)
	action(pad, "skill2", 68, 228, 94, "", "skill", 2)
	action(pad, "skill3", 276, 236, 94, "", "skill", 3)
	action(pad, "ult", 320, 148, 80, "ULT", "ult", nil)
	-- Elements are a separate row of tabs, clear of the round skill buttons.
	ref.elements = {}
	for n, e in you.elements do
		local b = Ui.make("TextButton", pad, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -60 - (#you.elements - n) * 88, 1, -346), Size = UDim2.fromOffset(80, 60), BackgroundColor3 = Ui.TINT[e], Text = e, TextSize = 21, FontFace = CONDENSED, TextColor3 = Ui.INK, Visible = #you.elements > 1 })
		Ui.round(b, 14)
		local s = Ui.line(b, Ui.PAPER, 0)
		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then onPress("swap", e) end
		end)
		ref.elements[e] = { button = b, stroke = s }
	end
	ref.ult.button.Visible = false -- shown once the server says it is unlocked
	local energy, energyGhost = bar(top, UDim2.new(0.14, -34, 0, 61), UDim2.new(0.27, 0, 0, 9), Ui.GOLD, false) -- under your own health
	energyGhost.Visible = false
	ref.energy = energy
	ref.loadout, ref.ults = you.loadout, you.ults
	Hud.element(you.elements[1])
end
function Hud.close()
	if gui then gui:Destroy(); gui = nil end
	table.clear(ref)
end

function Hud.element(e: string)
	if not gui then return end
	ref.element = e
	for name, x in ref.elements do
		x.stroke.Thickness = if name == e then 4 else 0
		x.button.BackgroundTransparency = if name == e then 0 else 0.4
	end
	ref.strike.button.BackgroundColor3 = Ui.TINT[e]:Lerp(Ui.INK, 0.25)
	for i = 1, 3 do
		local id = ref.loadout[e][i]
		local s = ref["skill" .. i]
		s.button.Visible = id ~= nil
		if id then fit(s.text, Moves.ById[id].name, s.d); s.stroke.Color = Ui.TINT[e] end
	end
	ref.ult.stroke.Color = Ui.TINT[e]
	fit(ref.ult.text, Moves.ultimate(e, ref.ults).name, ref.ult.d)
end

function Hud.snapshot(me: any, foe: any)
	if not gui then return end
	for name, s in { me = me, foe = foe } do
		local r = ref[name]
		local k = math.clamp(s.hp / 120, 0, 1)
		r.hp.Size = UDim2.fromScale(k, 1)
		r.hp.BackgroundColor3 = if k < 0.25 then Color3.fromRGB(255, 92, 84) else Ui.PAPER
		if s.combo == 0 then TweenService:Create(r.ghost, TweenInfo.new(0.35), { Size = UDim2.fromScale(k, 1) }):Play() end
		r.guard.Size = UDim2.fromScale(math.clamp(s.guard / 60, 0, 1), 1)
	end
	ref.energy.Size = UDim2.fromScale(math.clamp(me.energy / 100, 0, 1), 1)
	if me.element ~= ref.element then Hud.element(me.element) end
	for i = 1, 3 do
		local id = ref.loadout[me.element][i]
		if id then cover(ref["skill" .. i].shade, (me.cds[id] or 0) / Moves.ById[id].cooldown) end
	end
	local stunned = me.state == "stun" or me.state == "knocked"
	fit(ref.dash.text, if stunned and me.escape <= 0 then "ESCAPE" else "DASH", ref.dash.d)
	cover(ref.dash.shade, if stunned then me.escape / 16 else me.dash / 1.6)
	ref.ult.button.Visible = me.ult >= 0
	cover(ref.ult.shade, 1 - math.clamp(me.ult / 100, 0, 1))
	ref.combo.Text = if foe.combo >= 2 then foe.combo .. " HITS" else ""
end
-- The dash button calls out after a launch: press it now to follow them up.
local callout = 0
-- Where the open part of the screen ends: right edge before the buttons, top edge under the
-- bars (0 to 1), and whether they are showing at all.
function Hud.clear(): (number, number, boolean)
	local g = ref.energy and ref.energy:FindFirstAncestorWhichIsA("ScreenGui") :: ScreenGui?
	if not g or not g.Enabled then return 1, 0, false end
	local view = workspace.CurrentCamera.ViewportSize
	local x = view.X
	for _, name in { "skill1", "skill3", "jump", "ult" } do
		local r = ref[name]
		if r and r.button and r.button.Visible then x = math.min(x, r.button.AbsolutePosition.X) end
	end
	local bar = ref.energy.Parent :: Frame
	return math.clamp(x / math.max(1, view.X) - 0.01, 0.4, 1), math.clamp((bar.AbsolutePosition.Y + bar.AbsoluteSize.Y) / math.max(1, view.Y), 0, 0.35), true
end
function Hud.follow(time: number)
	local r = ref.dash
	if not gui or not r then return end
	callout += 1
	local mine = callout
	local s = r.button:FindFirstChildOfClass("UIStroke") :: UIStroke?
	local grow = r.button:FindFirstChild("Follow") :: UIScale? or Ui.make("UIScale", r.button, { Name = "Follow" })
	if s then s.Color = Ui.GOLD end
	TweenService:Create(grow, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 1, true), { Scale = 1.22 }):Play()
	task.delay(time, function()
		if s and callout == mine then s.Color = Ui.PAPER end
	end)
end
-- A pulsing ring on the control a lesson is talking about.
local ring: Instance? = nil
function Hud.point(name: string?, element: string?)
	if ring then ring:Destroy(); ring = nil end
	local r = if not gui then nil elseif element then ref.elements[element] elseif name then ref[name] else nil
	if not r then return end
	local f = Ui.make("Frame", r.button, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 14, 1, 14), BackgroundTransparency = 1, ZIndex = 4 })
	Ui.make("UICorner", f, { CornerRadius = if element then UDim.new(0, 20) else UDim.new(0.5, 0) })
	local line = Ui.line(f, Ui.GOLD, 6)
	TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.new(1, 34, 1, 34) }):Play()
	TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.45 }):Play()
	ring = f
end
function Hud.banner(text: string, color: Color3?, time: number)
	if not gui then return end
	local b = ref.banner
	b.Text, b.TextColor3, b.TextTransparency = text, color or Ui.PAPER, 0
	task.delay(time, function() if b.Text == text then b.Text = "" end end)
end
function Hud.moveName(text: string)
	if not gui then return end
	local m = ref.move
	m.Text, m.TextColor3 = text, Color3.new(1, 1, 1)
	task.delay(0.8, function() if m.Text == text then m.Text = "" end end)
end
return Hud
