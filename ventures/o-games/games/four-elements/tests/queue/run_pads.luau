--!strict
-- The battle spots of one lobby, Versus PC and parties, on a simulated clock.
local C = require("../lib/check")
local World = require("./world")

local function setup(count: number, options: any?): (any, any, { any }, any)
	local w = World.new(count + 3)
	local lobby = w:lobby()
	local people, all = {}, {}
	for i = 1, count do
		local p = w:player(options)
		people[i], all[p.UserId] = p, p
		w:enter(p, lobby)
	end
	w:run(1)
	return w, lobby, people, all
end
local function seats(ticket: any): (number, number)
	local people, bots = 0, 0
	for _, s in ticket.seats do if s.userId then people += 1 else bots += 1 end end
	return people, bots
end

do
	local w, lobby, p, all = setup(3)
	local shown = {}
	table.insert(lobby.desk.watchers, function(s) table.insert(shown, s) end)
	p[2].sets = 2
	lobby.desk:stand(p[1], "duel", 1)
	w:run(3)
	C.that("a full side refuses", lobby.desk:stand(p[3], "duel", 1) == false and table.find(p[3].toasts, "queue.full") ~= nil)
	C.that("no matching: any set count may stand there", lobby.desk:stand(p[2], "duel", 2) == true)
	local s = shown[#shown]
	C.that("the lobby is told who stands there, their sets and the countdown", s.sides[1][1] == p[1].UserId and s.sets[tostring(p[2].UserId)] == 2 and math.abs(s.ends - w.t - 5) < 0.01)
	w:run(4.9)
	C.that("not before 5 s", p[1].server == nil)
	w:run(1)
	local t = w:ticketOf(p[1])
	C.that("a full Duel starts after 5 s, both in one server", t ~= nil and p[1].server == p[2].server and p[1].trips == 1)
	local n, bots = seats(t)
	C.that("two people, no bots, from a pad", n == 2 and bots == 0 and t.source == "pad" and #World.problems(t, all) == 0)
	C.that("the pad is empty again", #lobby.desk:state("duel").sides[1] == 0 and lobby.desk:state("duel").ends == nil)
end
do
	local w, lobby, p = setup(2)
	lobby.desk:stand(p[1], "duel", 1); lobby.desk:stand(p[2], "duel", 2)
	w:run(4)
	lobby.desk:step(p[2])
	w:run(10)
	C.that("stepping off cancels the countdown", p[1].server == nil and lobby.desk:state("duel").ends == nil)
	lobby.desk:stand(p[2], "duel", 2)
	w:run(4)
	C.that("stepping on again starts it from 5", p[1].server == nil)
	w:run(2)
	C.that("and then they fight", p[1].server ~= nil and p[1].server == p[2].server)
end
do -- Alone
	local w, lobby, p, all = setup(1, { sets = 2 })
	lobby.desk:stand(p[1], "duel", 2)
	w:run(1)
	local info = World.last(p[1], "pad")
	C.that("START NOW is there from the first second", info.offer and info.starter == p[1].UserId and info.count == 1 and info.need == 1 and info.most == 2 and info.ends == nil)
	w:run(60)
	C.that("alone, nothing starts by itself", p[1].server == nil and p[1].lobby ~= nil)
	lobby.desk:answer(p[1], "fill")
	w:run(2)
	local t = w:ticketOf(p[1])
	C.that("START NOW alone: at once, a Trainee with as many sets", t ~= nil and #World.problems(t, all) == 0 and #t.seats == 2 and #(t.seats[1].kit or t.seats[2].kit).sets == 2)
	C.that("no button for someone who is not on a spot", lobby.desk:answer(p[1], "fill") == false)
end
-- Teams with anyone from two people up, on any sides: the first starts it, Trainees take the empty places.
for _, case in { { "2v2", 2, 0 }, { "2v2", 1, 1 }, { "2v2", 2, 1 }, { "3v3", 3, 0 }, { "3v3", 1, 1 }, { "3v3", 3, 1 }, { "3v3", 3, 2 } } :: { { any } } do
	local n = case[2] + case[3]
	local w, lobby, p, all = setup(n)
	for i = 1, n do lobby.desk:stand(p[i], case[1], if i <= case[2] then 1 else 2) end
	w:run(40)
	local early = p[1].server ~= nil or lobby.desk:state(case[1]).ends ~= nil
	lobby.desk:answer(p[1], "fill"); w:run(1)
	local t = w:ticketOf(p[1])
	local people = if t then seats(t) else 0
	local same = true
	for i = 1, n do if p[i].server ~= p[1].server then same = false end end
	C.that(string.format("%s with %d and %d people waits for the first, then starts at once", case[1], case[2], case[3]), not early and people == n and same and #World.problems(t, all) == 0)
end
-- Free for all: who is there, and nobody else from four up.
for n = 2, 11 do
	local w, lobby, p, all = setup(n)
	for i = 1, n do lobby.desk:stand(p[i], "brawl", 1) end
	w:run(1)
	local s = lobby.desk:state("brawl")
	lobby.desk:answer(p[1], "fill"); w:run(1)
	local t = w:ticketOf(p[1])
	local people, bots = seats(t)
	C.that(string.format("Brawl with %d: the first starts it with %s", n, if n < 4 then "Trainees up to four" else "exactly them"),
		people == n and bots == math.max(0, 4 - n) and t.setCount == nil and #World.problems(t, all) == 0 and s.count == n and s.need == math.max(0, 4 - n) and (s.ends ~= nil) == (n >= 4))
end
do -- The Brawl's own countdown: 10 s from four people
	local w, lobby, p = setup(6)
	local d = lobby.desk
	for i = 1, 3 do d:stand(p[i], "brawl", 1) end
	w:run(40)
	C.that("three wait", p[1].server == nil and d:state("brawl").ends == nil)
	d:stand(p[4], "brawl", 1)
	local ends = d:state("brawl").ends
	C.that("the fourth starts 10 s", math.abs(ends - w.t - 10) < 0.01)
	w:run(4); d:stand(p[5], "brawl", 1)
	C.that("others join without moving the start", d:state("brawl").ends == ends)
	w:run(1); d:step(p[5]); d:step(p[4])
	C.that("three left: it stops", d:state("brawl").ends == nil)
	d:stand(p[6], "brawl", 1); w:run(9)
	C.that("and begins again from 10", p[1].server == nil)
	w:run(2)
	C.that("then those four fight", p[1].server ~= nil and p[1].server == p[6].server and p[4].server == nil and #w:ticketOf(p[1]).seats == 4)
	w, lobby, p = setup(12)
	for i = 1, 12 do lobby.desk:stand(p[i], "brawl", 1) end
	w:run(11)
	C.that("a full Brawl starts by itself", p[1].server ~= nil and p[1].server == p[12].server)
end
do -- Who has START NOW
	local w, lobby, p = setup(4)
	local d = lobby.desk
	-- The first stands on side 2, so the order of coming counts, not the side.
	d:stand(p[1], "2v2", 2); d:stand(p[2], "2v2", 1); d:stand(p[3], "2v2", 1); w:run(1)
	C.that("only the first has the button; all know who", World.last(p[1], "pad").offer == true and World.last(p[2], "pad").offer == false and World.last(p[3], "pad").offer == false
		and World.last(p[2], "pad").starter == p[1].UserId)
	C.that("the others cannot start it", d:answer(p[2], "fill") == false and d:answer(p[3], "fill") == false)
	w:run(2)
	C.that("and nothing started", p[1].server == nil)
	d:step(p[1]); w:run(1)
	C.that("the first steps off: the next who came has it", World.last(p[2], "pad").offer == true and World.last(p[3], "pad").offer == false and d:state("2v2").starter == p[2].UserId)
	d:stand(p[1], "2v2", 2); w:run(1)
	C.that("coming back is coming last", World.last(p[1], "pad").offer == false and World.last(p[2], "pad").offer == true)
	d:stand(p[4], "2v2", 2); w:run(1)
	C.that("a full spot counts down and needs no button", World.last(p[2], "pad").offer == false and d:state("2v2").ends ~= nil and d:answer(p[2], "fill") == false)
	d:step(p[4]); w:run(1)
	C.that("one steps off: no countdown, the button is back", d:state("2v2").ends == nil and World.last(p[2], "pad").offer == true)
	d:answer(p[2], "fill"); w:run(1)
	C.that("the new first starts it", p[2].server ~= nil and p[2].server == p[1].server and p[2].server == p[3].server and p[4].server == nil)
	C.that("the empty spot has no first", d:state("2v2").starter == nil and d:state("2v2").count == 0)
	-- Pressed and gone before the server's next look at the spots.
	d:stand(p[4], "2v2", 1); d:answer(p[4], "fill"); d:step(p[4])
	d:stand(p[4], "2v2", 1); w:run(3)
	C.that("the press before does not start the next battle", p[4].server == nil)
end
do -- Several spots of one kind
	local w, lobby, p = setup(4)
	local d = lobby.desk
	d:stand(p[1], "duel", 1); d:stand(p[2], "duel2", 1); d:stand(p[3], "duel2", 2)
	w:run(7)
	C.that("each spot is on its own", p[2].server ~= nil and p[2].server == p[3].server and p[1].server == nil and w:ticketOf(p[2]).mode == "duel")
	local ids = {}
	for _, s in d:states() do ids[s.pad] = s.mode end
	C.that("all spots are reported with their mode; Quick Match and Versus PC are not among them", ids.duel2 == "duel" and ids.brawl2 == "brawl" and ids.quick == nil and ids.pc == nil)
	C.that("an unknown spot refuses", d:stand(p[4], "nowhere", 1) == false)
	d:stand(p[4], "duel2", 1); d:answer(p[4], "quick"); w:run(1)
	C.that("Quick Match button moves to the search for that mode", World.last(p[4], "searching").mode == "duel" and d:state("duel2").count == 0)
	w:run(25)
	C.that("and finds a match", p[4].server ~= nil and w:ticketOf(p[4]).source == "quick")
end
do
	local w, lobby, p, all = setup(6)
	for i = 1, 6 do lobby.desk:stand(p[i], "3v3", if i <= 3 then 1 else 2) end
	w:run(6)
	local t = w:ticketOf(p[1])
	C.that("a full 3v3 starts after 5 s", t ~= nil and #t.seats == 6 and #World.problems(t, all) == 0)
	for i, s in t.seats do if s.team ~= (if i <= 3 then 1 else 2) or s.userId ~= p[i].UserId then C.that("3v3 seat " .. i, false) end end
end
do
	local w, lobby, p = setup(13)
	for i = 1, 13 do p[i].ok = lobby.desk:stand(p[i], "brawl", 1) end
	C.that("Brawl has 12 places", p[12].ok and not p[13].ok)
	p[13].fights = 3
	lobby.desk:stand(p[13], "duel", 1)
	C.that("a beginner on a pad reads the hint", table.find(p[13].toasts, "queue.nomatching") ~= nil and table.find(p[1].toasts, "queue.nomatching") == nil)
	w:run(1)
end
do -- One place at a time
	local w, lobby, p = setup(2)
	lobby.desk:stand(p[1], "duel", 1)
	C.that("not on two pads", lobby.desk:stand(p[1], "2v2", 1) == false)
	w:play(p[1], "duel"); w:run(1)
	C.that("Play takes you off the pad", #lobby.desk:state("duel").sides[1] == 0 and World.last(p[1], "searching") ~= nil)
	C.that("no pad while searching", lobby.desk:stand(p[1], "duel", 1) == false and table.find(p[1].toasts, "queue.searching") ~= nil)
	lobby.desk:stand(p[2], "2v2", 1)
	C.that("Versus PC refuses unknown arenas", lobby.desk:pc(p[2], 5, "Nowhere") == false)
	w:spawn(function() lobby.desk:pc(p[2], 5, "PlazaRing") end); w:run(2)
	local t = w:ticketOf(p[2])
	C.that("Versus PC starts at once, at the chosen level and arena", t.mode == "pc" and t.source == "pc" and t.arena == "PlazaRing" and t.seats[2].botLevel == 5 and #lobby.desk:state("2v2").sides[1] == 0)
end
do
	local w, lobby, p = setup(1)
	w:spawn(function() lobby.desk:pc(p[1], 0) end); w:run(2)
	C.that("level 0 is the still dummy", w:ticketOf(p[1]).seats[2].botLevel == 0)
	local w2, lobby2, q = setup(2)
	w2.travelFails = 1
	lobby2.desk:stand(q[1], "duel", 1); lobby2.desk:stand(q[2], "duel", 2)
	w2:run(8)
	C.that("Roblox refuses to move them: told, and free again", World.last(q[1], "cancelled").why == "travel" and lobby2.desk.spots[q[1]] == nil)
	w2.travelFails = 0
	lobby2.desk:stand(q[1], "duel", 1); lobby2.desk:stand(q[2], "duel", 2)
	w2:run(8)
	C.that("and can try again", q[1].server ~= nil)
	w.closed = "2v2"
end
do -- Parties
	local w, lobby, p, all = setup(6)
	local d = lobby.desk
	local function join(a: any, b: any) d:party(a, "invite", b); w:spawn(function() d:party(b, "accept", a) end); w:run(0.5) end
	C.that("accepting without an invitation does nothing", d:party(p[2], "accept", p[1]) == false and #d.parties:members(p[2]) == 1)
	join(p[1], p[2])
	C.that("a party of two, both told", #d.parties:members(p[1]) == 2 and #World.last(p[1], "party").members == 2 and #World.last(p[2], "party").members == 2)
	w:play(p[1], "duel"); w:run(0.5)
	C.that("no Duel for a party", d.spots[p[1]] == nil and table.find(p[1].toasts, "queue.duelparty") ~= nil)
	join(p[1], p[3]); join(p[1], p[4])
	w:play(p[1], "3v3"); w:run(0.5)
	C.that("four are too many for Quick Match", d.spots[p[1]] == nil and table.find(p[1].toasts, "queue.toobig") ~= nil)
	w:spawn(function() d:party(p[4], "leave") end); w:run(0.5)
	d:stand(p[3], "duel", 1)
	w:play(p[1], "3v3"); w:run(0.5)
	C.that("nobody is pulled off a pad by their party", d.spots[p[1]] == nil and table.find(p[1].toasts, "queue.busy") ~= nil)
	d:step(p[3])
	w:play(p[2], "3v3"); w:run(1)
	C.that("the whole party searches", d.spots[p[1]].kind == "search" and d.spots[p[3]].kind == "search")
	join(p[1], p[5])
	C.that("a new member ends the search", d.spots[p[1]] == nil and World.last(p[2], "cancelled").why == "party" and #d.parties:members(p[5]) == 4)
	w:spawn(function() d:party(p[5], "leave") end); w:run(0.5)
	w:play(p[2], "3v3"); w:run(26)
	local t = w:ticketOf(p[1])
	local team, number = {}, {}
	for _, s in t.seats do if s.userId then team[s.team] = (team[s.team] or 0) + 1; number[s.party or 0] = true end end
	C.that("one team, one server, marked as a party", p[1].server == p[3].server and team[1] == 3 and number[1] and not number[0] and #World.problems(t, all) == 0)
	w:enter(p[1], lobby); w:enter(p[2], lobby); w:run(1)
	C.that("back in the lobby they are a party again", #d.parties:members(p[1]) == 2)
	w:spawn(function() d:party(p[1], "leave") end); w:run(1)
	w:quit(p[1]); w:run(1); w:enter(p[1], lobby); w:run(1)
	C.that("who left it stays out", #d.parties:members(p[1]) == 1)
end
do -- Friends on the Quick Match pad
	local w, lobby, p = setup(4)
	p[1].friends = { [p[2]] = true, [p[3]] = true }
	for i = 1, 4 do lobby.desk:stand(p[i], "quick", 1) end
	w:play(p[1], "2v2"); w:run(1)
	local s = lobby.desk.spots
	local with = (if s[p[2]] then 1 else 0) + (if s[p[3]] then 1 else 0)
	C.that("friends on the pad go together, up to the team size, strangers do not", with == 1 and s[p[4]] == nil)
	w:run(25)
	C.that("same match", p[1].server ~= nil and (p[2].server == p[1].server or p[3].server == p[1].server))
end
C.done()
