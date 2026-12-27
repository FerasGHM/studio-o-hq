--!nocheck
-- The parts of a match that can be checked by themselves: scoring, pay lines, targets, the packed
-- snapshot, the arenas and the Trainees.
local C = require("../lib/check")
local World = require("./roblox")
local w = World.new({ seed = 2 })
local S, L = w.server.load, w.client.load
local that = C.that

-- Two teams
local Score = S("server/match/Score")
local function f(team, hp, state) return { team = team, hp = hp, maxHp = 120, state = state or "idle" } end
that("time-out: the larger share of health wins", Score.timeout({ f(1, 60), f(2, 59) }) == 1 and Score.timeout({ f(1, 60), f(1, 0, "dead"), f(2, 40), f(2, 40) }) == 2)
that("time-out: equal health is a draw", Score.timeout({ f(1, 60), f(2, 60) }) == 0)
do
	local wins = { 0, 0 }
	that("one round does not decide", Score.round(wins, 1, 2, { 0, 0 }) == nil and wins[1] == 1)
	that("two do", Score.round(wins, 1, 2, { 0, 0 }) == 1)
	wins = { 0, 0 }
	Score.round(wins, 0, 2, { 0, 0 })
	that("two drawn rounds: more damage wins", Score.round(wins, 0, 2, { 90, 120 }) == 2)
	wins = { 1, 1 }
	that("all equal is a draw", Score.round(wins, 0, 2, { 9, 9 }) == 0)
end
-- Brawl's points: plan/modes.md: KO 2, assist 1, ending a streak of 3 or more +2
do
	local Modes = S("shared/content/Modes")
	local b = Score.board(Modes.Brawl)
	for i = 1, 4 do b:join(i, "F" .. i) end
	b:hit(2, 3, 5); b:hit(2, 4, 0.5); b:hit(2, 1, 9)
	b:ko(2, 1, 12)
	that("a KO is 2 points and a recent helper gets 1", b.rows[1].points == 2 and b.rows[3].points == 1)
	that("a hit from long ago is no assist", b.rows[4].points == 0)
	b:ko(3, 1, 20); b:ko(4, 1, 30)
	b:ko(1, 2, 40)
	that("ending a streak of three gives 2 more", b.rows[2].points == 4 and b.rows[1].streak == 0)
	that("the ranking is by points", b:ranking()[1].id == 1 and b:ranking()[2].id == 2)
	b:ko(3, 3, 50)
	that("nobody is paid for falling by themselves", b.rows[3].points == 1 and b.rows[3].deaths == 2)
	b:leave(1)
	that("who leaves is off the board", #b:ranking() == 3)
end
-- What a match adds up to
do
	local T = S("server/match/Tally")
	local t = T.new()
	t:hit("me", 10); t:hit("me", 50); t:hit("me", 130)
	t:close("me", { stats = { damage = 30, maxCombo = 4 }, landedBy = { Fire = 2 }, setsHit = { [1] = true } }, 60)
	t:close("me", { stats = { damage = 20, maxCombo = 3 }, landedBy = { Fire = 1, Air = 1 }, setsHit = { [2] = true } }, 40)
	local l = t:of("me")
	that("rounds add up, the best combo stays", l.stats.damage == 50 and l.stats.maxCombo == 4 and l.landed.Fire == 3 and T.count(l.sets) == 2 and l.seconds == 100)
	that("only minutes with a hit count", T.count(l.minutes) == 2)
end
-- Who you face
do
	local T = L("client/common/Target")
	local near, far, behind = { id = 1, x = 8, z = 0, down = false }, { id = 2, x = 11, z = 0, down = false }, { id = 3, x = -5, z = 0, down = false }
	that("the enemy ahead, not the closer one behind", T.pick({ near, behind }, 0, 0, 1, 0, nil) == 1)
	that("it does not jump to one that is only a little closer", T.pick({ near, far }, 0, 0, 1, 0, 2) == 2)
	near.x = 3
	that("a clearly closer one is taken", T.pick({ near, far }, 0, 0, 1, 0, 2, nil, 5) == 1)
	that("but not right after a change", T.pick({ near, far }, 0, 0, 1, 0, 2, nil, 0.3) == 2)
	near.x = 8
	that("a locked one stays", T.pick({ near, far, behind }, 0, 0, 1, 0, nil, 3) == 3)
	near.down = true
	that("fallen ones are passed over", T.pick({ near, far }, 0, 0, 1, 0, 1) == 2)
	that("the lock key goes round everybody", T.next({ far, behind }, 0, 0, 2) == 3 and T.next({ far, behind }, 0, 0, 3) == 2)
end
-- The packed snapshot says what the fight says
local Skills = S("shared/content/Skills")
local ULT = Skills.UltById
do
	local Snap, Fight, Arena, Moves = S("shared/body/Snap"), S("shared/rules/Fight"), S("shared/rules/Arena"), S("shared/rules/Moves")
	local fs = require("@lune/fs")
	local missing = {}
	local code = fs.readFile("src/shared/rules/Fight.luau")
	for _, pattern in { 'setState%([%w_%.]+, "(%a+)"%)', 'state = "(%a+)"' } do for s in string.gmatch(code, pattern) do if not table.find(Snap.STATES, s) then table.insert(missing, s) end end end
	that("every state of the rules can be sent", #missing == 0, table.concat(missing, " "))
	local fight = Fight.new(Arena.new(30, 30), function() return 0.5 end)
	local kit = { sets = { { skills = { "EmberRush", "FlareBurst" }, ult = "Inferno", lead = "Fire" }, { skills = { "TideWhip", "EmberRush" }, ult = "GreatWave", lead = "Water" } } }
	for i = 1, 12 do fight:add(i, kit) end
	local me = fight.fighters[3]
	me.hp, me.energy, me.state, me.element, me.set, me.comboHits, me.escapeCd, me.cds.TideWhip = 33.5, 41, "stun", "Water", 2, 7, 3.21, 4.4
	local b = Snap.pack(fight, 3, { clock = 71.3, safe = { [5] = true } })
	local s, clock = Snap.open(b, kit.sets)
	local x = s[3]
	that("packed and opened again", x.hp == 33.5 and x.energy == 41 and x.state == "stun" and x.element == "Water" and x.set == 2 and x.combo == 7 and math.abs(x.escape - 3.21) < 0.02 and math.abs(x.cds.TideWhip - 4.4) < 0.06 and math.abs(clock - 71.3) < 0.11)
	that("only your own cooldowns are in it", s[4].cds == nil and s[5].safe and not s[4].safe)
	that("twelve fighters fit easily", buffer.len(b) < 250, buffer.len(b))
	local most, which = 0, ""
	for id, m in Moves.ById do if (m.cooldown or 0) > most then most, which = m.cooldown, id end end
	me.cds.TideWhip = most
	local far = Snap.open(Snap.pack(fight, 3, {}), kit.sets)[3].cds.TideWhip
	that("the longest cooldown fits", most > 0 and math.abs(far - most) < 0.06, which .. " " .. most)
end
-- The arenas: plan/modes.md says what each is made of
do
	local Arenas = S("shared/content/Arenas")
	local Sceneries = L("client/match/Sceneries")
	local KNOWN = { Grass = true, Stone = true, Sand = true, Wood = true, Pool = true }
	local share = {}
	for _, a in Arenas do
		local n, unequal, bad = {}, 0, 0
		for x = 1, a.grid do
			for z = 1, a.grid do
				local base = a.ground(x, z)
				if not KNOWN[base] then bad += 1 end
				n[base] = (n[base] or 0) + 1
				if a.ground(a.grid + 1 - x, a.grid + 1 - z) ~= base then unequal += 1 end
			end
		end
		for k, v in n do n[k] = v / a.grid ^ 2 end
		share[a.id] = n
		that(a.id .. " is made of known ground", bad == 0)
		if a.id ~= "PlazaRing" then that(a.id .. " has its scenery", Sceneries[a.id] ~= nil) end
		if a.id ~= "PlazaRing" and a.id ~= "TheCrossing" then that(a.id .. " is the same from both sides", unequal == 0, unequal) end
	end
	local e, t, q, s = share.EmberholdTerrace, share.TidewatchPools, share.StonereachQuarry, share.SkyhavenGarden
	that("Emberhold burns: mostly grass and wood", (e.Grass or 0) + (e.Wood or 0) > 0.6 and e.Pool > 0, string.format("%.2f", (e.Grass or 0) + (e.Wood or 0)))
	that("Tidewatch is pools and sand", t.Pool > 0.12 and t.Sand > 0.35, string.format("%.2f %.2f", t.Pool, t.Sand))
	that("nothing burns in Stonereach", (q.Grass or 0) + (q.Wood or 0) < 0.05, string.format("%.2f", q.Grass or 0))
	that("Skyhaven is a lawn", s.Grass > 0.35, string.format("%.2f", s.Grass))
	-- A fire set in one tuft of Stonereach goes out by itself; one in Emberhold spreads.
	local Arena = S("shared/rules/Arena")
	local function burn(id)
		local a
		for _, x in Arenas do if x.id == id then a = x end end
		local arena = Arena.new(a.grid, a.grid, a.ground)
		local lawn = {}
		for i, c in arena.cells do if c.base == "Grass" then table.insert(lawn, i) end end
		local x, z = arena:centre(lawn[math.ceil(#lawn / 3)])
		arena:apply("Fire", x, z, 6, 1, 1, 0)
		local seen, dice = {}, require("./players").dice(4)
		for _ = 1, 60 * 15 do arena:step(1 / 60, dice); for i, c in arena.cells do if c.fire > 0 then seen[i] = true end end end
		local n = 0
		for _ in seen do n += 1 end
		return n
	end
	local hot, cold = burn("EmberholdTerrace"), burn("StonereachQuarry")
	that("fire spreads in Emberhold and not in Stonereach", hot > cold * 3 and cold < 14, hot .. " against " .. cold .. " cells")
end
-- The Trainees bring a set a player could have too
do
	local Bots = S("server/match/Bots")
	local rng = w.server.env.Random.new(9)
	local wrong = {}
	for level = 1, 8 do
		for count = 1, 2 do
			for _ = 1, 40 do
				local kit = Bots.kit(level, count, rng)
				if #kit.sets ~= count then table.insert(wrong, "sets") end
				for _, s in kit.sets do
					local jobs, lead = {}, false
					if #s.skills ~= 3 and level > 2 or #s.skills < 2 then table.insert(wrong, "level " .. level .. ": " .. #s.skills .. " skills") end
					for _, id in s.skills do
						local x = Skills.ById[id]
						if jobs[x.job] then table.insert(wrong, "twice " .. x.job) end
						jobs[x.job] = true
						if x.element == s.lead then lead = true end
					end
					if not lead then table.insert(wrong, "no skill of the lead element") end
					if ULT[s.ult].element ~= s.lead then table.insert(wrong, "ultimate") end
				end
			end
		end
	end
	that("every Trainee's set is allowed", #wrong == 0, wrong[1])
	local taken, twice = {}, 0
	for _ = 1, 12 do local n = #taken; local name = Bots.name(taken, rng) end
	local n = 0
	for _ in taken do n += 1 end
	that("twelve Trainees have twelve names", n == 12, n)
end
-- Every skill and ultimate has a picture on its button
do
	local Icon = L("client/common/Icon")
	local none = {}
	local all = table.clone(ULT)
	for _, x in Skills.List do all[x.id] = x end
	for id in all do
		local g = w.make("Frame")
		Icon.draw(g, id, w.roblox.Color3.new(1, 1, 1), 24, 1)
		if #g:GetDescendants() < 3 then table.insert(none, id) end
	end
	that("every skill and ultimate has its picture", #none == 0, table.concat(none, " "))
end
that("no errors", #w.errors == 0, w.errors[1])
C.done()
