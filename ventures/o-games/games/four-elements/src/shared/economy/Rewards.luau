--!strict
-- What the end of a match, a story chapter or a Guardian Fight does to a save: pay, counters,
-- quests, unlocks. Pure; the server calls these through Data.finish, Data.chapter and Data.guardian.
local Types = require("../api/Types")
local Events = require("../api/Events")
local Pay = require("../content/Pay")
local Skills = require("../content/Skills")
local Daily = require("./Daily")
local Economy = require("./Economy")
local Record = require("./Record")
local Temples = require("./Temples")
local Rewards = {}
type P = Types.Profile

-- What a player did in a chapter or Guardian Fight. Leave out what does not apply.
export type Effort = {
	cleared: boolean,
	seconds: number?, -- the clear time, for Guardian Fights
	phase: number?, -- furthest phase reached, for Guardian Fights
	picks: { string }?, -- the two basic skills chosen for the element a temple gives; nil = the first two
	stats: { [string]: number }?, landed: { [string]: number }?, setsLanded: number?, used: { string }?,
}

local function blank(p: P): Types.Paid return { essence = 0, lines = {}, quests = {}, fights = p.fights } end
local function line(paid: Types.Paid, label: string, essence: number)
	paid.essence += essence
	table.insert(paid.lines, { label = label, essence = essence })
end
local function count(p: P, stats: { [string]: number })
	for _, k in Events.STATS do
		local n = stats[k]
		if n then p.stats[k] = if k == "maxCombo" then math.max(p.stats[k] or 0, n) else (p.stats[k] or 0) + n end
	end
end
local function quests(p: P, paid: Types.Paid, r: Daily.Run)
	local moved, essence = Daily.note(p, r)
	paid.quests = moved
	if essence > 0 then line(paid, "economy.quest", essence) end
end

-- The most battles already fought today against any one of these people.
local function met(p: P, day: number, rivals: { number }): number
	if day > p.rivals.day then p.rivals = { day = day, count = {} } end
	local most = 0
	for _, id in rivals do most = math.max(most, p.rivals.count[tostring(id)] or 0) end
	return most
end

-- A match in any battle mode. A Brawl round joined late (r.partial) pays, but is not a fight played.
function Rewards.match(p: P, r: Types.Result, now: number): Types.Paid
	local paid = blank(p)
	if r.botLevel == 0 then return paid end -- the still dummy counts for nothing
	Record.battle(p, r)
	if r.left and r.mode ~= "brawl" then return paid end
	local day = Daily.day(now)
	local whole = not r.partial and not r.left
	local versus = r.mode ~= "brawl" and r.mode ~= "pc"
	local before = if versus then met(p, day, r.rivals) else 0
	local pay = Economy.matchPay(p, r, { suggested = Economy.botLevel(p), paidRivals = before })
	p.essence += pay
	line(paid, if versus and before >= Pay.sameRival then "economy.sameRival" else "economy.match", pay)
	p.boost = math.max(0, p.boost - r.seconds)
	quests(p, paid, { mode = r.mode, match = whole, won = r.won, kos = r.kos, stats = r.stats, landed = r.landed, setsLanded = r.setsLanded, used = r.used })

	if versus then for _, id in r.rivals do p.rivals.count[tostring(id)] = (p.rivals.count[tostring(id)] or 0) + 1 end end
	if r.mode == "pc" then Economy.learnBot(p, r.botLevel or 1, r.won) end
	if whole then
		p.fights += 1
		local days = p.played[r.mode] or {}
		p.played[r.mode] = days
		days[tostring(day)] = (days[tostring(day)] or 0) + 1
		for d in days do if (tonumber(d) or 0) < day - 7 then days[d] = nil end end
		if r.won then p.stats.wins = (p.stats.wins or 0) + 1 end
	end
	count(p, r.stats)
	paid.fights = p.fights
	return paid
end

-- What a chapter's first clear pays. kind as in api/Types.Chapter.
function Rewards.chapterEssence(id: string, kind: string): number
	if id == "Prologue" then return Pay.story.prologue
	elseif id == "Finale2" then return Pay.story.finale
	elseif kind == "guardian" then return Pay.story.guardian
	elseif kind == "midboss" then return Pay.story.midboss end
	return Pay.story.ordinary
end

-- A story chapter, cleared or not. A clear counts as the first only when it was this player's next
-- chapter; a friend who helps further ahead gets the replay pay. The player's own temple, open after
-- the finale, gives its looks and no Essence the first time.
function Rewards.chapter(p: P, chapter: { id: string, kind: string, items: { string }? }, e: Effort): Types.Paid
	local paid = blank(p)
	local first = e.cleared and Temples.isNext(p, chapter.id)
	local temple, index = Temples.split(chapter.id)
	local own = temple == p.start
	if first then
		Temples.mark(p, chapter.id)
		if not own then
			local pay = Rewards.chapterEssence(chapter.id, chapter.kind)
			p.essence += pay
			line(paid, "economy.chapter", pay)
		end
		local back = 0
		if temple and index == Temples.LENGTH and not own then
			back += Economy.award(p, "element:" .. temple, e.picks)
			back += Economy.award(p, "ult:" .. Skills.of("ult", temple, "guardian")[1])
			if #p.story.temples == 1 then back += Economy.award(p, "slot:2") end
		end
		for _, item in chapter.items or {} do back += Economy.award(p, item) end
		if back > 0 then line(paid, "economy.refund", back) end
	elseif e.cleared then
		if p.story.done[chapter.id] then p.story.done[chapter.id] += 1 end
		p.essence += Pay.story.replay
		line(paid, "economy.replay", Pay.story.replay)
	end
	quests(p, paid, { match = false, won = e.cleared, kos = 0, stats = e.stats or {}, landed = e.landed or {}, setsLanded = e.setsLanded or 0, used = e.used or {}, chapter = first and not own })
	count(p, e.stats or {})
	return paid
end

-- True when the player may start this Guardian at this level: each level opens the next.
function Rewards.guardianOpen(p: P, id: string, level: string): boolean
	local i = table.find(Daily.LEVELS, level)
	return i ~= nil and (i == 1 or p.guardians[id .. ":" .. Daily.LEVELS[i - 1]] ~= nil)
end

-- One attempt at a Guardian Fight. `look` = the look this Guardian and level give.
function Rewards.guardian(p: P, id: string, level: string, e: Effort, look: string?): Types.Paid
	local paid = blank(p)
	Record.guardian(p, id, level, e.cleared, e.seconds or 0)
	if e.cleared then
		local key = id .. ":" .. level
		local best = p.guardians[key]
		local time = e.seconds or 0
		p.guardians[key] = if best then math.min(best, time) else time
		local pay = if best then Pay.guardianAgain else (Pay.guardianFirst :: any)[level]
		p.essence += pay
		line(paid, if best then "economy.guardianAgain" else "economy.guardianFirst", pay)
		if look then Economy.give(p, "look:" .. look) end
	end
	quests(p, paid, { match = false, won = e.cleared, kos = 0, stats = e.stats or {}, landed = e.landed or {}, setsLanded = e.setsLanded or 0, used = e.used or {}, phase = if e.cleared then 3 else math.max(1, e.phase or 1) })
	count(p, e.stats or {})
	return paid
end
return Rewards
