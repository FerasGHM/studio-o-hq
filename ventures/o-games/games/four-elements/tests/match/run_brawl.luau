--!nocheck
-- A whole Brawl through the real server and client code (roblox.luau).
local C = require("../lib/check")
local Hands = require("./players")
local Room = require("./room")
local last, count, open, clean = Hands.last, Hands.count, Room.open, Room.clean

-- Brawl: people come and go, everyone fights everyone, and the next round starts by itself.
local w, P = open({ mode = "brawl", arena = "TheCrossing", people = 3, seed = 21, absent = { [3] = true }, frame = 1 / 30 })
C.that("Brawl starts with whoever is there", w.run(40, function() return last(w, P[1], "start") ~= nil end))
local function ids(info) local n = 0; for _ in info.fighters do n += 1 end; return n end
C.that("Trainees make it six", ids(last(w, P[1], "start")) == 6, ids(last(w, P[1], "start")))
C.that("Quick Match may send more players", w.opened > 0 and not w.shut)
w.run(30)
local p3 = w.arrive(3)
w.run(6)
local s3 = last(w, p3, "start")
C.that("a player joins in the middle", s3 ~= nil and s3.fighters[tostring(s3.you)] ~= nil)
C.that("and takes a Trainee's place", last(w, P[1], "gone") ~= nil)
-- Up to twelve
for i = 4, 12 do w.arrive(i) end
w.run(10)
local all = 0
for i, p in P do if last(w, p, "start") then all += 1 end end
C.that("twelve players fit", all == 12, all)
local extra = w.arrive(13)
w.run(5)
C.that("a thirteenth is sent back to the lobby", table.find(w.trips, extra) ~= nil)
w.run(60)
C.that("somebody was knocked out and came back", w.stood and w.stood > 0, w.stood)
local rows = last(w, P[1], "score").rows
C.that("the board lists all twelve", #rows == 12, #rows)
C.that("and somebody has points", rows[1].points >= 2, rows[1].points)
for i = 2, 6 do w.leave(P[i]) end
w.run(3)
C.that("players may leave", #last(w, P[1], "score").rows <= 9, #last(w, P[1], "score").rows)
C.that("eight minutes, then the podium", w.run(500, function() return count(w, P[1], "end") > 0 end))
local r = last(w, P[1], "end")
C.that("a podium of three", #r.top == 3 and #r.rows >= 6, #r.rows)
C.that("the place is reported for the save", w.results[P[1]].r.place == r.place and r.place > 0 and w.results[P[1]].r.draw == nil, r.place)
C.that("it pays", r.paid.essence > 0, r.paid.essence)
w.run(4)
C.that("the points are on screen", #w.words() > 10, table.concat(w.words(), " | "))
local before = count(w, P[1], "start")
w.run(12)
C.that("the next round starts by itself", count(w, P[1], "start") == before + 1)
w.run(20)
for i, p in P do w.leave(p) end
w.run(12)
C.that("when the last one leaves Quick Match stops sending", w.shut == true)
clean("Brawl", w)
C.done()
