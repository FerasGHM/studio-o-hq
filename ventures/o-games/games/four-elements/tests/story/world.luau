--!nocheck
-- The real Story place, server and one player's screens, in the pretend Roblox of tests/match.
--   local s = Play.open({ chapter = "Ash1", people = 1, save = function(d) end, seed = 1 })
--   s.w.run(5)   s.stage()   s.said[kind] = times a story message came to the first player   s.last[kind]
local roblox = require("@lune/roblox")
local World = require("../match/roblox")
local Course = require("../../src/shared/story/Course")
local Pupil = require("./pupil")
local V3 = roblox.Vector3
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
	if o.table then -- a chapter that is not in the game
		for _, side in { w.server, w.client } do side.load("shared/story/Book").ById[o.chapter] = o.table end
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
-- Joins the learning test player to somebody's controls. i = which person.
function Play.drive(s, i, level)
	local p = s.people[i]
	local brain = Pupil.new(level or 6, function() return math.random() end)
	local host = { bosses = {} }
	local down = false
	local function press(kind, value) s.w.says(p, "Press", kind, value) end
	brain.host = host
	s.w.each(function(dt)
		local stage = s.now
		if not stage or stage.over or not p.Character then return end
		host.stage, host.fight = stage, stage.fight
		host.half = if stage.chapter.ground then (stage.chapter.reach or 52) + 4 else nil
		local f = stage.players[i]
		if not f then return end
		local hum = p.Character.Humanoid
		if f.state == "dead" then hum:Move(V3.zero); return end
		local out = brain:input(stage.fight, f, nil, dt)
		local x, z = out.moveX, out.moveZ
		if stage.step.ride then -- sideways and up become the stick's two directions
			local _, dx, dz = Course.point(stage.step.route, stage.riders[f.id].s)
			local a, b = out.steer or 0, out.climb or 0
			x, z = -dz * a + dx * b, dx * a + dz * b
		end
		local go = V3.new(x, 0, z)
		hum:Move(if go.Magnitude > 1 then go.Unit else go)
		if i ~= 1 then s.w.says(p, "Steer", math.clamp(x, -1, 1), math.clamp(z, -1, 1), out.faceX, out.faceZ) end
		if out.faceX and (out.faceX ~= 0 or out.faceZ ~= 0) then local r = p.Character.HumanoidRootPart; r.CFrame = roblox.CFrame.lookAt(r.Position, r.Position + V3.new(out.faceX, 0, out.faceZ)) end
		if out.jump and hum.FloorMaterial ~= roblox.Enum.Material.Air then hum:ChangeState(roblox.Enum.HumanoidStateType.Jumping) end
		if (out.guard == true) ~= down then down = out.guard == true; press("guard", down) end
		if out.strike then press("strike", true) end
		if out.dash then press("dash", true) end
		if out.skill then press("skill", out.skill) end
		if out.ult then press("ult", true) end
		if out.swap then press("swap", if type(out.swap) == "number" then out.swap else 1) end
	end)
end
return Play
