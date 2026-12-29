--!strict
-- A player's save, schema 3: how a new one starts, how older ones carry over, what is allowed in it.
-- Pure. The server's Data module loads and stores it; nothing else writes a save.
local Types = require("../api/Types")
local Skills = require("../content/Skills")
local Pay = require("../content/Pay")
local Testing = require("../content/Testing")
local OldProgress = require("./OldProgress")
local Profile = {}
Profile.VERSION = 3
Profile.ELEMENTS = { "Fire", "Water", "Earth", "Air" }
type P = Types.Profile

local function blank(start: string): P
	return {
		v = Profile.VERSION, start = start, elements = { start }, skills = {}, ults = {}, slots = 1, sets = {},
		essence = 0, fights = 0, spent = {}, bought = {},
		story = { done = {}, temples = {} }, guardians = {},
		looks = { owned = {}, worn = {}, emotes = { "Wave", "Clap", "Laugh", "Sit" }, numbers = {} },
		passes = {}, boost = 0, receipts = {},
		quests = { day = 0, list = {} }, played = {}, rivals = { day = 0, count = {} }, record = {},
		skill = {}, quits = {}, stats = {}, learned = {}, settings = {},
	}
end

-- Two different basic skills of one element: the player's choice, or the first two offered.
function Profile.basics(element: string, picks: { string }?): { string }?
	local all = Skills.of("skill", element, "basic")
	if not picks then return { all[1], all[2] } end
	if #picks ~= 2 or picks[1] == picks[2] or not table.find(all, picks[1]) or not table.find(all, picks[2]) then return nil end
	return table.clone(picks)
end

-- nil when a choice is not allowed.
function Profile.new(start: string, picks: { string }?, ult: string?): P?
	if not table.find(Profile.ELEMENTS, start) then return nil end
	local two = Profile.basics(start, picks)
	local ults = Skills.of("ult", start, "basic")
	local u = ult or ults[1]
	if not two or not table.find(ults, u) then return nil end
	local p = blank(start)
	for _, id in two do p.skills[id] = true end
	p.ults[u] = true
	p.sets[1] = { skills = two, ult = u, lead = start, name = "" }
	return p
end

-- The rules for a set: 1 to 3 different owned skills, an owned ultimate, led by one of its elements.
function Profile.validSet(p: P, s: any): boolean
	if type(s) ~= "table" or type(s.skills) ~= "table" or #s.skills < 1 or #s.skills > 3 then return false end
	local seen: { [string]: boolean }, leads = {}, false
	for _, id in s.skills do
		if type(id) ~= "string" or seen[id] or not p.skills[id] or not Skills.ById[id] then return false end
		seen[id] = true
		if Skills.ById[id].element == s.lead then leads = true end
	end
	if not leads then return false end
	if s.ult == nil or s.ult == "" then return next(p.ults) == nil end
	return p.ults[s.ult] == true and Skills.UltById[s.ult] ~= nil
end

-- The test version (content/Testing): everything counts as owned, and two sets stand beside the player's own.
local ALL = { skills = {}, ults = {} } :: any
for _, s in Skills.List do ALL.skills[s.id] = true end
for _, u in Skills.Ultimates do ALL.ults[u.id] = true end
local function copySet(s: any): Types.Set return { skills = table.clone(s.skills), ult = s.ult, lead = s.lead, name = "" } end
-- The tester's two sets. Until they are changed: the player's own, and another element for the second.
function Profile.testSets(p: P): { Types.Set }
	local out = {}
	for i = 1, 2 do
		local mine = if p.tester and p.tester.sets then p.tester.sets[i] else nil
		if not (mine and Profile.validSet(ALL, mine) and mine.ult ~= "") then mine = p.sets[i] end
		if mine then out[i] = copySet(mine); continue end
		local e = Profile.ELEMENTS[1]
		for _, x in Profile.ELEMENTS do if x ~= out[1].lead then e = x; break end end
		out[i] = { skills = Skills.of("skill", e, "basic"), ult = Skills.of("ult", e, "basic")[1], lead = e, name = "" }
	end
	return out
end
function Profile.testing(p: P): boolean return Testing.open and p.tester ~= nil and p.tester.on == true end
-- Switches a tester's free sets on or off. Never touches what the player owns.
function Profile.test(p: P, on: boolean): boolean
	if not Testing.open then return false end
	p.tester = { on = on, sets = Profile.testSets(p) }
	return true
end
function Profile.testSave(p: P, slot: number, set: any): boolean
	if not Testing.open or (slot ~= 1 and slot ~= 2) or not Profile.validSet(ALL, set) or not ALL.ults[set.ult or ""] then return false end
	local sets = Profile.testSets(p)
	sets[slot] = copySet(set)
	p.tester = { on = true, sets = sets }
	return true
end

-- How many sets a player fights with now, for matching.
function Profile.setCount(p: P): number return if Profile.testing(p) then 2 else math.min(p.slots, #p.sets) end
-- The sets themselves.
function Profile.kit(p: P): Types.Kit
	if Profile.testing(p) then return { sets = Profile.testSets(p) } end
	local sets = {}
	for i = 1, math.min(p.slots, #p.sets) do
		local s = p.sets[i]
		sets[i] = { skills = table.clone(s.skills), ult = s.ult, lead = s.lead, name = s.name }
	end
	return { sets = sets }
end

local function owned(p: P, element: string, tier: string?): { string }
	local out = {}
	for _, s in Skills.List do if s.element == element and p.skills[s.id] and (tier == nil or s.tier == tier) then table.insert(out, s.id) end end
	return out
end

-- Saves from the first test version: levels, and three skills and one ultimate per element.
-- Everything still in the game stays owned. Each owned element becomes a set (the first two, the
-- starting element first), levels become Essence, and skills that left the game are paid back.
function Profile.fromOld(old: any): P
	local d = OldProgress.migrate(old)
	local start = if table.find(Profile.ELEMENTS, d.start) then d.start else d.elements[1]
	local p = blank(start)
	p.elements = { start }
	for _, e in d.elements do if e ~= start and table.find(Profile.ELEMENTS, e) then table.insert(p.elements, e) end end
	for id in d.skills do
		if Skills.ById[id] then p.skills[id] = true
		elseif table.find(Skills.Cut, id) then p.essence += Pay.oldSkill end
	end
	for id in d.ults do if Skills.UltById[id] then p.ults[id] = true end end
	for _, e in p.elements do
		-- Every element comes with two basic skills, also when an old pair included one that left.
		for _, id in Skills.of("skill", e, "basic") do if #owned(p, e, "basic") < 2 then p.skills[id] = true end end
	end
	p.slots = math.min(2, #p.elements)
	for i = 1, p.slots do
		local e = p.elements[i]
		local ids = {}
		for _, id in d.loadout[e] or {} do if p.skills[id] and Skills.ById[id].element == e and #ids < 3 then table.insert(ids, id) end end
		for _, id in owned(p, e) do if #ids < 3 and not table.find(ids, id) then table.insert(ids, id) end end
		local u = d.ult[e]
		if not p.ults[u] then u = Skills.of("ult", e, "basic")[1]; p.ults[u] = true end
		p.sets[i] = { skills = ids, ult = u, lead = e, name = "" }
	end
	p.essence += Pay.oldLevel * d.level
	local xp = d.xp
	for l = 1, d.level - 1 do xp += OldProgress.need(l) end
	p.fights = xp // 85 -- an average old fight paid 85 XP
	for k in d.learned or {} do p.learned[k] = true end
	if d.level > 1 then p.learned.fight = true end
	for k in d.mute or {} do p.settings[k] = false end
	return p
end

-- Whatever was stored -> a schema 3 save, or nil for a player who has none.
function Profile.migrate(value: any): P?
	if type(value) ~= "table" or value.v == nil then return nil end
	if value.v < Profile.VERSION then return Profile.fromOld(value) end
	-- Fields added since this save was written.
	for k, v in blank(value.start) :: any do if value[k] == nil then value[k] = v end end
	return value
end

-- Problems with a save, for tests and for a warning when one is loaded.
function Profile.problems(p: P): { string }
	local out = {}
	local function need(ok: boolean, what: string) if not ok then table.insert(out, what) end end
	need(p.v == Profile.VERSION, "version")
	need(table.find(p.elements, p.start) ~= nil, "start element not owned")
	need(p.essence >= 0 and p.essence % 1 == 0, "essence")
	need(p.slots == 1 or p.slots == 2, "slots")
	need(#p.sets >= 1 and #p.sets <= p.slots, "number of sets")
	for i, s in p.sets do need(Profile.validSet(p, s), "set " .. i) end
	for id in p.skills do need(Skills.ById[id] ~= nil and table.find(p.elements, Skills.ById[id].element) ~= nil, "skill " .. id) end
	for id in p.ults do need(Skills.UltById[id] ~= nil and table.find(p.elements, Skills.UltById[id].element) ~= nil, "ultimate " .. id) end
	return out
end

-- Why Roblox could not store this value, or nil when it can. One bad field would stop the whole save
-- from being written, so Data undoes any change that brings one in.
function Profile.unstorable(v: any, path: string?): string?
	local at = path or "save"
	local kind = type(v)
	if kind == "string" then return if utf8.len(v) then nil else at .. " is not valid text" end
	if kind == "number" then return if v == v and math.abs(v) ~= math.huge then nil else at .. " is not a real number" end
	if kind == "boolean" or kind == "nil" then return nil end
	if kind ~= "table" then return at .. " is a " .. kind end
	local n = 0
	for k, x in v do
		n += 1
		if type(k) ~= "string" and type(k) ~= "number" then return at .. " has a key that is a " .. type(k) end
		local why = Profile.unstorable(k, at .. " key") or Profile.unstorable(x, at .. "." .. tostring(k))
		if why then return why end
	end
	if #v > 0 or type(next(v)) == "number" then if #v ~= n then return at .. " is a list with gaps or names" end end
	return nil
end
function Profile.copy(v: any): any
	if type(v) ~= "table" then return v end
	local out = {}
	for k, x in v do out[k] = Profile.copy(x) end
	return out
end
function Profile.same(a: any, b: any): boolean
	if type(a) ~= "table" or type(b) ~= "table" then return a == b end
	for k, x in a do if not Profile.same(x, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end

-- What the owner's own client may see.
function Profile.view(p: P): { [string]: any }
	local v = table.clone(p) :: any
	v.receipts, v.skill, v.quits, v.rivals, v.visit = nil, nil, nil, nil, nil
	v.tester = if Testing.open then { on = Profile.testing(p), sets = Profile.testSets(p) } else nil
	return v
end
return Profile
