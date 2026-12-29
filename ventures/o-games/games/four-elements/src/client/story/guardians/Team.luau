--!strict
-- A Guardian Fight's own words and signs: its title, what the team has left (knock-outs, revives, time), the
-- phase's hint, the sign over a fallen teammate, and the result. Everything else on the screen is the fight's
-- (common/Hud) and the story's (Talk, Draw, Cast). Owner: Guardian Fights (stream 10).
--   Team.open(info)   Team.message(kind, info)   Team.step(dt)   Team.results(info)   Team.clear()
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Text = require(Shared.api.Text)
local Build = require(Shared.content.Guardians.Build)
local Levels = require(Shared.content.Guardians.Levels)
local Scaling = require(Shared.content.Guardians.Scaling)
local Looks = require(Shared.content.Looks)
local Client = script.Parent.Parent.Parent
local FightClient = require(Client.common.FightClient)
local Hud = require(Client.common.Hud)
local Marks = require(Client.common.Marks)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Sfx = require(Client.fx.Sfx)
local Team = {}
local t = function(key: string, args: any?): string return Text.get("guardians." .. key, args) end
local HELP = Color3.fromRGB(140, 255, 170) -- the colour of safe places in the story's warnings
local LATE = 60 -- seconds left from which the clock is shown in red

type Sign = { ring: BasePart, gui: BillboardGui, fill: Frame }
local gui: ScreenGui? = nil
local ref: any = {}
local fight: any = nil -- { guardian, level, players }
local view: any = nil -- the team as the server last told it
local at = 0 -- when that was
local signs: { [string]: Sign } = {}

local function clock(seconds: number): string
	local s = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", s // 60, s % 60)
end
local function hint(key: string?)
	if key and ref.hint then ref.hint.Text = Text.get(key) end
end
function Team.clear()
	for id, s in signs do s.ring:Destroy(); s.gui:Destroy(); signs[id] = nil end
	if gui then gui:Destroy(); gui = nil end
	table.clear(ref)
	fight, view = nil, nil
end

function Team.open(info: any)
	Team.clear()
	fight = info
	local i = FightClient.info()
	if i then
		i.many = true
		for id, f in i.fighters do if f.team == 1 and id ~= i.you then Marks.join(f) end end
	end
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Guardian", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 1 })
	gui = g
	local box = Ui.make("Frame", g, { Name = "Team", BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(24, 96), Size = UDim2.fromOffset(300, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Ui.round(box, 10)
	Ui.scale(box, 0.7)
	Ui.make("UIPadding", box, { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 12) })
	Ui.make("UIListLayout", box, { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder })
	local function row(size: number, order: number): TextLabel
		return Ui.text(box, "", size, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = order })
	end
	ref.box, ref.clock, ref.own, ref.hint = box, row(22, 1), row(16, 2), row(15, 3)
	ref.hint.TextColor3, ref.hint.Font = Ui.MUTE, Enum.Font.GothamMedium
	hint(info.hint)
	local name = Ui.make("Frame", g, { Name = "Title", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(900, 130) })
	Ui.scale(name)
	local small = Ui.text(name, t(info.level), 22, { TextColor3 = Ui.TINT[Build.ById[info.guardian].element], TextStrokeTransparency = 0.5 })
	local big = Ui.text(name, t(info.guardian), 54, { Font = Enum.Font.GothamBlack, Position = UDim2.fromOffset(0, 34), TextStrokeTransparency = 0.4 })
	task.delay(2.6, function()
		for _, l in { small, big } do if l.Parent then TweenService:Create(l, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play() end end
		task.delay(0.7, function() name:Destroy() end)
	end)
end

---------------------------------------------------------------- Over a fallen teammate
local function sign(id: string, name: string): Sign
	local ring = Instance.new("Part")
	ring.Name, ring.Shape, ring.Material, ring.Color, ring.Transparency = "ReviveRing", Enum.PartType.Cylinder, Enum.Material.Neon, HELP, 0.75
	ring.Anchored, ring.CanCollide, ring.CanTouch, ring.CanQuery, ring.CastShadow = true, false, false, false, false
	ring.Size = Vector3.new(0.12, Scaling.ReviveRange * 2, Scaling.ReviveRange * 2)
	ring.Parent = workspace
	local g = Ui.make("BillboardGui", ring, { Name = "Revive", Size = UDim2.fromOffset(190, 44), StudsOffsetWorldSpace = Vector3.new(0, 6, 0), AlwaysOnTop = true, LightInfluence = 0 })
	Ui.text(g, t("needed", { name = name }), 16, { TextColor3 = HELP, TextStrokeTransparency = 0.3, TextWrapped = false })
	local back = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 26), Size = UDim2.fromOffset(120, 9), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.2 })
	Ui.round(back, 5)
	local fill = Ui.make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = HELP })
	Ui.round(fill, 5)
	local s = { ring = ring, gui = g, fill = fill }
	signs[id] = s
	return s
end
local function rootOf(i: any, id: string): BasePart?
	local f = i.fighters[tonumber(id) :: number]
	return if f and f.model then f.model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

function Team.message(kind: string, info: any)
	if not fight then return end
	if kind == "team" then view, at = info, os.clock()
	elseif kind == "boss" and info.mode == "shift" and info.phase then hint("guardians." .. fight.guardian .. info.phase) end
end
function Team.step(_dt: number)
	local i = FightClient.info()
	if not gui or not view or not i or i.over then return end
	local since = os.clock() - at
	local mine = view.team[tostring(i.you)]
	local _, top = Hud.clear()
	ref.box.Position = UDim2.fromOffset(24, math.max(70, top * workspace.CurrentCamera.ViewportSize.Y + 10))
	local seconds = view.seconds - since
	ref.clock.Text = clock(seconds)
	ref.clock.TextColor3 = if seconds < LATE then Ui.TINT.Fire else Ui.PAPER
	local own = if mine then t("left", { n = mine.left }) else ""
	if fight.players > 1 then own ..= "     " .. t("revives", { n = view.revives }) end
	ref.own.Text = own
	if mine then
		-- What is said while you lie there; the fight clears it when you stand up.
		if mine.state == "returning" and mine.back then Hud.note(t("back", { n = math.max(1, math.ceil(mine.back - since)) }))
		elseif mine.state == "out" then Hud.note(t(if view.revives > 0 then "waiting" else "watching")) end
	end
	for id, m in view.team do
		local root = if m.state == "out" and view.revives > 0 and id ~= tostring(i.you) then rootOf(i, id) else nil
		if root then
			local s = signs[id] or sign(id, i.fighters[tonumber(id) :: number].name)
			s.ring.CFrame = CFrame.new(root.Position.X, i.origin.Y + 0.3, root.Position.Z) * CFrame.Angles(0, 0, math.pi / 2)
			s.fill.Size = UDim2.fromScale(if m.progress then math.clamp(m.progress + since / Scaling.ReviveSeconds, 0, 1) else 0, 1)
		end
	end
	for id, s in signs do
		local m = view.team[id]
		if not m or m.state ~= "out" or view.revives <= 0 then s.ring:Destroy(); s.gui:Destroy(); signs[id] = nil end
	end
end

---------------------------------------------------------------- The result
local panel: ScreenGui? = nil
local function away() if panel then panel:Destroy(); panel = nil end end
function Team.results(info: any)
	Team.clear()
	away()
	Sfx.music(nil)
	Sfx.play(if info.won then "win" else "lose")
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "GuardianEnd", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 3 })
	panel = g
	local f = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(480, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.06 })
	Ui.round(f, 18)
	Ui.scale(f, 0.6)
	Ui.make("UIPadding", f, { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) })
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	Ui.text(f, t(if info.won then "won" else "lost"), 36, { Font = Enum.Font.GothamBlack, TextColor3 = if info.won then Ui.GOLD else Ui.PAPER })
	Ui.text(f, t(info.guardian) .. "   " .. t(info.level), 18, { TextColor3 = Ui.MUTE })
	if info.won then Ui.text(f, t("time", { time = clock(info.seconds) }), 20)
	else Ui.text(f, t(if info.why == "time" then "lostTime" else "lostTeam") .. "     " .. t("phase", { n = info.phase }), 16, { Font = Enum.Font.GothamMedium }) end
	local paid = info.paid
	if paid and paid.essence > 0 then Ui.text(f, t("reward", { n = paid.essence }), 28, { Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD }) end
	local look = info.look and Looks.ById[info.look]
	if look then Ui.text(f, t("look", { name = look.name .. " " .. look.place }), 20, { TextColor3 = Ui.TINT[Build.ById[info.guardian].element] }) end
	local busy = false
	local function go(name: string, ...: any)
		if busy then return end
		busy = true
		if not Save.call(name, ...) then busy = false end
	end
	local harder = if info.won then Levels.LEVELS[(table.find(Levels.LEVELS, info.level) :: number) + 1] else nil
	if harder then Ui.button(f, t("next", { level = t(harder) }), Ui.GOLD, function() go("guardian", info.guardian, harder) end) end
	Ui.button(f, t("again"), if harder then Ui.INK else Ui.GOLD, function() go("guardian", info.guardian, info.level) end).TextColor3 = if harder then Ui.PAPER else Ui.INK
	local home = Ui.button(f, t("home"), Ui.INK, function() go("home") end)
	home.TextColor3 = Ui.PAPER
end
Bus.on("fight", function(what) if what == "start" then away() end end)
return Team
