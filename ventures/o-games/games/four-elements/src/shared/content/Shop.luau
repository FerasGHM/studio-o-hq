--!strict
-- What is sold for Robux, apart from looks (Looks.luau). Owner: shop (stream 7). Source: plan/shop.md.
-- `product` is the number Roblox gave the item (content/Products); 0 = not created yet.
-- `off` = kept out of the shop.
local Looks = require("./Looks")
local Products = require("./Products")
export type Offer = { id: string, name: string, robux: number, kind: string, product: number, gives: { string }, off: boolean? }
local offers: { Offer } = {
	{ id = "vip", name = "VIP", robux = 399, kind = "pass", product = 0, gives = { "pass:vip", "look:GoldKoi" } },
	{ id = "essence500", name = "500 Essence", robux = 49, kind = "product", product = 0, gives = { "essence:500" } },
	{ id = "essence1200", name = "1,200 Essence", robux = 99, kind = "product", product = 0, gives = { "essence:1200" } },
	{ id = "essence3000", name = "3,000 Essence", robux = 229, kind = "product", product = 0, gives = { "essence:3000" } },
	{ id = "essence7000", name = "7,000 Essence", robux = 499, kind = "product", product = 0, gives = { "essence:7000" } },
	{ id = "boost", name = "Double Essence", robux = 59, kind = "product", product = 0, gives = { "boost:3600" } },
	{ id = "emotes5", name = "Any 5 emotes", robux = 199, kind = "product", product = 0, gives = {}, off = true }, -- not sold: choosing five first made the shop harder. The server can still deliver it
}
-- The private test version sells nothing: there the numbers are left out.
for _, o in offers do o.product = if Looks.LAUNCHED then Products[o.id] or 0 else 0 end
return offers
