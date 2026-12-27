--!strict
-- What things cost, what fights pay, and what a purchase changes. Pure: a save in, a save out.
-- Item ids are described in api/Types.luau. Numbers live in content/Prices and content/Pay.
local Types = require("../api/Types")
local Skills = require("../content/Skills")
local Prices = require("../content/Prices")
local Pay = require("../content/Pay")
local SetNames = require("../content/Strings/Economy")
local Profile = require("./Profile")
local Economy = {}
type P = Types.Profile

function Economy.split(item: string): (string, string)
	local kind, id = string.match(item, "^(%w+):(.+)$")
	return kind or "", id or ""
end

function Economy.owns(p: P, item: string): boolean
	local kind, id = Economy.split(item)
	if kind == "element" then return table.find(p.elements, id) ~= nil
	elseif kind == "skill" then return p.skills[id] == true
	elseif kind == "ult" then return p.ults[id] == true
	elseif kind == "slot" then return p.slots >= (tonumber(id) or 99)
	elseif kind == "look" then return p.looks.owned[id] == true
	elseif kind == "pass" then return p.passes[id] == true end
	return false
end

-- Essence price today, or nil and why it cannot be bought: "owned" | "element" | "fights" | "unknown".
function Economy.price(p: P, item: string): (number?, string?)
	local kind, id = Economy.split(item)
	if Economy.owns(p, item) then return nil, "owned" end
	if kind == "element" then
		if not table.find(Profile.ELEMENTS, id) then return nil, "unknown" end
		local n = #p.elements
		if p.fights < Prices.elementFights[n] then return nil, "fights" end
		return Prices.elements[n]
	elseif kind == "slot" then
		return if id == "2" then Prices.secondSet else nil, if id == "2" then nil else "unknown"
	elseif kind == "skill" then
		local s = Skills.ById[id]
		if not s then return nil, "unknown" end
		if not table.find(p.elements, s.element) then return nil, "element" end
		if s.tier == "basic" then return if s.element == p.start then Prices.thirdBasicFirst else Prices.thirdBasicLater end
		local have = 0
		for other in p.skills do if Skills.ById[other] and Skills.ById[other].tier == "advanced" then have += 1 end end
		return Prices.advanced[math.min(have + 1, #Prices.advanced)]
	elseif kind == "ult" then
		local u = Skills.UltById[id]
		if not u then return nil, "unknown" end
		if not table.find(p.elements, u.element) then return nil, "element" end
		if u.tier == "guardian" then return Prices.guardianUlt end
		return if u.element == p.start then Prices.secondUltFirst else Prices.basicUltLater
	end
	return nil, "unknown"
end

-- Puts an item in the save, whatever its source. `picks` = the two basic skills of an element.
-- Returns false when nothing changed.
function Economy.give(p: P, item: string, picks: { string }?): boolean
	local kind, id = Economy.split(item)
	if kind == "essence" then
		p.essence += math.max(0, math.floor(tonumber(id) or 0))
		return true
	elseif kind == "boost" then
		p.boost += math.max(0, tonumber(id) or 0)
		return true
	end
	if Economy.owns(p, item) then return false end
	if kind == "element" then
		if not table.find(Profile.ELEMENTS, id) then return false end
		local two = Profile.basics(id, picks)
		if not two then return false end
		table.insert(p.elements, id)
		for _, s in two do p.skills[s] = true end
	elseif kind == "skill" then
		if not Skills.ById[id] or not table.find(p.elements, Skills.ById[id].element) then return false end
		p.skills[id] = true
	elseif kind == "ult" then
		if not Skills.UltById[id] or not table.find(p.elements, Skills.UltById[id].element) then return false end
		p.ults[id] = true
	elseif kind == "slot" then
		if id ~= "2" then return false end
		p.slots = 2
	elseif kind == "look" then p.looks.owned[id] = true
	elseif kind == "pass" then p.passes[id] = true
	else return false end
	return true
end

-- Buys with Essence. Second value: why not ("poor" when there is too little).
function Economy.buy(p: P, item: string, now: number, picks: { string }?): (boolean, string?)
	local cost, why = Economy.price(p, item)
	if not cost then return false, why end
	if p.essence < cost then return false, "poor" end
	if not Economy.give(p, item, picks) then return false, "picks" end
	p.essence -= cost
	p.bought[item] = now
	local kind, id = Economy.split(item)
	-- The story can also give these, and then pays the Essence back.
	if kind == "element" or kind == "slot" or (kind == "ult" and Skills.UltById[id].tier == "guardian") then p.spent[item] = cost end
	return true
end

-- A story reward: gives the item, or pays back what the player spent on it. Returns the refund.
function Economy.award(p: P, item: string, picks: { string }?): number
	if Economy.give(p, item, picks) then return 0 end
	local back = p.spent[item] or 0
	p.spent[item] = nil
	p.essence += back
	return back
end

-- A set's name is a key from the word list in Strings/Economy ("set.<name>"), or "" for none.
function Economy.saveSet(p: P, slot: number, set: any): boolean
	local name = set.name or ""
	if name ~= "" and not SetNames["set." .. name] then return false end
	if slot < 1 or slot > p.slots or slot > #p.sets + 1 or not Profile.validSet(p, set) then return false end
	p.sets[slot] = { skills = table.clone(set.skills), ult = set.ult or "", lead = set.lead, name = name }
	return true
end

-- What one finished match pays. Does not change the save: Rewards.match does that.
-- opts: suggested = the bot level the game suggests; paidRivals = battles today against the
-- most-met opponent, before this one.
function Economy.matchPay(p: P, r: Types.Result, opts: { suggested: number?, paidRivals: number? }): number
	if r.left and r.mode ~= "brawl" then return 0 end -- leaving a Brawl keeps what was earned
	local pay
	if r.mode == "brawl" then
		pay = math.min(Pay.brawlMax, r.hitMinutes * Pay.brawlMinute + r.kos * Pay.brawlKo)
	else
		pay = if r.won then Pay.win else Pay.loss
		if r.mode == "pc" then pay *= if (r.botLevel or 1) >= (opts.suggested or 1) then Pay.pcSame else Pay.pcEasy end
		if (opts.paidRivals or 0) >= Pay.sameRival then return 0 end
	end
	pay *= 1 + (if r.friend then Pay.friend else 0) + (if p.passes.vip then Pay.vip else 0)
	if p.boost > 0 then pay *= Pay.boost end
	return math.floor(pay + 0.5)
end

-- The bot level the game suggests in Versus PC, 1 to 8. It starts from fights played and then follows
-- results: two wins at or above it raise it by one, two losses at or below it lower it by one, and a
-- loss cancels a win. Kept with the hidden skill numbers as skill.pc: 3.5 is the middle of level 3.
function Economy.botLevel(p: P): number
	local start = if p.fights < 4 then 1 elseif p.fights < 15 then 2 elseif p.fights < 50 then 3 else 4
	return math.clamp(math.floor(p.skill.pc or start), 1, 8)
end
function Economy.learnBot(p: P, level: number, won: boolean)
	local now = Economy.botLevel(p)
	local exact = p.skill.pc or now + 0.5
	if won and level >= now then exact += 0.3 elseif not won and level <= now then exact -= 0.3 end
	local new = math.clamp(math.floor(exact), 1, 8)
	p.skill.pc = if new ~= now then new + 0.5 else math.clamp(exact, 1.2, 8.8)
end
return Economy
