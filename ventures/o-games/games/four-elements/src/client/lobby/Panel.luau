--!strict
-- The one window every menu screen is drawn in, and the pieces they share. One screen is open at a time.
--   Panel.add(name, draw)      draw(body, args) fills an empty frame; it runs again whenever the save changes
--   Panel.open(name, args?)    also through Bus "open"; Panel.close() also through Bus "close"
--   Panel.redraw()             after something that is not in the save changed
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Text = require(Shared.api.Text)
local Client = script.Parent.Parent
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Panel = {}
Panel.WIDTH, Panel.HEIGHT = 1000, 564
Panel.BODY = Enum.Font.GothamMedium
Panel.GO = Color3.fromRGB(98, 214, 112) -- the green of Play, used for nothing else
Panel.DEEP = Color3.fromRGB(26, 23, 36)

local screens: { [string]: (Frame, any) -> () } = {}
local gui: ScreenGui? = nil
local frame: Frame? = nil
local open: string? = nil
local args: any = nil
local note: string? = nil
local path: { { any } } = {} -- the screens behind this one, for the arrow back

function Panel.say(key: string, more: { [string]: any }?): string return Text.get("lobby." .. key, more) end
local say = Panel.say
function Panel.money(n: number): string -- 12345 -> 12,345
	local s = tostring(math.floor(n))
	repeat
		local new, k = string.gsub(s, "^(%d+)(%d%d%d)", "%1,%2")
		s = new
	until k == 0
	return s
end

---------------------------------------------------------------- Pieces
function Panel.scale(o: GuiObject, w: number, h: number, most: number?)
	local s = Ui.make("UIScale", o, {})
	local cam = workspace.CurrentCamera
	local function fit() s.Scale = math.clamp(math.min(cam.ViewportSize.Y / h, cam.ViewportSize.X / w), 0.45, most or 1.35) end
	fit()
	local con = cam:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
	s.Destroying:Connect(function() con:Disconnect() end)
end
function Panel.pad(o: Instance, n: number)
	Ui.make("UIPadding", o, { PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n), PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n) })
end
function Panel.row(parent: Instance, height: number, gap: number, props: { [string]: any }?): Frame
	local f = Ui.make("Frame", parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height) })
	Ui.make("UIListLayout", f, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, VerticalAlignment = Enum.VerticalAlignment.Center })
	for k, v in props or {} do (f :: any)[k] = v end
	return f
end
function Panel.column(parent: Instance, gap: number, props: { [string]: any }?): Frame
	local f = Ui.make("Frame", parent, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder })
	for k, v in props or {} do (f :: any)[k] = v end
	return f
end
-- Scrolls when there is too much; remembers where it was between redraws.
function Panel.scroll(parent: Instance, cell: UDim2, gap: number, props: { [string]: any }?): ScrollingFrame
	local f = Ui.make("ScrollingFrame", parent, { Name = "Scroll", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollBarImageColor3 = Ui.GOLD, ScrollingDirection = Enum.ScrollingDirection.Y })
	Ui.make("UIGridLayout", f, { CellSize = cell, CellPadding = UDim2.fromOffset(gap, gap), SortOrder = Enum.SortOrder.LayoutOrder })
	Panel.pad(f, 3)
	for k, v in props or {} do (f :: any)[k] = v end
	return f
end
function Panel.words(parent: Instance, text: string, size: number, color: Color3?, props: { [string]: any }?): TextLabel
	local l = Ui.text(parent, text, size, { Font = Panel.BODY, TextColor3 = color or Ui.PAPER, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top })
	for k, v in props or {} do (l :: any)[k] = v end
	return l
end
function Panel.heading(parent: Instance, text: string, size: number, color: Color3?, props: { [string]: any }?): TextLabel
	local l = Ui.text(parent, text, size, { Font = Enum.Font.GothamBlack, TextColor3 = color or Ui.PAPER, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd })
	for k, v in props or {} do (l :: any)[k] = v end
	return l
end
-- A card with a coloured edge. Give `click` to make all of it a button.
function Panel.card(parent: Instance, tint: Color3, lit: boolean, click: (() -> ())?): any
	local f = Ui.make(if click then "TextButton" else "Frame", parent, { BackgroundColor3 = if lit then Ui.INK:Lerp(tint, 0.2) else Ui.INK })
	if click then
		f.Text, f.AutoButtonColor = "", true
		f.Activated:Connect(function() Panel.click(); click() end)
	end
	Ui.round(f, 14)
	Ui.line(f, tint, if lit then 3 else 1).Transparency = if lit then 0 else 0.45
	return f
end
-- A check mark, drawn, because the fonts have no such letter.
function Panel.tick(parent: Instance, tint: Color3, size: number, props: { [string]: any }?): Frame
	local f = Ui.make("Frame", parent, { Name = "Tick", BackgroundTransparency = 1, Size = UDim2.fromOffset(size, size) })
	for _, b in { { 0.27, 0.63, 0.42, 45 }, { 0.62, 0.5, 0.78, -50 } } do
		Ui.round(Ui.make("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(b[1], b[2]), Size = UDim2.new(b[3], 0, 0, size * 0.16), Rotation = b[4], BackgroundColor3 = tint, ZIndex = 2 }), size * 0.08)
	end
	for k, v in props or {} do (f :: any)[k] = v end
	return f
end
function Panel.click() require(Client.fx.Sfx).play("click") end
-- A button of a chosen width; quiet ones are dark with coloured letters.
function Panel.button(parent: Instance, text: string, tint: Color3, w: number, h: number, click: () -> (), quiet: boolean?): TextButton
	local b = Ui.button(parent, text, if quiet then Ui.INK else tint, click)
	b.Size, b.TextSize = UDim2.fromOffset(w, h), 19
	if quiet then b.TextColor3 = tint; Ui.line(b, tint, 1.5) end
	return b
end
function Panel.bar(parent: Instance, share: number, tint: Color3, props: { [string]: any }?): Frame
	local back = Ui.make("Frame", parent, { BackgroundColor3 = Panel.DEEP, Size = UDim2.new(1, 0, 0, 14) })
	Ui.round(back, 7)
	if share > 0 then Ui.round(Ui.make("Frame", back, { BackgroundColor3 = tint, Size = UDim2.fromScale(math.clamp(share, 0.03, 1), 1) }), 7) end
	for k, v in props or {} do (back :: any)[k] = v end
	return back
end
-- Buying asks twice: the first tap turns the button into "Buy for 1,500?".
local asking: string? = nil
local buying = false
function Panel.buy(parent: Instance, item: string, tint: Color3, w: number, h: number, done: (() -> ())?): TextButton
	local Economy = require(Shared.economy.Economy)
	local d = Save.data()
	local cost, why = Economy.price(d, item)
	if not cost then
		local n = require(Shared.content.Prices).elementFights[math.min(4, #d.elements)]
		local b = Panel.button(parent, Text.get("economy.why." .. (why or "unknown"), { n = n }), Ui.MUTE, w, h, function() end, true)
		b.TextSize, b.TextWrapped = 16, true
		return b
	end
	local poor = d.essence < cost
	local sure = asking == item and not poor
	return Panel.button(parent, if sure then say("sure", { n = Panel.money(cost) }) else say("buy", { n = Panel.money(cost) }), if poor then Ui.MUTE else Ui.GOLD, w, h, function()
		if buying then return end
		local function short(): string return Text.get("economy.why.poor", { n = Panel.money(math.max(0, cost - Save.data().essence)) }) end
		if poor then
			Panel.tell(short())
		elseif not sure then
			asking = item
			Panel.tell(nil)
		else
			buying = true
			local res = Save.call("buy", item)
			buying, asking = false, nil
			-- It worked, or the player reads why not.
			if Economy.owns(Save.data(), item) then
				require(Client.fx.Sfx).play("win")
				note = nil
				if done then done() end
				Panel.redraw()
			elseif type(res) == "table" and res.why == "poor" then Panel.tell(short())
			elseif type(res) == "table" and res.why then Panel.tell(Text.get("economy.why." .. res.why, { n = "" }))
			else Panel.tell(say("tryAgain")) end
		end
	end, not sure)
end

---------------------------------------------------------------- The window
function Panel.add(name: string, draw: (Frame, any) -> ()) screens[name] = draw end
function Panel.now(): string? return open end
function Panel.tell(text: string?) note = text; Panel.redraw() end

local function scrolls(f: Instance): { ScrollingFrame }
	local out = {}
	for _, s in f:GetDescendants() do if s:IsA("ScrollingFrame") then table.insert(out, s) end end
	return out
end
function Panel.redraw()
	local g, name = gui, open
	if not g or not name or not Save.data() then return end
	local was: { [number]: Vector2 } = {}
	if frame then
		for i, s in scrolls(frame) do was[i] = s.CanvasPosition end
		frame:Destroy()
	end
	local f = Ui.make("Frame", g:FindFirstChild("Back"), { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(Panel.WIDTH, Panel.HEIGHT), BackgroundColor3 = Ui.PANEL, Active = true })
	frame = f
	Ui.round(f, 20)
	Ui.line(f, Ui.GOLD, 2).Transparency = 0.5
	Panel.scale(f, Panel.WIDTH + 30, Panel.HEIGHT + 8)
	if #path > 0 then
		local b = Panel.button(f, "<", Ui.GOLD, 58, 50, Panel.back)
		b.Name, b.Position, b.TextSize = "PageBack", UDim2.fromOffset(20, 9), 30
	end
	Panel.heading(f, say("screen_" .. name), 32, nil, { Position = UDim2.fromOffset(if #path > 0 then 94 else 26, 10), Size = UDim2.fromOffset(500, 48) })
	local purse = Ui.make("Frame", f, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -94, 0, 12), Size = UDim2.fromOffset(190, 44), BackgroundColor3 = Panel.DEEP })
	Ui.round(purse, 22)
	Ui.round(Ui.make("Frame", purse, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(24, 22), Size = UDim2.fromOffset(16, 16), Rotation = 45, BackgroundColor3 = Ui.GOLD }), 4)
	Ui.text(purse, Panel.money(Save.data().essence), 21, { TextColor3 = Ui.GOLD, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -52, 1, 0), TextXAlignment = Enum.TextXAlignment.Left })
	local x = Ui.button(f, "X", Ui.PAPER, Panel.close)
	x.Name, x.AnchorPoint, x.Position, x.Size, x.TextSize = "Close", Vector2.new(1, 0), UDim2.new(1, -18, 0, 6), UDim2.fromOffset(58, 56), 26
	local body = Ui.make("Frame", f, { Name = "Body", BackgroundTransparency = 1, Position = UDim2.fromOffset(26, 70), Size = UDim2.new(1, -52, 1, if note then -112 else -80) })
	if note then Panel.words(f, note, 18, Ui.GOLD, { Position = UDim2.new(0, 26, 1, -34), Size = UDim2.new(1, -52, 0, 26) }) end
	screens[name](body, args)
	task.defer(function()
		if frame ~= f then return end
		for i, s in scrolls(f) do if was[i] then s.CanvasPosition = was[i] end end
	end)
end

function Panel.open(name: string, more: any)
	if not screens[name] then return end
	if not gui then
		local g = Ui.make("ScreenGui", Players.LocalPlayer.PlayerGui, { Name = "Panel", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 10 })
		gui = g
		-- Everything behind stops taking touches; a tap beside the window closes it.
		local back = Ui.make("TextButton", g, { Name = "Back", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(), BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
		back.Activated:Connect(function() Panel.close() end)
		TweenService:Create(back, TweenInfo.new(0.15), { BackgroundTransparency = 0.45 }):Play()
	end
	if open and open ~= name then table.insert(path, { open, args }) end
	open, args, note, asking = name, more, nil, nil
	if frame then frame:Destroy(); frame = nil end
	Panel.redraw()
end
function Panel.back()
	local last = table.remove(path)
	if not last then Panel.close(); return end
	open = nil
	Panel.open(last[1], last[2])
end
function Panel.close()
	table.clear(path)
	local was = open
	if not was then return end
	open, args, note, asking = nil, nil, nil, nil
	if gui then gui:Destroy() end
	gui, frame = nil, nil
	Bus.fire("close", was)
end

function Panel.start()
	Bus.on("open", function(name, more)
		if screens[name] then Panel.open(name, more) elseif open then Panel.close() end
	end)
	Bus.on("close", function(name) if name == open then Panel.close() end end)
	Bus.on("profile", function() Panel.redraw() end)
end
return Panel
