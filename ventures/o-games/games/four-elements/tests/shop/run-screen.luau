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
env.DateTime = { fromUnixTimestamp = function() return { FormatLocalTime = function() return "1 March 2027" end } end }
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
	e.script = { Parent = { Looks = "dress", Tryon = "tryon", Parent = { common = { Save = "save", Ui = "ui" }, fx = { Sfx = "sfx" }  } } }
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
local tried: Any = nil
local Tryon = { can = function(i) return i.look ~= nil and i.look.ready or i.id == "vip" end, open = function(items, at, act, done) tried = { items = items, at = at, act = act, done = done } end, close = function() end, refresh = function() end }
local Panel = load("src/client/lobby/Panel.luau", { bus = Bus, text = Words, save = Save, ui = Ui, sfx = sfx })
local Screen = load("src/client/looks/Market.luau", { bus = Bus, net = net, text = Words, looks = Looks, rules = Rules, save = Save, ui = Ui, dress = { start = function(lobby) assert(lobby == true) end }, tryon = Tryon })

local function shop(name: string?) Bus.fire("open", "shop", name); settle() end
local function window(): Any return bare(home):FindFirstChild("Panel") end
local function find(name: string): Any return window() and window():FindFirstChild(name, true) end
local function press(name: string) clicks[assert(find(name), name .. " is not on the screen")](); settle() end
local function buy(id: string) clicks[find("Item_" .. id).Go](); settle() end
local function has(s: string): boolean
	for _, o in window():GetDescendants() do if (o:IsA("TextLabel") or o:IsA("TextButton")) and string.find(o.Text, s, 1, true) then return true end end
	return false
end
local ROBUX = " Robux"

Panel.start()
Screen.start(Panel)
for _, i in Rules.Items do i.product = 0 end
for _, l in Looks.List do l.ready = false end
shop()
C.that("before anything is on sale the shop says so", Panel.now() == "shop" and has("Nothing is on sale"))
for n, i in Rules.Items do i.product = 1000 + n end
shop()
C.that("only what is drawn is on show", find("Item_essence500") ~= nil and not find("Tab_trail") and not find("Tab_vip"))
C.that("prices are the ones Roblox gives", find("Item_essence500").Go.Text == "1,002" .. ROBUX, find("Item_essence500").Go.Text)
buy("essence500")
C.that("a pack asks for itself", asked[#asked][1] == "order" and asked[#asked][2] == "essence500")

for _, l in Looks.List do l.ready = true end
(Looks :: any).LIMITED_UNTIL = 1900000000
local before, empty = #asked, {}
for _, t in { "essence", "vip", "limited", "theme", "finisher", "pose", "emote", "trail" } do
	shop(t)
	local n = 0
	for _, i in Rules.Items do if find("Item_" .. i.id) then n += 1 end end
	if n == 0 then table.insert(empty, t) end
	press("Tab_" .. t)
end
C.that("every tab draws", #empty == 0 and #asked == before, table.concat(empty, " "))
shop("limited")
C.that("limited items show their real last day", has("1 March 2027"))
save.looks.owned.Embers = true
shop("trail"); buy("Embers")
C.that("an owned look can be worn", asked[#asked][2] == "trail" and asked[#asked][3] == "Embers")
save.looks.worn.trail = "Embers"
Bus.fire("profile", save); buy("Embers")
C.that("and taken off", asked[#asked][2] == "trail" and asked[#asked][3] == nil)

shop("emote"); buy("emotes5")
for _, n in { "Bow", "Flex", "Spin", "Meditate" } do press("Pick_" .. n) end
local four = #asked
press("TakePack")
C.that("four emotes cannot be bought as five", #asked == four)
press("Pick_TeaBreak"); press("TakePack")
C.that("five can", asked[#asked][2] == "emotes5" and #asked[#asked][3] == 5)
save.looks.owed = 2
shop("emote"); press("Pick_Stretch")
C.that("emotes already paid for can be taken", has("already paid for") and has("Take 1"))
press("TakePack")
C.that("without paying again", asked[#asked][2] == "emotes5" and asked[#asked][3][1] == "Stretch")
save.looks.owed = 0

---------------------------------------------------------------- Trying on, and the wheel
shop("trail")
clicks[find("Item_Petals").Try](); settle()
C.that("a look can be tried on before it is bought", tried ~= nil and tried.items[tried.at].id == "Petals" and Panel.now() == nil)
local text, press_ = tried.act(tried.items[tried.at])
press_()
C.that("and bought from there", string.find(text, ROBUX, 1, true) ~= nil and asked[#asked][2] == "Petals", text)
tried.done(); settle()
C.that("the way back leads to the same shelf", Panel.now() == "shop" and find("Item_Petals") ~= nil)
shop("emote")
clicks[find("Item_Bow").Try](); settle()
local all = true
for _, i in tried.items do if i.look == nil then all = false end end
C.that("going on to the next look never meets the emote pack", all and tried.items[tried.at].id == "Bow")
save.looks.owned.Bow = true
Bus.fire("open", "wheel"); settle()
C.that("the wheel shows only emotes the player has", find("Wheel_Bow") ~= nil and find("Wheel_Wave") ~= nil and not find("Wheel_Flex"))
local calls = #asked
press("Wheel_Bow")
C.that("a full wheel takes no fifth", #asked == calls and has("The wheel is full"))
press("Wheel_Wave")
C.that("taking one off asks the server", asked[#asked][1] == "emotes" and #asked[#asked][2] == 3)
table.remove(save.looks.emotes, 1)
Bus.fire("profile", save); press("Wheel_Bow")
C.that("then there is room", #asked[#asked][2] == 4 and asked[#asked][2][4] == "Bow")

-- The private test version: the whole shop with its prices, every look can be worn, nothing can be bought.
for _, i in Rules.Items do i.product = 0 end
;(Looks :: any).LIMITED_UNTIL = 0
save.receipts = nil
shop("theme")
C.that("elsewhere nothing without a product is on show", has("Nothing is on sale"))
save.looks.owned, save.looks.worn, save.looks.owed = {}, {}, 0
save.tester = { on = false, sets = {} } -- as the server sends it before ALL POWERS is pressed
local seen: { [string]: boolean } = {}
local gone, wrongPrice, silent = {}, {}, {}
calls = #asked
for _, t in { "essence", "vip", "limited", "theme", "finisher", "pose", "emote", "trail" } do
	shop(t)
	if not find("Tab_" .. t) then table.insert(gone, t) end
	for _, i in Rules.Items do
		local card = find("Item_" .. i.id)
		if not card then continue end
		seen[i.id] = true
		if card.Go.Text ~= i.robux .. ROBUX then table.insert(wrongPrice, i.id .. " " .. card.Go.Text) end
		if card.Go.BackgroundColor3 == Ui.GOLD then table.insert(wrongPrice, i.id .. " looks like Essence") end
		if i.id == "emotes5" then continue end
		buy(i.id)
		if not has("no Robux were used") then table.insert(silent, i.id) end
		shop(t)
	end
end
for _, i in Rules.Items do if not seen[i.id] then table.insert(gone, i.id) end end
C.that("testers see the whole shop", #gone == 0, table.concat(gone, " "))
C.that("with the planned price on everything", #wrongPrice == 0, table.concat(wrongPrice, " "))
C.that("a price says kindly that nothing can be bought, and the server is not asked", #silent == 0 and #asked == calls, table.concat(silent, " "))
shop("emote"); buy("emotes5")
for _, id in { "Bow", "Flex", "Spin", "Meditate", "TeaBreak" } do if find("Pick_" .. id) then press("Pick_" .. id) end end
for _, id in { "ShadowBox", "KiteSpin", "Stretch", "ThumbsUp", "RockBalance" } do if string.find(find("TakePack").Text, "5 of 5", 1, true) then break end; if find("Pick_" .. id) then press("Pick_" .. id) end end
press("TakePack")
C.that("the emote pack too, after choosing five", has("no Robux were used") and #asked == calls)
shop("theme")
C.that("beside the price a look can be worn from the start", has("free to try and wear") and find("Item_KoiStream").Wear.Text == "Wear")
clicks[find("Item_KoiStream").Wear](); settle()
C.that("which asks the server", asked[#asked][1] == "wear" and asked[#asked][3] == "KoiStream")
clicks[find("Item_KoiStream").Try](); settle()
local worn_, does, price = tried.act(tried.items[tried.at])
C.that("the try-on stage has both as well", worn_ == "Wear" and does ~= nil and price == "249" .. ROBUX, price)
tried.done(); settle()
C.that("and still have bought nothing", not Rules.bought(save, "KoiStream") and #Rules.missing(save) > 5)
save.receipts = {}
C.that("on a server that is not a test one they own nothing", not Rules.owns(save, "KoiStream"))
save.tester, save.receipts = nil, nil
for n, i in Rules.Items do i.product = 1000 + n end
shop("essence")

onShop("granted", { item = "Sunbeam", number = 12 })
C.that("the purchase number is shown", has("Your Sunbeam is No. 12"))
onShop("granted", { item = "Embers", back = true })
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
