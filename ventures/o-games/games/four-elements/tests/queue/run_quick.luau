--!strict
-- Quick Match between lobbies on different servers: finding, bots, newcomers, cancelling, Brawl, failures.
local C = require("../lib/check")
local World = require("./world")
local Open = require("../../src/server/common/Travel/Open")

local function leftovers(w: any): number
	local n = 0
	for name, map in w.maps do if string.match(name, "^queue:") then for _, v in map do if v.dies > w.t then n += 1 end end end end
	return n
end

do
	local w = World.new(1)
	local a, b = w:lobby(), w:lobby()
	local p, q, one = w:player({ sets = 2 }), w:player({ sets = 2 }), w:player({ sets = 1 })
	local all = { [p.UserId] = p, [q.UserId] = q, [one.UserId] = one }
	w:enter(p, a); w:enter(q, b); w:enter(one, b)
	w:run(1)
	w:play(p, "duel"); w:play(one, "duel"); w:run(4); w:play(q, "duel"); w:run(6)
	C.that("two lobbies: both arrive in one server", p.server ~= nil and p.server == q.server and #World.problems(w:ticketOf(p), all) == 0)
	C.that("the player with one set was not used", one.server == nil)
	C.that("the choice is remembered", p.mode == "duel")
	w:run(16)
	C.that("that player gets a Trainee with one set", one.server ~= nil and #World.problems(w:ticketOf(one), all) == 0)
	w:run(5)
	C.that("nothing is left in the shared queue", leftovers(w) == 0)
end
do -- Newcomers
	local w = World.new(2)
	local a = w:lobby()
	local new, old = w:player({ quick = 0, fights = 1 }), w:player()
	w:enter(new, a); w:enter(old, a); w:run(1)
	w:play(old, "duel"); w:play(new, "duel"); w:run(2)
	local t = w:ticketOf(new)
	C.that("the first Quick Matches: a gentle Trainee at once", t ~= nil and #t.seats == 2 and t.seats[2].botLevel == 1 and old.server == nil)
	local b = w:player({ quick = 2 })
	w:enter(b, a); w:run(1); w:play(b, "brawl"); w:run(2)
	t = w:ticketOf(b)
	C.that("also in Brawl, in a closed server", #t.seats == 6 and t.setCount == nil and t.seats[2].botLevel == 1)
end
do -- Pause, closed modes, no element yet
	local w = World.new(3)
	local a = w:lobby()
	local p, q = w:player(), w:player({ sets = 0 })
	p.pause = 200
	w:enter(p, a); w:enter(q, a); w:run(1)
	w:play(p, "duel"); w:play(q, "duel"); w:run(1)
	C.that("a player who keeps leaving has to wait", a.desk.spots[p] == nil and p.toasts[1] == "queue.paused")
	C.that("no search before the first element is chosen", a.desk.spots[q] == nil)
	p.pause = 0; w.closed = "duel"
	w:play(p, "duel"); w:run(1)
	C.that("a mode that is switched off refuses", a.desk.spots[p] == nil and p.toasts[2] == "queue.closed")
end
do -- Cancel at every moment: either cancelled for good, or in the match
	local bad, cancelled, played = 0, 0, 0
	for step = 0, 60 do
		local w = World.new(100 + step)
		local a, b = w:lobby(), w:lobby()
		local p, q = w:player(), w:player()
		w:enter(p, a); w:enter(q, b); w:run(1)
		w:play(p, "duel"); w:run(0.3); w:play(q, "duel")
		local answer = nil
		w:at(step * 0.1, function() if p.lobby then answer = p.lobby.desk:cancel(p) end end)
		w:run(30)
		if answer == true then cancelled += 1; if p.server or a.desk.spots[p] then bad += 1 end
		else played += 1; if not p.server or p.server ~= q.server then bad += 1 end end
		if not q.server then bad += 1 end
	end
	C.that("cancel, tried every 0.1 s: always either out or in", bad == 0 and cancelled > 5 and played > 5, cancelled .. " cancelled, " .. played .. " played")
end
do -- Changing the mode
	local w = World.new(5)
	local a = w:lobby()
	local p = w:player()
	w:enter(p, a); w:run(1); w:play(p, "duel"); w:run(5); w:play(p, "2v2"); w:run(24)
	C.that("another mode replaces the search", p.trips == 1 and w:ticketOf(p).mode == "2v2")
end
do -- Brawl fills the fullest server
	local w = World.new(6)
	local servers = {}
	-- What the match server does with Travel.open
	w.arrived = function(p, id)
		local t = w.tickets[id]
		if t.mode ~= "brawl" or not t.setCount then return end
		if not servers[id] then
			servers[id] = {}
			local store = w.lobbies[1].store
			w:at(8, function()
				while true do
					local here = {}
					for _, x in servers[id] do table.insert(here, x.UserId) end
					store.qupdate(Open.list(t.setCount), id, function(old) local line = Open.beat(old, here, w.t); return line, Open.taken(line, w.t) end, Open.KEEP)
					w:wait(10)
				end
			end)
		end
		table.insert(servers[id], p)
	end
	local lobbies = { w:lobby(), w:lobby(), w:lobby() }
	local slowest = 0
	for i = 1, 40 do
		local p = w:player({ sets = if i % 4 == 0 then 2 else 1 })
		w:enter(p, lobbies[i % 3 + 1]); w:run(1)
		local from = w.t
		w:play(p, "brawl")
		while not p.server and w.t - from < 30 do w:run(0.25) end
		slowest = math.max(slowest, w.t - from)
		w:run(2)
	end
	local count, over, mixed = 0, 0, 0
	for _, list in servers do
		count += 1
		if #list > 12 then over += 1 end
		for _, p in list do if p.sets ~= list[1].sets then mixed += 1 end end
	end
	C.that("Brawl: straight in, never more than 12, one set count per server", slowest <= 3 and over == 0 and mixed == 0, slowest .. " s")
	C.that("30 and 10 players need four servers", count == 4, count)
end
-- Trouble
local function crowd(seed: number, options: any, trouble: ((any, { any }) -> ())?): (number, number, number, { any }, any)
	local w = World.new(seed, options)
	local people, all = {}, {}
	for i = 1, 5 do w:lobby() end
	for i = 1, 24 do
		local p = w:player({ sets = i % 2 + 1, skill = 2 + (i % 5) * 0.6 })
		people[i], all[p.UserId] = p, p
		w:enter(p, w.lobbies[i % 5 + 1])
	end
	w:run(2)
	for i, p in people do w:at(i * 0.2, function() if not p.lobby then return end; p.from = w.t; p.lobby.desk:play(p, ({ "duel", "2v2", "3v3" })[i % 3 + 1]) end) end
	w.arrived = function(p) p.took = w.t - p.from end
	if trouble then trouble(w, people) end
	w:run(60)
	local slow, stuck, wrong = 0, 0, 0
	for _, p in people do
		if p.server then
			slow = math.max(slow, p.took)
			wrong += #World.problems(w:ticketOf(p), all)
			local seat = false
			for _, s in w:ticketOf(p).seats do if s.userId == p.UserId then seat = true end end
			if not seat or p.trips ~= 1 then wrong += 1 end
		elseif p.lobby then stuck += 1 end
	end
	return slow, stuck, wrong, people, w
end
do
	local slow, stuck, wrong = 0, 0, 0
	for seed = 1, 20 do local a, b, c = crowd(seed, {}); slow = math.max(slow, a); stuck += b; wrong += c end
	C.that("20 crowds in five lobbies: everyone plays within 25 s", slow <= 25 and stuck == 0 and wrong == 0, string.format("slowest %.1f s", slow))
	slow, stuck, wrong = 0, 0, 0
	for seed = 1, 20 do local a, b, c = crowd(seed, { fail = 0.1, slow = 2 }); slow = math.max(slow, a); stuck += b; wrong += c end
	C.that("one call in ten fails and all are slow: everyone still plays", stuck == 0 and wrong == 0 and slow <= 32, string.format("slowest %.1f s", slow))
	slow, stuck, wrong = 0, 0, 0
	for seed = 1, 20 do
		local a, b, c = crowd(seed, {}, function(w) w:at(3, function() w:crash(w.lobbies[1]) end); w:at(5, function() w:crash(w.lobbies[2]) end) end)
		slow = math.max(slow, a); stuck += b; wrong += c
	end
	C.that("two lobbies crash: the others are not held up", slow <= 25 and stuck == 0 and wrong == 0, string.format("slowest %.1f s", slow))
	local _, left, _, people, w = crowd(3, {}, function(w) w.down = true end)
	local told = 0
	for _, p in people do if World.last(p, "cancelled") and w.lobbies[p.UserId % 5 + 1].desk.spots[p] == nil then told += 1 end end
	C.that("shared memory down: everyone is told and free, nobody hangs", left == 24 and told == 24, told)
end
C.done()
