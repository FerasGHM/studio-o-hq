--!nocheck
-- People who leave, arrive late or do nothing, in the real server and client code (roblox.luau).
local C = require("../lib/check")
local Hands = require("./players")
local Room = require("./room")
local last, count, open, clean, over = Hands.last, Hands.count, Room.open, Room.clean, Room.over

-- Someone leaves
do
	local w, P = open({ mode = "duel", people = 2, seed = 11, big = true })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(12)
	local gui = P[1].PlayerGui
	local pad = gui.FightHud.Pad:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("UIScale")
	C.that("buttons are larger with the setting on Big, and stay on the screen", pad.Scale > 1.1 and pad.Scale <= 1.2, pad.Scale)
	w.server.load("shared/api/Net").Toast:FireClient(P[1], "platform.modeOff")
	w.run(1)
	local toast = gui:FindFirstChild("Toasts") and gui.Toasts:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("TextLabel")
	C.that("a message from the server is shown", toast ~= nil and #toast.Text > 20)
	w.run(4)
	C.that("and goes away", gui.Toasts:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("TextLabel") == nil)
	w.leave(P[2])
	w.run(2)
	local r = last(w, P[1], "end")
	C.that("a rival who leaves a Duel loses it at once", r and r.won and r.why == "left", r and r.why)
	local gone, stayed = w.results[P[2]], w.results[P[1]]
	C.that("it is reported while their save is still open", gone and gone.open and gone.r.left and not gone.r.won and gone.r.source == "quick")
	C.that("a decided match is no draw and has no place", stayed and stayed.r.won and stayed.r.draw == nil and stayed.r.place == nil)
	C.that("and counts as a battle against them", stayed and #stayed.r.rivals == 1 and stayed.r.rivals[1] == 102, stayed and #stayed.r.rivals)
	w.run(8)
	clean("leaving a Duel", w)
end
do
	local w, P = open({ mode = "duel", people = 2, seed = 17 })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(5)
	local Main = w.server.load("server/match/Battle")
	local pay = Main.pay
	function Main.pay(b, s, _, left, why, rows, top) return pay(b, s, 0, left, why, rows, top) end
	w.run(400, over(w, P[1]))
	local a, b = w.results[P[1]], w.results[P[2]]
	C.that("a draw is reported as a draw to both", a and b and a.r.draw and b.r.draw and not a.r.won and not b.r.won and last(w, P[1], "end").draw)
end
do
	local w, P = open({ mode = "2v2", people = 4, seed = 12 })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(8)
	w.leave(P[3])
	w.run(3)
	local seat = last(w, P[1], "seat")
	C.that("in 2v2 a Trainee takes the empty seat", seat and seat.bot and seat.id ~= nil, seat and seat.name)
	C.that("and the match still ends", w.run(500, over(w, P[1])))
	C.that("the one who left is not paid", last(w, P[3], "end") == nil)
	local rivals = w.results[P[2]].r.rivals
	table.sort(rivals)
	C.that("but was an opponent of the other side", table.concat(rivals, " ") == "101 103", table.concat(rivals, " "))
	clean("leaving 2v2", w)
end
-- Someone leaves while the bodies are loading: their own is there already, or it is not
for n, o in { { mode = "duel", people = 2, own = 0.1 }, { mode = "duel", people = 2, own = 3 }, { mode = "2v2", people = 4, own = 0.1 }, { mode = "2v2", people = 4, own = 3 } } do
	local name = o.mode .. ", left while loading" .. (if o.own > 1 then " early" else "")
	local w, P = open({ mode = o.mode, people = o.people, seed = 50 + n, frame = 1 / 30 })
	local Bodies = w.server.load("server/fight/Bodies")
	local body, loading = Bodies.player, 0
	function Bodies.player(p)
		loading += 1
		w.task.wait(if p == P[2] then o.own else 2)
		return body(p)
	end
	w.run(60, function() return loading == o.people end)
	w.run(1)
	C.that(name .. ": the fight has not begun", last(w, P[1], "start") == nil)
	w.leave(P[2])
	w.run(6)
	local start = last(w, P[1], "start")
	local all, people = 0, 0
	for _, f in if start then start.fighters else {} do all += 1; if f.userId then people += 1 end end
	C.that(name .. ": a Trainee takes the place", all == o.people and people == o.people - 1, all .. " fighters, " .. people .. " people")
	C.that(name .. ": the match ends", w.run(500, over(w, P[1])))
	local r = w.results[P[1]].r
	C.that(name .. ": the one who left still counts as an opponent", table.find(r.rivals, 102) ~= nil and #r.rivals == o.people / 2, #r.rivals)
	C.that(name .. ": and is not paid", w.results[P[2]].r.left)
	clean(name, w)
end
-- Roblox does not give somebody a body: at the start, or when they come back for the next round
for n, late in { false, true } do
	local name = if late then "no body on coming late" else "no body at the start"
	local w, P = open({ mode = "duel", people = 2, seed = 60 + n, frame = 1 / 30, absent = { [2] = late } })
	local Bodies = w.server.load("server/fight/Bodies")
	local body, asked = Bodies.player, 0
	function Bodies.player(p) if p.Name == "P2" then asked += 1; return nil end; return body(p) end
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	if late then w.arrive(2) end
	C.that(name .. ": the match still ends", w.run(500, over(w, P[1])))
	local all = 0
	for _ in last(w, P[1], "start").fighters do all += 1 end
	C.that(name .. ": a Trainee plays", all == 2 and asked == 1 and last(w, P[2], "start") == nil, all .. " fighters, asked " .. asked)
	clean(name, w)
end
-- Someone arrives late, and someone never does
do
	local w, P = open({ mode = "2v2", people = 4, seed = 13, absent = { [2] = true, [4] = true } })
	w.run(15)
	C.that("the match waits for players on their way", last(w, P[1], "start") == nil)
	w.run(12)
	local start = last(w, P[1], "start")
	C.that("after 20 s it starts with Trainees", start ~= nil)
	local late = w.arrive(2)
	w.run(4)
	C.that("a late player waits for the next round", last(w, late, "start") == nil and late.Parent ~= nil)
	w.run(400, function() return count(w, P[1], "start") >= 2 end)
	w.run(1)
	local s = last(w, late, "start")
	C.that("and then has their own seat back", s ~= nil and s.fighters[tostring(s.you)].userId == 102 and s.fighters[tostring(s.you)].team == 2)
	C.that("the match ends", w.run(500, over(w, late)))
	clean("arriving late", w)
end
-- Someone does nothing
do
	local w, P = open({ mode = "2v2", people = 2, seed = 14, still = { [2] = true } })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	C.that("a player who does nothing for 30 s is taken out", w.run(500, function() return table.find(w.trips, P[2]) ~= nil end))
	clean("doing nothing", w)
end
-- The same on the screen of the one who did nothing
do
	local w, P = open({ mode = "2v2", people = 2, seed = 15, still = { [1] = true } })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	C.that("they are told why", w.run(200, function() return table.find(w.words(), "You were away, so you left the fight.") ~= nil end))
	C.that("the fight is off their screen", P[1].PlayerGui:FindFirstChild("FightHud") == nil)
	C.that("and they go home", w.run(5, function() return table.find(w.trips, P[1]) ~= nil end))
	clean("being away", w)
end
do
	local World = require("./roblox")
	local w = World.new({ seed = 16, studio = true, dev = true })
	Hands.listen(w)
	local p = w.player("Dana", { ["local"] = true })
	w.boot()
	w.run(4)
	w.task.spawn(function() w.services.ServerStorage.Dev:Invoke("max") end)
	w.run(2)
	local function away()
		local before = count(w, p, "start")
		w.asks(p, "pc", 1, "PlazaRing")
		w.run(15, function() return count(w, p, "start") > before end)
		w.run(400, function() return table.find(w.words(), "You were away, so you left the fight.") ~= nil end)
		w.run(1)
		return count(w, p, "start") == before + 1 and p.PlayerGui:FindFirstChild("FightHud") == nil and table.find(w.words(), "You were away, so you left the fight.") ~= nil
	end
	C.that("without a ticket the menu comes back", away())
	w.run(16)
	C.that("and another fight can be started", away())
	C.that("no errors, no warnings", #w.errors + #w.warnings == 0, w.errors[1] or w.warnings[1])
end
-- The LEAVE button during a battle
local function hit(w, p, name)
	local b = p.PlayerGui:FindFirstChild(name, true)
	if b then b.Activated:Fire(); w.run(0.1) end
	return b ~= nil
end
local function gone(w, p) return function() return table.find(w.trips, p) ~= nil end end
for n, o in { { mode = "duel", people = 2, says = "loss" }, { mode = "2v2", people = 4, says = "loss" }, { mode = "pc", people = 1, says = "does not count" }, { mode = "brawl", people = 3, says = "You keep" } } do
	local name = "leaving by the button, " .. o.mode
	local w, P = open({ mode = o.mode, people = o.people, seed = 70 + n, frame = 1 / 30, source = if o.mode == "pc" then "pc" else nil })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(if o.mode == "brawl" then 75 else 9)
	local Data = w.server.load("server/common/Data")
	local before = Data.get(P[1])
	local essence, fights, quits = before.essence, before.fights, #before.quits
	C.that(name .. ": the button asks first", hit(w, P[1], "LeaveButton") and P[1].PlayerGui:FindFirstChild("LeaveAsk") ~= nil and w.results[P[1]] == nil)
	local told = false
	for _, t in w.words() do if string.find(t, o.says, 1, true) then told = true end end
	C.that(name .. ": and says what it costs", told)
	hit(w, P[1], "Stay")
	C.that(name .. ": STAY closes the question", P[1].PlayerGui:FindFirstChild("LeaveAsk") == nil and w.results[P[1]] == nil)
	hit(w, P[1], "LeaveButton"); hit(w, P[1], "Go")
	C.that(name .. ": they go home", w.run(8, gone(w, P[1])) and P[1].PlayerGui:FindFirstChild("LeaveAsk") == nil and P[1].PlayerGui:FindFirstChild("FightHud") == nil)
	local r = w.results[P[1]] and w.results[P[1]].r
	C.that(name .. ": it is reported as leaving", r and r.left and not r.won)
	local d = Data.get(P[1]) or before
	C.that(name .. ": it is no fight played", d.fights == fights)
	if o.mode == "brawl" then
		C.that(name .. ": what was earned is paid", d.essence > essence and r.hitMinutes <= 1, d.essence - essence)
	else
		C.that(name .. ": it pays nothing", d.essence == essence, d.essence - essence)
	end
	C.that(name .. ": it counts towards the pause only against people", #d.quits - quits == if o.mode == "duel" or o.mode == "2v2" then 1 else 0)
	C.that(name .. ": no result screen for the one who left", last(w, P[1], "end") == nil)
	if o.mode == "duel" then
		C.that(name .. ": the other one wins at once", w.run(3, over(w, P[2])) and last(w, P[2], "end").won)
	elseif o.people > 1 then
		C.that(name .. ": the others play on to the end", w.run(700, over(w, P[2])))
	end
	clean(name, w)
end
do
	local w, P = open({ mode = "brawl", people = 2, seed = 80, frame = 1 / 30 })
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	w.run(40)
	local before = w.server.load("server/common/Data").get(P[1]).essence
	hit(w, P[1], "LeaveButton"); hit(w, P[1], "Go"); w.run(3)
	local r, d = w.results[P[1]].r, w.server.load("server/common/Data").get(P[1])
	C.that("a minute that was not finished is not paid on leaving a Brawl", r.hitMinutes == 0 and (d == nil or d.essence - before <= r.kos * 20 + 450), r.hitMinutes)
end
C.done()
