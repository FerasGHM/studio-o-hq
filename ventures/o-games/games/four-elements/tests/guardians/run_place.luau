--!nocheck
-- Whole Guardian Fights in the real Story place, server and one player's screens, in the pretend Roblox of
-- tests/match. Test players fight through the real controls. Every Guardian once, then a loss, a revive and
-- somebody who leaves.   lune run tests/guardians/run_place.luau [name]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("../lib/check")
local World = require("../match/roblox")
local Host = require("../story/host")
require("./party") -- teaches the test player what a Guardian Fight asks for
local Pupil = require("../story/pupil")
local V3 = roblox.Vector3

local function open(o)
	local seats = {}
	for i = 1, o.seats or o.people do table.insert(seats, { team = 1, userId = 100 + i }) end
	local w = World.new({ seed = o.seed or 1, screen = o.screen, ticket = { kind = "guardian", mode = o.mode, seats = seats, source = "guardian", made = 0 } })
	local s = { w = w, said = {}, last = {}, people = {}, times = {}, gui = {} }
	w.heard = function(p, remote, kind, info)
		if remote == "Story" and p == s.people[1] then s.said[kind] = (s.said[kind] or 0) + 1; s.last[kind] = info end
	end
	local Data = w.server.load("server/common/Data")
	local Profile = w.server.load("shared/economy/Profile")
	local load = Data.load
	Data.load = function(p) load(p); Data.create(p, Profile.new("Water")) end
	s.data = function(i) return Data.get(s.people[i]) end
	w.server.load("server/story/guardians/gate/Times").write = function(id, guardian, level, seconds) table.insert(s.times, { id, guardian, level, seconds }) end
	local Stage = w.server.load("server/story/guardians/Stage")
	local new = Stage.new
	Stage.new = function(lib, opts)
		s.stage, s.team = new(lib, opts), opts.team
		if o.health then local f = s.stage.boss.f; f.maxHp *= o.health; f.hp = f.maxHp end
		return s.stage
	end
	for i = 1, o.people do s.people[i] = w.player("P" .. i, { ["local"] = i == 1, id = 100 + i }) end
	w.boot("server/story/Main.server", "client/story/Main.client")
	return s
end
-- Joins a test player to somebody's controls. brain = false: stands still.
local function drive(s, i, level)
	local p = s.people[i]
	local brain = Pupil.new(level, Host.rng(i), setmetatable({}, { __index = function() return 40 end }))
	local down = false
	local function press(kind, value) s.w.says(p, "Press", kind, value) end
	s.w.each(function(dt)
		local stage = s.stage
		if not stage or stage.run.result or not p.Character then return end
		local f = stage.fight.fighters[s.team[i]]
		local hum = p.Character.Humanoid
		if not f or f.state == "dead" then hum:Move(V3.zero); return end
		brain.guardians, brain.host = stage, { bosses = { stage.boss }, fight = stage.fight, half = 56 }
		local out = brain:input(stage.fight, f, stage.boss.f, dt)
		local go = V3.new(out.moveX, 0, out.moveZ)
		hum:Move(if go.Magnitude > 1 then go.Unit else go)
		if i ~= 1 then s.w.says(p, "Steer", math.clamp(out.moveX, -1, 1), math.clamp(out.moveZ, -1, 1), out.faceX, out.faceZ) end
		if out.faceX and (out.faceX ~= 0 or out.faceZ ~= 0) then local r = p.Character.HumanoidRootPart; r.CFrame = roblox.CFrame.lookAt(r.Position, r.Position + V3.new(out.faceX, 0, out.faceZ)) end
		if out.jump and hum.FloorMaterial ~= roblox.Enum.Material.Air then hum:ChangeState(roblox.Enum.HumanoidStateType.Jumping) end
		if (out.guard == true) ~= down then down = out.guard == true; press("guard", down) end
		if out.strike then press("strike", true) end
		if out.dash then press("dash", true) end
		if out.skill then press("skill", out.skill) end
		if out.ult then press("ult", true) end
	end)
end
local function untilEnd(s, limit)
	for _ = 1, limit do
		s.w.run(1)
		for _, g in s.w.me.PlayerGui:GetChildren() do s.gui[g.Name] = true end
		if s.said["end"] or #s.w.errors > 0 then break end
	end
end
local function clean(s, name)
	C.that(name .. ": nothing went wrong " .. tostring(s.w.errors[1] or ""), #s.w.errors == 0)
	C.that(name .. ": no complaints " .. tostring(s.w.warnings[1] or ""), #s.w.warnings == 0)
end

local TESTS = {}
for _, id in { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" } do
	TESTS[id] = function()
		-- Good players and a third of the health: every phase is seen without a long fight.
		local s = open({ mode = id .. ":Challenger", people = 2, health = 0.33 })
		drive(s, 1, 7); drive(s, 2, 7)
		untilEnd(s, 420)
		local e = s.last["end"] or {}
		C.that(string.format("%s: beaten  [%.0f s, %d signs of warning]", id, s.stage and s.stage.run.time or 0, s.said.telegraph or 0), e.won == true and (s.said.telegraph or 0) > 5)
		C.that(id .. ": all three parts were fought", s.stage.boss.phase == 3)
		C.that(id .. ": paid, with its look", e.paid and e.paid.essence > 0 and s.data(1).looks.owned[e.look] ~= nil and s.data(2).guardians[id .. ":Challenger"] ~= nil)
		C.that(id .. ": both times on the board", #s.times == 2)
		s.w.run(4)
		C.that(id .. ": the team's box, then the result", s.gui.Guardian and s.w.me.PlayerGui:FindFirstChild("GuardianEnd") ~= nil and not s.w.me.PlayerGui:FindFirstChild("Guardian"))
		clean(s, id)
	end
end
TESTS.Loss = function()
	local s = open({ mode = "ThunderRoc:Challenger", people = 1 })
	untilEnd(s, 600)
	local e = s.last["end"] or {}
	C.that("standing still loses after three knock-outs", e.won == false and e.why == "team" and s.stage.run.team[1].left <= 0)
	C.that("a loss gives no look", e.look == nil and next(s.data(1).guardians) == nil)
	s.w.run(4)
	C.that("still here until they choose", #s.w.trips == 0)
	s.w.run(100)
	C.that("then sent home", #s.w.trips == 1)
	clean(s, "Loss")
end
TESTS.Revive = function()
	local s = open({ mode = "FrostStag:Challenger", people = 2 })
	s.w.run(8)
	local fight, run = s.stage.fight, s.stage.run
	s.stage.boss.step = function() return {} end -- the Guardian waits
	local a, b = s.team[1], s.team[2]
	run.team[b].left = 1
	fight.fighters[b].hp, fight.fighters[b].state = 0, "dead"
	run:knocked(b)
	local root = s.people[2].Character.HumanoidRootPart
	s.people[1].Character:PivotTo(root.CFrame + V3.new(4, 0, 0))
	s.w.run(1.5)
	C.that("a sign over the fallen", s.w.workspace:FindFirstChild("ReviveRing") ~= nil)
	s.w.run(3.5)
	C.that("standing beside them brings them back with half their health", run.team[b].state == "up" and fight.fighters[b].state ~= "dead" and math.abs(fight.fighters[b].hp - fight.fighters[b].maxHp / 2) < 1)
	C.that("and the sign is gone", s.w.workspace:FindFirstChild("ReviveRing") == nil)
	s.w.leave(s.people[2])
	s.w.run(1)
	C.that("who leaves is out of the team, the fight goes on", run.team[b].state == "left" and run.result == nil and fight.fighters[a].state ~= "dead")
	clean(s, "Revive")
end
TESTS.Late = function()
	local s = open({ mode = "SandWyrm:Challenger", people = 1, seats = 2 })
	s.w.run(12)
	C.that("waits for the rest of the party", s.stage == nil)
	s.w.run(25)
	C.that("then starts with who is here, at their number", s.stage ~= nil and s.stage.run.rules.players == 1)
	clean(s, "Late")
end
local only = process.args[1]
for name, fn in TESTS do if not only or only == name then fn() end end
C.done()
