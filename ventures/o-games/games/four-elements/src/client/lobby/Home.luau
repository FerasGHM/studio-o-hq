--!strict
-- What is always on the screen in the lobby: PLAY, MENU, Essence, today's quests, and whatever is going on
-- (searching, standing on a battle spot, an invitation, a message). Also the mentors' speech card.
--   Home.start()                         once
--   Home.prompt(text?, fn?)              the button for the thing the player stands at
--   Home.speak(who, tint, text, buttons) a mentor talks; Home.hush() ends it
--   Home.toast(text), Home.banner(text)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Text = require(Shared.api.Text)
local Modes = require(Shared.content.Modes)
local Client = script.Parent.Parent
local Sfx = require(Client.fx.Sfx)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Panel)
local Party = require(script.Parent.screens.Party)

local Quests = require(script.Parent.screens.Quests)
local Sets = require(script.Parent.screens.Sets)
local Trial = require(script.Parent.Trial)
local Home = {}
local say = Panel.say
Home.NEW = 15 -- fights played below which PLAY keeps pulsing (plan/lobby.md)

local gui: ScreenGui
local ref: { [string]: any } = {}
local seek: { mode: string, since: number }? = nil
local pad: any = nil
local travelling = false
local action: (() -> ())? = nil

---------------------------------------------------------------- Messages
function Home.toast(text: string)
	for _, c in ref.toasts:GetChildren() do if c:IsA("TextLabel") and c.Text == text then return end end -- never twice at once
	local t = Ui.make("TextLabel", ref.toasts, { Text = text, Font = Panel.BODY, TextSize = 20, TextColor3 = Ui.PAPER, BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.12, Size = UDim2.fromOffset(0, 46), AutomaticSize = Enum.AutomaticSize.X, LayoutOrder = math.floor(os.clock() * 10) % 1e9 })
	Ui.round(t, 23)
	Ui.make("UIPadding", t, { PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) })
	task.delay(4, function()
		TweenService:Create(t, TweenInfo.new(0.3), { TextTransparency = 1, BackgroundTransparency = 1 }):Play()
		task.wait(0.35)
		t:Destroy()
	end)
end
function Home.banner(text: string)
	ref.banner.Text, ref.banner.TextTransparency = text, 0
	ref.bannerLine.Transparency = 0.2
	task.delay(6, function()
		if ref.banner.Text ~= text then return end
		TweenService:Create(ref.banner, TweenInfo.new(0.8), { TextTransparency = 1 }):Play()
		TweenService:Create(ref.bannerLine, TweenInfo.new(0.8), { Transparency = 1 }):Play()
	end)
end

-- The quest card makes room for anything that is happening now; on a phone they would cover each other.
local function small(): boolean return workspace.CurrentCamera.ViewportSize.Y < 500 end
local function questCard()
	local d = Save.data()
	if ref.quests then ref.quests.Visible = d ~= nil and #d.quests.list > 0 and not (small() or ref.quiet or ref.speech or ref.busy) end
end
-- The mentor's card stands at the top, clear of the player's own body and of the buttons on the left; under the
-- strip that says what is going on, when that is there.
local function speechAt()
	if ref.speech then ref.speech.Position = UDim2.new(0.53, 0, 0, if ref.busy then 104 else 10) end
end
function Home.hush()
	if ref.speech then ref.speech:Destroy(); ref.speech = nil end
	questCard()
end
export type Reply = { text: string, fn: () -> (), main: boolean? }
function Home.speak(who: string, tint: Color3, text: string, replies: { Reply })
	Home.hush()
	local f = Ui.make("Frame", gui, { Name = "Speech", AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(620, 142), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.04, ZIndex = 5 })
	ref.speech = f
	speechAt()
	questCard()
	Panel.scale(f, 1000, 500, 1.2)
	Ui.round(f, 18)
	Ui.line(f, tint, 2.5)
	Panel.heading(f, who, 22, tint, { Position = UDim2.fromOffset(20, 7), Size = UDim2.new(1, -40, 0, 26), ZIndex = 5 })
	Panel.words(f, text, 18, Ui.PAPER, { Position = UDim2.fromOffset(20, 34), Size = UDim2.new(1, -40, 0, 46), ZIndex = 5 })
	local r = Panel.row(f, 48, 10, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 20, 1, -10), Size = UDim2.new(1, -40, 0, 48), ZIndex = 5 })
	for i, x in replies do
		local b = Panel.button(r, x.text, if x.main then Panel.GO else Ui.PAPER, if x.main then 260 else 180, 48, x.fn, not x.main)
		b.Name, b.LayoutOrder, b.ZIndex = "Reply" .. i, i, 5
	end
end

function Home.prompt(text: string?, fn: (() -> ())?)
	action = fn
	local b = ref.prompt
	if not b then return end
	b.Visible = text ~= nil and fn ~= nil
	if text then b.Text = text .. (if UserInputService.TouchEnabled then "" else "  [F]") end
end

---------------------------------------------------------------- What is going on
local function status(text: string?, buttons: { { any } }?)
	local s = ref.status
	s.Visible, ref.busy = text ~= nil, text ~= nil
	speechAt()
	questCard()
	if not text then return end
	ref.statusText.Text = text
	for _, c in ref.statusRow:GetChildren() do if c:IsA("GuiButton") then c:Destroy() end end
	for i, b in buttons or {} do
		local x = Panel.button(ref.statusRow, b[1], b[2], 250, 46, b[3], b[2] ~= Panel.GO)
		x.Name, x.LayoutOrder, x.TextSize = b[4], i, 17
	end
	ref.statusText.Size = UDim2.new(1, -24, 0, if buttons and #buttons > 0 then 44 else 60)
	s.Size = UDim2.fromOffset(580, if buttons and #buttons > 0 then 108 else 62)
end
local function clock(s: number): string return string.format("%d:%02d", s // 60, s % 60) end
local shown = ""
-- The player who may start a battle spot. They can leave between two messages from the server.
function Home.nameOf(id: number?): string
	local p = if id then Players:GetPlayerByUserId(id) else nil
	return if p then p.DisplayName else say("someone")
end
-- Drawn again only when the words or buttons change, so a button is never replaced under a finger.
local function refresh(force: boolean?)
	local now = workspace:GetServerTimeNow()
	local text, buttons = nil :: string?, nil :: { { any } }?
	if travelling then
		text = say("travelling")
	elseif seek then
		text = say("searching", { mode = Modes.ById[seek.mode].name, time = clock(math.max(0, now - seek.since)) })
		buttons = { { say("cancel"), Ui.PAPER, function() Save.call("cancel") end, "Cancel" } }
	elseif pad then
		local name = Modes.ById[pad.mode].name
		if pad.ends then text = say("spotStarts", { mode = name, got = pad.count, n = math.max(0, math.ceil(pad.ends - now)) })
		elseif pad.offer then text = Text.get("queue.youStart")
		else text = Text.get("queue.waitStart", { name = Home.nameOf(pad.starter) }) end
		-- Only the first on the spot gets the button, also while a countdown runs.
		if pad.offer then
			buttons = { { Text.get(if pad.count > 1 then "queue.start" else "queue.startAlone"), Panel.GO, function() Save.call("pad", "fill") end, "Fill" } }
			-- Alone there is a second way: look for players in the other lobbies.
			if pad.count == 1 then table.insert(buttons :: { { any } }, { Text.get("queue.quick"), Ui.GOLD, function() Save.call("pad", "quick") end, "Quick" }) end
		end
	end
	local key = tostring(travelling) .. (if seek then seek.mode else "") .. (if pad then pad.pad .. tostring(pad.offer) .. tostring(pad.starter) .. tostring(pad.ends ~= nil) .. pad.count else "")
	if key ~= shown or force then shown = key; status(text, buttons) elseif text then ref.statusText.Text = text end
	ref.left.Visible = not ref.quiet
	ref.play.Visible = not (seek or pad or travelling or ref.quiet)
end

local function onQueue(kind: string, info: any)
	if kind == "searching" then seek, pad = { mode = info.mode, since = info.since }, nil
	elseif kind == "found" then
		seek, pad, travelling = nil, nil, true
		Panel.close()
		Sfx.play("fight")
	elseif kind == "cancelled" then
		seek, travelling = nil, false
		if info.why ~= "player" then Home.toast(Text.get("queue.why_" .. info.why)) end
	elseif kind == "pad" then
		pad = if info.on then info else nil
	elseif kind == "party" then
		Party.members = info.members or {}
		if ref.invite then ref.invite:Destroy(); ref.invite = nil end
		if info.from then
			local f = Ui.make("Frame", gui, { Name = "Invite", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 190), Size = UDim2.fromOffset(520, 120), BackgroundColor3 = Ui.PANEL })
			Panel.scale(f, 1000, 500, 1.2)
			Ui.round(f, 18)
			Ui.line(f, Ui.GOLD, 2)
			ref.invite = f
			Ui.text(f, say("invitedBy", { name = info.from.name }), 20, { Position = UDim2.fromOffset(0, 14) })
			local r = Panel.row(f, 48, 12, { Position = UDim2.fromOffset(60, 56), Size = UDim2.fromOffset(400, 48) })
			local function shut() f:Destroy(); if ref.invite == f then ref.invite = nil end end
			Panel.button(r, say("join"), Panel.GO, 190, 48, function() shut(); Save.call("party", "accept", info.from.id) end)
			Panel.button(r, say("no"), Ui.PAPER, 190, 48, shut, true)
			task.delay(20, function() if f.Parent then shut() end end)
		end
		if Panel.now() == "party" or Panel.now() == "more" then Panel.redraw() end
	end
	refresh()
end
---------------------------------------------------------------- Always there
local function save()
	local d = Save.data()
	if not d then return end
	ref.essence.Text = Panel.money(d.essence)
	ref.over.Visible = d.tester ~= nil
	ref.powers.Text = say(if d.tester then "testOpen" else "powers")
	for _, c in ref.quests:GetChildren() do if c.Name == "Line" then c:Destroy() end end
	-- On a phone they are only a small button on the left, so that the boards of the battle pads can be read.
	local list, done = d.quests.list, 0
	for _, q in list do if q.paid then done += 1 end end
	ref.questsSmall.Text = say("questsShort", { got = done, n = #list })
	ref.questsSmall.Visible = small() and #list > 0
	ref.over.Position = UDim2.fromOffset(0, if ref.questsSmall.Visible then 250 else 190)
	ref.quests.Size = UDim2.fromOffset(352, 40 + #list * 42)
	for i, q in list do
		local l = Ui.make("Frame", ref.quests, { Name = "Line", BackgroundTransparency = 1, Position = UDim2.fromOffset(16, 34 + (i - 1) * 42), Size = UDim2.new(1, -32, 0, 38) })
		Panel.words(l, Quests.text(q), 14, if q.paid then Panel.GO else Ui.PAPER, { Size = UDim2.new(1, 0, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
		Panel.bar(l, q.got / q.need, if q.paid then Panel.GO else Ui.GOLD, { Position = UDim2.fromOffset(0, 25), Size = UDim2.new(1, -64, 0, 7) })
		if q.paid then Panel.tick(l, Panel.GO, 18, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 18) }); continue end
		Ui.text(l, say("of", { got = q.got, n = q.need }), 14, { TextColor3 = Ui.GOLD, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 19), Size = UDim2.fromOffset(60, 18), TextXAlignment = Enum.TextXAlignment.Right })
	end
	questCard()
end
-- Steps aside while practising, when the attack buttons need the room.
function Home.quiet(on: boolean)
	ref.quiet = on
	if not gui then return end
	refresh()
	save()
end

function Home.start()
	gui = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Home", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 2 })
	-- Left column, under Roblox's own bar.
	local left = Ui.make("Frame", gui, { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 62), Size = UDim2.fromOffset(170, 240) })
	Panel.scale(left, 1000, 600, 1.2) -- small enough on a phone to leave the 1v1 board free (tests/lobby/run)
	ref.left = left
	local menu = Panel.button(left, say("menu"), Ui.GOLD, 156, 62, function() Panel.open("menu") end)
	menu.Name, menu.TextSize = "Menu", 25
	local purse = Ui.make("TextButton", left, { Name = "Purse", Text = "", Position = UDim2.fromOffset(0, 70), Size = UDim2.fromOffset(156, 42), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.12 })
	Ui.round(purse, 21)
	purse.Activated:Connect(function() Sfx.play("click"); Bus.fire("open", "shop", "essence") end)
	Ui.round(Ui.make("Frame", purse, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(24, 21), Size = UDim2.fromOffset(15, 15), Rotation = 45, BackgroundColor3 = Ui.GOLD }), 4)
	ref.essence = Ui.text(purse, "0", 20, { TextColor3 = Ui.GOLD, Position = UDim2.fromOffset(44, 0), Size = UDim2.new(1, -52, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	-- In the private test version this opens every skill and ultimate, free to choose.
	ref.powers = Panel.button(left, say("powers"), Color3.fromRGB(186, 150, 255), 156, 58, function() if Save.data().tester then Sets.openAll() else Sets.openMine() end end)
	ref.powers.Position, ref.powers.Name = UDim2.fromOffset(0, 122), "Powers"
	-- And this one makes the tester a new player. Two taps, a moment apart, so that nobody does it by accident.
	local asked = -math.huge
	ref.over = Panel.button(left, say("startOver"), Ui.PAPER, 156, 44, function()
		local since = os.clock() - asked
		if since < 0.7 then return end
		if since < 5 then
			asked = -math.huge
			ref.over.Text = say("startOver")
			Save.call("startOver")
			return
		end
		asked = os.clock()
		local mine = asked
		ref.over.Text = say("startOverSure")
		task.delay(5, function() if asked == mine and ref.over then ref.over.Text = say("startOver") end end)
	end, true)
	ref.over.Position, ref.over.Name, ref.over.TextSize, ref.over.TextWrapped, ref.over.Visible = UDim2.fromOffset(0, 190), "StartOver", 16, true, false

	ref.questsSmall = Panel.button(left, "", Ui.GOLD, 156, 52, function() Bus.fire("open", "quests") end, true)
	ref.questsSmall.Position, ref.questsSmall.Name, ref.questsSmall.Visible = UDim2.fromOffset(0, 190), "QuestsSmall", false

	local quests = Ui.make("TextButton", gui, { Name = "Quests", Text = "", AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 62), Size = UDim2.fromOffset(352, 166), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.18, Visible = false })
	Panel.scale(quests, 1000, 540, 1.2)
	Ui.round(quests, 16)
	quests.Activated:Connect(function() Sfx.play("click"); Bus.fire("open", "quests") end)
	Panel.heading(quests, say("screen_quests"), 16, Ui.GOLD, { Position = UDim2.fromOffset(16, 9) })
	ref.quests = quests

	local play = Panel.button(gui, say("play"), Panel.GO, 250, 84, function() Bus.fire("open", "play") end)
	play.Name, play.AnchorPoint, play.Position, play.TextSize = "Play", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -16), 40
	Ui.line(play, Color3.new(1, 1, 1), 3).Transparency = 0.35
	Ui.make("UIGradient", play, { Rotation = 90, Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(176, 214, 176)) })
	local holder = Ui.make("UIScale", play, {})
	ref.play = play
	local prompt = Panel.button(gui, "", Ui.GOLD, 340, 58, function() if action then action() end end)
	prompt.Name, prompt.AnchorPoint, prompt.Position, prompt.Visible, prompt.TextSize = "Prompt", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -112), false, 23
	Panel.scale(prompt, 1000, 500, 1.2)
	ref.prompt = prompt

	local s = Ui.make("Frame", gui, { Name = "Status", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(580, 62), BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.06, Visible = false })
	Panel.scale(s, 1000, 500, 1.2)
	Ui.round(s, 18)
	Ui.line(s, Panel.GO, 2)
	ref.status = s
	ref.statusText = Ui.text(s, "", 21, { Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 0, 60) })
	ref.statusRow = Panel.row(s, 48, 12, { Position = UDim2.fromOffset(0, 48) });
	(ref.statusRow:FindFirstChildOfClass("UIListLayout") :: UIListLayout).HorizontalAlignment = Enum.HorizontalAlignment.Center

	local toasts = Panel.column(gui, 8, { Name = "Toasts", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 130), Size = UDim2.fromOffset(700, 200) });
	(toasts:FindFirstChildOfClass("UIListLayout") :: UIListLayout).HorizontalAlignment = Enum.HorizontalAlignment.Center
	Panel.scale(toasts, 1000, 500, 1.2)
	ref.toasts = toasts
	ref.banner = Ui.text(gui, "", 40, { Name = "Banner", Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD, Position = UDim2.fromScale(0.1, 0.24), Size = UDim2.new(0.8, 0, 0, 100), TextTransparency = 1 })
	ref.bannerLine = Ui.make("UIStroke", ref.banner, { Color = Ui.INK, Thickness = 3, Transparency = 1 })

	UserInputService.InputBegan:Connect(function(i, handled)
		if handled then return end
		if i.KeyCode == Enum.KeyCode.F or (i.KeyCode == Enum.KeyCode.ButtonX and not Trial.on()) then if ref.prompt.Visible and action then action() end
		elseif i.KeyCode == Enum.KeyCode.M or i.KeyCode == Enum.KeyCode.DPadUp then if Panel.now() then Panel.close() else Panel.open("menu") end end
	end)
	Trial.onChange(Home.quiet)
	Net.Queue.OnClientEvent:Connect(onQueue)
	Net.Toast.OnClientEvent:Connect(function(key, args) Home.toast(Text.get(key, args)) end)
	Bus.on("profile", save)
	save()
	refresh(true)
	local wait = 0
	RunService.Heartbeat:Connect(function(dt)
		local d = Save.data()
		local pulse = d ~= nil and d.fights < Home.NEW
		local cam = workspace.CurrentCamera
		local fit = math.clamp(math.min(cam.ViewportSize.Y / 540, cam.ViewportSize.X / 1000), 0.6, 1.2)
		holder.Scale = fit * (if pulse then 1 + 0.05 * math.sin(os.clock() * 4) else 1)
		wait += dt
		if wait > 0.25 then wait = 0; if seek or pad or travelling then refresh() end end
	end)
end

return Home
