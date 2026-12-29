--!nocheck
-- Live settings, input checks, requests and measurement, on the real server files.
local C = require("../lib/check")
local Fake = require("./fake")
local function near(a, b) return math.abs(a - b) < 1e-6 end
local function server(opts)
	local g = Fake.new(opts)
	g.Config, g.Guard, g.Actions, g.Analytics, g.Data = g.load("src/server/common/Config"), g.load("src/server/common/Guard"), g.load("src/server/common/Actions"), g.load("src/server/common/Analytics"), g.load("src/server/common/Data")
	g.Flags, g.Pay, g.Skills = g.load("src/shared/content/Flags"), g.load("src/shared/content/Pay"), g.load("src/shared/content/Skills")
	return g
end

---------------------------------------------------------------- What a live setting may be
do
	local g = server()
	local F = g.Flags
	local modes, numbers, bad = F.check({ brawl = false }, { ["Pay.win"] = 180, ["Prices.elements.2"] = 7000, ["Skills.Quake.damage"] = 16, ["Skills.Strikes.Fire.1"] = 5, ["Modes.duel.seconds"] = 90, ["Modes.Queue.botsAfter"] = 15, ["FightRules.ESCAPE_CD"] = 14, ["Scaling.Legend.player.3"] = 0.7 })
	C.that("every kind of number can be changed", #bad == 0, table.concat(bad, "; "))
	F.apply(modes, numbers)
	C.that("a change lands in the table the game reads", g.Pay.win == 180 and g.load("src/shared/content/Prices").elements[2] == 7000 and g.Skills.ById.Quake.set.damage == 16 and g.load("src/shared/content/Modes").ById.duel.seconds == 90 and g.load("src/shared/content/Guardians/Scaling").Legend.player[3] == 0.7 and not g.Config.on("brawl") and g.Config.on("duel"))
	local Moves = g.load("src/shared/rules/Moves")
	if Moves.refresh then C.that("the moves in a fight follow", Moves.ById.Quake.damage == 16, Moves.ById.Quake.damage) end -- arrives with stream 1
	F.apply(F.check(nil, { ["Pay.win"] = 220 }))
	C.that("a number taken off the list goes back to the released one", g.Pay.win == 220 and g.Skills.ById.Quake.set.damage == 17 and g.Config.on("brawl"))
	F.apply(F.check(nil, { ["Pay.win"] = 800 }))
	F.apply(F.check(nil, { ["Pay.win"] = 801 }))
	C.that("limits are measured from the release, not from the last change", g.Pay.win == 200, g.Pay.win)
	local junk = { ["Pay.win"] = 20000, ["Pay.loss"] = 0, ["Pay.nothing"] = 1, ["Pay"] = 1, ["Pay.story"] = 1, ["Nope.x"] = 1, ["Pay.quest"] = 150.5, ["Pay.pcSame"] = 1.5, ["Modes.duel.size"] = 2, ["Skills.Nope.damage"] = 4, ["Skills.Quake.startup"] = 0.2, ["FightRules.TELEGRAPH"] = 0.2, ["Skills.Deflect.damage"] = 5, ["Pay.vip"] = 0 / 0, ["Pay.group"] = "500", ["Pay.__index"] = 3, [7] = 1 }
	local n = 0
	for _ in junk do n += 1 end
	local _, good, why = F.check({ nope = true, duel = "off" }, junk)
	C.that("typing mistakes are refused, each with a reason", next(good) == nil and #why == n + 2, #why .. " of " .. n + 2)
	C.that("a heavy attack cannot be made too quick to read, however it is written", #select(3, F.check(nil, { ["Skills.CinderKick.damage"] = 5, ["Skills.Undertow.startup"] = 0.34 })) == 1)
	local Health = g.load("src/shared/content/Guardians/Health")
	local usual = Health.EmberFox.Legend[3]
	F.apply(F.check(nil, { ["GuardianHealth.EmberFox.Legend.3"] = usual + 70 }))
	local live = Health.EmberFox.Legend[3]
	F.apply(F.check(nil, {}))
	C.that("a Guardian's health can be changed and put back", live == usual + 70 and Health.EmberFox.Legend[3] == usual)
	local _, _, half = F.check(nil, { ["Scaling.Legend.revives.2"] = 2.5, ["GuardianHealth.EmberFox.Legend.3"] = usual + 0.5 })
	C.that("revives and health stay whole", #half == 2)
	local Scaling = g.load("src/shared/content/Guardians/Scaling")
	local _, same = F.check(nil, { ["Scaling.Challenger.player.2"] = 0.8, ["Scaling.Champion.player.2"] = 0.9 })
	C.that("two paths to one number cannot fight each other", Scaling.Challenger.player ~= Scaling.Champion.player or same["Scaling.Challenger.player.2"] == nil or same["Scaling.Champion.player.2"] == nil)
	local _, _, odd = F.check("x", 5)
	C.that("a config of the wrong kind is survived", #odd == 2)
	local calls = 0
	F.onChange(function() error("broken listener") end)
	F.onChange(function() calls += 1 end)
	F.apply(F.check(nil, { ["Pay.win"] = 150 }))
	C.that("code that builds from the tables is told, even after a broken listener", calls == 1)
end

---------------------------------------------------------------- Reaching a running server
do
	local g = server()
	local fighting = {}
	g.config = { numbers = { ["Pay.win"] = 210 } }
	g.Config.start(function(p) return fighting[p] == true end)
	g.run(1)
	C.that("a new server starts with the live settings", g.Pay.win == 210)
	local p = g.join(1)
	fighting[p] = true
	g.config = { modes = { brawl = false }, numbers = { ["Pay.win"] = 180, ["Skills.Quake.damage"] = 16 } }
	local from = g.now
	while g.Pay.win ~= 180 and g.now - from < 120 do g.run(0.5) end
	C.that("a change reaches a running server within 60 s", g.now - from <= 61 and not g.Config.on("brawl"), string.format("%.0f s, by asking once a minute", g.now - from))
	g.run(70)
	C.that("fight numbers wait while someone is fighting", g.Skills.ById.Quake.set.damage == 17)
	fighting[p] = nil
	g.run(1.5)
	C.that("and change as soon as the fight is over", g.Skills.ById.Quake.set.damage == 16)
	local live = g.service("HttpService"):JSONDecode(g.service("ReplicatedStorage"):GetAttribute("Live"))
	C.that("the players' devices are given the same numbers", live.numbers["Pay.win"] == 180 and live.numbers["Skills.Quake.damage"] == 16 and live.modes.brawl == false)
	fighting[p] = true
	g.config = { numbers = { ["Skills.Quake.damage"] = 15 } }
	g.snapshot.UpdateAvailable:fire()
	g.run(0.1)
	C.that("Roblox's own signal is followed at once", g.Pay.win == 200 and g.Skills.ById.Quake.set.damage == 16)
	g.Config.settle()
	C.that("Brawl can settle between rounds", g.Skills.ById.Quake.set.damage == 15)
	g.configDown = true
	g.run(130)
	C.that("a config outage keeps the last known settings", g.Skills.ById.Quake.set.damage == 15)

	local h = server()
	h.configDown = true
	h.config = { numbers = { ["Pay.win"] = 210 } }
	h.Config.start()
	h.run(90)
	local before = h.Pay.win
	h.configDown = false
	h.run(61)
	C.that("a server born during an outage plays on released numbers, then catches up", before == 200 and h.Pay.win == 210)
	h.config = { numbers = { ["Pay.win"] = 99999, ["Pay.loss"] = 50 } }
	h.run(200)
	local said = 0
	for _, w in h.warnings do if string.find(w, "refused") then said += 1 end end
	C.that("one bad number does not block the good ones, and is reported once", h.Pay.win == 200 and h.Pay.loss == 50 and said == 1)
end

---------------------------------------------------------------- What devices send
do
	local g = server()
	local got = 0
	g.Guard.on("Press", function() got += 1 end)
	g.Guard.on("Steer", function() got += 1 end)
	local p = g.join(1)
	g.fire(p, "Press", "strike", true)
	g.fire(p, "Press", "strike", {})
	g.fire(p, "Press", nil)
	g.fire(p, "Steer", 0 / 0, 0, 0, 0)
	g.fire(p, "Steer", 1e9, 0, 0, 0)
	g.fire(p, "Steer", 0, 1, 0, 1)
	C.that("an impossible input is dropped and counted", got == 2 and g.Guard.dropped(p) == 4)
	got = 0
	g.run(1.1)
	for _ = 1, 70 do g.fire(p, "Press", "strike", true) end
	C.that("more than the allowed rate is dropped", got == 40, got)
	C.that("a few mistakes do not remove anyone", not p.props.kicked)
	local first = g.now
	while not p.props.kicked and g.now - first < 60 do g.fire(p, "Press", "strike", {}); g.run(0.1) end
	C.that("a device that keeps sending nonsense is removed", p.props.kicked ~= nil and p.props.kicked ~= "platform.removed", string.format("after %.1f s", g.now - first))
	got = 0
	g.fire(p, "Press", "strike", true)
	C.that("nothing is accepted from a player who has gone", got == 0)
	local q = g.join(2)
	first = g.now
	while not q.props.kicked and g.now - first < 60 do for _ = 1, 10 do g.fire(q, "Press", "strike", true) end; g.run(1 / 60) end
	C.that("a flood is removed", q.props.kicked ~= nil, string.format("after %.1f s", g.now - first))
	local r = g.join(3)
	for _ = 1, 300 do -- a connection that stalls 1.5 s in every 3 and then delivers everything at once
		for _ = 1, 24 do g.fire(r, "Press", "strike", true) end
		for _ = 1, 45 do g.fire(r, "Steer", 0, 1, 0, 1) end
		g.run(3, nil, 0.5)
	end
	C.that("15 minutes on a stalling connection removes nobody", not r.props.kicked and g.Guard.dropped(r) == 0)
	local s = g.join(4)
	for _ = 1, 600 do g.Guard.impossible(s, "cooldown") end
	C.that("pressing a skill that is cooling down is counted, never punished", not s.props.kicked and g.Guard.dropped(s) == 600)
	g.config = { modes = { removal = false } }
	g.Config.start()
	g.run(1)
	for _ = 1, 100 do g.fire(s, "Press", 1) end
	C.that("removal can be switched off live; bad input is still dropped", not s.props.kicked and g.Guard.dropped(s) == 700)
end

---------------------------------------------------------------- Requests
do
	local g = server()
	local calls = 0
	g.Actions.on("play", function() calls += 1; return true end)
	g.Actions.on("buy", function() calls += 1; return "bought" end)
	g.Actions.on("home", function() error("broken handler") end)
	g.Actions.start()
	local p = g.join(1)
	C.that("a request is answered", g.invoke(p, "play", "duel")() == true and calls == 1)
	C.that("a broken handler answers false and does not jam the player", g.invoke(p, "home")() == false and g.invoke(p, "play", "duel")() == true)
	C.that("unknown and malformed requests are refused", g.invoke(p, "nope")() == false and g.invoke(p, {})() == false and g.invoke(p, "play", "9v9")() == false)
	g.config = { modes = { brawl = false } }
	g.Config.start()
	g.run(1.1)
	calls = 0
	local refused, fine = g.invoke(p, "play", "brawl")(), g.invoke(p, "play", "duel")()
	C.that("a mode that is off cannot be entered, and the player is told", refused == false and fine == true and calls == 1 and g.sent.Toast.n == 1)
end

---------------------------------------------------------------- Measurement
-- What was sent, one line each.
local function lines(g)
	local out = {}
	for _, e in g.analytics do
		local a = e.args
		if e.call == "LogCustomEvent" then
			local f = {}
			for i = 1, 3 do if a[3] and a[3]["CustomField0" .. i] then table.insert(f, a[3]["CustomField0" .. i]) end end
			table.insert(out, a[1] .. "=" .. a[2] .. " " .. table.concat(f, "|"))
		elseif e.call == "LogEconomyEvent" then table.insert(out, a[1].Name .. " " .. a[3] .. " of " .. a[4] .. " " .. a[5] .. (if a[6] then " " .. a[6] else ""))
		else table.insert(out, a[1] .. " " .. a[3] .. " " .. a[4]) end
	end
	return out
end
local RESULT = { mode = "duel", source = "quick", won = true, left = false, seconds = 100, rivals = { 9 }, friend = false, kos = 0, hitMinutes = 0, stats = {}, landed = {}, setsLanded = 1, used = { "EmberRush", "FlareBurst", "Inferno" } }
do
	local g = server()
	g.config = { modes = { story = true } }
	g.load("src/server/common/Boot").start({})
	g.Analytics.start()
	for i = 1, 11 do g.join(100 + i) end -- company, so the first visit is not held back by the limit
	g.run(65)
	table.clear(g.analytics)
	local p = g.join(1)
	g.run(2)
	g.invoke(p, "choose", "Fire")
	g.run(0.5)
	g.Data.change(p, function(d) d.story.done.Prologue = 1; d.essence += 150 end)
	g.Data.change(p, function(d) g.load("src/shared/economy/Economy").buy(d, "skill:Backdraft", 1) end)
	g.Data.change(p, function(d) d.essence += 200; d.fights += 1; d.played.duel = { ["1"] = 1 } end)
	g.Analytics.match(p, g.Data.get(p), RESULT)
	g.Analytics.log(p, "essence_in", { source = "duel", line = "match.pay", essence = 200 })
	g.Analytics.log(p, "shop_buy", { item = "vip", robux = 399 })
	g.run(3)
	local all = "\n" .. table.concat(lines(g), "\n") .. "\n"
	local missing = {}
	for _, want in { "Chose an element 1 Joined", "Chose an element 2 Chose an element", "Finished the prologue 2 Finished the prologue", "Bought at the Altar 2 Bought at the Altar", "Played a public match 2 Played a public match", "Source 150 of 150 Story", "Sink 150 of 0 Shop skill:Backdraft", "Source 200 of 200 Match", "match=100 duel|won|1 sets, new", "pick=1 EmberRush|duel|new", "pick=1 Inferno|duel|new", "Shop 2 Bought" } do
		if not string.find(all, "\n" .. want .. "\n", 1, true) then table.insert(missing, want) end
	end
	C.that("Essence reported twice is counted once", select(2, string.gsub(all, "Source 200", "")) == 1)
	C.that("a first visit fills the funnel, Essence and balance tables", #missing == 0, if #missing > 0 then table.concat(missing, "; ") .. all else #g.analytics .. " calls")
	table.clear(g.analytics)
	g.leave(p)
	g.run(3)
	local back = g.join(1)
	g.run(3)
	g.Data.change(back, function(d) d.settings.music = false end)
	g.run(2)
	C.that("a returning player is not counted as new", #lines(g) == 0, table.concat(lines(g), "; "))
	C.that("the performance request is answered at most once a minute", g.invoke(back, "performance", "phone", 17, 40)() == true and g.invoke(back, "performance", "phone", 17, 40)() == false)
	g.run(1)
	C.that("frame time is kept by device, speed and connection", lines(g)[1] == "performance=40 phone|55+ fps|under 80 ms", lines(g)[1])
	for _ = 1, 9 do g.fire(back, "Press", 5) end
	g.invoke(back, "nope")
	table.clear(g.analytics)
	g.leave(back)
	g.run(1)
	all = table.concat(lines(g), "\n")
	C.that("dropped input is reported once per kind, not once per message", #g.analytics == 1 and string.find(all, "input_dropped=1 unknown|wrong", 1, true) ~= nil, all)
	C.that("nothing was complained about", #g.warnings == 0, table.concat(g.warnings, "; "))
end
do -- far more events than Roblox accepts
	local g = server()
	g.load("src/server/common/Boot").start({})
	g.Analytics.start()
	local ps = {}
	for i = 1, 12 do ps[i] = g.join(i) end
	g.run(2)
	local from, calls = g.now, g.calls["analytics call"] or 0
	for s = 1, 600 do
		for _, p in ps do g.Analytics.log(p, "performance", { device = "phone", slow = 1, usual = "x", ping = "x" }) end
		if s % 60 == 0 then g.Analytics.log(ps[1], "chapter_start", { chapter = "Fire1" }) end
		g.run(1, nil, 0.1)
	end
	local rate = (g.calls["analytics call"] - calls) / (g.now - from) * 60
	C.that("a full server stays inside its share of Roblox's limit", rate <= 20 * 12 * 1.1 and rate > 200, string.format("%.0f calls a minute of 240, asked for 720", rate))
	C.that("important events are never the ones let go", g.Analytics.sent.chapter_start == 10 and not g.Analytics.lost.chapter_start and g.Analytics.lost.performance > 1000)
	local warned = #g.warnings
	g.Analytics.log(ps[1], "chapter_start", { chaptr = "Fire1" })
	g.Analytics.log(ps[1], "queue_wait", { mode = "duel", seconds = 0 / 0 })
	C.that("a wrong field name or number is pointed out", #g.warnings == warned + 2)
	C.that("an unlisted event is an error", not pcall(g.Analytics.log, ps[1], "made_up"))
end
do -- every name in the contract has a meaning
	local g = server()
	local M, missing = g.load("src/server/common/Measure"), {}
	for _, n in g.load("src/shared/api/Events").ANALYTICS do if not M.Events[n] then table.insert(missing, n) end end
	C.that("every analytics name in the contract is defined", #missing == 0, table.concat(missing, " "))
end
C.done()
