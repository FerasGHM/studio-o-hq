--!nocheck
-- Friends who start a Brawl on a battle spot: two, four or six people, whole rounds (roblox.luau).
local C = require("../lib/check")
local Hands = require("./players")
local Room = require("./room")
local last, count, open, clean = Hands.last, Hands.count, Room.open, Room.clean
local function ids(info) local n = 0; for _ in info.fighters do n += 1 end; return n end

for n, o in { { people = 2, bots = 2, all = 4 }, { people = 4, all = 4 }, { people = 6, all = 6 } } do
	local name = "Brawl for " .. o.people
	local w, P = open({ mode = "brawl", source = "pad", people = o.people, bots = o.bots, seed = 30 + n, frame = 1 / 30 })
	w.server.load("shared/content/Modes").ById.brawl.seconds = 150 -- run_brawl plays all eight minutes
	w.run(40, function() return last(w, P[1], "start") ~= nil end)
	local start = last(w, P[1], "start")
	C.that(name .. ": nobody is added who was not asked for", start ~= nil and ids(start) == o.all, start and ids(start))
	local far, near = 0, 1e9
	for _, a in start.fighters do
		for _, b in start.fighters do
			if a.id ~= b.id then
				local d = (a.model.HumanoidRootPart.Position - b.model.HumanoidRootPart.Position).Magnitude
				far, near = math.max(far, d), math.min(near, d)
			end
		end
	end
	C.that(name .. ": they start near each other, but not in reach", near > 20 and far < 2 * (14 + 7 * o.all) + 1, string.format("%.0f to %.0f studs", near, far))
	local from = w.t
	w.run(150, function() return count(w, P[1], "score") > 1 end)
	C.that(name .. ": the first knockout comes soon", w.t - from < 90, string.format("%.0f s", w.t - from))
	C.that(name .. ": the round ends with a podium", w.run(200, function() return count(w, P[1], "end") > 0 end))
	local r = last(w, P[1], "end")
	C.that(name .. ": everybody is ranked", #r.rows == o.all and #r.top == math.min(3, o.all), #r.rows)
	for i, p in P do
		local mine = last(w, p, "end")
		local said = w.results[p]
		C.that(name .. ": P" .. i .. " is paid and placed", mine and mine.paid.essence > 0 and said.r.place == mine.place and said.r.source == "pad", mine and mine.paid.essence .. " for place " .. mine.place)
	end
	local before = count(w, P[1], "start")
	w.run(16)
	C.that(name .. ": the next round starts with the same fighters", count(w, P[1], "start") == before + 1 and ids(last(w, P[1], "start")) == o.all)
	-- One leaves: Trainees fill up to four, never to six.
	w.leave(P[2])
	w.run(4)
	local left = #last(w, P[1], "score").rows
	C.that(name .. ": after someone leaves", left == math.max(4, o.all - 1), left)
	C.that(name .. ": Quick Match sends nobody", w.opened == 0, w.opened)
	clean(name, w)
end
-- One of three never arrives
do
	local w, P = open({ mode = "brawl", source = "pad", people = 3, seed = 40, absent = { [3] = true }, frame = 1 / 30 })
	w.run(40, function() return last(w, P[1], "start") ~= nil end)
	C.that("someone never arrives: Trainees up to four", ids(last(w, P[1], "start")) == 4)
	local late = w.arrive(3)
	w.run(6)
	C.that("and they still get in later", last(w, late, "start") ~= nil and #last(w, P[1], "score").rows == 4, #last(w, P[1], "score").rows)
	clean("a late friend", w)
end
-- One arrives while the others' bodies are still loading
do
	local w, P = open({ mode = "brawl", source = "pad", people = 3, seed = 41, absent = { [3] = true }, frame = 1 / 30 })
	local Battle = w.server.load("server/match/Battle")
	local fill, late, during = Battle.fill, nil, false
	function Battle.fill(self)
		if not late then
			late = w.arrive(3)
			for _ = 1, 200 do if self.waiting[1] then break end; w.task.wait(0.05) end
			during = self.waiting[1] ~= nil and self.state ~= "fight"
		end
		return fill(self)
	end
	w.run(60, function() return last(w, P[1], "start") ~= nil end)
	C.that("someone arrives while the Brawl is loading", during)
	w.run(6)
	C.that("and they are in from the start", last(w, late, "start") ~= nil and #last(w, P[1], "score").rows == 4, #last(w, P[1], "score").rows)
	clean("an arrival while loading", w)
end
C.done()
