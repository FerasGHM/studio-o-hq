--!nocheck
-- What a blow does to a body: it throws the victim whoever stands in the way, nobody jumps out of it,
-- and a message that arrives late does not undo it.
local C = require("../lib/check")
local Hands = require("./players")
local Room = require("./room")
local World = require("./roblox")

-- Bodies: three in a row, the one in the middle faces the one on its right.
do
	local w = World.new({ seed = 3 })
	local V3, CF = w.roblox.Vector3, w.roblox.CFrame
	local Push, Bodies = w.server.load("shared/body/Push"), w.server.load("server/fight/Bodies")
	local list = {}
	w.task.spawn(function() for i = 1, 3 do list[i] = Bodies.bot("Earth", "B" .. i, w.server.env.Random.new(i)) end end)
	w.booted = true
	w.run(1)
	local left, middle, right = list[1], list[2], list[3]
	Push.attach(middle, right)
	local function far(x, by, pull)
		left.HumanoidRootPart.CFrame, middle.HumanoidRootPart.CFrame, right.HumanoidRootPart.CFrame = CF.new(-3.8, 3, 0), CF.new(0, 3, 0), CF.new(3.8, 3, 0)
		Push.hit(middle, x, 0, 0, by, pull)
		w.run(0.21)
		return middle.HumanoidRootPart.Position.X
	end
	C.that("your own lunge stops in front of your opponent", math.abs(far(60)) < 1.1, far(60))
	C.that("a blow from behind carries you past them", far(60, left) > 9, far(60, left))
	C.that("a blow from them carries you away", far(-60, right) < -9, far(-60, right))
	C.that("a pull ends in front of the one who pulls", math.abs(far(60, right, true)) < 1.1, far(60, right, true))
	C.that("no errors", #w.errors == 0, w.errors[1])

	-- The rules say who struck, and what is a pull.
	local Fight, Arena, Moves = w.server.load("shared/rules/Fight"), w.server.load("shared/rules/Arena"), w.server.load("shared/rules/Moves")
	local function struck(id, dist)
		local fight = Fight.new(Arena.new(30, 30, function() return "Stone" end), function() return 0.5 end)
		local kit = { sets = { { skills = { id }, ult = "", lead = Moves.ById[id].element, name = "" } } }
		local a, b = fight:add(1, kit), fight:add(2, kit)
		a.x, b.x = -dist / 2, dist / 2
		a.fx, a.fz, b.fx, b.fz, a.grounded, b.grounded = 1, 0, -1, 0, true, true
		for n = 1, 120 do
			for _, e in fight:step(1 / 60, { { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, skill = if n == 2 then 1 else nil }, { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0 } }) do
				if e.type == "impulse" and e.id == b.id then return e, a end
			end
		end
		return nil
	end
	local push, a = struck("GustPalm", 5)
	C.that("a blow names who struck", push and push.from == a.id and push.pull == nil and push.x > 0)
	local pull, a2 = struck("Undertow", 9)
	if not pull or pull.x >= 0 then pull, a2 = struck("TideWhip", 9) end
	C.that("a pull says that it is one", pull and pull.from == a2.id and pull.pull == true and pull.x < 0, pull and pull.x)

	-- What a blow that hurts nobody met: someone who cannot be hurt, or a raised wall
	local function seen(id, dist, set)
		local arena = Arena.new(30, 30, function() return "Stone" end)
		local fight = Fight.new(arena, function() return 0.5 end)
		local kit = { sets = { { skills = { id }, ult = "", lead = Moves.ById[id].element, name = "" } } }
		local a, b = fight:add(1, kit), fight:add(2, kit)
		a.x, b.x = -dist / 2, dist / 2
		a.fx, a.fz, b.fx, b.fz, a.grounded, b.grounded = 1, 0, -1, 0, true, true
		local out = { safe = {}, wallhit = {}, wallbreak = {}, hit = {} }
		for n = 1, 150 do
			set(b, arena)
			for _, e in fight:step(1 / 60, { { moveX = 0, moveZ = 0, faceX = 1, faceZ = 0, skill = if n == 2 then 1 else nil }, { moveX = 0, moveZ = 0, faceX = -1, faceZ = 0 } }) do
				if out[e.type] then table.insert(out[e.type], e) end
			end
		end
		return out, a, b
	end
	local got, a3, b3 = seen("GustPalm", 5, function(b) b.invuln = 1 end)
	local e = got.safe[1]
	C.that("a blow on someone who is safe is told once", #got.safe == 1 and e.id == b3.id and e.from == a3.id and e.move == "GustPalm" and #got.hit == 0, #got.safe)
	got = seen("GustPalm", 5, function(b) b.invuln, b.state, b.t = 1, "down", 0 end)
	C.that("not on someone who lies on the ground", #got.safe == 0, #got.safe)
	got = seen("GustPalm", 5, function() end)
	C.that("not on an ordinary hit", #got.safe == 0 and #got.wallhit == 0 and #got.hit > 0)
	local function wall(hp) return function(_, arena) local c = arena:indexAt(0, 0); arena.cells[c].wall = hp end end
	local shot = nil
	for id, m in Moves.ById do if m.shape.kind == "proj" and not m.breaksGuard and not m.ultimate and (shot == nil or id < shot) then shot = id end end
	for _, id in { "GustPalm", shot } do
		got, a3 = seen(id, 9, wall(1000))
		e = got.wallhit[1]
		C.that(id .. ": a wall that stands is told", e and #got.wallhit == 1 and e.cell and e.from == a3.id and e.move == id and #got.wallbreak == 0 and #got.hit == 0, #got.wallhit)
		got = seen(id, 9, wall(1))
		C.that(id .. ": a wall that breaks is only told as broken", #got.wallbreak > 0 and #got.wallhit == 0, #got.wallbreak .. " " .. #got.wallhit)
	end

	-- A snapshot from before the blow
	local Guess = w.server.load("shared/rules/Guess")
	local g = Guess.new(1, { sets = { { skills = {}, ult = "", lead = "Fire", name = "" } } })
	local function snap(state) return { state = state, energy = 100, ult = 0, cds = {}, dash = 0, set = 1, element = "Fire" } end
	g:snapshot(snap("startup"), 1)
	g:event({ type = "hit", id = 1, from = 2 }, 1.1)
	g:snapshot(snap("startup"), 1.12, true)
	C.that("an older snapshot does not end a stun", g.state == "stun" and g:held())
	g:snapshot(snap("idle"), 1.5)
	C.that("a newer one does", g.state == "idle" and not g:held())
end

-- On a real screen: jumping is off exactly while you cannot act.
do
	local w, P = Room.open({ mode = "duel", people = 2, seed = 22 })
	w.run(60, function() return Hands.last(w, P[1], "start") ~= nil end)
	w.run(4)
	local Client = w.client.load("client/common/FightClient")
	local Jump = w.roblox.Enum.HumanoidStateType.Jumping
	local free, bound, wrong = 0, 0, 0 -- wrong: a frame or two when an escape is known before the next snapshot
	for _ = 1, 1500 do
		w.run(1 / 60)
		local info = Client.info()
		if not info or info.over then break end
		local on = P[1].Character.Humanoid:GetStateEnabled(Jump)
		local stuck = info.state == "stun" or info.state == "knocked" or info.state == "down"
		if stuck then bound += 1; if on then wrong += 1 end elseif on then free += 1 end
	end
	C.that("no jump while stunned or lying", bound > 20 and wrong <= 3 and free > 100, bound .. " bound, " .. wrong .. " wrong, " .. free .. " free")
	w.run(300, Room.over(w, P[1]))
	w.run(4)
	C.that("jumping is back after the fight", P[1].Character.Humanoid:GetStateEnabled(Jump))
	C.that("no errors, no warnings", #w.errors + #w.warnings == 0, w.errors[1] or w.warnings[1])
end
-- The view never flips between two enemies, whatever the choice says; a lock works at once.
do
	local w, P = Room.open({ mode = "brawl", source = "pad", people = 1, bots = 3, seed = 23, still = { true } })
	w.run(60, function() return Hands.last(w, P[1], "start") ~= nil end)
	w.run(4)
	local Target, Push, Client = w.client.load("client/common/Target"), w.client.load("shared/body/Push"), w.client.load("client/common/FightClient")
	local info = Client.info()
	local pick, aim, n, faced = Target.pick, Push.aim, 0, {}
	local two = {}
	for id in info.fighters do if id ~= info.you and #two < 2 then table.insert(two, id) end end
	function Target.pick(_, _, _, _, _, _, lock) n += 1; return lock or two[n % 2 + 1] end
	function Push.aim(me, foe) if me == info.fighters[info.you].model then table.insert(faced, { t = w.t, foe = foe }) end; return aim(me, foe) end
	local long, back = 1e9, 1e9
	for _ = 1, 600 do
		w.run(1 / 60)
		for id, s in info.states do if id ~= info.you and s.state == "dead" then n = -1e9 end end
		if n < 0 then break end -- a knockout may turn the view at any time
	end
	for i = 2, #faced do
		long = math.min(long, faced[i].t - faced[i - 1].t)
		if i > 2 and faced[i].foe == faced[i - 2].foe then back = math.min(back, faced[i].t - faced[i - 1].t) end
	end
	C.that("an enemy keeps the view for a while", n > 40 and #faced >= 2 and long > 0.85, string.format("%d choices, %d turns, shortest %.2f s", n, #faced, long))
	C.that("the one just left does not get it straight back", back > 2.1, string.format("%.2f s", back))
	Target.pick = pick
	local before = #faced
	for _ = 1, 3 do w.services.UserInputService.InputBegan:Fire({ UserInputType = w.roblox.Enum.UserInputType.Keyboard, KeyCode = w.roblox.Enum.KeyCode.T }, false) end
	C.that("changing the lock turns at once", #faced >= before + 3, #faced - before)
	C.that("no errors", #w.errors == 0, w.errors[1])
end
C.done()
