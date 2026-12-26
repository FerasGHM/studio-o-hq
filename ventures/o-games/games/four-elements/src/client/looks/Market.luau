--!strict
-- The shop screen. Owner: shop (stream 7). A place's client calls Market.start() once after Save.load();
-- it then opens on Bus "open" with "shop" (and a tab name, if given) and closes on Bus "close".
-- Prices come from Roblox, because they differ between countries; ours are only the starting point.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Text = require(Shared.api.Text)
local Looks = require(Shared.content.Looks)
local Rules = require(Shared.content.Market)
local Client = script.Parent.Parent
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Screen = {}
local TABS = { "essence", "vip", "limited", "theme", "finisher", "pose", "emote", "trail" }
local PLAY = { essence500 = "15 minutes", essence1200 = "40 minutes", essence3000 = "1.5 hours", essence7000 = "4 hours" }
local GOLD, BODY = Ui.GOLD, Enum.Font.GothamMedium
local gui: ScreenGui
local tab = "essence"
local note: string? = nil
local picking: { string }? = nil -- the emotes marked so far, while choosing
local waiting = false
local prices: { [string]: number | false } = {} -- false = Roblox did not answer

local function say(key: string, args: { [string]: any }?): string return Text.get("shop." .. key, args) end
local function now(): number return workspace:GetServerTimeNow() end

local function tabOf(i: Rules.Item): string
	if not i.look then return if i.id == "vip" then "vip" elseif i.id == "emotes5" then "emote" else "essence" end
	return if i.look.limited then "limited" else string.match(i.look.place, "^%w+") :: string
end
local function shown(name: string): { Rules.Item }
	local out = {}
	for _, i in Rules.Items do if tabOf(i) == name and Rules.onSale(i, now()) then table.insert(out, i) end end
	return out
end

local draw: () -> ()
local function learnPrices(list: { Rules.Item })
	for _, i in list do
		if prices[i.id] ~= nil then continue end
		prices[i.id] = false
		task.spawn(function()
			local good, info = pcall(function() return MarketplaceService:GetProductInfoAsync(i.product, if i.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product) end)
			if not good or not info or not info.PriceInRobux then return end
			prices[i.id] = info.PriceInRobux
			if gui.Enabled then draw() end
		end)
	end
end

-- Asks the server; it opens Roblox's own purchase window, which shows the price and asks for a yes.
local function ask(...: any)
	if waiting then return end
	waiting = true
	local res = Save.call(...)
	waiting = false
	if type(res) ~= "table" then note = say("failed")
	elseif res.ok == false then note = say(if res.why == "unsaved" then "unsaved" elseif res.why == "closed" then "closed" else "failed")
	else note, picking = nil, nil end
	draw()
end

---------------------------------------------------------------- Drawing
local function column(parent: Instance, gap: number)
	Ui.make("UIListLayout", parent, { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
end
local function pad(o: Instance, n: number)
	Ui.make("UIPadding", o, { PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n), PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n) })
end
local function words(parent: Instance, text: string, size: number, color: Color3?): TextLabel
	return Ui.text(parent, text, size, { Font = BODY, TextColor3 = color or Ui.PAPER, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0) })
end
local function robux(id: string): string
	local n = prices[id]
	return if n then utf8.char(0xE002) .. " " .. say("price", { n = n }) else say("see")
end
-- One card: a name, a line or two, and one button at the bottom.
local function card(parent: Instance, title: string, body: string, tint: Color3, button: string, click: (() -> ())?): Frame
	local f = Ui.make("Frame", parent, { BackgroundColor3 = Ui.INK })
	Ui.round(f, 14)
	Ui.line(f, tint, 1)
	pad(f, 14)
	Ui.text(f, title, 19, { TextColor3 = tint, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 24), TextTruncate = Enum.TextTruncate.AtEnd })
	Ui.text(f, body, 14, { Font = BODY, TextColor3 = Ui.MUTE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 1, -80) })
	if click then
		local b = Ui.button(f, button, tint, click)
		b.AnchorPoint, b.Position, b.Size = Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.new(1, 0, 0, 44)
	else
		Ui.text(f, button, 16, { TextColor3 = tint, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 44) })
	end
	return f
end
local function about(l: Looks.Look): string
	local kind, element = string.match(l.place, "^(%w+):?(%w*)$")
	return say(kind :: string .. "Says", { element = element })
end

local function lookCard(parent: Instance, i: Rules.Item, d: any)
	local l = i.look :: Looks.Look
	local element = string.match(l.place, ":(%w+)$")
	local tint = if element then Ui.TINT[element] else GOLD
	local body = about(l)
	if not Rules.owns(d, l.id) then
		card(parent, l.name, body, tint, robux(l.id), function() ask("order", l.id) end)
	elseif l.place == "emote" then
		card(parent, l.name, body, tint, say("owned"))
	else
		local on = d.looks.worn[l.place] == l.id
		local n = d.looks.numbers[l.id]
		if n then body = say("number", { n = n }) .. "\n" .. body end
		card(parent, l.name, body, tint, say(if on then "off" else "wear"), function() ask("wear", l.place, if on then nil else l.id) end)
	end
end

-- Choosing the emotes of the pack: before paying, or afterwards when some are still owed.
local function drawPicking(grid: Instance, foot: Instance, d: any, marked: { string })
	local owed = d.looks.owed or 0
	local most = if owed > 0 then owed else Rules.PACK
	for _, id in Rules.missing(d) do
		local at = table.find(marked, id)
		card(grid, Looks.ById[id].name, "", if at then GOLD else Ui.MUTE, if at then "✓" else say("choose"), function()
			if at then table.remove(marked, at) elseif #marked < most then table.insert(marked, id) end
			draw()
		end)
	end
	local ready = if owed > 0 then #marked > 0 else #marked == most
	local b = Ui.button(foot, if owed > 0 then say("take", { n = #marked }) else #marked .. " / " .. most .. "   " .. robux("emotes5"), if ready then GOLD else Ui.MUTE, function()
		if ready then ask("order", "emotes5", marked) end
	end)
	b.Size = UDim2.new(0, 260, 0, 48)
end

function draw()
	local d = Save.data()
	if not d then return end
	local old = gui:FindFirstChild("Items", true) :: ScrollingFrame?
	local scrolled = if old and old:GetAttribute("tab") == tab then old.CanvasPosition else Vector2.zero
	gui:ClearAllChildren()
	local open = {}
	for _, name in TABS do if #shown(name) > 0 then table.insert(open, name) end end
	if #open > 0 and not table.find(open, tab) then tab = open[1] end
	local items = shown(tab)
	learnPrices(items)

	-- Everything behind the shop stops taking touches.
	local back = Ui.make("TextButton", gui, { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1) })
	local f = Ui.make("Frame", back, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(940, 640), BackgroundColor3 = Ui.PANEL })
	Ui.round(f, 18)
	Ui.scale(f, 0.5)
	pad(f, 22)
	column(f, 12)
	local head = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 1 })
	Ui.text(head, say("title"), 30, { Font = Enum.Font.GothamBlack, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0.4, 0, 1, 0) })
	Ui.text(head, say("balance", { n = d.essence }), 18, { TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromScale(0.4, 0), Size = UDim2.new(0.6, -140, 1, 0) })
	local x = Ui.button(head, say("close"), Ui.PAPER, Screen.close)
	x.AnchorPoint, x.Position, x.Size = Vector2.new(1, 0), UDim2.fromScale(1, 0), UDim2.fromOffset(120, 46)

	if #open == 0 then
		words(f, say("empty"), 20).LayoutOrder = 2
		return
	end
	local tabs = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 2 })
	Ui.make("UIListLayout", tabs, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder })
	for n, name in open do
		local on = name == tab
		local b = Ui.button(tabs, say(name), if on then GOLD else Ui.INK, function() tab, note, picking = name, nil, nil; draw() end)
		b.LayoutOrder, b.TextSize, b.Size = n, 15, UDim2.fromOffset(105, 44)
		if not on then b.TextColor3 = Ui.PAPER end
	end

	local owed = d.looks.owed or 0
	if tab == "emote" and owed > 0 and not picking then picking = {} end
	local top = note
		or (if tab == "essence" then say("essenceSays")
			elseif tab == "limited" then say("limitedSays", { date = DateTime.fromUnixTimestamp(Looks.LIMITED_UNTIL):FormatLocalTime("LL", "en-us") })
			elseif tab == "emote" and owed > 0 then say("owedSays", { n = owed })
			elseif picking then say("fiveSays")
			else nil)
	if top then words(f, top, 16, if note then GOLD else Ui.MUTE).LayoutOrder = 3 end

	local grid = Ui.make("ScrollingFrame", f, { Name = "Items", LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, if picking then 340 else 410), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 6, ScrollingDirection = Enum.ScrollingDirection.Y })
	grid:SetAttribute("tab", tab)
	task.defer(function() if grid.Parent then grid.CanvasPosition = scrolled end end)
	pad(grid, 3)
	Ui.make("UIGridLayout", grid, { CellSize = if tab == "vip" then UDim2.new(1, -8, 0, 240) else UDim2.fromOffset(284, if picking then 100 else 180), CellPadding = UDim2.fromOffset(12, 12), SortOrder = Enum.SortOrder.LayoutOrder })
	if picking then
		local foot = Ui.make("Frame", f, { LayoutOrder = 5, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 48) })
		column(foot, 0)
		drawPicking(grid, foot, d, picking)
		return
	end
	for _, i in items do
		if i.look then lookCard(grid, i, d)
		elseif i.id == "vip" then
			local has = d.passes.vip == true
			card(grid, i.name, say("vipSays"), GOLD, if has then say("owned") else robux(i.id), if has then nil else function() ask("order", "vip") end)
		elseif i.id == "emotes5" then
			if #Rules.missing(d) >= Rules.PACK then card(grid, i.name, say("fiveSays"), GOLD, robux(i.id), function() picking = {}; draw() end) end
		else
			local body = if i.id == "boost" then say("boostSays") .. (if d.boost > 0 then "\n" .. say("boostLeft", { n = math.ceil(d.boost / 60) }) else "") else say("packSays", { time = (PLAY :: any)[i.id] })
			card(grid, i.name, body, GOLD, robux(i.id), function() ask("order", i.id) end)
		end
	end
end

function Screen.open(name: string?)
	if name and table.find(TABS, name) then tab = name end
	note, picking = nil, nil
	gui.Enabled = true
	draw()
end
function Screen.close()
	gui.Enabled = false
	gui:ClearAllChildren()
	Bus.fire("close", "shop")
end

function Screen.start()
	gui = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Shop", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 20, Enabled = false })
	Bus.on("open", function(name, args) if name == "shop" then Screen.open(args) elseif gui.Enabled then Screen.close() end end)
	Bus.on("close", function(name) if name == "shop" and gui.Enabled then Screen.close() end end)
	Bus.on("fight", function(what) if what == "start" and gui.Enabled then Screen.close() end end)
	Bus.on("profile", function() if gui.Enabled then draw() end end)
	Net.Shop.OnClientEvent:Connect(function(kind, info)
		if kind ~= "granted" or not gui.Enabled then return end
		local it = Rules.ById[info.item] or Looks.ById[info.item]
		note = say(if info.number then "numbered" elseif info.back then "paidback" else "granted", { item = if it then it.name else info.item, n = info.number })
		draw()
	end)
end
return Screen
