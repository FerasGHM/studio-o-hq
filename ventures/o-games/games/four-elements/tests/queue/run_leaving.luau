--!strict
-- Players who close the game at every step of the way: on a pad, while searching, while being matched,
-- while travelling, in a party. Each story is played again and again with the exit a little later.
local C = require("../lib/check")
local World = require("./world")

-- Nothing in a lobby may remember someone who is gone.
local function traces(w: any, gone: any): string?
	for _, lobby in w.lobbies do
		local d = lobby.desk
		if d.spots[gone] or d.quick[gone] or d.pads.on[gone] or d.parties.of[gone] or d.parties.invites[gone] then return "remembered" end
		for _, list in d.searching do if table.find(list, gone) then return "still searching" end end
		for _, pad in d.pads.pads do if table.find(pad.order, gone) then return "on a pad" end end
	end
	for name, map in w.maps do if string.match(name, "^queue:") then for _, v in map do if v.dies > w.t then for _, p in v.value.people do if p.id == gone.UserId then return "in the shared queue" end end end end end end
	return nil
end
-- story(w, players) sets things going; player `who` quits after `at` seconds. Everyone in `rest` must
-- still play, once, within `limit` seconds of the start.
local function every(name: string, count: number, who: number, seconds: number, gap: number, limit: number, story: (any, { any }) -> (), rest: { number }, options: any?)
	local bad, slow, before, after = {}, 0, 0, 0
	for step = 0, math.floor(seconds / gap) do
		local w = World.new(500 + step, options)
		w:lobby(); w:lobby()
		local p, all = {}, {}
		for i = 1, count do p[i] = w:player({ sets = 1 }); all[p[i].UserId] = p[i] end
		story(w, p)
		w:run(1)
		local start = w.t
		w.arrived = function(x) x.took = w.t - start end
		w:at(step * gap, function() w:quit(p[who]) end)
		w:run(90)
		if p[who].server then after += 1 else
			before += 1
			local t = traces(w, p[who])
			if t then table.insert(bad, step * gap .. " s: " .. t) end
		end
		for _, i in rest do
			local x = p[i]
			if not x.server or x.trips ~= 1 then table.insert(bad, step * gap .. " s: player " .. i .. " does not play")
			else
				slow = math.max(slow, x.took)
				for _, wrong in World.problems(w:ticketOf(x), all) do table.insert(bad, step * gap .. " s: " .. wrong) end
			end
		end
	end
	C.that(name, #bad == 0 and before > 0 and slow <= limit, if #bad > 0 then table.concat(bad, "; ", 1, math.min(4, #bad)) else string.format("left before the match %d times, after it %d; slowest %.1f s", before, after, slow))
end
local function lobbyOf(w: any, i: number): any return w.lobbies[(i - 1) % 2 + 1] end
local function stand(w: any, p: any, pad: string, side: number, at: number)
	w:at(at, function() if p.lobby then p.lobby.desk:stand(p, pad, side) end end)
end
local function press(w: any, p: any, what: string, at: number) w:at(at, function() if p.lobby then p.lobby.desk:answer(p, what) end end) end
local function party(w: any, a: any, b: any, at: number)
	w:at(at, function()
		a.lobby.desk:party(a, "invite", b)
		b.lobby.desk:party(b, "accept", a)
	end)
end

every("Quick Match Duel, two lobbies: the opponent quits", 2, 1, 26, 0.1, 25, function(w, p)
	w:enter(p[1], w.lobbies[1]); w:enter(p[2], w.lobbies[2])
	w:at(1, function() w:play(p[1], "duel"); w:play(p[2], "duel") end)
end, { 2 })
every("Quick Match Duel, alone until the bots come: quits", 1, 1, 26, 0.1, 25, function(w, p)
	w:enter(p[1], w.lobbies[1])
	w:at(1, function() w:play(p[1], "duel") end)
end, {})
every("Quick Match 3v3 from two lobbies: one of six quits", 6, 3, 8, 0.05, 25, function(w, p)
	for i = 1, 6 do w:enter(p[i], lobbyOf(w, i)); w:at(1 + i * 0.3, function() if p[i].lobby then w:play(p[i], "3v3") end end) end
end, { 1, 2, 4, 5, 6 })
every("the same with shared memory failing now and then", 6, 3, 8, 0.05, 33, function(w, p)
	for i = 1, 6 do w:enter(p[i], lobbyOf(w, i)); w:at(1 + i * 0.3, function() if p[i].lobby then w:play(p[i], "3v3") end end) end
end, { 1, 2, 4, 5, 6 }, { fail = 0.08, slow = 1.5 })
every("a party member quits while the party searches", 3, 2, 26, 0.1, 25, function(w, p)
	for i = 1, 3 do w:enter(p[i], w.lobbies[1]) end
	party(w, p[1], p[2], 0.1); party(w, p[1], p[3], 0.3)
	w:at(1, function() w:play(p[1], "3v3") end)
end, { 1, 3 })
every("the one who pressed Play for the party quits", 2, 1, 26, 0.1, 25, function(w, p)
	for i = 1, 2 do w:enter(p[i], w.lobbies[1]) end
	party(w, p[1], p[2], 0.1)
	w:at(1, function() w:play(p[1], "2v2") end)
end, { 2 })
every("Brawl: one of two friends quits on the way", 2, 1, 4, 0.05, 25, function(w, p)
	for i = 1, 2 do w:enter(p[i], w.lobbies[1]) end
	party(w, p[1], p[2], 0.1)
	w:at(1, function() w:play(p[2], "brawl") end)
end, { 2 })
every("first Quick Match with a friend: one quits", 2, 1, 3, 0.05, 25, function(w, p)
	p[2].quick = 0
	for i = 1, 2 do w:enter(p[i], w.lobbies[1]) end
	party(w, p[1], p[2], 0.1)
	w:at(1, function() w:play(p[2], "2v2") end)
end, { 2 })

-- On the pads the others are not sent into a fight nobody agreed to; someone else can take the place.
every("Duel pad: quits, and a third player takes the place", 3, 1, 12, 0.1, 20, function(w, p)
	for i = 1, 3 do w:enter(p[i], w.lobbies[1]) end
	stand(w, p[1], "duel", 1, 0.9); stand(w, p[2], "duel", 2, 1)
	for t = 1, 14 do w:at(t + 0.5, function() if p[3].lobby and not w.lobbies[1].desk.spots[p[3]] then p[3].lobby.desk:stand(p[3], "duel", 1) end end) end
end, { 2 })
every("2v2 pad, the first starts it: one of the others quits", 3, 2, 24, 0.1, 25, function(w, p)
	for i = 1, 3 do w:enter(p[i], w.lobbies[1]) end
	stand(w, p[1], "2v2", 1, 1); stand(w, p[2], "2v2", 1, 1.5); stand(w, p[3], "2v2", 2, 2)
	press(w, p[1], "fill", 5)
end, { 1, 3 })
every("2v2 pad: the first quits, the next one starts it", 3, 1, 8, 0.05, 25, function(w, p)
	for i = 1, 3 do w:enter(p[i], w.lobbies[1]) end
	stand(w, p[1], "2v2", 1, 1); stand(w, p[2], "2v2", 1, 1.5); stand(w, p[3], "2v2", 2, 2)
	press(w, p[1], "fill", 4); press(w, p[2], "fill", 9)
end, { 2, 3 })
every("Brawl pad: one of five quits", 5, 2, 24, 0.1, 25, function(w, p)
	for i = 1, 5 do w:enter(p[i], w.lobbies[1]); stand(w, p[i], "brawl", 1, 0.5 + i * 0.1) end
end, { 1, 3, 4, 5 })
do
	local bad = 0
	for step = 0, 60 do
		local w = World.new(900 + step)
		local lobby = w:lobby()
		local a, b = w:player(), w:player()
		w:enter(a, lobby); w:enter(b, lobby); w:run(1)
		lobby.desk:stand(a, "duel", 1); lobby.desk:stand(b, "duel", 2)
		w:at(step * 0.1, function() w:quit(b) end)
		w:run(70)
		-- Either the fight had begun (the match gives the missing player's seat to a Trainee) or a waits on, with the buttons.
		if not a.server and not (lobby.desk.pads.on[a] and World.last(a, "pad").offer and World.last(a, "pad").ends == nil) then bad += 1 end
		if traces(w, b) and not b.server then bad += 1 end
	end
	C.that("Duel pad: the other one quits at any moment: fight, or keep waiting with the buttons", bad == 0)
end

-- Quitting in the middle of joining a party, and of the friends check on the Quick Match pad
do
	local bad = 0
	for step = 0, 40 do
		for who = 1, 2 do
			local w = World.new(1300 + step)
			local lobby = w:lobby()
			local p = { w:player(), w:player() }
			for i = 1, 2 do w:enter(p[i], lobby) end
			w:run(1)
			p[1].friends = { [p[2]] = true }
			w:play(p[1], "2v2"); w:play(p[2], "2v2")
			w:at(0.5, function() lobby.desk:party(p[1], "invite", p[2]); if p[2].lobby then lobby.desk:party(p[2], "accept", p[1]) end end)
			w:at(step * 0.05, function() w:quit(p[who]) end)
			w:run(3)
			if traces(w, p[who]) or #lobby.desk.parties:members(p[3 - who]) ~= 1 then bad += 1 end
			local x = World.new(1400 + step)
			lobby = x:lobby()
			p = { x:player(), x:player() }
			p[1].friends = { [p[2]] = true }
			for i = 1, 2 do x:enter(p[i], lobby); lobby.desk:stand(p[i], "quick", 1) end
			x:run(1); x:play(p[1], "2v2")
			x:at(step * 0.05, function() x:quit(p[who]) end)
			x:run(3)
			if traces(x, p[who]) then bad += 1 end
			x:run(30)
			if who == 2 and not p[1].server then bad += 1 end
		end
	end
	C.that("quitting while a party forms, or while friends are looked up", bad == 0, bad)
end
do -- A story chapter moves someone who is searching with a friend
	local w = World.new(77)
	local lobby = w:lobby()
	local a, b = w:player(), w:player()
	w:enter(a, lobby); w:enter(b, lobby); w:run(1)
	party(w, a, b, 0); w:run(1)
	w:play(a, "2v2"); w:run(3)
	lobby.desk:moving(a)
	w:run(1)
	C.that("the friend searches on alone", lobby.desk.spots[a].kind == "travel" and lobby.desk.spots[b].kind == "search" and #World.last(b, "searching").players == 1)
	w:run(60)
	C.that("and the traveller is free again if they never left", lobby.desk.spots[a] == nil and b.server ~= nil and a.trips == 0)
end
C.done()
