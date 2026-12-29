--!strict
-- Daily quests: three a day, drawn for one player from content/Quests, and their progress. Pure.
-- Rule: a quest is only offered when this player can finish it today. Source: plan/progression.md.
local Types = require("../api/Types")
local Pay = require("../content/Pay")
local Quests = require("../content/Quests")
local Skills = require("../content/Skills")
local Temples = require("./Temples")
local Daily = {}
type P = Types.Profile
Daily.MODES = { "pc", "duel", "2v2", "3v3", "brawl" }
Daily.LEVELS = { "Challenger", "Champion", "Legend" }
Daily.GUARDIANS = { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" }
local WEEK = 7

-- What the server offers right now.
--   on(mode)  live switch of a battle mode, "story" or "guardian"
--   has(id)   whether that chapter or Guardian exists in this version
export type World = { on: (string) -> boolean, has: (string) -> boolean }
-- What a player did in one finished fight, chapter or Guardian Fight.
export type Run = {
	mode: string?, -- set in battle modes only
	match: boolean, -- a whole match, so it counts as played
	won: boolean, kos: number,
	stats: { [string]: number }, landed: { [string]: number }, setsLanded: number, used: { string },
	chapter: boolean?, -- cleared the player's next story chapter
	phase: number?, -- the furthest phase reached in a Guardian Fight
}

local built: { [string]: boolean } = {}
for _, part in { require("../content/Chapters/Around"), require("../content/Chapters/Fire"), require("../content/Chapters/Water"), require("../content/Chapters/Earth"), require("../content/Chapters/Air") } :: { any } do
	for _, c in part do built[c.id] = true end
end
for _, g in { require("../content/Guardians/EmberFox"), require("../content/Guardians/FrostStag"), require("../content/Guardians/SandWyrm"), require("../content/Guardians/ThunderRoc") } :: { any } do
	if #g.phases > 0 then built[g.id] = true end
end
-- Whether a chapter or Guardian has been built, by id. No quest points at one that has not.
function Daily.built(id: string): boolean return built[id] == true end

function Daily.day(now: number): number return now // 86400 end -- days change at 00:00 UTC
function Daily.tier(fights: number): number
	local t = 1
	for i, from in Quests.Tiers do if fights >= from then t = i end end
	return t
end

-- Matches per mode in the seven days up to and including `day`.
function Daily.recent(p: P, day: number): { [string]: number }
	local out = {}
	for mode, days in p.played do
		for d, n in days do
			local when = tonumber(d) or 0
			if when > day - WEEK and when <= day then out[mode] = (out[mode] or 0) + n end
		end
	end
	return out
end

local function boughtSince(p: P, from: number): { [string]: boolean }
	local out = {}
	for item, at in p.bought do
		local kind, id = string.match(item, "^(%w+):(.+)$")
		if at >= from and id and ((kind == "skill" and p.skills[id]) or (kind == "ult" and p.ults[id])) then out[id] = true end
	end
	return out
end

local function draw(p: P, day: number, now: number, world: World, roll: (number) -> number): { Types.Quest }
	local tier, recent = Daily.tier(p.fights), Daily.recent(p, day)
	local modes = {}
	for _, m in Daily.MODES do if world.on(m) then table.insert(modes, m) end end
	if #modes == 0 then return {} end
	local favourite, idle = modes[1], {}
	for _, m in modes do
		if (recent[m] or 0) > (recent[favourite] or 0) then favourite = m end
		if not recent[m] then table.insert(idle, m) end
	end
	-- A player who has played every mode this week is sent to the one they played least.
	local other = modes[1]
	for _, m in modes do if (recent[m] or 0) < (recent[other] or 0) then other = m end end
	if #idle > 0 then other = idle[roll(#idle)] end

	local args: { [string]: string } = { playMode = favourite, winMode = favourite, brawlKos = favourite, landElement = p.elements[roll(#p.elements)], otherMode = other }
	local ahead = if world.on("story") then Temples.ahead(p, 2, world.has) else 0
	local can: { [string]: () -> boolean } = {
		favouriteIsBrawl = function() return favourite == "brawl" end,
		ownsDefend = function()
			for _, id in Quests.Defends do if p.skills[id] then return true end end
			return false
		end,
		ownsSecondSet = function() return p.slots >= 2 end,
		nextChapterOpen = function() return ahead > 0 end,
		guardianUnbeaten = function()
			if not world.on("guardian") then return false end
			for _, g in Daily.GUARDIANS do
				if world.has(g) then for _, l in Daily.LEVELS do if not p.guardians[g .. ":" .. l] then return true end end end
			end
			return false
		end,
		boughtThisWeek = function() return next(boughtSince(p, now - WEEK * 86400)) ~= nil end,
	}
	local out = {}
	for _, group in { "play", "skill", "next" } do
		local offer = {}
		for _, q in Quests.List do if q.group == group and (not q.when or can[q.when]()) then table.insert(offer, q) end end
		local q = offer[roll(#offer)]
		local need = q.need[tier]
		if q.id == "chapter" then need = math.min(need, ahead) end -- near the end of the story only one may be left
		table.insert(out, { id = q.id, group = group, need = need, got = 0, paid = false, arg = args[q.id] })
	end
	return out
end

-- Gives today's quests when the day is new. A day never goes back, so two servers whose clocks
-- differ a little cannot hand out the same day twice. Returns true when there are new ones.
-- roll(n) = a random whole number from 1 to n.
function Daily.refresh(p: P, now: number, world: World, roll: (number) -> number): boolean
	local day = Daily.day(now)
	if day <= p.quests.day then
		-- Today's quest for something that has been switched off since: another battle mode instead.
		local changed = false
		for i, q in p.quests.list do
			if q.paid or not (q.id == "chapter" and not world.on("story") or q.id == "guardian" and not world.on("guardian")) then continue end
			for _, new in draw(p, day, now, { on = function(m) return m ~= "story" and m ~= "guardian" and world.on(m) end, has = world.has }, roll) do
				if new.group == q.group then p.quests.list[i] = new; changed = true end
			end
		end
		return changed
	end
	local list = draw(p, day, now, world, roll)
	if #list == 0 then return false end -- every mode is switched off; try again later
	p.quests = { day = day, list = list }
	return true
end

local function gain(p: P, q: Types.Quest, r: Run, recent: { [string]: number }): (number, boolean)
	local s, id = r.stats, q.id
	local mine = r.match and r.mode == q.arg
	if id == "playMode" then return if mine then 1 else 0, false
	elseif id == "winMode" then return if mine and r.won then 1 else 0, false
	elseif id == "brawlKos" then return if r.mode == "brawl" then r.kos else 0, false
	elseif id == "landElement" then return r.landed[q.arg :: string] or 0, false
	elseif id == "reactions" then return s.reactions or 0, false
	elseif id == "combo" then return s.maxCombo or 0, true
	elseif id == "landUltimates" then return s.ultHits or 0, false
	elseif id == "perfectGuard" then return s.perfect or 0, false
	elseif id == "defend" then return s.defended or 0, false
	elseif id == "bothSets" then return if r.match and r.won and r.setsLanded >= 2 then 1 else 0, false
	elseif id == "chapter" then return if r.chapter then 1 else 0, false
	elseif id == "guardian" then return r.phase or 0, true
	elseif id == "otherMode" then return if r.match and (mine or not recent[r.mode :: string]) then 1 else 0, false
	elseif id == "tryNew" and r.match then
		-- Measured from the start of the day, so a purchase cannot grow too old while the quest runs.
		local new = boughtSince(p, (p.quests.day - WEEK) * 86400)
		for _, u in r.used do if new[u] then return 1, false end end
	end
	return 0, false
end

-- Counts one run toward today's quests and pays the ones it finishes. Call before the run is added
-- to p.played. Returns copies of the quests that moved, and the Essence paid.
function Daily.note(p: P, r: Run): ({ Types.Quest }, number)
	local moved, essence = {}, 0
	local recent = Daily.recent(p, p.quests.day)
	for _, q in p.quests.list do
		if q.paid then continue end
		local n, best = gain(p, q, r, recent)
		local got = math.min(q.need, math.floor(if best then math.max(q.got, n) else q.got + math.max(0, n)))
		if got <= q.got then continue end
		q.got = got
		if got >= q.need then
			q.paid = true
			essence += Pay.quest
		end
		table.insert(moved, table.clone(q))
	end
	p.essence += essence
	return moved, essence
end
return Daily
