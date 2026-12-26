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
C.done()
