--!strict
-- The shop screen, drawn inside the lobby's window (client/lobby/Panel) like every other screen.
-- Owner: shop (stream 7). The lobby calls Market.start(Panel) once after Save.load(); the screen then
-- opens on Bus "open" with "shop" and, if given, a tab name.
-- Prices come from Roblox, because they differ between countries; ours are only the starting point.
local MarketplaceService = game:GetService("MarketplaceService")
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
local GOLD, ROBUX = Ui.GOLD, utf8.char(0xE002)
local Panel: any = nil -- the lobby's window; handed over by the place, because other places have none
local tab = "essence"
local picking: { string }? = nil -- the emotes marked so far, while choosing
local waiting = false
local prices: { [string]: number | false } = {} -- false = Roblox did not answer

local function say(key: string, args: { [string]: any }?): string return Text.get("shop." .. key, args) end
local function now(): number return workspace:GetServerTimeNow() end
local function isOpen(): boolean return Panel.now() == "shop" end

local function tabOf(i: Rules.Item): string
	if not i.look then return if i.id == "vip" then "vip" elseif i.id == "emotes5" then "emote" else "essence" end
	return if i.look.limited then "limited" else string.match(i.look.place, "^%w+") :: string
end
local function shown(name: string): { Rules.Item }
	local out = {}
	for _, i in Rules.Items do if tabOf(i) == name and Rules.onSale(i, now()) then table.insert(out, i) end end
	return out
end
local function learnPrices(list: { Rules.Item })
	for _, i in list do
		if prices[i.id] ~= nil then continue end
		prices[i.id] = false
		task.defer(function()
			local good, info = pcall(function() return MarketplaceService:GetProductInfoAsync(i.product, if i.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product) end)
			if not good or not info or not info.PriceInRobux then return end
			prices[i.id] = info.PriceInRobux
			if isOpen() then Panel.redraw() end
		end)
	end
end

-- Asks the server; it opens Roblox's own purchase window, which shows the price and asks for a yes.
local function ask(...: any)
	if waiting then return end
	waiting = true
	local res = Save.call(...)
	waiting = false
	local wrong: string? = nil
	if type(res) ~= "table" then wrong = "failed"
	elseif res.ok == false then wrong = if res.why == "unsaved" or res.why == "closed" then res.why else "failed"
	else picking = nil end
	if isOpen() then Panel.tell(if wrong then say(wrong) else nil) end
end

---------------------------------------------------------------- Drawing
local function robux(id: string): string
	local n = prices[id]
	return if n then ROBUX .. " " .. say("price", { n = Panel.money(n) }) else say("see")
end
-- One card: a name, a line or two, and one button at the bottom.
local function card(parent: Instance, title: string, body: string, tint: Color3, lit: boolean, button: string, click: (() -> ())?): any
	local f = Panel.card(parent, tint, lit)
	Panel.heading(f, title, 21, tint, { Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 26) })
	Panel.words(f, body, 17, Ui.MUTE, { Position = UDim2.fromOffset(16, 42), Size = UDim2.new(1, -32, 1, -106) })
	local b: any
	if click then
		b = Panel.button(f, button, tint, 100, 46, click)
	else
		b = Ui.text(f, button, 19, { TextColor3 = tint })
	end
	b.Name, b.AnchorPoint, b.Position, b.Size = "Go", Vector2.new(0, 1), UDim2.new(0, 14, 1, -12), UDim2.new(1, -28, 0, 46)
	return f
end
local function about(l: Looks.Look): string
	local kind, element = string.match(l.place, "^(%w+):?(%w*)$")
	return say(kind :: string .. "Says", { element = element })
end
local function lookCard(parent: Instance, i: Rules.Item, d: any): any
	local l = i.look :: Looks.Look
	local element = string.match(l.place, ":(%w+)$")
	local tint = if element then Ui.TINT[element] else GOLD
	local body = about(l)
	if not Rules.owns(d, l.id) then return card(parent, l.name, body, tint, false, robux(l.id), function() ask("order", l.id) end) end
	if l.place == "emote" then return card(parent, l.name, body, tint, false, say("owned")) end
	local on = d.looks.worn[l.place] == l.id
	local n = d.looks.numbers[l.id]
	if n then body = say("number", { n = n }) .. "\n" .. body end
	return card(parent, l.name, body, tint, on, say(if on then "off" else "wear"), function() ask("wear", l.place, if on then nil else l.id) end)
end

-- Choosing the emotes of the pack: before paying, or afterwards when some are still owed.
local function drawPicking(body: Frame, top: number, d: any, marked: { string })
	local owed = d.looks.owed or 0
	local most = if owed > 0 then owed else Rules.PACK
	local grid = Panel.scroll(body, UDim2.fromOffset(222, 74), 10, { Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top - 66) })
	for n, id in Rules.missing(d) do
		local at = table.find(marked, id)
		local c = Panel.card(grid, if at then GOLD else Ui.MUTE, at ~= nil, function()
			if at then table.remove(marked, at) elseif #marked < most then table.insert(marked, id) end
			Panel.redraw()
		end)
		c.Name, c.LayoutOrder = "Pick_" .. id, n
		Panel.heading(c, Looks.ById[id].name, 20, if at then GOLD else Ui.PAPER, { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Center })
	end
	local ready = if owed > 0 then #marked > 0 else #marked == most
	local go = Panel.button(body, if owed > 0 then say("take", { n = #marked }) else say("chosen", { n = #marked, most = most }) .. "   " .. robux("emotes5"), if ready then GOLD else Ui.MUTE, 380, 54, function()
		if ready then ask("order", "emotes5", marked) end
	end)
	go.Name, go.AnchorPoint, go.Position = "TakePack", Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, 0)
end

local function draw(body: Frame)
	local d = Save.data()
	local open = {}
	for _, name in TABS do if #shown(name) > 0 then table.insert(open, name) end end
	if #open == 0 then
		Panel.words(body, say("empty"), 21, Ui.MUTE, { Name = "Empty", Size = UDim2.fromScale(1, 0.9), TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center })
		return
	end
	if not table.find(open, tab) then tab = open[1] end
	local items = shown(tab)
	learnPrices(items)
	local tabs = Panel.row(body, 48, 6)
	for n, name in open do
		local b = Panel.button(tabs, say(name), if name == tab then GOLD else Ui.PAPER, 113, 48, function()
			tab, picking = name, nil
			Panel.tell(nil)
		end, name ~= tab)
		b.Name, b.LayoutOrder, b.TextSize = "Tab_" .. name, n, 16
	end

	local owed = d.looks.owed or 0
	if tab == "emote" and owed > 0 and not picking then picking = {} end
	local line = if tab == "essence" then say("essenceSays")
		elseif tab == "limited" then say("limitedSays", { date = DateTime.fromUnixTimestamp(Looks.LIMITED_UNTIL):FormatLocalTime("LL", "en-us") })
		elseif tab == "theme" then say("themesSays")
		elseif tab == "emote" and owed > 0 then say("owedSays", { n = owed })
		elseif picking then say("fiveSays")
		else nil
	local top = 60
	if line then
		Panel.words(body, line, 17, Ui.MUTE, { Position = UDim2.fromOffset(2, 58), Size = UDim2.new(1, -4, 0, 44) })
		top = 106
	end
	if picking then
		drawPicking(body, top, d, picking)
		return
	end
	if tab == "vip" then
		local has = d.passes.vip == true
		local c = card(body, items[1].name, say("vipSays"), GOLD, has, if has then say("owned") else robux("vip"), if has then nil else function() ask("order", "vip") end)
		c.Name, c.Position, c.Size = "Item_vip", UDim2.fromOffset(2, top), UDim2.new(1, -4, 0, 260)
		return
	end
	local grid = Panel.scroll(body, UDim2.fromOffset(302, 172), 12, { Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top) })
	for n, i in items do
		local c: any
		if i.look then c = lookCard(grid, i, d)
		elseif i.id == "emotes5" then
			if #Rules.missing(d) < Rules.PACK then continue end
			c = card(grid, i.name, say("fiveSays"), GOLD, false, robux(i.id), function() picking = {}; Panel.tell(nil) end)
		else
			local text = if i.id == "boost" then (if d.boost > 0 then say("boostLeft", { n = math.ceil(d.boost / 60) }) else say("boostSays")) else say("packSays", { time = (PLAY :: any)[i.id] })
			c = card(grid, i.name, text, GOLD, false, robux(i.id), function() ask("order", i.id) end)
		end
		c.Name, c.LayoutOrder = "Item_" .. i.id, n
	end
end

function Screen.start(panel: any)
	Panel = panel
	Panel.add("shop", draw)
	Bus.on("open", function(name, wanted)
		if name ~= "shop" then return end
		picking = nil
		if wanted and table.find(TABS, wanted) then tab = wanted end
		Panel.redraw()
	end)
	Bus.on("fight", function(what) if what == "start" and isOpen() then Panel.close() end end)
	Net.Shop.OnClientEvent:Connect(function(kind, info)
		if kind ~= "granted" or not isOpen() then return end
		local it: any = Rules.ById[info.item] or Looks.ById[info.item]
		Panel.tell(say(if info.number then "numbered" elseif info.back then "paidback" else "granted", { item = if it then it.name else info.item, n = info.number }))
	end)
end
return Screen
