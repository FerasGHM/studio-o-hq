--!strict
-- Robux purchases. Owner: shop (stream 7). What a purchase gives: shared/content/Market.
--
-- Charged once, delivered once:
-- 1. The purchase and its id go into the save in one step, so a save holds both or neither.
-- 2. Roblox is told "granted" only after the stored save is seen to hold that id. Until then Roblox
--    keeps the purchase open and sends it again when the player next joins any of our places.
-- 3. A purchase sent again is recognised by its id and changes nothing.
-- The save belongs to one server at a time (Data), so two servers cannot both deliver.
local DataStoreService = game:GetService("DataStoreService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Market = require(Shared.content.Market)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Config = require(script.Parent.Config)
local Data = require(script.Parent.Data)
local Wardrobe = require(script.Parent.Wardrobe)
local Receipts = {}
local GRANTED, LATER = Enum.ProductPurchaseDecision.PurchaseGranted, Enum.ProductPurchaseDecision.NotProcessedYet
local SAVE_AGAIN = 15 -- seconds before asking for another save when the last one did not arrive
local RECENT = 60 -- buyers remembered per limited item, so a repeated request gets the same number
local vip: { [Player]: boolean } = {} -- the last certain answer about the pass
local numbering: { [Player]: boolean } = {}

---------------------------------------------------------------- Delivering
function Receipts.process(info: any): Enum.ProductPurchaseDecision
	local p = Players:GetPlayerByUserId(info.PlayerId)
	if not p then return LATER end
	-- Items can be bought outside the game too, so the buyer may still be loading or choosing an element.
	while p.Parent and not Data.get(p) and (not Data.loaded(p) or Data.safe(p)) do task.wait(0.5) end
	if not Data.get(p) or not Data.safe(p) then return LATER end -- this visit is not kept: deliver next time

	local id = tostring(info.PurchaseId)
	local result, item = Data.change(p, function(d) return Market.deliver(d, { id = id, product = info.ProductId, spent = info.CurrencySpent or 0 }) end)
	if result == "unknown" then
		warn("purchase of an unknown product", info.ProductId, "by", info.PlayerId)
		return LATER
	elseif result ~= "already" then
		Net.Shop:FireClient(p, "granted", { item = item.id, back = result == "paidback" })
		Analytics.log(p, "shop_buy", { item = item.id, robux = info.CurrencySpent })
	end

	local asked = -math.huge
	while Data.safe(p) do
		local saved = Data.confirmed(p)
		if saved and saved.receipts and table.find(saved.receipts, id) then return GRANTED end
		if os.clock() - asked > SAVE_AGAIN then
			asked = os.clock()
			Data.save(p)
		end
		task.wait(0.25)
	end
	return LATER -- the player left before the save was seen; the id in it settles this next time
end

---------------------------------------------------------------- Purchase numbers of limited items
local counted: { [string]: number } = {} -- Studio only
local function nextNumber(look: string, userId: number): number?
	if RunService:IsStudio() then
		counted[look] = (counted[look] or 0) + 1
		return counted[look]
	end
	local mine: number? = nil
	local good, err = pcall(function()
		DataStoreService:GetDataStore("limited_v1"):UpdateAsync(look, function(old: any)
			local v = old or { n = 0, last = {} }
			mine = nil
			for _, e in v.last do if e[1] == userId then mine = e[2] end end
			if mine then return v end
			v.n += 1
			mine = v.n
			table.insert(v.last, { userId, v.n })
			if #v.last > RECENT then table.remove(v.last, 1) end
			return v
		end)
	end)
	if not good then warn("purchase number", look, err) end
	return if good then mine else nil
end
-- The item is delivered first and numbered after, so a busy counter never holds up a purchase.
local function number(p: Player)
	if numbering[p] then return end
	numbering[p] = true
	for try = 1, 5 do
		local d = Data.get(p)
		local left = if d and Data.safe(p) then Market.unnumbered(d) else {}
		if #left == 0 then break end
		for _, look in left do
			local n = nextNumber(look, p.UserId)
			if n and Data.get(p) then
				Data.change(p, function(save) save.looks.numbers[look] = n end)
				Net.Shop:FireClient(p, "granted", { item = look, number = n })
			end
		end
		if Data.get(p) and #Market.unnumbered(Data.get(p) :: any) > 0 then task.wait(try * 6) end
	end
	numbering[p] = nil
end

---------------------------------------------------------------- VIP
-- VIP is a pass. Roblox is asked on every join, and its answer replaces what the save says, because a
-- pass can end (a refund). When Roblox does not answer, the player keeps what they had.
local function askVip(p: Player)
	local pass = Market.ById.vip.product
	if pass == 0 then return end
	for try = 1, 5 do
		local good, owns = pcall(function() return MarketplaceService:UserOwnsGamePassAsync(p.UserId, pass) end)
		if not p.Parent then return end
		if good then
			vip[p] = owns
			return
		end
		task.wait(try * 2)
	end
end

-- Brings a save in line with what the player has paid for or earned. Runs after every change, so it
-- only changes something when something is missing.
local function settle(p: Player)
	local d = Data.get(p)
	if not d then return end
	local owns = vip[p]
	if owns ~= nil and owns ~= (d.passes.vip == true) then
		Data.change(p, function(save) save.passes.vip = if owns then true else nil :: any end)
	end
	local won = Market.earned(d, os.time())
	if #won > 0 then
		Data.change(p, function(save) for _, id in won do save.looks.owned[id] = true end end)
		Net.Shop:FireClient(p, "granted", { item = won[1] })
	end
	if #Market.unnumbered(d) > 0 then number(p) end
end

---------------------------------------------------------------- Buying
-- The server opens every purchase prompt, so nobody is asked to pay for what cannot be delivered.
local function order(p: Player, id: string, picks: { string }?): any
	local d = Data.get(p)
	if not d or not Data.safe(p) then return { ok = false, why = "unsaved" } end
	if id == "emotes5" and (d.looks.owed or 0) > 0 then -- paid for already: only the choice was missing
		local took = Data.change(p, function(save) return Market.choose(save, picks) end)
		return { ok = took, why = if took then nil else "picks" }
	end
	if not Config.on("shop") then return { ok = false, why = "closed" } end
	local may, why = Market.may(d, id, picks, os.time())
	if not may then return { ok = false, why = why } end
	local item = Market.ById[id]
	if item.kind == "pass" then
		MarketplaceService:PromptGamePassPurchase(p, item.product)
	else
		if id == "emotes5" then Data.change(p, function(save) save.looks.picks = table.clone(picks :: { string }) end) end
		MarketplaceService:PromptProductPurchase(p, item.product)
	end
	return { ok = true }
end

function Receipts.start()
	MarketplaceService.ProcessReceipt = Receipts.process
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(p: Player, pass: number, bought: boolean)
		if not bought or pass ~= Market.ById.vip.product then return end
		vip[p] = true
		settle(p)
		Net.Shop:FireClient(p, "granted", { item = "vip" })
		Analytics.log(p, "shop_buy", { item = "vip" })
	end)
	Actions.on("order", order)
	Data.onChange(settle)
	local function join(p: Player)
		askVip(p)
		while p.Parent and not Data.loaded(p) do task.wait(0.25) end
		settle(p)
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end
	Players.PlayerRemoving:Connect(function(p) vip[p] = nil end)
	Wardrobe.start()
end
return Receipts
