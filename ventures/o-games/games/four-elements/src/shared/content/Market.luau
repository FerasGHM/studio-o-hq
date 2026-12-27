--!strict
-- The rules of the Robux shop: what may be bought, what a purchase puts in the save, what may be worn.
-- Pure: a save in, a save out. Owner: shop (stream 7). Money itself is handled in server/common/Receipts.
local Types = require("../api/Types")
local Economy = require("../economy/Economy")
local Looks = require("./Looks")
local Pay = require("./Pay")
local Shop = require("./Shop")
local Testing = require("./Testing")
local Market = {}
type P = Types.Profile
-- One thing on sale: an offer from Shop, or a look.
export type Item = { id: string, name: string, robux: number, kind: string, product: number, gives: { string }, look: Looks.Look?, off: boolean? }
export type Receipt = { id: string, product: number, spent: number }

Market.PACK = 5 -- emotes in the emote pack
Market.FOUNDER = 5 -- matches for the Founder title and trail
Market.WHEEL, Market.WHEEL_VIP = 4, 8
-- Something bought a second time cannot be delivered twice, so it is paid back in Essence, at a
-- better rate than any Essence pack. The shop never offers it; this is for two purchases at once.
Market.BACK = 15
local KEEP = 200 -- purchase ids remembered per player

local items: { Item }, byId: { [string]: Item }, packable: { string } = {}, {}, {}
for _, o in Shop do table.insert(items, { id = o.id, name = o.name, robux = o.robux, kind = o.kind, product = o.product, gives = o.gives, off = o.off }) end
for _, l in Looks.List do
	if l.from ~= "robux" then continue end
	table.insert(items, { id = l.id, name = l.name, robux = l.robux :: number, kind = "product", product = l.product, gives = { "look:" .. l.id }, look = l })
	if l.place == "emote" then table.insert(packable, l.id) end
end
for _, i in items do byId[i.id] = i end
Market.Items, Market.ById = items, byId

function Market.byProduct(product: number): Item?
	if product == 0 then return nil end
	for _, i in items do if i.kind == "product" and i.product == product then return i end end
	return nil
end

-- What is really theirs: what buying and gifts go by.
function Market.bought(d: P, id: string): boolean
	local l = Looks.ById[id]
	if not l then return false end
	if l.from == "free" then return true end
	if l.from == "vip" then return d.passes.vip == true end -- lasts as long as the pass does
	return d.looks.owned[id] == true
end
-- What they may wear now. In the private test version that is every look but the story's and the Guardians' (content/Testing),
-- from the start: the ALL POWERS button is about skills only. A player's own copy of the save has no receipts, and
-- carries `tester` only where testing is open.
function Market.testing(d: P): boolean return Testing.open or d.receipts == nil and d.tester ~= nil end
function Market.owns(d: P, id: string): boolean
	if Market.bought(d, id) then return true end
	local l = Looks.ById[id]
	return l ~= nil and l.from ~= "story" and l.from ~= "guardian" and Market.testing(d)
end
-- Emotes from the pack that the player does not have yet.
function Market.missing(d: P): { string }
	local out = {}
	for _, id in packable do if not Market.bought(d, id) then table.insert(out, id) end end
	return out
end

-- Everything it gives exists in the game.
function Market.drawn(i: Item): boolean
	if i.look then return i.look.ready end
	if i.id == "emotes5" then
		for _, id in packable do if not Looks.ById[id].ready then return false end end
	end
	for _, g in i.gives do
		local id = string.match(g, "^look:(.+)$")
		if id and not Looks.ById[id].ready then return false end
	end
	return true
end
-- On show in the shop today.
function Market.onSale(i: Item): boolean
	return i.product ~= 0 and Market.current(i) and Market.drawn(i)
end
-- Part of today's shop, whether or not Roblox sells it yet: limited looks have their turn.
function Market.current(i: Item): boolean
	return not i.off and (not (i.look and i.look.limited) or table.find(Looks.LIMITED, i.id) ~= nil)
end
-- In the shop for this player: on sale, or in the private test version, where all of it is on show.
function Market.onShow(d: P, i: Item): boolean
	return Market.onSale(i) or Market.testing(d) and Market.current(i) and Market.drawn(i)
end
-- The first page of the shop and the lobby's show stage: the limited items of the moment, then VIP.
-- Only what this player can really see in the shop, so it may be empty.
function Market.featured(d: P): { Item }
	local out = {}
	for _, id in Looks.LIMITED do if byId[id] and Market.onShow(d, byId[id]) then table.insert(out, byId[id]) end end
	if Market.onShow(d, byId.vip) then table.insert(out, byId.vip) end
	return out
end

-- The row below them on that page.
function Market.picks(d: P): { Item }
	local out = {}
	for _, id in Looks.PICKS do if byId[id] and Market.onShow(d, byId[id]) then table.insert(out, byId[id]) end end
	return out
end

local function choice(d: P, picks: { string }?, n: number): boolean
	if not picks or #picks ~= n or n == 0 then return false end
	local left = Market.missing(d)
	for _, id in picks do
		local at = table.find(left, id)
		if not at then return false end
		table.remove(left, at)
	end
	return true
end
-- Whether the purchase prompt may open. Why not: "unknown" | "closed" | "owned" | "picks" | "owed".
function Market.may(d: P, id: string, picks: { string }?): (boolean, string?)
	local i = byId[id]
	if not i then return false, "unknown" end
	if not Market.onSale(i) then return false, "closed" end
	if i.look then
		if Market.bought(d, id) then return false, "owned" end
		if i.look.place == "emote" and (d.looks.owed or 0) > 0 then return false, "owed" end
	elseif id == "emotes5" then
		if (d.looks.owed or 0) > 0 then return false, "owed" end
		if #Market.missing(d) < Market.PACK then return false, "owned" end
		if not choice(d, picks, Market.PACK) then return false, "picks" end
	end
	return true
end

-- Takes emotes that are already paid for.
function Market.choose(d: P, picks: { string }?): boolean
	local owed = d.looks.owed or 0
	if not picks or #picks > owed or not choice(d, picks, #picks) then return false end
	for _, id in picks do d.looks.owned[id] = true end
	d.looks.owed = owed - #picks
	return true
end
-- Emotes paid for beyond the ones that are left to choose become Essence.
local function settle(d: P)
	local owed, left = d.looks.owed or 0, #Market.missing(d)
	if owed > left then
		d.essence += math.ceil((owed - left) * byId.emotes5.robux / Market.PACK * Market.BACK)
		d.looks.owed = left
	end
end

-- Puts one purchase in the save together with its id, in one step, so either both are kept or
-- neither. A purchase already in the save changes nothing. Returns what happened and what was bought.
function Market.deliver(d: P, r: Receipt): (string, Item?)
	local i = Market.byProduct(r.product)
	if table.find(d.receipts, r.id) then return "already", i end
	if not i then return "unknown", nil end
	local result = "granted"
	if i.id == "emotes5" then
		d.looks.owed = (d.looks.owed or 0) + Market.PACK
		for _, id in d.looks.picks or {} do Market.choose(d, { id }) end
		d.looks.picks = nil
	else
		for _, g in i.gives do
			if not Economy.give(d, g) then
				d.essence += math.ceil((if r.spent > 0 then r.spent else i.robux) * Market.BACK)
				result = "paidback"
			end
		end
	end
	settle(d)
	table.insert(d.receipts, r.id)
	while #d.receipts > KEEP do table.remove(d.receipts, 1) end
	return result, i
end

-- Free looks the player has earned and does not have yet.
function Market.earned(d: P): { string }
	local out = {}
	if d.fights < Market.FOUNDER or not Looks.FOUNDER then return out end
	for _, l in Looks.List do if l.from == "founder" and not d.looks.owned[l.id] then table.insert(out, l.id) end end
	return out
end
-- The reward for joining the group, once.
function Market.group(d: P): boolean
	if not Economy.give(d, "look:Salute") then return false end
	d.essence += Pay.group
	return true
end
-- Limited looks bought but without their purchase number yet.
function Market.unnumbered(d: P): { string }
	local out = {}
	for _, l in Looks.List do
		if l.limited and l.from == "robux" and d.looks.owned[l.id] and not d.looks.numbers[l.id] then table.insert(out, l.id) end
	end
	return out
end

---------------------------------------------------------------- Wearing
-- Places that are worn; emotes go on the wheel. The place "vip" takes "off" to hide the name tag.
function Market.wear(d: P, place: string, id: string?): boolean
	if id == nil then
		d.looks.worn[place] = nil
		return true
	end
	if place == "vip" then
		if id ~= "off" then return false end
	else
		local l = Looks.ById[id]
		if not l or l.place ~= place or place == "emote" or not Market.owns(d, id) then return false end
	end
	d.looks.worn[place] = id
	return true
end
function Market.wheelSize(d: P): number return if d.passes.vip then Market.WHEEL_VIP else Market.WHEEL end
function Market.setWheel(d: P, ids: { string }): boolean
	if #ids > Market.wheelSize(d) then return false end
	local seen = {}
	for _, id in ids do
		local l = Looks.ById[id]
		if seen[id] or not l or l.place ~= "emote" or not Market.owns(d, id) then return false end
		seen[id] = true
	end
	d.looks.emotes = table.clone(ids)
	return true
end
-- The wheel as it can be used now: shorter again if VIP has ended.
function Market.wheel(d: P): { string }
	local out = {}
	for _, id in d.looks.emotes do if #out < Market.wheelSize(d) and Market.owns(d, id) then table.insert(out, id) end end
	return out
end
-- What other players see: place -> look id, and vip = "on".
function Market.worn(d: P): { [string]: string }
	local out: { [string]: string } = {}
	for place, id in d.looks.worn do if place ~= "vip" and Market.owns(d, id) then out[place] = id end end
	if d.passes.vip and d.looks.worn.vip ~= "off" then out.vip = "on" end
	return out
end
return Market
