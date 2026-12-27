--!strict
-- The shop screen in the lobby's own window, drawn with real Roblox classes but no Roblox: every property must exist and fit, every
-- text must be in the strings, and every button must ask the server for the right thing.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local C = require("../lib/check")
local Looks = require("../../src/shared/content/Looks")
local Rules = require("../../src/shared/content/Market")
local Bus = require("../../src/shared/api/Bus")
local Text = require("../../src/shared/api/Text")
local Profile = require("../../src/shared/economy/Profile")
type Any = any

---------------------------------------------------------------- Instances that also have events and answer to mouse clicks
local wrapped: { [Any]: Any } = {}
local clicks: { [Any]: () -> () } = {}
local function bare(v: Any): Any return if type(v) == "table" and rawget(v, "real") then v.real else v end
local function wrap(real: Any): Any
	if real == nil then return nil end
	if wrapped[real] then return wrapped[real] end
	local meta: Any = {}
	local w = setmetatable({ real = real }, meta)
	meta.__newindex = function(_, k, v) real[k] = bare(v) end
	meta.__index = function(_, k)
		if k == "Activated" then
			assert(real:IsA("GuiButton"), "Activated on " .. real.ClassName)
			return { Connect = function(_, fn) clicks[real] = fn end }
		elseif k == "Destroying" then return { Connect = function() end }
		elseif k == "PlayerGui" then return w
		elseif k == "GetPropertyChangedSignal" then return function() return { Connect = function() end } end
		elseif k == "CanvasPosition" then return roblox.Vector2.zero
		elseif k == "ViewportSize" then return roblox.Vector2.new(1280, 720) end
		local v = real[k]
		if type(v) == "function" then
			return function(_, ...)
				local out = v(real, ...)
				return if typeof(out) == "Instance" then wrap(out) else out
			end
		end
		return if typeof(v) == "Instance" then wrap(v) else v
	end
	wrapped[real] = w
	return w
end
local home = wrap(roblox.Instance.new("Folder"))
local asked: { { Any } } = {}
local save: Any = Profile.new("Fire")
local onShop: (string, Any) -> ()
local Save = {
	data = function() return save end,
	call = function(name: string, ...)
		table.insert(asked, { name, ... })
		return if name == "wear" then { data = save, unsaved = false } else { ok = true }
	end,
}
local env: Any = {}
for _, name in { "UDim", "UDim2", "Vector2", "Color3", "Enum" } do env[name] = (roblox :: any)[name] end
env.Instance = { new = function(class) return wrap(roblox.Instance.new(class)) end }
env.workspace = { CurrentCamera = wrap(roblox.Instance.new("Camera")), GetServerTimeNow = function() return 1800000000 end }
env.TweenInfo = { new = function() end }
local later: { () -> () } = {}
env.task = { defer = function(f) table.insert(later, f) end }
local function settle() while #later > 0 do table.remove(later, 1)() end end
env.game = { GetService = function(_, name)
	if name == "Players" then return { LocalPlayer = { PlayerGui = home } } end
	if name == "TweenService" then return { Create = function() return { Play = function() end } end } end
	if name == "MarketplaceService" then return { GetProductInfoAsync = function(_, id) return { PriceInRobux = id } end } end
	return { Shared = { api = { Bus = "bus", Net = "net", Text = "text" }, content = { Looks = "looks", Market = "rules" } } }
end }
local function load(path: string, modules: { [string]: Any }): Any
	local e = table.clone(env)
	e.script = { Parent = { Looks = "dress", Picture = "picture", Tryon = "tryon", Parent = { common = { Save = "save", Ui = "ui" }, fx = { Sfx = "sfx" }  } } }
	e.require = function(want: string) return assert(modules[want], want) end
	return (luau.load(fs.readFile(path), { debugName = path, environment = e }) :: any)()
end
local sfx = { play = function() end }
local Ui = load("src/client/common/Ui.luau", { sfx = sfx })
local net = { Shop = { OnClientEvent = { Connect = function(_, fn) onShop = fn end } } }
local lost: { string } = {}
local Words = { get = function(key: string, args: Any): string
	local s = Text.get(key, args)
	if s == key or string.find(s, "{%w+}") then table.insert(lost, key) end
	return s
end }
local tried: Any, told: string? = nil, nil
local Tryon = { can = function(i) return i.look ~= nil and i.look.ready or i.id == "vip" end, open = function(items, at, act, done) tried = { items = items, at = at, act = act, done = done } end, close = function() end, refresh = function() end, tell = function(t) told = t end }
local Picture = { draw = function(holder, i, px) assert(holder.Parent and i.id and px > 50); holder.Name = "Drawn" end }
local Panel = load("src/client/lobby/Panel.luau", { bus = Bus, text = Words, save = Save, ui = Ui, sfx = sfx })
local Screen = load("src/client/looks/Market.luau", { bus = Bus, net = net, text = Words, looks = Looks, rules = Rules, save = Save, ui = Ui, dress = { start = function(lobby) assert(lobby == true) end }, tryon = Tryon, picture = Picture })

local function shop(name: string?) Bus.fire("open", "shop", name); settle() end
local function window(): Any return bare(home):FindFirstChild("Panel") end
local function find(name: string): Any return window() and window():FindFirstChild(name, true) end
local function press(name: string) clicks[assert(find(name), name .. " is not on the screen")](); settle() end
local function price(id: string): string return find("Item_" .. id).Price.Text end
local function has(s: string): boolean
	for _, o in window():GetDescendants() do if (o:IsA("TextLabel") or o:IsA("TextButton")) and string.find(o.Text, s, 1, true) then return true end end
	return false
end
local ROBUX = " Robux"

local PAGES = { "featured", "looks", "emotes", "essence" }
local VIP_AND = table.clone(Looks.LIMITED)
table.insert(VIP_AND, "vip")

Panel.start()
Screen.start(Panel)
for _, i in Rules.Items do i.product = 0 end
for _, l in Looks.List do l.ready = false end
shop()
C.that("before anything is on sale the shop says so", Panel.now() == "shop" and has("Nothing is on sale"))
for n, i in Rules.Items do i.product = 1000 + n end
shop()
C.that("only what is drawn is on show", find("Item_essence500") ~= nil and not find("Tab_looks") and not find("Tab_featured"))
C.that("prices are the ones Roblox gives", price("essence500") == "1,002" .. ROBUX, price("essence500"))
press("Item_essence500")
C.that("one tap on a pack asks for it", asked[#asked][1] == "order" and asked[#asked][2] == "essence500")

for _, l in Looks.List do l.ready = true end
local before = #asked
-- Every item is on exactly one page, and nothing else is.
local places: { [string]: number }, over, picks = {}, {}, 0
for _, t in PAGES do
	shop(t)
	local n = 0
	for _, i in Rules.Items do if find("Item_" .. i.id) then if t == "featured" and table.find(Looks.PICKS, i.id) and find("Item_" .. i.id) then picks += 1; continue end; n += (if find("Item_" .. i.id):FindFirstChild("Drawn") then 1 else -99); places[i.id] = (places[i.id] or 0) + 1 end end
	if n <= 0 then table.insert(over, t) end
	press("Tab_" .. t)
end
C.that("four pages, each with a picture on every item", #over == 0 and #asked == before, table.concat(over, " "))
over = {}
for _, i in Rules.Items do if (places[i.id] or 0) ~= (if Rules.current(i) then 1 else 0) then table.insert(over, i.id) end end
C.that("everything on sale has one place, everything else none, and five of them are on the first page too", #over == 0 and picks == 5, table.concat(over, " "))
shop("looks"); shop()
local first = true
for n, id in VIP_AND do if not find("Item_" .. id) or find("Item_" .. id).Position.X.Offset ~= (n - 1) * 240 then first = false end end
C.that("the shop opens on the limited looks and VIP", first and has("20% more Essence"))
press("Item_" .. Looks.LIMITED[2])
C.that("one tap on a look tries it on, with its neighbours to go on to", Panel.now() == nil and tried.items[tried.at].id == Looks.LIMITED[2] and #tried.items == #VIP_AND)
tried.done(); settle()
C.that("the way back leads to the same page", Panel.now() == "shop" and find("Item_vip") ~= nil)
Panel.close()
Bus.fire("open", "shop", Looks.LIMITED[1]); settle()
C.that("a pedestal in the lobby opens its own item", Panel.now() == nil and tried.items[tried.at].id == Looks.LIMITED[1])
tried.done(); settle()
C.that("and the way back is the lobby", Panel.now() == nil)

---------------------------------------------------------------- Buying and wearing, on the stage
shop("looks"); press("Item_Petals")
local function acts(): (string, Any, string?, Any) return tried.act(tried.items[tried.at]) end
local wear, put, cost, pay = acts()
C.that("a look not owned has only its price", wear == "" and put == nil and string.find(cost :: string, ROBUX, 1, true) ~= nil, cost)
pay()
C.that("which asks the server", asked[#asked][1] == "order" and asked[#asked][2] == "Petals")
tried.done(); settle()
C.that("back on its shelf", find("Item_Petals") ~= nil and find("Shelf_trail") ~= nil)
save.looks.owned.Petals = true
Bus.fire("profile", save)
C.that("an owned look says so", price("Petals") == "Yours")
press("Item_Petals")
wear, put, cost, pay = acts(); put()
C.that("it can be worn, and has no price", wear == "Wear" and cost == nil and asked[#asked][2] == "trail" and asked[#asked][3] == "Petals")
save.looks.worn.trail = "Petals"
wear, put = acts(); put()
C.that("and taken off", wear == "Take off" and asked[#asked][2] == "trail" and asked[#asked][3] == nil)
tried.done(); settle()
C.that("the shelf shows what is worn", price("Petals") == "Wearing")

save.looks.owned.Bow = true
shop("emotes"); press("Item_Bow")
wear, put = acts(); put(); settle()
C.that("an owned emote leads to the wheel", wear == "My emotes" and Panel.now() == "wheel")
C.that("the wheel shows only emotes the player has", find("Wheel_Bow") ~= nil and find("Wheel_Wave") ~= nil and not find("Wheel_Flex"))
local calls = #asked
press("Wheel_Bow")
C.that("a full wheel takes no fifth", #asked == calls and has("The wheel is full"))
press("Wheel_Wave")
C.that("taking one off asks the server", asked[#asked][1] == "emotes" and #asked[#asked][2] == 3)
table.remove(save.looks.emotes, 1)
Bus.fire("profile", save); press("Wheel_Bow")
C.that("then there is room", #asked[#asked][2] == 4 and asked[#asked][2][4] == "Bow")

---------------------------------------------------------------- The private test version: all of it with its prices, nothing to buy
for _, i in Rules.Items do i.product = 0 end
save.receipts = nil
shop("looks")
C.that("elsewhere nothing without a product is on show", has("Nothing is on sale"))
save.looks.owned, save.looks.worn = {}, {}
save.tester = { on = false, sets = {} } -- as the server sends it before ALL POWERS is pressed
local gone, wrongPrice = {}, {}
calls = #asked
for _, t in PAGES do
	shop(t)
	for _, i in Rules.Items do
		local card = find("Item_" .. i.id)
		if not card then continue end
		places[i.id] = 0
		if card.Price.Text ~= i.robux .. ROBUX then table.insert(wrongPrice, i.id .. " " .. card.Price.Text) end
		if card.Price.BackgroundColor3 ~= Ui.PAPER then table.insert(wrongPrice, i.id .. " looks like Essence") end
	end
end
for _, i in Rules.Items do if Rules.current(i) and places[i.id] ~= 0 then table.insert(gone, i.id) end end
C.that("testers see the whole shop", #gone == 0, table.concat(gone, " "))
C.that("with the planned price on everything", #wrongPrice == 0, table.concat(wrongPrice, " "))
press("Item_essence1200")
C.that("a price says kindly that nothing can be bought, and the server is not asked", has("no Robux were used") and #asked == calls)
shop("looks"); press("Item_KoiStream")
wear, put, cost, pay = acts()
C.that("a look can be worn from the start, with its price beside it", wear == "Wear" and cost == "249" .. ROBUX, cost)
pay()
C.that("the price there says the same", string.find(told or "", "no Robux were used", 1, true) ~= nil and #asked == calls)
put()
C.that("wearing asks the server", asked[#asked][1] == "wear" and asked[#asked][3] == "KoiStream")
C.that("and still have bought nothing", not Rules.bought(save, "KoiStream") and #Rules.missing(save) > 5)
local far = {}
for _, l in Looks.List do if (l.from == "story" or l.from == "guardian") and Rules.owns(save, l.id) then table.insert(far, l.id) end end
C.that("nothing from the story or the Guardians is given out", #far == 0, table.concat(far, " "))
save.receipts = {}
C.that("on a server that is not a test one they own nothing", not Rules.owns(save, "KoiStream"))
save.tester, save.receipts = nil, nil
for n, i in Rules.Items do i.product = 1000 + n end
shop("essence")

onShop("granted", { item = "Sunbeam", number = 12 })
C.that("the purchase number is shown", has("Your Sunbeam is No. 12"))
onShop("granted", { item = "Embers", back = true })
C.that("also on the try-on stage", told == "You already had Embers, so you got Essence instead", told)
C.that("so is a paid-back purchase", has("so you got Essence instead"))
C.that("every text exists", #lost == 0, table.concat(lost, " "))
Bus.fire("fight", "start")
C.that("a fight closes the shop", Panel.now() == nil)
onShop("granted", { item = "vip" })
C.that("a purchase arriving later does not open it", Panel.now() == nil)
local pushy = {}
for k, s in Text.TABLES.shop do for _, w in { "now!", "hurry", "last chance", "quick", "!", "gone" } do if string.find(string.lower(s), w, 1, true) then table.insert(pushy, k) end end end
C.that("no words that hurry the player", #pushy == 0, table.concat(pushy, " "))
C.done()
