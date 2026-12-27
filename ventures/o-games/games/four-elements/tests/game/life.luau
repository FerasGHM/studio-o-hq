--!nocheck
-- One player's whole life in the game, on the linked pretend servers of net.luau: every server, save,
-- request and journey is the game's own. Only the blows are left out: a fight is ended by knocking one side
-- out, and a chapter by jumping to the end of its last step. (The fights themselves: tests/story/run_whole,
-- tests/hits and tests/guardians.)
-- Each helper checks the save after what it did, against prices and pay written out here on purpose.
local Net = require("./net")
local Life = {}
Life.__index = Life
Life.ELEMENTS = { "Fire", "Water", "Earth", "Air" }
Life.BASIC = {
	Fire = { "EmberRush", "FlareBurst", "Backdraft" }, Water = { "TideWhip", "Geyser", "TideShell" },
	Earth = { "StoneShot", "Pillar", "Bulwark" }, Air = { "GustPalm", "Skystep", "Deflect" },
}
Life.ULTS = {
	Fire = { "Inferno", "Sunfall", "Firebird" }, Water = { "GreatWave", "Abyss", "Leviathan" },
	Earth = { "Upheaval", "Mountainfall", "Colossus" }, Air = { "Tempest", "Skybreaker", "StormEye" },
}
local MIDBOSS = { Fire3 = 1, Fire6 = 1, Water4 = 1, Water7 = 1, Earth4 = 1, Earth7 = 1, Air4 = 1, Air8 = 1, Ash1 = 1, Ash2 = 1 } -- plan/story.md

function Life.copy(t)
	if type(t) ~= "table" then return t end
	local o = {}
	for k, v in t do o[k] = Life.copy(v) end
	return o
end
-- The first difference between two saves, or nil. `visit` changes with every server.
function Life.diff(a, b, at)
	at = at or "save"
	if type(a) ~= "table" or type(b) ~= "table" then return if a == b then nil else at .. ": " .. tostring(a) .. " / " .. tostring(b) end
	for k, v in a do if not (at == "save" and k == "visit") then local d = Life.diff(v, b[k], at .. "." .. tostring(k)); if d then return d end end end
	for k, v in b do if a[k] == nil and not (at == "save" and k == "visit") then return at .. "." .. tostring(k) .. ": nil / " .. tostring(v) end end
	return nil
end

function Life.new(o)
	local net = o.net or Net.new({ seed = o.seed, screen = o.screen, released = o.released })
	local self = setmetatable({ net = net, who = nil, checks = 0, failed = {}, quiet = o.quiet }, Life)
	if not net.prepare then net.prepare = Life.prepare end
	self.who = net:person(o.name or "Dana", { client = o.client, id = o.id })
	return self
end
-- Keeps hold of what runs in each server.
function Life.prepare(place)
	local load = place.w.server.load
	local function keep(path, name)
		local M = load(path)
		local old = M.new
		M.new = function(...) local x = old(...); place[name] = x; return x end
	end
	-- What bodies stand on: the Choice Room far above the plaza, or the chapter's own ground.
	if place.kind == "lobby" then place.w.ground = function(_, y) return if y > 500 then 600 else 0 end
	elseif place.kind == "story" then place.w.ground = function(x, y, z) return if place.stage then place.stage:floor(x, z, y + 1) else 0 end end
	if place.kind == "match" then keep("server/match/Battle", "battle")
	elseif place.kind == "story" then keep("shared/story/Stage", "stage"); keep("server/story/guardians/Stage", "guardian") end
end
function Life.check(self, good, what)
	self.checks += 1
	if good then return true end
	table.insert(self.failed, what)
	print("  FAIL", self.who.name, string.format("%.0f s", self.net.t), what)
	return false
end
function Life.same(self, got, want, what) return self:check(got == want, what .. ": " .. tostring(got) .. ", should be " .. tostring(want)) end
function Life.save(self) return self.net:save(self.who) end
-- Nobody presses faster than this; the server drops requests that come in a flood.
function Life.ask(self, ...) self.net:run(0.4); return self.net:ask(self.who, ...) end
-- The same, past any screen: for what no button offers.
Life.direct = Life.ask
function Life.shared(self, path) return self.who.at.w.server.load("shared/" .. path) end

---------------------------------------------------------------- Checks that hold at every moment
function Life.sound(self, where)
	local d = self:save()
	if not self:check(d ~= nil, where .. ": no save") then return end
	local wrong = self:shared("economy/Profile").problems(d)
	self:check(#wrong == 0, where .. ": save has problems: " .. table.concat(wrong, ", "))
	self:check(d.essence >= 0 and d.essence % 1 == 0, where .. ": Essence " .. tostring(d.essence))
	local r = self:shared("economy/Record").of(d).total
	self:check(r.played == d.fights and r.played == r.won + r.lost + r.drawn, where .. ": the profile's battles do not add up")
	for _, e in Life.ELEMENTS do
		local has = table.find(d.elements, e) ~= nil
		local n = 0
		for _, s in Life.BASIC[e] do if d.skills[s] then n += 1 end end
		self:check(if has then n >= 2 else n == 0, where .. ": " .. e .. " has " .. n .. " basic skills")
	end
	self:check(#d.quests.list == 3, where .. ": " .. #d.quests.list .. " daily quests")
	for _, q in d.quests.list do self:check(q.paid == (q.got >= q.need), where .. ": quest " .. q.id .. " is paid wrongly") end
	if self.who.view then self:check(Life.diff(self.who.view.data and self.who.view.data.essence, d.essence) == nil, where .. ": the player's screen shows other Essence") end
	for _, e in self.net.errors do self:check(false, where .. ": " .. e) end
	for _, e in self.net.warnings do self:check(false, where .. ": warning " .. e) end
	self.net.errors, self.net.warnings = {}, {}
end
local function questsPaid(d) local n = 0; for _, q in d.quests.list do if q.paid then n += 1 end end; return n end

---------------------------------------------------------------- Journeys
-- Runs fn (a request that starts a journey) and waits for the other place; the save must arrive as it left.
function Life.travel(self, to, fn, seconds)
	local net, who = self.net, self.who
	local from, old = who.at, nil
	local left = net:till(seconds or 60, (function()
		fn()
		return function()
			local d = net:save(who)
			if d then old = Life.copy(d) end
			return who.at ~= from
		end
	end)())
	if not self:check(left, "never left for the " .. to) then return false end
	if not self:check(net:till(20, function() return who.at ~= nil end), "lost on the way to the " .. to) then return false end
	self:same(who.at.kind, to, "arrived in the wrong place")
	if not self:check(net:till(60, function() return net:save(who) ~= nil end), "the save never opened in the " .. to) then return false end
	local d = Life.copy(net:save(who))
	if old and old.quests.day == d.quests.day and not old.learned.bell == not d.learned.bell then
		local x = Life.diff(old, d)
		self:check(x == nil, "changed on the way to the " .. to .. ": " .. tostring(x))
	end
	return true
end
function Life.home(self) return self:travel("lobby", function() self:ask("home") end) end
function Life.join(self)
	self.net:enter(self.who)
	return self:check(self.net:till(70, function() return self.net:data(self.who).loaded(self.who.p) end), "the save never opened")
end
-- Leaves the game; what Roblox keeps must be what the player had. inside: they are in the middle of a fight,
-- which itself notes the leaving, so only what they own is compared. Returns what is kept.
function Life.quit(self, where, inside)
	local d = Life.copy(self:save())
	self.net:quit(self.who)
	self.net:run(8)
	local kept = self.net:stored(self.who)
	if not d or not kept then return d end
	for _, k in if inside then { "essence", "fights", "skills", "ults", "elements", "slots", "sets", "story", "looks", "guardians" } else { "" } do
		local x = if k == "" then Life.diff(d, kept) else Life.diff(d[k], kept[k])
		self:check(x == nil, (where or "quitting") .. ": kept otherwise, " .. k .. " " .. tostring(x))
	end
	return kept
end

---------------------------------------------------------------- Battles
-- Ends the running battle. o: win, stats, landed, kos (Brawl). Returns the result the player is shown.
function Life.fight(self, o)
	local net, who = self.net, self.who
	local place = who.at
	if not self:check(net:till(60, function() return place.battle and place.battle.session and place.battle:has(who.p) end), "no battle began") then return nil end
	local b = place.battle
	local seat = b:seat(who.p)
	local brawl = b.mode.id == "brawl"
	who.last.Match = who.last.Match or {}
	who.last.Match["end"] = nil
	for _ = 1, 3 do
		if not self:check(net:till(20, function() return b.state == "over" or b.state == "fight" and b.session.countdown <= 0 and b.session.ready end), "the round never started") then return nil end
		if b.state == "over" then break end
		net:run(0.3)
		local s = b.session
		local me = s.fight.fighters[seat.id]
		for k, v in o.stats or {} do me.stats[k] = v end
		for k, v in o.landed or {} do me.landedBy[k] = v end
		if brawl then
			local foes = {}
			for id, f in s.fight.fighters do if id ~= seat.id and not f.gone and f.state ~= "dead" then table.insert(foes, id) end end
			for i = 1, o.kos or 2 do
				b:watch({ { type = "hit", id = foes[i], from = seat.id }, { type = "ko", id = foes[i], from = seat.id } })
				s.fight.fighters[foes[i]].hp, s.fight.fighters[foes[i]].state = 0, "dead"
			end
			me.stats.kos = o.kos or 2
			s.options.seconds = s.fight.time + 0.2
			break
		end
		for _, f in s.fight.fighters do if (f.team == seat.team) ~= (o.win == true) then f.hp, f.state = 0, "dead" end end
		if not net:till(5, function() return b.state ~= "fight" end) then break end
	end
	self:check(net:till(20, function() return who.last.Match and who.last.Match["end"] ~= nil end), "no result was shown")
	return who.last.Match and who.last.Match["end"]
end
-- A whole battle from the lobby and back. o: how = "quick" | "pc" | pad id, mode, win, level, want (pay)
function Life.battle(self, o)
	local net, who = self.net, self.who
	local d = Life.copy(self:save())
	local name = o.mode .. " by " .. o.how
	local suggested = self:direct("hello").data.botLevel
	local went
	if o.how == "quick" then went = self:travel("match", function() self:same(self:ask("play", o.mode), true, name .. " refused") end, 90)
	elseif o.how == "pc" then went = self:travel("match", function() self:same(self:ask("pc", o.level or suggested), true, name .. " refused") end)
	else went = self:travel("match", function() self:stand(o.how); net:run(1.5); self:same(self:ask("pad", o.press or "fill"), true, name .. ": START NOW refused") end) end
	if not went then return end
	local e = self:fight(o)
	if not e then return end
	net:run(0.5)
	local now = self:save()
	local want
	if o.mode == "brawl" then want = math.min(300, 10 + 20 * (o.kos or 2))
	elseif o.mode == "pc" then want = (if o.win then 200 else 40) * (if (o.level or suggested) >= suggested then 0.6 else 0.2)
	else want = if o.win then 200 else 40 end
	want = math.floor(want * (if d.passes.vip then 1.2 else 1) * (if d.boost > 0 then 2 else 1) + 0.5)
	local quests = questsPaid(now) - questsPaid(d)
	self:same(now.essence - d.essence, want + 150 * quests, name .. (if o.win then " won" else " lost") .. " paid (" .. quests .. " quests)")
	self:same(e.paid.essence, now.essence - d.essence, name .. ": pay shown")
	self:same(now.fights - d.fights, 1, name .. ": battles played")
	local how = if o.how == "quick" or o.how == "pc" then o.how elseif o.press == "quick" then "quick" else "pad"
	local a, z = (d.record or {})[o.mode .. ":" .. how] or {}, now.record[o.mode .. ":" .. how] or {}
	self:same((z.played or 0) - (a.played or 0), 1, name .. ": in the profile")
	if o.mode ~= "brawl" then local k = if o.win then "won" else "lost"; self:same((z[k] or 0) - (a[k] or 0), 1, name .. ": " .. k .. " in the profile") end
	self:sound("after " .. name)
	if not o.stay then self:home() end
end
-- Walks onto a battle spot.
function Life.stand(self, pad, side)
	for _, p in self:shared("lobby/Layout").Pads do
		if p.id ~= pad then continue end
		local Layout = self:shared("lobby/Layout")
		local x, z = Layout.at(Layout.Ways.battle, p.side + (if p.sides == 2 then (if side == 2 then p.wide / 4 else -p.wide / 4) else 0), p.out)
		self:walk(x, z)
	end
end
function Life.walk(self, x, z)
	local w = self.who.at.w
	self:check(self.net:till(5, function() return self.who.p.Character and self.who.p.Character:FindFirstChild("HumanoidRootPart") end), "no body in the lobby")
	self.who.p.Character:PivotTo(w.server.env.CFrame.new(x, 4, z))
end
-- Battles until this many are played, one mode after another.
Life.ROUND = {
	{ how = "quick", mode = "duel", win = true }, { how = "quick", mode = "2v2", win = true }, { how = "quick", mode = "3v3" }, { how = "quick", mode = "brawl", kos = 3 },
	{ how = "pc", mode = "pc", win = true }, { how = "duel", mode = "duel", win = true }, { how = "2v2", mode = "2v2", win = true }, { how = "3v3b", mode = "3v3", win = true },
	{ how = "brawl", mode = "brawl", kos = 1 }, { how = "pc", mode = "pc", win = false }, { how = "duel4", mode = "duel", win = true, press = "quick" }, { how = "pc", mode = "pc", win = true, level = 1 },
}
function Life.battles(self, till)
	while self:save().fights < till do
		self.turn = (self.turn or 0) % #Life.ROUND + 1
		local n = self:save().fights
		self:battle(Life.ROUND[self.turn])
		if not self:check(self.who.at and self:save() and self:save().fights > n, "stuck after a battle") then error("stuck") end
	end
end

---------------------------------------------------------------- Shopping
function Life.buy(self, item, price, picks)
	local d = Life.copy(self:save())
	self:ask("buy", item, picks)
	local now = self:save()
	self:same(d.essence - now.essence, price, item .. " cost")
	self:check(self:shared("economy/Economy").owns(now, item), item .. " is not owned")
	self:sound("after buying " .. item)
end
function Life.refused(self, item, picks)
	local d = Life.copy(self:save())
	self:direct("buy", item, picks)
	local x = Life.diff(d, self:save())
	self:check(x == nil, item .. " should have been refused: " .. tostring(x))
end
-- Essence bought with Robux, through the game's own receipt.
function Life.pack(self, amount)
	local d = self:save()
	self.net:data(self.who).change(self.who.p, function(s) self:shared("economy/Economy").give(s, "essence:" .. amount) end)
	return d
end

---------------------------------------------------------------- Story
function Life.gone(self, id) -- a chapter that must not open
	local at = self.who.at
	self:check(self:direct("chapter", id) == false, id .. " should not open yet")
	self:same(self.who.at, at, id .. " took the player away")
end
-- Plays one chapter to its end. o: from = "result" goes on from the last result; refund, claim = { skill, skill }
function Life.chapter(self, id, o)
	o = o or {}
	local net, who = self.net, self.who
	local d = Life.copy(self:save())
	if not self:travel("story", function() self:same(self:ask("chapter", id), true, id .. " refused") end) then return end
	local place = who.at
	if not self:check(net:till(40, function() return place.stage ~= nil end), id .. " never began") then return end
	net:run(1.5)
	who.last.Story = who.last.Story or {}
	who.last.Story["end"] = nil
	place.stage.n = #place.stage.chapter.steps
	place.stage:advance()
	if not self:check(net:till(5, function() return who.last.Story["end"] ~= nil end), id .. ": no result") then return end
	net:run(0.5)
	local e, now = who.last.Story["end"], self:save()
	local temple, n = string.match(id, "^(%a+)(%d)$")
	if not table.find(Life.ELEMENTS, temple or "") then temple = nil end
	local own, again = temple == d.start, d.story.done[id] ~= nil
	local want = if again then 50 elseif own then 0 elseif id == "Prologue" then 150 elseif id == "Finale2" then 2000 elseif temple and n == "9" then 1500 elseif MIDBOSS[id] then 600 else 300
	local quests = questsPaid(now) - questsPaid(d)
	self:same(now.essence - d.essence, want + (o.refund or 0) + 150 * quests, id .. " paid (" .. quests .. " quests)")
	self:same(e.won, true, id .. ": won")
	self:same(e.paid and e.paid.essence, now.essence - d.essence, id .. ": pay shown")
	self:same(now.story.done[id], (d.story.done[id] or 0) + 1, id .. ": cleared")
	self:same(now.fights, d.fights, id .. ": a chapter is not a battle")
	self:same(now.story.checkpoint, nil, id .. ": checkpoint left behind")
	if temple and n == "9" and not own and not again then
		self:check(table.find(now.elements, temple) ~= nil, id .. " gave no element")
		self:check(now.ults[Life.ULTS[temple][3]] == true, id .. " gave no Guardian ultimate")
		self:same(now.slots, 2, id .. ": sets")
		self:same(now.story.temples[#now.story.temples], temple, id .. ": temple finished")
		self:same(e.element, if table.find(d.elements, temple) then nil else temple, id .. ": element shown")
	else self:same(#now.elements, #d.elements, id .. ": elements") end
	self:sound("after " .. id)
	return e
end
-- Nine chapters in a row, going on from each result; every third time home and back in.
function Life.temple(self, e, o)
	o = o or {}
	for i = 1, 9 do
		local r = self:chapter(e .. i, { refund = if i == 9 then o.refund else nil })
		if not r then error("stuck in " .. e .. i) end
		if i < 9 then self:same(r.next, e .. (i + 1), e .. i .. ": next chapter offered") end
		if i % 3 == 0 and i < 9 then self:home() end
	end
end
-- One Guardian Fight from the lobby to its result.
function Life.guardian(self, id, level, won, want)
	local net, who = self.net, self.who
	local d = Life.copy(self:save())
	local key = id .. ":" .. level
	if not self:travel("story", function() self:same(self:ask("guardian", id, level), true, key .. " refused") end) then return end
	local place = who.at
	if not self:check(net:till(40, function() return place.guardian ~= nil end), key .. " never began") then return end
	net:run(2)
	who.last.Story = who.last.Story or {}
	who.last.Story["end"] = nil
	local g = place.guardian
	if won then g.boss.f.hp, g.boss.f.state = 0, "dead"
	else net:till(200, function() for i in g.run.team do local f = g.fight.fighters[i]; if f.state ~= "dead" then f.hp, f.state = 0, "dead"; g.run:knocked(i) end end; return g.run.result ~= nil end) end
	if not self:check(net:till(20, function() return who.last.Story["end"] ~= nil end), key .. ": no result") then return end
	net:run(1)
	local e, now = who.last.Story["end"], self:save()
	local quests = questsPaid(now) - questsPaid(d)
	self:same(e.won, won, key .. ": won")
	self:same(now.essence - d.essence, want + 150 * quests, key .. " paid (" .. quests .. " quests)")
	self:same(now.fights, d.fights, key .. ": not a battle")
	local a, z = (d.record["guardian:" .. key] or {}), now.record["guardian:" .. key] or {}
	self:same((z.played or 0) - (a.played or 0), 1, key .. ": in the profile")
	self:sound("after " .. key)
	self:home()
end
function Life.done(self)
	print(string.format("%s: %d checks, %d failed, %.0f minutes of play, %d servers", self.who.name, self.checks, #self.failed, self.net.t / 60, self.net.opened))
	return #self.failed == 0
end
return Life
