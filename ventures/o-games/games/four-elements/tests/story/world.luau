--!nocheck
-- The real Story place, server and one player's screens, in the pretend Roblox of tests/match.
--   local s = Play.open({ chapter = "Ash1", people = 1, save = function(d) end, seed = 1 })
--   s.w.run(5)   s.stage()   s.said[kind] = times a story message came to the first player   s.last[kind]
local World = require("../match/roblox")
local Play = {}

function Play.open(o)
	local seats = {}
	for i = 1, o.people or 1 do table.insert(seats, { team = 1, userId = 100 + i, party = 1 }) end
	local w = World.new({ seed = o.seed or 1, frame = o.frame, screen = o.screen, ticket = { kind = "story", mode = o.chapter, seats = seats, source = "story", made = 0 } })
	local s = { w = w, said = {}, last = {}, seats = {}, people = {} }
	w.heard = function(p, remote, kind, info)
		if remote == "Story" and p == s.people[1] then
			s.said[kind] = (s.said[kind] or 0) + 1
			s.last[kind] = info
			if o.watch then o.watch(kind, info) end
		elseif remote == "Match" and kind == "seat" and p == s.people[1] then s.seats[info.id] = info end
	end
	-- Every visitor has a save with a first element.
	local Data = w.server.load("server/common/Data")
	local Profile = w.server.load("shared/economy/Profile")
	local load = Data.load
	Data.load = function(p)
		load(p)
		local d = Profile.new(o.element or "Fire")
		if o.save then o.save(d) end
		Data.create(p, d)
	end
	-- Keeps a handle on the running chapter.
	local Runner = w.server.load("server/story/Runner")
	local play, Stage = Runner.play, w.server.load("shared/story/Stage")
	local new = Stage.new
	Stage.new = function(...)
		s.now = new(...)
		return s.now
	end
	Runner.play = function(x) s.run = play(x); return s.run end
	w.ground = function(x, y, z)
		if s.now then return (s.now.course:floor(x, z, s.now.t, y)) end
		return 0
	end
	for i = 1, o.people or 1 do s.people[i] = w.player("P" .. i, { ["local"] = i == 1, id = 100 + i }) end
	w.boot("server/story/Main.server", "client/story/Main.client")
	s.data = function(i) return Data.get(s.people[i or 1]) end
	return s
end
return Play
