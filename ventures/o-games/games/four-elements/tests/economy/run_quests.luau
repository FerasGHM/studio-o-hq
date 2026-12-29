--!nocheck
-- No quest is ever offered that the player cannot finish that day. 10,000 generated players live
-- through random weeks; then a tireless player with exactly their save tries to finish every quest.
local C = require("../lib/check")
local Skills = require("../../src/shared/content/Skills")
local Quests = require("../../src/shared/content/Quests")
local Text = require("../../src/shared/api/Text")
local Profile = require("../../src/shared/economy/Profile")
local Economy = require("../../src/shared/economy/Economy")
local Daily = require("../../src/shared/economy/Daily")
local Rewards = require("../../src/shared/economy/Rewards")
local Temples = require("../../src/shared/economy/Temples")
math.randomseed(3)
local R = math.random
local function pick(t) return t[R(#t)] end
local ALL = { on = function() return true end, has = function() return true end }
local DAY = 86400
local NOW = 20000 * DAY + 500

local function result(mode, o)
	local r = { mode = mode, source = "quick", won = false, left = false, seconds = if mode == "brawl" then 480 else 90, rivals = {}, friend = false, kos = 0, hitMinutes = 4, stats = {}, landed = {}, setsLanded = 0, used = {}, botLevel = if mode == "pc" then 2 else nil }
	for k, v in o or {} do r[k] = v end
	return r
end
local function kindOf(id)
	local _, i = Temples.split(id)
	return if i == 9 then "guardian" elseif i == 3 or i == 7 or string.match(id, "^Ash") then "midboss" elseif id == "Finale2" then "guardian" else "fight"
end
local function clear(p, id, now) return Rewards.chapter(p, { id = id, kind = kindOf(id) }, { cleared = true }) end
local ITEMS = { "slot:2" }
for _, e in Profile.ELEMENTS do table.insert(ITEMS, "element:" .. e) end
for _, s in Skills.List do table.insert(ITEMS, "skill:" .. s.id) end
for _, u in Skills.Ultimates do table.insert(ITEMS, "ult:" .. u.id) end

-- A player with some history, made only through the game's own rules
local function player(world)
	local p = Profile.new(pick(Profile.ELEMENTS))
	local days, busy = R(0, 20), R(0, 8)
	local love, story, brave = pick(Daily.MODES), R(), R()
	local rich = R(4) == 1
	if R(3) == 1 then p.fights = R(150) end -- fought before these three weeks
	for back = days, 0, -1 do
		local now = NOW - back * DAY
		for _ = 1, R(0, busy) do
			local x = R()
			if x < 0.5 then Rewards.match(p, result(if R() < 0.7 then love else pick(Daily.MODES), { won = R(2) == 1, rivals = { R(5) } }), now)
			elseif x < 0.5 + story * 0.4 then
				for _ = 1, if story > 0.9 then 8 else 1 do local open = Temples.open(p); if #open > 0 then clear(p, pick(open), now) end end
			elseif x < 0.95 and brave > 0.6 then
				for _ = 1, 3 do
					local g, l = pick(Daily.GUARDIANS), pick(Daily.LEVELS)
					if Rewards.guardianOpen(p, g, l) then Rewards.guardian(p, g, l, { cleared = R() < brave, seconds = 200 }) end
				end
			end
			if rich then p.essence += 1500 end
			if R(2) == 1 then Economy.buy(p, pick(ITEMS), now) end
		end
		if back > 0 then Daily.refresh(p, now, world, R) end
	end
	return p
end

-- Everything a save allows, done over and over. Written apart from Daily, so it does not share its mistakes.
local function live(p, world, now)
	local landed, used, defends = {}, {}, false
	for id in p.skills do
		landed[Skills.ById[id].element] = 3
		table.insert(used, id)
		if id == "Backdraft" or id == "TideShell" or id == "Deflect" then defends = true end
	end
	for id in p.ults do table.insert(used, id) end
	local stats = { reactions = 6, maxCombo = 8, ultHits = 1, perfect = 1, defended = if defends then 1 else 0 }
	local turn = 0
	for _ = 1, 12 do
		for _, m in Daily.MODES do
			if world.on(m) then
				-- Three skills fit in a set; with this many matches any owned skill gets its turn.
				Rewards.match(p, result(m, { won = true, kos = 2, stats = stats, landed = landed, setsLanded = p.slots, used = { used[turn % #used + 1], used[(turn + 1) % #used + 1], used[(turn + 2) % #used + 1] } }), now)
				turn += 3
			end
		end
	end
end
local function story(p, world, now)
	for _ = 1, 2 do for _, id in Temples.open(p) do if world.has(id) and world.on("story") then clear(p, id, now); break end end end
	for _, g in Daily.GUARDIANS do for _, l in Daily.LEVELS do
		if world.on("guardian") and world.has(g) and not p.guardians[g .. ":" .. l] and Rewards.guardianOpen(p, g, l) then Rewards.guardian(p, g, l, { cleared = false, phase = 3 }) end
	end end
end

local impossible, invalid, shape, untailored = {}, 0, 0, 0
local seen, tiers = {}, { 0, 0, 0 }
for n = 1, 10000 do
	-- One in five meets a server where some modes are switched off or part of the story is not built.
	local world = ALL
	if n % 5 == 0 then
		local off, cut = {}, R(0, 9)
		for _, m in { "pc", "duel", "2v2", "3v3", "brawl", "story", "guardian" } do if R(3) == 1 then off[m] = true end end
		world = { on = function(m) return not off[m] end, has = function(id) local e, i = Temples.split(id); return e == nil or i <= cut end }
		local any = false
		for _, m in Daily.MODES do if world.on(m) then any = true end end
		if not any then world = ALL end
	end
	local p = player(world)
	p.quests.day = 0
	local recent = Daily.recent(p, Daily.day(NOW))
	Daily.refresh(p, NOW, world, R)
	tiers[Daily.tier(p.fights)] += 1
	if #Profile.problems(p) > 0 or Profile.unstorable(p) then invalid += 1 end
	local q = p.quests.list
	if #q ~= 3 or q[1].group ~= "play" or q[2].group ~= "skill" or q[3].group ~= "next" then shape += 1 end
	for _, x in q do
		seen[x.id] = (seen[x.id] or 0) + 1
		-- Tailored: their own mode and element
		if x.group == "play" then
			local best = 0
			for m, c in recent do if world.on(m) then best = math.max(best, c) end end
			if not world.on(x.arg) or (recent[x.arg] or 0) < best then untailored += 1 end
		elseif x.id == "landElement" and not table.find(p.elements, x.arg) then untailored += 1 end
	end
	local before = p.essence
	story(p, world, NOW)
	live(p, world, NOW + 3600)
	for _, x in p.quests.list do if not x.paid or x.got ~= x.need then table.insert(impossible, `player {n}: {x.id} {x.arg or ""} {x.got}/{x.need}`) end end
end
C.that("10,000 players: every quest can be finished", #impossible == 0, if #impossible > 0 then #impossible .. " not, e.g. " .. impossible[1] else `{tiers[1]} newcomers, {tiers[2]} regulars, {tiers[3]} veterans`)
C.that("every generated save is valid", invalid == 0, invalid)
C.that("always one quest of each group", shape == 0, shape)
C.that("quests use the player's own mode and elements", untailored == 0, untailored)
local missing, counts = {}, {}
for _, q in Quests.List do table.insert(counts, q.id .. " " .. (seen[q.id] or 0)); if not seen[q.id] then table.insert(missing, q.id) end end
C.that("every quest in the pool comes up", #missing == 0, table.concat(counts, ", "))

-- Details
do
	local function given(p, id, need, arg) p.quests = { day = Daily.day(NOW), list = { { id = id, group = "x", need = need, got = 0, paid = false, arg = arg } } }; return p.quests.list[1] end
	local p = Profile.new("Earth")
	local q = given(p, "playMode", 2, "duel")
	local a = Rewards.match(p, result("duel"), NOW)
	local b = Rewards.match(p, result("pc"), NOW)
	local c = Rewards.match(p, result("duel"), NOW)
	local d = Rewards.match(p, result("duel"), NOW)
	C.that("a quest pays 150 once, when it is finished", a.essence == 40 and #a.quests == 1 and not a.quests[1].paid and #b.quests == 0 and c.essence == 190 and c.quests[1].paid and d.essence == 40 and q.got == 2)
	given(p, "playMode", 1, "duel")
	C.that("leaving counts for nothing", Rewards.match(p, result("duel", { left = true, won = true }), NOW).essence == 0 and p.fights == 4)
	given(p, "combo", 6)
	Rewards.match(p, result("pc", { stats = { maxCombo = 4 } }), NOW); Rewards.match(p, result("pc", { stats = { maxCombo = 3 } }), NOW)
	C.that("combos are not added up", p.quests.list[1].got == 4)
	q = given(p, "reactions", 10)
	Rewards.chapter(p, { id = "Prologue", kind = "fight" }, { cleared = false, stats = { reactions = 4 } }); Rewards.guardian(p, "EmberFox", "Challenger", { cleared = false, stats = { reactions = 6 } })
	C.that("skill quests also count in the story and Guardian Fights", q.paid)
	q = given(p, "playMode", 1, "brawl")
	Rewards.match(p, result("brawl", { partial = true }), NOW)
	C.that("a Brawl round joined late is not a match played", q.got == 0)
	p.quests = { day = Daily.day(NOW), list = {} }
	C.that("no second draw the same day, or on a server whose clock is behind", not Daily.refresh(p, NOW + 3600, ALL, R) and not Daily.refresh(p, NOW - DAY, ALL, R) and Daily.refresh(p, NOW + DAY, ALL, R))
	-- The word tables have a text for all of them
	-- Quests handed out before the story and the Guardian Fights were switched off.
	local OFF = { on = function(m) return m ~= "story" and m ~= "guardian" end, has = function() return true end }
	local swapped, wrong = 0, 0
	for _ = 1, 400 do
		local p = Profile.new("Fire")
		p.fights, p.story.done.Prologue = 10, 1
		Daily.refresh(p, NOW, ALL, R)
		local old = Profile.copy(p.quests.list)
		local paid = R(4) == 1
		for _, q in p.quests.list do q.paid = paid end
		Daily.refresh(p, NOW + 60, OFF, R)
		for i, q in p.quests.list do
			local gone = (old[i].id == "chapter" or old[i].id == "guardian") and not paid
			if gone then swapped += 1 end
			if gone ~= (q.id ~= old[i].id) or q.group ~= old[i].group or gone and (q.id == "chapter" or q.id == "guardian" or q.got ~= 0) then wrong += 1 end
		end
		if #p.quests.list ~= 3 or Daily.refresh(p, NOW + 120, OFF, R) then wrong += 1 end
	end
	C.that("switched off since: another quest of the same kind, paid ones stay", swapped > 50 and wrong == 0, swapped .. " swapped, " .. wrong .. " wrong")
	local none = {}
	for _, x in Quests.List do if Text.get("economy.quest." .. x.id) == "economy.quest." .. x.id then table.insert(none, x.id) end end
	C.that("every quest has a text", #none == 0, table.concat(none, " "))
end
C.done()
