--!strict
-- The shop's rules: what is sold, what a purchase puts in the save, what may be worn.
-- Money under crashes and repeats is in run-receipts.luau.
local C = require("../lib/check")
local Looks = require("../../src/shared/content/Looks")
local Market = require("../../src/shared/content/Market")
local Profile = require("../../src/shared/economy/Profile")
local Shop = require("../../src/shared/content/Shop")
local fs = require("@lune/fs")
local Levels = require("../../src/shared/content/Guardians/Levels")

-- As it ships today
do
	local drawn, numbers, twice = true, {}, {}
	for _, i in Market.Items do
		if Market.onSale(i) and not Market.drawn(i) then drawn = false end
		if i.product ~= 0 then
			local k = i.kind .. i.product
			if numbers[k] then table.insert(twice, i.id) end
			numbers[k] = true
		end
	end
	C.that("nothing is sold before it exists", drawn)
	C.that("no two items share a Roblox number", #twice == 0, table.concat(twice, " "))
	local out = {}
	local RANGE: { [string]: { number } } = { finisher = { 149, 299 }, pose = { 99, 199 }, emote = { 49, 99 }, trail = { 99, 149 }, theme = { 249, 399 } }
	local count: { [string]: number } = {}
	for _, l in Looks.List do
		local kind = string.match(l.place, "^%w+") :: string
		if l.from ~= "robux" then
			if l.robux then table.insert(out, l.id .. " is not for sale but has a price") end
			continue
		end
		count[kind] = (count[kind] or 0) + 1
		if not l.robux or l.robux < RANGE[kind][1] or l.robux > RANGE[kind][2] then table.insert(out, l.id) end
	end
	C.that("every price is inside the plan's range", #out == 0, table.concat(out, ", "))
	C.that("the plan's items: 12 themes, 7 finishers, 8 poses, 12 emotes, 7 trails", count.theme == 12 and count.finisher == 7 and count.pose == 8 and count.emote == 12 and count.trail == 7)
end

-- Rewards: every look named in the story and by the Guardians exists, and cannot be bought.
do
	local wrong, seen = {}, 0
	local function check(id: string, where: string, from: string?)
		seen += 1
		local l = Looks.ById[id]
		if not l or l.from == "robux" or (from and l.from ~= from) then table.insert(wrong, where .. ": " .. id) end
	end
	for _, dir in { "src/shared/content/Chapters", "src/shared/content/Guardians", "src/server/story", "src/shared/story", "src/shared/economy" } do
		local function walk(at: string)
			for _, name in fs.readDir(at) do
				local path = at .. "/" .. name
				if fs.isDir(path) then walk(path) continue end
				for id in string.gmatch(fs.readFile(path), '"look:(%w+)"') do check(id, name) end
			end
		end
		walk(dir)
	end
	for boss, ids in Levels.LOOKS do for _, id in ids do check(id, boss, "guardian") end end
	C.that("every look given as a reward exists", #wrong == 0 and seen >= 16, if #wrong > 0 then table.concat(wrong, ", ") else seen)
end

-- From here on everything has a number and is drawn
for n, l in Looks.List do l.ready = true; l.product = 5000 + n end
for n, o in Shop do o.product = 100 + n end
for _, i in Market.Items do
	i.product = if i.look then i.look.product else 0
	for _, o in Shop do if o.id == i.id then i.product = o.product end end
end
local function player(): any return Profile.new("Fire") end
local n = 0
local function buy(d: any, id: string, spent: number?): string
	n += 1
	local result = Market.deliver(d, { id = "r" .. n, product = Market.ById[id].product, spent = spent or Market.ById[id].robux })
	return result
end

do
	local wrong = {}
	for _, i in Market.Items do
		if i.kind == "pass" then continue end
		local d = player()
		local e, b = d.essence, d.boost
		local first = Market.deliver(d, { id = "a", product = i.product, spent = i.robux })
		local got = d.essence - e > 0 or d.boost - b > 0 or (d.looks.owed or 0) == 5 or (i.look ~= nil and d.looks.owned[i.id])
		local before = Profile.view(d)
		local e1, b1, o1 = d.essence, d.boost, d.looks.owed
		local again = Market.deliver(d, { id = "a", product = i.product, spent = i.robux })
		if first ~= "granted" or not got or again ~= "already" or d.essence ~= e1 or d.boost ~= b1 or d.looks.owed ~= o1 or #d.receipts ~= 1 or before == nil then table.insert(wrong, i.id) end
	end
	C.that("every item is delivered, and a repeated receipt changes nothing", #wrong == 0, #wrong > 0 and table.concat(wrong, " ") or #Market.Items - 1 .. " items")
	local d = player()
	for _, id in { "essence500", "essence1200", "essence3000", "essence7000" } do buy(d, id) end
	C.that("the packs hold what they say", d.essence == 11700, d.essence)
	buy(d, "boost"); buy(d, "boost")
	C.that("two boosts are two hours", d.boost == 7200)
	C.that("an unknown product is left open", Market.deliver(d, { id = "x", product = 424242, spent = 5 }) == "unknown" and not table.find(d.receipts, "x"))
end

do -- a look bought twice
	local d = player()
	C.that("a look can be bought", Market.may(d, "Embers") and buy(d, "Embers") == "granted" and Market.owns(d, "Embers"))
	C.that("the shop refuses it a second time", select(2, Market.may(d, "Embers")) == "owned")
	local e = d.essence
	C.that("a second purchase is paid back in Essence", buy(d, "Embers") == "paidback" and d.essence == e + 99 * 15, d.essence - e)
	local best = 0
	for _, o in Shop do local a = string.match(o.gives[1] or "", "^essence:(%d+)$"); if a then best = math.max(best, tonumber(a) :: number / o.robux) end end
	C.that("at a better rate than any pack", Market.BACK > best, string.format("%.1f", best))
end

do -- limited items: a few at a time, others take their place
	C.that("two or three limited items at a time", #Looks.LIMITED >= 2 and #Looks.LIMITED <= 3, #Looks.LIMITED)
	local wrong = {}
	for _, id in Looks.LIMITED do local l = Looks.ById[id]; if not l or not l.limited or l.from ~= "robux" then table.insert(wrong, id) end end
	C.that("each of them is a limited look for sale", #wrong == 0, table.concat(wrong, " "))
	local d, was = player(), Looks.LIMITED
	local ids = {}
	for _, i in Market.featured(d) do table.insert(ids, i.id) end
	C.that("the first page shows them and VIP", table.concat(ids, " ") == table.concat(was, " ") .. " vip", table.concat(ids, " "))
	C.that("they are on sale while it is their turn", Market.may(d, was[1]) and select(2, Market.may(d, "MorningTide")) == "closed");
	(Looks :: any).LIMITED = { "MorningTide", "RoseWind" }
	C.that("swapping the list swaps the shop", Market.may(d, "MorningTide") and select(2, Market.may(d, was[1])) == "closed" and Market.featured(d)[1].id == "MorningTide")
	C.that("one paid for in time is still delivered", buy(d, was[1]) == "granted" and Market.unnumbered(d)[1] == was[1] and Market.owns(d, was[1]))
	;(Looks :: any).LIMITED = was
	Market.ById.vip.product = 0
	C.that("nothing is presented that cannot be bought", #Market.featured(d) == #was)
	Market.ById.vip.product = 101
end

do -- five emotes: not sold any more, but the server still knows how
	local d = player()
	C.that("the emote pack is not in the shop", select(2, Market.may(d, "emotes5", { "Bow", "Flex", "Spin", "Meditate", "TeaBreak" })) == "closed")
	Market.ById.emotes5.off = nil
	local five = { "Bow", "Flex", "Spin", "Meditate", "TeaBreak" }
	C.that("the pack needs five different emotes not owned", not Market.may(d, "emotes5") and not Market.may(d, "emotes5", { "Bow", "Bow", "Spin", "Flex", "Stretch" }) and not Market.may(d, "emotes5", { "Wave", "Flex", "Spin", "Meditate", "TeaBreak" }) and Market.may(d, "emotes5", five))
	d.looks.picks = table.clone(five)
	buy(d, "emotes5")
	C.that("the five chosen are delivered", d.looks.owed == 0 and d.looks.picks == nil and Market.owns(d, "TeaBreak") and #Market.missing(d) == 7)
	buy(d, "emotes5")
	C.that("without a choice, five are owed", d.looks.owed == 5 and select(2, Market.may(d, "Stretch")) == "owed")
	C.that("and can be chosen later, some at a time", Market.choose(d, { "Stretch", "ThumbsUp" }) and d.looks.owed == 3 and not Market.choose(d, { "Bow" }) and not Market.choose(d, { "WaterJuggle", "KiteSpin", "RockBalance", "ShadowBox" }))
	local e = d.essence
	buy(d, "emotes5")
	C.that("more than are left becomes Essence", d.looks.owed == 5 and d.essence == e + math.ceil(3 * 199 / 5 * 15), d.essence - e)
	Market.choose(d, Market.missing(d))
	C.that("everything can be collected", #Market.missing(d) == 0 and d.looks.owed == 0 and select(2, Market.may(d, "emotes5")) == "owned")
end

do -- wearing
	local d = player()
	C.that("only what is owned, in its own place", not Market.wear(d, "trail", "Embers") and not Market.wear(d, "emote", "Wave"))
	buy(d, "Embers"); buy(d, "DragonLantern")
	C.that("owned looks can be worn", Market.wear(d, "trail", "Embers") and Market.wear(d, "theme:Fire", "DragonLantern") and not Market.wear(d, "theme:Water", "DragonLantern") and not Market.wear(d, "finisher", "Embers"))
	C.that("and taken off", Market.wear(d, "trail", nil) and Market.worn(d).trail == nil)
	C.that("Gold Koi needs VIP", not Market.wear(d, "trail", "GoldKoi"))
	d.passes.vip = true
	C.that("VIP wears it, with the tag", Market.wear(d, "trail", "GoldKoi") and Market.worn(d).trail == "GoldKoi" and Market.worn(d).vip == "on")
	C.that("the tag can be hidden", Market.wear(d, "vip", "off") and Market.worn(d).vip == nil)
	for _, id in { "Bow", "Flex", "Spin", "Meditate" } do buy(d, id) end
	C.that("VIP's wheel holds eight", Market.setWheel(d, { "Wave", "Clap", "Laugh", "Sit", "Bow", "Flex", "Spin", "Meditate" }) and #Market.wheel(d) == 8)
	d.passes.vip = nil
	C.that("without VIP it ends", #Market.wheel(d) == 4 and Market.worn(d).trail == nil and not Market.setWheel(d, { "Wave", "Clap", "Laugh", "Sit", "Bow" }) and not Market.setWheel(d, { "Wave", "Wave" }) and not Market.setWheel(d, { "TeaBreak" }))
	C.that("the group reward comes once", (function() local e = d.essence; return Market.group(d) and not Market.group(d) and d.essence == e + 500 end)())
	d.fights = 4
	local early = #Market.earned(d)
	d.fights = 5
	local then_ = #Market.earned(d);
	(Looks :: any).FOUNDER = false
	C.that("Founder comes after five matches, until we end it", early == 0 and then_ == 2 and #Market.earned(d) == 0);
	(Looks :: any).FOUNDER = true
	C.that("the save stays valid", #Profile.problems(d) == 0)
end
C.done()
