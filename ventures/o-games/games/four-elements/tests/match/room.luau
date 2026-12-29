--!nocheck
-- A match server with a ticket and pretend players, for the run files beside this one.
local C = require("../lib/check")
local World = require("./roblox")
local Hands = require("./players")
local Room = {}

-- A server opened for a ticket. `people` numbers P1, P2 ...; P1 is the local player. absent[i] = not there yet.
function Room.open(o)
	local seats = {}
	local size = ({ duel = 1, pc = 1, ["2v2"] = 2, ["3v3"] = 3, brawl = 0 })[o.mode]
	for i = 1, o.people do table.insert(seats, { userId = 100 + i, team = (i - 1) % 2 + 1, party = if i % 2 == 1 then 1 else 2 }) end
	for i = o.people + 1, size * 2 do table.insert(seats, { team = (i - 1) % 2 + 1, botLevel = 3 }) end
	for _ = 1, o.bots or 0 do table.insert(seats, { team = #seats + 1, botLevel = 3 }) end
	if o.mode == "brawl" then for i, s in seats do s.team = i end end
	local w = World.new({ seed = o.seed, ticket = { kind = "match", mode = o.mode, arena = o.arena, source = o.source or "quick", seats = seats, setCount = if o.source == "pad" then nil else o.sets or 1 }, frame = o.frame, screen = o.screen })
	Hands.listen(w)
	w.people = {}
	function w.arrive(i)
		local p = w.player("P" .. i, { id = 100 + i, ["local"] = i == 1 })
		w.people[i] = p
		Hands.play(w, p, Hands.dice(o.seed + i), if (o.still or {})[i] then 0 else 1)
		return p
	end
	-- Players arrive with a save, made in the lobby.
	local Data, Profile = w.server.load("server/common/Data"), w.server.load("shared/economy/Profile")
	local load = Data.load
	function Data.load(p)
		load(p)
		if Data.get(p) or not p.Parent then return end
		local d = Profile.new(({ "Fire", "Water", "Earth", "Air" })[p.UserId % 4 + 1])
		d.fights, d.learned = 20, { fight = true, swap = true }
		if (o.sets or 1) == 2 then d.slots = 2; d.sets[2] = Profile.copy(d.sets[1]) end
		if o.big then d.settings.controls = 1 end
		assert(#Profile.problems(d) == 0, table.concat(Profile.problems(d), ", "))
		Data.create(p, d)
	end
	-- Everything a match reports for a save: w.results[player] = the latest, with whether the save was still open.
	w.results = {}
	local finish = Data.finish
	function Data.finish(p, r)
		w.results[p] = { r = r, open = Data.get(p) ~= nil }
		return finish(p, r)
	end
	for i = 1, o.people do if not (o.absent or {})[i] then w.arrive(i) end end
	w.boot()
	return w, w.people
end
function Room.clean(name, w)
	local first = w.errors[1] or w.warnings[1]
	C.that(name .. ": no errors, no warnings", first == nil, first and string.sub(first, 1, 1200))
	local Guard = w.server.load("server/common/Guard")
	local worst = 0
	for _, p in w.people do local a, b = Guard.points(p); worst = math.max(worst, a, b) end
	C.that(name .. ": honest players are not taken for cheats", worst < 50, math.floor(worst))
	C.that(name .. ": every snapshot fits", w.biggest <= 900, w.biggest .. " bytes")
end
function Room.over(w, p) return function() return Hands.count(w, p, "end") > 0 end end
return Room
