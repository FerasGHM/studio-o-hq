--!strict
-- The shop screen, drawn inside the lobby's window (client/lobby/Panel) like every other screen.
-- Owner: shop (stream 7). The lobby calls Market.start(Panel) once after Save.load(); the screen then
-- opens on Bus "open" with "shop": on its first page, on the page named with it, or with an item's id on the stage
-- where that item is tried on (that is how the lobby's pedestals open it).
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
local Dress = require(script.Parent.Looks)
local Picture = require(script.Parent.Picture)
local Tryon = require(script.Parent.Tryon)
local Screen = {}
-- Four pages. The first one is what the shop wants to show; everything else lies one tap away.
local TABS = { "featured", "looks", "emotes", "essence" }
local SECTIONS: { [string]: { string } } = { looks = { "theme", "finisher", "trail" }, emotes = { "emote", "pose" } }
local PLAY = { essence500 = "15 minutes", essence1200 = "40 minutes", essence3000 = "1.5 hours", essence7000 = "4 hours" }
-- Gold and the diamond mean Essence. Prices in Robux say the word and stand on white, because a bare number beside
-- the balance was taken for Essence.
local GOLD, MONEY = Ui.GOLD, Ui.PAPER
local Panel: any = nil -- the lobby's window; handed over by the place, because other places have none
local tab = TABS[1]
local waiting = false
local prices: { [string]: number | false } = {} -- false = Roblox did not answer

local function say(key: string, args: { [string]: any }?): string return Text.get("shop." .. key, args) end
local function isOpen(): boolean return Panel.now() == "shop" end

-- The private test version shows the whole shop as it will be, also before anything exists in Roblox.
local function shown(name: string): { Rules.Item }
	local d = Save.data()
	if name == "featured" then return Rules.featured(d) end
	local out = {}
	for _, i in Rules.Items do
		if not Rules.onShow(d, i) or i.id == "vip" then continue end
		local kind = if i.look then string.match(i.look.place, "^%w+") :: string else "essence"
		if i.look and i.look.limited then continue end
		if kind == name or SECTIONS[name] and table.find(SECTIONS[name], kind) then table.insert(out, i) end
	end
	return out
end
local function pageOf(i: Rules.Item): string
	for _, name in TABS do if table.find(shown(name), i) then return name end end
	return TABS[1]
end
-- All of a page's prices are asked for at once, and the page is drawn again once, when the last has come.
local asked = 0
local function learnPrices(list: { Rules.Item })
	for _, i in list do
		if prices[i.id] ~= nil or i.product == 0 then continue end
		prices[i.id] = false
		asked += 1
		task.defer(function()
			local good, info = pcall(function() return MarketplaceService:GetProductInfoAsync(i.product, if i.kind == "pass" then Enum.InfoType.GamePass else Enum.InfoType.Product) end)
			if good and info and info.PriceInRobux then prices[i.id] = info.PriceInRobux end
			asked -= 1
			if asked == 0 and isOpen() then Panel.redraw() end
		end)
	end
end

-- On show with its price, but Roblox does not sell it yet: only in the private test version.
local function unsold(i: Rules.Item): boolean return i.product == 0 end
-- Asks the server; it opens Roblox's own purchase window, which shows the price and asks for a yes.
local function ask(...: any)
	if waiting then return end
	waiting = true
	local res = Save.call(...)
	waiting = false
	local wrong: string? = nil
	if type(res) ~= "table" then wrong = "failed"
	elseif res.ok == false then wrong = if res.why == "unsaved" or res.why == "closed" then res.why else "failed"
	end
	Tryon.refresh()
	if wrong then Tryon.tell(say(wrong)) end
	if isOpen() then Panel.tell(if wrong then say(wrong) else nil) end
end

-- The price button. Without a product there is nothing to pay, and the server is not even asked.
local function order(i: Rules.Item)
	if not unsold(i) then ask("order", i.id); return end
	Tryon.tell(say("testBuy"))
	if isOpen() then Panel.tell(say("testBuy")) end
end
local function robux(i: Rules.Item): string
	local n = if unsold(i) then i.robux else prices[i.id]
	return if n then say("price", { n = Panel.money(n) }) else say("see")
end

---------------------------------------------------------------- Trying on, where the buttons are
-- What can be done with an item: the words and the action for wearing it, then the price and the action for buying it.
-- In the test version a look has both.
local function act(i: Rules.Item): (string, (() -> ())?, string?, (() -> ())?)
	local d, l = Save.data(), i.look
	local mine = if l then Rules.bought(d, l.id) else d.passes.vip == true
	local price = if mine then nil else robux(i)
	local function pay() order(i) end
	if not l then return if mine then say("owned") else "", nil, price, pay end
	if not Rules.owns(d, l.id) then return "", nil, price, pay end
	if l.place == "emote" then return say("wheel"), function() Tryon.close(); Bus.fire("open", "wheel") end, price, pay end
	local on = d.looks.worn[l.place] == l.id
	return say(if on then "off" else "wear"), function() ask("wear", l.place, if on then nil else l.id) end, price, pay
end
-- Its neighbours on `page` can be gone on to. `back` = the page to return to; without it the player came from the
-- lobby and goes back there.
local function tryOn(i: Rules.Item, page: string, back: string?)
	local can, at = {}, 1
	for _, x in shown(page) do
		if Tryon.can(x) then table.insert(can, x) end
		if x == i then at = #can end
	end
	Panel.close()
	Tryon.open(can, at, act, function() if back then Bus.fire("open", "shop", back) end end)
end

---------------------------------------------------------------- Drawing
local function status(i: Rules.Item, d: any): (string, Color3)
	local l = i.look
	if l and d.looks.worn[l.place] == l.id then return say("wearing"), GOLD end
	if (l and Rules.bought(d, l.id)) or (i.id == "vip" and d.passes.vip) then return say("owned"), GOLD end
	return robux(i), MONEY
end
-- One item: a picture, its name, its price. All of it is the button.
local function tile(parent: Instance, i: Rules.Item, d: any, w: number, h: number, click: () -> (), kind: string?): any
	local big = h > 200
	local text, tint = status(i, d)
	local element = i.look and string.match(i.look.place, ":(%w+)$")
	local worn = i.look ~= nil and d.looks.worn[i.look.place] == i.id
	local f = Panel.card(parent, if worn then GOLD elseif element then Ui.TINT[element] else Ui.MUTE, worn, click)
	f.Name = "Item_" .. i.id
	local tall = if h > 250 then 178 elseif big then 112 else h - 72
	local pic = Ui.make("Frame", f, { Name = "Picture", Position = UDim2.fromOffset(6, 6), Size = UDim2.new(1, -12, 0, tall), ClipsDescendants = true })
	Ui.round(pic, 10)
	Picture.draw(pic, i, math.min(w - 12, tall))
	local function tag(words: string, color: Color3)
		local t = Ui.text(pic, words, if big then 15 else 13, { Name = "Tag", TextColor3 = Ui.INK, BackgroundTransparency = 0, BackgroundColor3 = color, AnchorPoint = Vector2.new(0, if kind then 1 else 0), Position = if kind then UDim2.new(0, 7, 1, -7) else UDim2.fromOffset(7, 7), Size = UDim2.fromOffset(if big then 78 elseif kind then 66 else 52, if big then 26 else 21), ZIndex = 3 })
		Ui.round(t, 8)
	end
	if i.look and i.look.limited then tag(say("limited"), GOLD) elseif kind then tag(kind, Ui.PAPER) elseif element then tag(element, Ui.TINT[element]) end
	Panel.heading(f, i.name, if big then 21 else 16, nil, { Name = "Name", Position = UDim2.fromOffset(8, tall + 9), Size = UDim2.new(1, -16, 0, if big then 26 else 22), TextXAlignment = Enum.TextXAlignment.Center })
	local go = Ui.text(f, text, if big then 19 else 16, { Name = "Price", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -8), Size = UDim2.new(1, -16, 0, if h > 250 then 42 elseif big then 36 else 28), TextColor3 = if tint == MONEY then Ui.INK else tint, BackgroundColor3 = if tint == MONEY then MONEY else Panel.DEEP, BackgroundTransparency = 0 })
	Ui.round(go, 9)
	return f
end
local function under(f: any, words: string, top: number, h: number, size: number)
	Panel.words(f, words, size, Ui.MUTE, { Name = "Says", Position = UDim2.fromOffset(12, top), Size = UDim2.new(1, -24, 0, h), TextXAlignment = Enum.TextXAlignment.Center })
end
local function about(l: Looks.Look): string
	local kind, element = string.match(l.place, "^(%w+):?(%w*)$")
	return say(kind :: string .. "Says", { element = element })
end
local function featured(body: Frame, top: number, items: { Rules.Item }, d: any)
	for n, i in items do
		local f = tile(body, i, d, 228, 244, function() tryOn(i, "featured", "featured") end)
		f.Position, f.Size = UDim2.fromOffset((n - 1) * 240, top), UDim2.fromOffset(228, 244)
		under(f, if i.look then about(i.look) else say("vipSays"), 148, 48, if i.look then 15 else 13)
	end
	for n, i in Rules.picks(d) do
		local f = tile(body, i, d, 180, 164, function() tryOn(i, pageOf(i), "featured") end, say(string.match((i.look :: any).place, "^%w+") :: string .. "One"))
		f.Position, f.Size = UDim2.fromOffset((n - 1) * 192, top + 256), UDim2.fromOffset(180, 164)
	end
end
local function essence(body: Frame, top: number, items: { Rules.Item }, d: any)
	for n, i in items do
		local f = tile(body, i, d, 180, 300, function() order(i) end)
		f.Position, f.Size = UDim2.fromOffset((n - 1) * 192, top), UDim2.fromOffset(180, 300)
		f:FindFirstChild("Name").TextSize = 18
		local text = if i.id ~= "boost" then say("packSays", { time = (PLAY :: any)[i.id] }) elseif d.boost > 0 then say("boostLeft", { n = math.ceil(d.boost / 60) }) else say("boostSays")
		under(f, text, 214, 36, 14)
	end
end
-- Shelves under each other, five to a row, in one page that scrolls.
local function shelves(body: Frame, top: number, items: { Rules.Item }, d: any)
	local list = Ui.make("ScrollingFrame", body, { Name = "Scroll", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 0, 1, -top), ScrollBarThickness = 6, ScrollBarImageColor3 = GOLD, ScrollingDirection = Enum.ScrollingDirection.Y })
	local y = 2
	for _, kind in SECTIONS[tab] do
		local n = 0
		for _, i in items do
			if string.match((i.look :: any).place, "^%w+") ~= kind then continue end
			if n == 0 then
				Panel.heading(list, say(kind), 21, GOLD, { Name = "Shelf_" .. kind, Position = UDim2.fromOffset(4, y), Size = UDim2.fromOffset(140, 30) })
				Panel.words(list, say(kind .. "Shelf"), 16, Ui.MUTE, { Position = UDim2.fromOffset(150, y + 6), Size = UDim2.fromOffset(780, 22) })
				y += 38
			end
			local f = tile(list, i, d, 178, 168, function() tryOn(i, tab, tab) end)
			f.Position, f.Size = UDim2.fromOffset(3 + n % 5 * 188, y + n // 5 * 178), UDim2.fromOffset(178, 168)
			n += 1
		end
		if n > 0 then y += math.ceil(n / 5) * 178 + 10 end
	end
	list.CanvasSize = UDim2.fromOffset(0, y)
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
	if tab == "featured" then learnPrices(Rules.picks(d)) end
	local tabs = Panel.row(body, 48, 10)
	for n, name in open do
		local b = Panel.button(tabs, say(name), if name == tab then GOLD else Ui.PAPER, 228, 48, function()
			tab = name
			Panel.tell(nil)
		end, name ~= tab)
		b.Name, b.LayoutOrder = "Tab_" .. name, n
	end
	local top = 60
	if tab == "essence" then
		Panel.words(body, say("essenceSays"), 17, Ui.MUTE, { Position = UDim2.fromOffset(2, 60), Size = UDim2.new(1, -4, 0, 24) })
		top = 92
	end
	if tab == "featured" then featured(body, top, items, d) elseif tab == "essence" then essence(body, top, items, d) else shelves(body, top, items, d) end
end

-- Which emotes are on the wheel: everything the player may use, a tick on those that are.
local function wheel(body: Frame)
	local d = Save.data()
	local on, most = Rules.wheel(d), Rules.wheelSize(d)
	Panel.words(body, say("wheelSays", { n = #on, most = most }), 18, Ui.MUTE, { Size = UDim2.new(1, 0, 0, 30) })
	local grid = Panel.scroll(body, UDim2.fromOffset(222, 74), 10, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 1, -36) })
	for n, l in Looks.List do
		if l.place ~= "emote" or not l.ready or not Rules.owns(d, l.id) then continue end
		local at = table.find(on, l.id)
		local c = Panel.card(grid, if at then GOLD else Ui.MUTE, at ~= nil, function()
			local new = table.clone(on)
			if at then table.remove(new, at) elseif #new >= most then Panel.tell(say("wheelFull")); return else table.insert(new, l.id) end
			ask("emotes", new)
			Panel.redraw()
		end)
		c.Name, c.LayoutOrder = "Wheel_" .. l.id, n
		Panel.heading(c, l.name, 20, if at then GOLD else Ui.PAPER, { Size = UDim2.new(1, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Center })
	end
end

function Screen.start(panel: any)
	Panel = panel
	Dress.start(true)
	Panel.add("shop", draw)
	Panel.add("wheel", wheel)
	Bus.on("open", function(name, wanted)
		if name ~= "shop" then return end
		local i = wanted and Rules.ById[wanted]
		if i and Tryon.can(i) and Rules.onShow(Save.data(), i) then tryOn(i, pageOf(i)); return end
		local was = tab
		tab = if table.find(TABS, wanted) then wanted else if i then pageOf(i) else TABS[1]
		if tab ~= was then Panel.redraw() end
	end)
	Bus.on("fight", function(what) if what == "start" and isOpen() then Panel.close() end end)
	Net.Shop.OnClientEvent:Connect(function(kind, info)
		if kind ~= "granted" then return end
		Tryon.refresh()
		local it: any = Rules.ById[info.item] or Looks.ById[info.item]
		local text = (say(if info.number then "numbered" elseif info.back then "paidback" else "granted", { item = if it then it.name else info.item, n = info.number }))
		Tryon.tell(text)
		if isOpen() then Panel.tell(text) end
	end)
end
return Screen
