--!nocheck
-- From a battle spot into a real battle: the lobby's own tickets, played by pretend players through the
-- real match server and client (tests/match). Spots that were not full.
local C = require("../lib/check")
local Queue = require("./world")
local Match = require("../match/roblox")
local Room = require("../match/room")
local Hands = require("../match/players")
local last = Hands.last

local ticket
local new = Match.new
Match.new = function(options) options.ticket = ticket; return new(options) end

for n, case in { { "2v2", 1, 1, 4 }, { "3v3", 1, 1, 6 }, { "brawl", 1, 1, 1, 1, 4 }, { "brawl", 1, 1, 1, 1, 1, 1, 6 }, { "brawl", 1, 1, 4 } } do
	local mode, fighters, people = case[1], case[#case], #case - 2
	local name = mode .. " with " .. people .. (if mode == "brawl" then "" else " on one side")
	local w = Queue.new(n)
	w.ids = 100
	local lobby, p = w:lobby(), {}
	for i = 1, people do p[i] = w:player(); w:enter(p[i], lobby) end
	w:run(1)
	for i = 1, people do lobby.desk:stand(p[i], mode, case[i + 1]) end
	w:run(1)
	lobby.desk:answer(p[1], "fill")
	w:run(2)
	ticket = w:ticketOf(p[1])
	if not ticket then C.that(name .. ": the spot starts", false); continue end
	local m, P = Room.open({ mode = mode, people = people, seed = 40 + n, frame = 1 / 30 })
	C.that(name .. ": starts", m.run(40, function() return last(m, P[1], "start") ~= nil end))
	local start, count = last(m, P[1], "start"), 0
	for _ in start.fighters do count += 1 end
	C.that(name .. ": " .. fighters .. " fighters", count == fighters, count)
	if mode ~= "brawl" then
		local a, b = start.fighters[tostring(last(m, P[1], "start").you)], start.fighters[tostring(last(m, P[2], "start").you)]
		C.that(name .. ": the friends are one team", a.team == b.team)
	end
	C.that(name .. ": it ends", m.run(560, Room.over(m, P[1])))
	local paid = true
	for _, x in P do local r = last(m, x, "end"); if not r or r.paid.fights == 0 then paid = false end end
	C.that(name .. ": it counts and pays for everyone", paid and last(m, P[1], "end").paid.essence > 0, last(m, P[1], "end") and last(m, P[1], "end").paid.essence)
	local first = m.errors[1] or m.warnings[1]
	C.that(name .. ": no errors, no warnings", first == nil, first and string.sub(first, 1, 400))
end
C.done()
