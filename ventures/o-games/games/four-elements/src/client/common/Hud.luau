--!strict
-- The fight screen: bars, clock, set tabs and the action buttons. The same buttons serve touch and
-- mouse, and remind keyboard players of their keys. Owner: match (stream 4).
--   Hud.open(info)  Hud.close()                  one fight; info as in FightClient
--   Hud.target(card or nil)                      whose bars stand on the right
--   Hud.snapshot(me, foe, clock)                 every state from the server
--   Hud.wins, Hud.board, Hud.feed, Hud.gain, Hud.note, Hud.banner, Hud.moveName
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Bus = require(Shared.api.Bus)
local Moves = require(Shared.rules.Moves)
local Text = require(Shared.api.Text)
local K = require(Shared.content.FightRules)
local Icon = require(script.Parent.Icon)
local Leave = require(script.Parent.Leave)
local Save = require(script.Parent.Save)
local Ui = require(script.Parent.Ui)
local Hud = {}
local KEYS = { strike = "Click", guard = "F", dash = "Q", jump = "Space", skill1 = "E", skill2 = "R", skill3 = "C", ult = "G" }
local MATE, ENEMY, VIOLET, LOW = Color3.fromRGB(120, 200, 255), Color3.fromRGB(255, 110, 92), Color3.fromRGB(196, 178, 255), Color3.fromRGB(255, 92, 84)
local BIG = 1 -- the saved setting `controls`: 0 normal, 1 big
Hud.MATE, Hud.ENEMY = MATE, ENEMY

local gui: ScreenGui? = nil
local ref: { [string]: any } = {}
local onPress: (string, any) -> () = function() end
function Hud.connect(fn: (string, any) -> ()) onPress = fn end

local function bar(parent: Instance, pos: UDim2, size: UDim2, color: Color3, right: boolean): (Frame, Frame, Frame)
	local back = Ui.make("Frame", parent, { Position = pos, Size = size, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.1 })
	Ui.line(back, Ui.INK, 2.5) -- stands out from pale buildings and bright skies
	Ui.round(back, 6)
	local anchor, at = if right then Vector2.new(1, 0) else Vector2.zero, if right then UDim2.fromScale(1, 0) else UDim2.new()
	local ghost = Ui.make("Frame", back, { AnchorPoint = anchor, Position = at, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.PAPER, BackgroundTransparency = 0.35 })
	Ui.round(ghost, 6)
	local fill = Ui.make("Frame", back, { AnchorPoint = anchor, Position = at, Size = UDim2.fromScale(1, 1), BackgroundColor3 = color })
	Ui.round(fill, 6)
	return fill, ghost, back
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
local function touched(b: GuiObject, fn: (InputObject) -> ())
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then fn(i) end
	end)
end

local function action(root: Instance, name: string, x: number, y: number, d: number, label: string, kind: string, value: any)
	local b = Ui.make("TextButton", root, { Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -x, 1, -y), Size = UDim2.fromOffset(d, d), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.15, Text = "", AutoButtonColor = true })
	Ui.round(b, 0.5)
	local stroke = Ui.line(b, Ui.PAPER, 2.5)
	local shade = Ui.make("Frame", b, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), ZIndex = 2 })
	Ui.round(shade, 0.5)
	local fade = Ui.make("UIGradient", shade, { Rotation = 90 })
	cover(fade, 0)
	local text = Ui.text(b, label, 16, { Size = UDim2.fromScale(1, 1), ZIndex = 3, TextWrapped = false, FontFace = CONDENSED })
	fit(text, label, d)
	local r = { button = b, stroke = stroke, shade = fade, text = text, d = d, icon = nil :: Frame? }
	if kind == "skill" or kind == "ult" then
		-- The picture above, the name below it.
		r.icon = Ui.make("Frame", b, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.36), Size = UDim2.fromScale(0.42, 0.42), ZIndex = 3 })
		text.Position, text.Size = UDim2.fromScale(0, 0.6), UDim2.fromScale(1, 0.32)
	end
	if not UserInputService.TouchEnabled then Ui.text(b, KEYS[name] or "", 11, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 0, -3), TextColor3 = Ui.PAPER, TextStrokeTransparency = 0.5, ZIndex = 3 }) end
	touched(b, function(i)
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
	end)
	ref[name] = r
end
-- Picture and name of a move on its button.
local function wear(r: any, id: string, color: Color3)
	if r.id == id then return end
	r.id = id
	Icon.clear(r.icon)
	Icon.draw(r.icon, id, color:Lerp(Color3.new(1, 1, 1), 0.35), r.d * 0.42, 3)
	local name: string = Moves.ById[id].name
	local lines = select(2, name:gsub(" ", " ")) + 1
	fit(r.text, name, r.d)
	r.text.TextSize = math.min(r.text.TextSize, r.d * (if lines > 1 then 0.165 else 0.18))
	r.stroke.Color = color
end

---------------------------------------------------------------- Opening
-- One side of the top: name, health, then energy (yours only), guard and the ultimate meter.
local function side(top: Instance, right: boolean): any
	local f = Ui.make("Frame", top, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(if right then 0 else 1, 0), Position = UDim2.new(0.5, if right then 50 else -50, 0, 0), Size = UDim2.new(0.34, 0, 1, 0) })
	local at = if right then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left
	local r: any = { frame = f, right = right }
	r.name = Ui.text(f, "", 15, { Position = UDim2.fromScale(if right then 0.4 else 0, 0), Size = UDim2.new(0.6, 0, 0, 20), TextStrokeTransparency = 0.15, TextXAlignment = at, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	r.badge = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(0, 1), Visible = false })
	Icon.draw(r.badge, "Bot", Ui.PAPER, 18)
	r.hp, r.ghost = bar(f, UDim2.fromOffset(0, 23), UDim2.new(1, 0, 0, 20), Ui.PAPER, right)
	local wide, thin = UDim2.new(0.6, 0, 0, 8), UDim2.new(0.37, 0, 0, 8)
	local first, second = if right then 0.4 else 0, if right then 0 else 0.63
	if right then
		r.ult = bar(f, UDim2.new(first, 0, 0, 48), wide, Ui.GOLD, right)
	else
		r.energy = bar(f, UDim2.new(first, 0, 0, 48), wide, Ui.GOLD, right)
		r.ult = bar(f, UDim2.new(first, 0, 0, 61), wide, Ui.PAPER, right)
	end
	local _
	r.guard, _, r.guardBack = bar(f, UDim2.new(second, 0, 0, 48), thin, VIOLET, right)
	-- Only health shows what a combo has just taken.
	for _, x in { r.energy, r.ult, r.guard } do
		for _, g in (x.Parent :: Instance):GetChildren() do if g:IsA("Frame") and g ~= x then g.Visible = false end end
	end
	return r
end

-- The setting "Buttons in battle: Big": a fifth larger on a touch screen, or as much of it as fits
-- below the bars at the top. Called again when the save arrives or the screen turns.
local function sizePad()
	if not ref.padSize then return end
	local d = Save.data()
	local big = UserInputService.TouchEnabled and d ~= nil and d.settings.controls == BIG
	local tall = if #ref.sets > 1 then 344 else 292 -- with or without the set tabs above the skills
	ref.padSize.Scale = if big then math.clamp((workspace.CurrentCamera.ViewportSize.Y - 76) / (tall * ref.padUsual.Scale), 1, 1.2) else 1
end
Bus.on("profile", sizePad)

function Hud.open(info: any)
	Hud.close()
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "FightHud", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets })
	gui = g
	local you = info.fighters[info.you]
	ref.info, ref.sets, ref.set, ref.simple = info, you.kit.sets, 0, info.simple == true
	local top = Ui.make("Frame", g, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 120), Position = UDim2.fromOffset(0, 12) })
	ref.top = top
	ref.me, ref.foe = side(top, false), side(top, true)
	ref.me.name.Text = you.name
	ref.foe.frame.Visible = false
	-- Your opponent's escape: lit when they can break out of your next combo.
	local esc = Ui.make("Frame", ref.foe.frame, { Position = UDim2.new(0, 0, 0, 2), Size = UDim2.new(0.37, 0, 0, 15), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.3 })
	Ui.round(esc, 7)
	Ui.text(esc, Text.get("match.escape"), 10, { Size = UDim2.fromScale(1, 1), TextWrapped = false })
	ref.esc = esc
	if ref.simple then ref.me.guardBack.Visible, ref.foe.guardBack.Visible, esc.Visible = false, false, false end

	-- The middle: clock and the rounds each side has won.
	ref.clock = Ui.text(top, "", 34, { Font = Enum.Font.GothamBlack, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(110, 38), TextStrokeTransparency = 0.5, TextWrapped = false })
	ref.under = Ui.text(top, "", 13, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 50), Size = UDim2.fromOffset(110, 16), TextStrokeTransparency = 0.5, TextColor3 = Ui.GOLD, TextWrapped = false })
	ref.pips = { {}, {} }
	if info.rounds and info.rounds > 1 and not info.dummy then
		for s = 1, 2 do
			for n = 1, info.rounds do
				local p = Ui.make("Frame", top, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (if s == 1 then -1 else 1) * (n * 15 - 4), 0, 6), Size = UDim2.fromOffset(9, 9), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.3 })
				Ui.round(p, 0.5)
				Ui.line(p, Ui.PAPER, 1.5)
				ref.pips[s][n] = p
			end
		end
		Hud.wins(info.wins, you.team)
	end
	-- Two teams of several: who is still standing.
	ref.alive = nil
	if info.mode == "2v2" or info.mode == "3v3" then
		ref.alive = {}
		local row = Ui.make("Frame", top, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 52), Size = UDim2.fromOffset(100, 12) })
		local n = { 0, 0 }
		for id, f in info.fighters do
			local s = if f.team == you.team then 1 else 2
			n[s] += 1
			local p = Ui.make("Frame", row, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, (if s == 1 then -1 else 1) * (n[s] * 15 - 4), 0, 0), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = if s == 1 then MATE else ENEMY })
			Ui.round(p, 0.5)
			ref.alive[id] = p
		end
	end

	ref.combo = Ui.text(g, "", 44, { Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 34, if info.mode == "brawl" or info.chapter then 0.46 else 0.3, 0), Size = UDim2.fromOffset(300, 60), TextXAlignment = Enum.TextXAlignment.Left, TextStrokeTransparency = 0.5 })
	ref.banner = Ui.text(g, "", 74, { Font = Enum.Font.GothamBlack, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.32), Size = UDim2.new(1, 0, 0, 90), TextStrokeTransparency = 0.4 })
	Ui.scale(ref.banner, 0.7)
	ref.move = Ui.text(g, "", 26, { Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 0, 0.72, 0) })
	Ui.make("UIStroke", ref.move, { Color = Color3.fromRGB(18, 14, 20), Thickness = 3, LineJoinMode = Enum.LineJoinMode.Round })
	ref.feed = Ui.text(g, "", 14, { Position = UDim2.new(0, 0, 0, 92), TextStrokeTransparency = 0.5, TextWrapped = false })
	ref.gain = Ui.text(g, "", 22, { Font = Enum.Font.GothamBlack, Position = UDim2.new(0, 0, 0, 112), TextStrokeTransparency = 0.4, TextColor3 = Ui.GOLD, TextWrapped = false })
	ref.note = Ui.text(g, "", 24, { Font = Enum.Font.GothamBlack, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 0.95), TextStrokeTransparency = 0.4, TextWrapped = false })

	-- Strike under the thumb, movement beside it, skills in an arc above. Sizes hold 44 points or more on a phone.
	local place = Ui.make("Frame", g, { Name = "Pad", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromOffset(440, 420) })
	ref.pad = place
	ref.padUsual = Ui.scale(place, 0.74)
	local pad = Ui.make("Frame", place, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.fromScale(1, 1), Size = UDim2.fromScale(1, 1) })
	ref.padSize = Ui.make("UIScale", pad, {})
	ref.padUsual:GetPropertyChangedSignal("Scale"):Connect(sizePad)
	sizePad()
	action(pad, "strike", 98, 98, 124, Text.get("match.strike"), "strike", nil)
	action(pad, "guard", 232, 60, 80, Text.get("match.guard"), "guard", nil)
	action(pad, "jump", 322, 60, 76, Text.get("match.jump"), "jump", nil)
	action(pad, "dash", 226, 150, 80, Text.get("match.dash"), "dash", nil)
	action(pad, "skill1", 172, 242, 94, "", "skill", 1)
	action(pad, "skill2", 68, 228, 94, "", "skill", 2)
	action(pad, "skill3", 276, 236, 94, "", "skill", 3)
	action(pad, "ult", 320, 148, 84, "", "ult", nil)
	-- The two sets, each with its three skills in small, in the colour of its lead element. One set: no tabs.
	ref.tabs = {}
	if #ref.sets > 1 then
		for n, s in ref.sets do
			local b = Ui.make("TextButton", pad, { Name = "Set" .. n, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -82 - (#ref.sets - n) * 146, 1, -318), Size = UDim2.fromOffset(136, 48), BackgroundColor3 = Ui.TINT[s.lead], Text = "", AutoButtonColor = true })
			Ui.round(b, 14)
			local line = Ui.line(b, Ui.PAPER, 0)
			for i, id in s.skills do
				local tint = Ui.TINT[(Moves.ById[id] :: any).element]
				local cell = Ui.make("Frame", b, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (i - (#s.skills + 1) / 2) * 42, 0.5, 0), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.15 })
				Ui.round(cell, 0.5)
				local inner = Ui.make("Frame", cell, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(24, 24) })
				Icon.draw(inner, id, tint:Lerp(Color3.new(1, 1, 1), 0.35), 24, 2)
			end
			if not UserInputService.TouchEnabled then Ui.text(b, tostring(n), 11, { Position = UDim2.fromOffset(0, -16), TextStrokeTransparency = 0.5 }) end
			touched(b, function() onPress("swap", n) end)
			ref.tabs[n] = { button = b, stroke = line }
		end
	end
	if info.mode then Leave.button(g, info.mode, info.dummy == true, function() onPress("home", true) end) end
	Hud.set(1, you.kit.sets[1].lead)
end
function Hud.close()
	Leave.close()
	if gui then gui:Destroy(); gui = nil end
	table.clear(ref)
end

---------------------------------------------------------------- What you hold
-- The set in use and the element of your strikes. The element follows the last skill, so it can differ from the set's.
function Hud.set(n: number, element: string)
	if not gui then return end
	if ref.set ~= n then
		ref.set = n
		for i, t in ref.tabs do
			t.stroke.Thickness = if i == n then 4 else 0
			t.button.BackgroundTransparency = if i == n then 0 else 0.5
		end
		local s = ref.sets[n]
		for i = 1, 3 do
			local id, r = s.skills[i], ref["skill" .. i]
			r.button.Visible = id ~= nil
			if id then wear(r, id, Ui.TINT[(Moves.ById[id] :: any).element]) end
		end
		ref.ult.button.Visible = s.ult ~= "" and s.ult ~= nil
		if s.ult and s.ult ~= "" then
			local tint = Ui.TINT[(Moves.ById[s.ult] :: any).element]
			wear(ref.ult, s.ult, tint)
			ref.me.ult.BackgroundColor3 = tint
		end
	end
	Hud.element(element)
end
function Hud.element(e: string)
	if not gui or ref.element == e then return end
	ref.element = e
	ref.strike.button.BackgroundColor3 = Ui.TINT[e]:Lerp(Ui.INK, 0.25)
end

-- What a fighter is called on screen: Trainees say so.
function Hud.called(f: any): string
	if not f.bot then return f.name end
	if f.level == 0 then return Text.get("match.dummy") end
	return Text.get("match.trainee", { name = f.name })
end
function Hud.target(f: any?)
	if not gui then return end
	local r = ref.foe
	r.frame.Visible = f ~= nil
	if not f or r.id == f.id then return end
	r.id = f.id
	r.name.Text = Hud.called(f)
	r.badge.Visible = f.bot == true
	r.badge.Position = UDim2.new(1, -18, 0, 0)
	r.name.Size = UDim2.new(0.6, if f.bot then -24 else 0, 0, 20)
	r.fresh = true -- the next state fills the bars at once instead of sliding from the last target's
end

local function clockText(t: number): string
	t = math.max(0, math.ceil(t))
	return if t >= 100 then string.format("%d:%02d", t // 60, t % 60) else tostring(t)
end
function Hud.snapshot(me: any, foe: any?, clock: number?)
	if not gui then return end
	for r, s in { [ref.me] = me, [ref.foe] = foe } :: { [any]: any } do
		local k = math.clamp(s.hp / (s.maxHp or K.HP), 0, 1)
		r.hp.Size = UDim2.fromScale(k, 1)
		r.hp.BackgroundColor3 = if k < 0.25 then LOW else Ui.PAPER
		if r.fresh then r.ghost.Size, r.fresh = UDim2.fromScale(k, 1), nil
		elseif s.combo == 0 then TweenService:Create(r.ghost, TweenInfo.new(0.35), { Size = UDim2.fromScale(k, 1) }):Play() end
		r.guard.Size = UDim2.fromScale(math.clamp(s.guard / K.GUARD, 0, 1), 1)
		local u = math.clamp(s.ult / K.ULT_MAX, 0, 1)
		r.ult.Size = UDim2.fromScale(u, 1)
		if ref.simple and s.guard < K.GUARD - 0.5 then r.guardBack.Visible = true end
	end
	ref.me.energy.Size = UDim2.fromScale(math.clamp(me.energy / K.ENERGY, 0, 1), 1)
	Hud.set(me.set, me.element)
	local cds = me.cds or {}
	for i = 1, 3 do
		local id = ref.sets[me.set].skills[i]
		if id then
			local r, m = ref["skill" .. i], Moves.ById[id] :: any
			cover(r.shade, (cds[id] or 0) / m.cooldown)
			r.stroke.Transparency = if me.energy < m.energy then 0.7 else 0
		end
	end
	local stunned = me.state == "stun" or me.state == "knocked"
	fit(ref.dash.text, Text.get(if stunned and (me.escape or 0) <= 0 then "match.escape" else "match.dash"), ref.dash.d)
	cover(ref.dash.shade, if stunned then (me.escape or 0) / K.ESCAPE_CD else (me.dash or 0) / K.DASH_CD)
	local full = me.ult >= K.ULT_MAX - 0.5
	cover(ref.ult.shade, 1 - math.clamp(me.ult / K.ULT_MAX, 0, 1))
	if full ~= ref.full then
		ref.full = full
		ref.ult.stroke.Thickness = if full then 5 else 2.5
		ref.me.ult.BackgroundTransparency = if full then 0 else 0.25
	end
	if foe then
		ref.esc.BackgroundColor3 = if foe.ready then ENEMY else Ui.INK
		ref.esc.BackgroundTransparency = if foe.ready then 0.1 else 0.5
	end
	ref.combo.Text = if foe and foe.combo >= 2 then Text.get("match.hits", { n = foe.combo }) else ""
	if clock then
		local t = clockText(clock)
		if ref.clock.Text ~= t then
			ref.clock.Text = t
			ref.clock.TextColor3 = if clock <= 10 then LOW else Ui.PAPER
		end
	end
end

---------------------------------------------------------------- Rounds, points, news
function Hud.wins(wins: { number }, team: number)
	if not gui then return end
	for s = 1, 2 do
		local n = wins[if s == 1 then team else 3 - team]
		for i, p in ref.pips[s] do p.BackgroundColor3, p.BackgroundTransparency = if i <= n then Ui.GOLD else Ui.INK, if i <= n then 0 else 0.3 end
	end
end
function Hud.fallen(id: number, down: boolean)
	local p = gui and ref.alive and ref.alive[id]
	if p then p.BackgroundTransparency = if down then 0.8 else 0 end
end
-- Brawl: the best three and you, under your own bars.
function Hud.board(rows: { any }, you: number)
	if not gui then return end
	if ref.board then ref.board:Destroy() end
	local f = Ui.make("Frame", ref.top, { BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.5, Position = UDim2.new(0.16, -50, 0, 76), Size = UDim2.fromOffset(168, 4) })
	Ui.round(f, 8)
	ref.board = f
	local n = 0
	for i, r in rows do
		if r.id == you then ref.under.Text = Text.get(if r.points == 1 then "match.point" else "match.points", { n = r.points }) end
		if i > 3 and r.id ~= you then continue end
		local mine = r.id == you
		Ui.text(f, i .. "  " .. r.name, 12, { Position = UDim2.fromOffset(8, 3 + n * 16), Size = UDim2.new(1, -46, 0, 15), TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = if mine then Ui.GOLD else Ui.PAPER, TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
		Ui.text(f, tostring(r.points), 12, { Position = UDim2.new(1, -38, 0, 3 + n * 16), Size = UDim2.fromOffset(30, 15), TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = if mine then Ui.GOLD else Ui.PAPER })
		n += 1
	end
	f.Size = UDim2.fromOffset(168, n * 16 + 7)
end
local function say(name: string, text: string, time: number)
	if not gui then return end
	local l = ref[name]
	l.Text = text
	local token = {}
	ref[name .. "Token"] = token
	task.delay(time, function() if ref[name .. "Token"] == token then l.Text = "" end end)
end
function Hud.feed(text: string) say("feed", text, 2.6) end
function Hud.gain(text: string) say("gain", text, 1.8) end
-- A line that stays until it is replaced: "Back in 2", "Watching Isla". "" clears it.
function Hud.note(text: string) if gui then ref.note.Text = text end end
-- Training: what your last combo did.
function Hud.damage(now: number, best: number)
	if not gui then return end
	ref.clock.Text = tostring(math.floor(now + 0.5))
	ref.under.Text = Text.get("match.best", { n = math.floor(best + 0.5) })
end
-- While you watch others your own buttons are of no use.
function Hud.watching(on: boolean) if gui then ref.pad.Visible = not on end end

-- The left and upper edge of a fight button on this screen, in points; far away when it is not there.
local function reach(b: GuiObject): (number, number)
	if not ref.pad.Visible or not b.Visible then return math.huge, math.huge end
	local size, k = (gui :: ScreenGui).AbsoluteSize, ref.padUsual.Scale * ref.padSize.Scale
	return size.X + (b.Position.X.Offset - b.Size.X.Offset / 2) * k, size.Y + (b.Position.Y.Offset - b.Size.Y.Offset / 2) * k
end
-- Where the open part of the screen ends: right edge before the buttons, top edge under the
-- bars (0 to 1), and whether they are showing at all.
function Hud.clear(): (number, number, boolean)
	local g = gui
	if not g or not g.Enabled then return 1, 0, false end
	local view = workspace.CurrentCamera.ViewportSize
	local left = g.AbsoluteSize.X
	for _, name in { "skill1", "skill3", "jump", "ult" } do left = math.min(left, (reach(ref[name].button))) end
	local x = if left < g.AbsoluteSize.X then g.AbsolutePosition.X + left else view.X
	local top = math.clamp(Hud.under() / math.max(1, view.Y), 0, 0.35)
	return math.clamp(x / math.max(1, view.X) - 0.01, 0.4, 1), top, true
end
-- For whoever writes in the strip under the bars, in points of this screen: where the bars end, and the left edge of the
-- first button that reaches above `bottom`.
function Hud.under(): number
	local last = gui and ref.me.ult.Parent -- none once Roblox has cleared the screen of somebody who leaves
	return if last then last.Position.Y.Offset + last.Size.Y.Offset + ref.top.Position.Y.Offset else 0
end
function Hud.free(bottom: number): number
	local g = gui
	if not g then return workspace.CurrentCamera.ViewportSize.X end
	local x = g.AbsoluteSize.X
	local function by(b: GuiObject)
		local left, top = reach(b)
		if top - 6 < bottom then x = math.min(x, left) end
	end
	for _, name in { "skill1", "skill2", "skill3", "jump", "dash", "ult" } do by(ref[name].button) end
	for _, t in ref.tabs do by(t.button) end
	return x
end
-- The dash button calls out after a launch: press it now to follow them up.
local callout = 0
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
function Hud.point(name: string?, set: number?)
	if ring then ring:Destroy(); ring = nil end
	local r = if not gui then nil elseif set then ref.tabs[set] elseif name then ref[name] else nil
	if not r then return end
	local f = Ui.make("Frame", r.button, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 14, 1, 14), BackgroundTransparency = 1, ZIndex = 4 })
	Ui.make("UICorner", f, { CornerRadius = if set then UDim.new(0, 20) else UDim.new(0.5, 0) })
	local line = Ui.line(f, Ui.GOLD, 6)
	TweenService:Create(f, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Size = UDim2.new(1, 34, 1, 34) }):Play()
	TweenService:Create(line, TweenInfo.new(0.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), { Transparency = 0.45 }):Play()
	ring = f
end
function Hud.banner(text: string, color: Color3?, time: number)
	if not gui then return end
	ref.banner.TextColor3 = color or Ui.PAPER
	say("banner", text, time)
end
function Hud.moveName(text: string, color: Color3?)
	if not gui then return end
	ref.move.TextColor3 = color or Color3.new(1, 1, 1)
	say("move", text, 0.8)
end
return Hud
