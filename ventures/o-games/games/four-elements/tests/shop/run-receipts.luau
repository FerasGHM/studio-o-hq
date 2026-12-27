--!strict
-- Real money: the real server code in a pretend Roblox (world.luau), with crashes, failing saves,
-- receipts sent twice and players hopping between servers. Every purchase must arrive exactly once.
local C = require("../lib/check")
local World = require("./world")
local OLD = { essence500 = 102, boost = 106, emotes5 = 107, vip = 101 } -- numbers given below, in Shop's order

local function world(seed: number): any
	local w = World.new(seed)
	function w.tune(load: (string) -> any)
		for n, o in load("src/shared/content/Shop") do o.product = 100 + n end
		local looks = load("src/shared/content/Looks")
		for n, l in looks.List do l.product, l.ready = 5000 + n, true end
		looks.LIMITED_UNTIL, looks.GROUP = 1900000000, 77
		w.looks = looks
	end
	return w
end
local function count(list: { any }, v: any): number local n = 0; for _, x in list do if x == v then n += 1 end end return n end
local function play(w: any, server: any, id: number): any
	local p = server.join(id)
	w.run(2)
	local Data = server.load("src/server/common/Data")
	while not Data.get(p) do server.ask(p, "choose", "Fire") end
	server.start(function() Data.save(p) end)
	w.run(1)
	return p
end

do -- the ordinary case
	local w = world(1)
	local a = w.server(1)
	local p = play(w, a, 1)
	local buy = w.buy(a, 1, OLD.essence500, 49)
	w.run(5)
	C.that("a purchase arrives and is settled", buy.done and w.saved(1).essence == 500, w.saved(1).essence)
	C.that("the player is told once", (function() local n = 0; for _, m in a.sent do if m[2] == "granted" then n += 1 end end return n == 1 end)())
	local product = w.looks.ById.Embers.product
	C.that("the server opens the prompt", a.ask(p, "order", "Embers").ok and a.prompts[1][2] == product)
	w.buy(a, 1, product, 99); w.run(5)
	C.that("no prompt for something owned", a.ask(p, "order", "Embers").why == "owned" and #a.prompts == 1)
	local five = { "Bow", "Flex", "Spin", "Meditate", "TeaBreak" }
	C.that("the emote pack asks for five first", a.ask(p, "order", "emotes5").why == "picks" and a.ask(p, "order", "emotes5", five).ok)
	w.buy(a, 1, OLD.emotes5, 199); w.run(5)
	C.that("and delivers those five", w.saved(1).looks.owned.TeaBreak and w.saved(1).looks.owed == 0)
	local function heard(): number local n = 0; for _, m in a.told do if m[1] == "emote" then n += 1 end end return n end
	C.that("everyone hears of an emote that is owned", a.ask(p, "emote", "Flex") == true and heard() == 1)
	C.that("not of one that is not, nor of another kind of look", a.ask(p, "emote", "ShadowBox") == false and a.ask(p, "emote", "Embers") == false and heard() == 1)
	C.that("no errors", #w.errors == 0, w.errors[1])
end

do -- bought outside the game before ever playing
	local w = world(2)
	local a = w.server(1)
	local buy = w.buy(nil, 1, OLD.essence500, 49)
	local p = a.join(1)
	w.run(60)
	local early = buy.done
	a.ask(p, "choose", "Water"); w.run(5)
	C.that("a purchase waits for a new player's first choice", not early and buy.done and w.saved(1).essence == 500)
end

do -- the save cannot be loaded: nothing may be sold, nothing may be lost
	local w = world(3)
	w.failSave = 1
	local a = w.server(1)
	local p = a.join(1)
	local buy = w.buy(a, 1, OLD.essence500, 49)
	w.run(80)
	C.that("without a save no prompt opens", a.ask(p, "order", "essence500").why == "unsaved" and #a.prompts == 0)
	w.run(20)
	C.that("and a purchase stays open", not buy.done)
	a.leave(p)
	w.failSave = 0
	local b = w.server(1)
	play(w, b, 1); w.run(5)
	C.that("then arrives on the next visit", buy.done and w.saved(1).essence == 500)
end

do -- the server dies right after giving, before saving
	local w = world(4)
	local a = w.server(1)
	play(w, a, 1); w.run(10)
	local buy = w.buy(a, 1, OLD.boost, 59)
	a.crash()
	w.run(1)
	local lost = w.saved(1).boost
	local b = w.server(2)
	b.join(1); w.run(90)
	C.that("a crash before saving: delivered by the next server", lost == 0 and buy.done and w.saved(1).boost == 3600, w.saved(1).boost)
end

do -- the save is written, but Roblox never hears "granted"
	local w = world(5)
	w.loseAnswer = 1
	local a = w.server(1)
	local p = play(w, a, 1)
	local buy = w.buy(a, 1, OLD.essence500, 49)
	w.run(5)
	a.leave(p); w.run(3)
	w.loseAnswer = 0
	local b = w.server(2)
	b.join(1); w.run(10)
	C.that("a lost answer: not delivered twice", buy.done and w.saved(1).essence == 500, w.saved(1).essence)
end

do -- VIP
	local w = world(6)
	local a = w.server(1)
	local p = play(w, a, 1)
	C.that("VIP prompts the pass", a.ask(p, "order", "vip").ok and a.prompts[1][2] == OLD.vip)
	w.passes[1] = OLD.vip
	for _, fn in a.market.PromptGamePassPurchaseFinished.list do a.start(function() fn(p, OLD.vip, true) end) end
	w.run(2)
	C.that("VIP works at once", a.ask(p, "wear", "trail", "GoldKoi").data.looks.worn.trail == "GoldKoi")
	a.leave(p); w.run(5)
	w.passDown = true
	local b = w.server(2)
	local q = b.join(1); w.run(40)
	C.that("and stays when Roblox does not answer", w.saved(1).passes.vip == true)
	b.leave(q); w.run(5)
	w.passDown, w.passes[1] = false, nil
	local c = w.server(1)
	c.join(1); w.run(10)
	C.that("and ends when the pass does", c.ask(c.players[1], "wear", "trail", "GoldKoi").data.passes.vip == nil)
	w.groups[1] = 77
	C.that("the group reward", c.ask(c.players[1], "group").data.essence == 500 and c.ask(c.players[1], "group").data.essence == 500)
	C.that("no errors", #w.errors == 0, w.errors[1])
end

do -- purchase numbers
	local w = world(7)
	w.failAfter = 0.3
	local product
	local list = {}
	for s = 1, 4 do
		local a = w.server(1)
		product = w.looks.ById.SunriseFlame.product
		for i = 1, 10 do table.insert(list, { a, (s - 1) * 10 + i }) end
	end
	for _, x in list do play(w, x[1], x[2]); w.buy(x[1], x[2], product, 399) end
	w.run(120)
	for _, s in w.servers do for _, p in table.clone(s.players) do s.leave(p) end end
	w.run(60)
	local seen, bad = {}, 0
	for i = 1, 40 do
		local n = w.saved(i).looks.numbers.SunriseFlame
		if not n or seen[n] or n < 1 or n > 40 then bad += 1 else seen[n] = true end
	end
	C.that("40 buyers on 4 servers get the numbers 1 to 40, one each", bad == 0, bad)
end

-- Everything at once: 6 players hop between servers that crash, while a third of all saves fail.
do
	local PACK = { [102] = 500, [103] = 1200, [104] = 3000, [105] = 7000 }
	local wrong, open, total, crashes, errors = 0, 0, 0, 0, {}
	for seed = 1, 60 do
		local w = world(seed * 7919)
		local servers = { w.server(1), w.server(2), w.server(3) }
		local where: { [number]: any } = {}
		local function join(id: number)
			local s = servers[math.floor(w.roll() * 3) + 1]
			where[id] = { s, s.join(id) }
		end
		for id = 1, 6 do join(id) end
		w.run(3)
		for id = 1, 6 do where[id][1].ask(where[id][2], "choose", "Earth"); where[id][1].start(function() where[id][1].load("src/server/common/Data").save(where[id][2]) end) end
		w.run(20)
		w.failSave, w.failAfter, w.loseAnswer = 0.2, 0.15, 0.2
		for _ = 1, 40 do
			local id = math.floor(w.roll() * 6) + 1
			local r = w.roll()
			if r < 0.5 then
				local product = 102 + math.floor(w.roll() * 5)
				w.buy(where[id][1], id, product, 49)
				total += 1
			elseif r < 0.8 then
				if not where[id][1].dead then where[id][1].leave(where[id][2]) end
				join(id) -- at once, so two servers want the same save
			elseif r < 0.88 then
				local k = math.floor(w.roll() * 3) + 1
				servers[k].crash()
				crashes += 1
				servers[k] = w.server(k)
				for other = 1, 6 do if where[other][1].dead then join(other) end end
			end
			w.run(w.roll() * 12)
		end
		-- Things calm down; everyone visits twice more
		w.failSave, w.failAfter, w.loseAnswer = 0, 0, 0
		for _ = 1, 2 do
			w.run(150)
			for id = 1, 6 do where[id][1].leave(where[id][2]); w.run(5); join(id) end
			w.run(150)
		end
		for id = 1, 6 do where[id][1].leave(where[id][2]) end
		w.run(60)
		for id = 1, 6 do
			local essence, boost = 0, 0
			local saved = w.saved(id)
			for _, b in w.purchases do
				if b.user ~= id then continue end
				if not b.done then open += 1 end
				if count(saved and saved.receipts or {}, b.id) ~= 1 then wrong += 1 end
				if b.product == 106 then boost += 3600 else essence += PACK[b.product] end
			end
			if not saved or saved.essence ~= essence or saved.boost ~= boost then wrong += 1; if wrong < 4 then print(seed, id, saved and saved.essence, essence, saved and saved.boost, boost) end end
		end
		for _, e in w.errors do table.insert(errors, e) end
	end
	C.that("every purchase arrives exactly once through crashes, failed saves and repeats", wrong == 0, total .. " purchases, " .. crashes .. " crashes, " .. wrong .. " wrong")
	C.that("and none stays open", open == 0, open)
	C.that("no errors", #errors == 0, errors[1])
end
C.done()
