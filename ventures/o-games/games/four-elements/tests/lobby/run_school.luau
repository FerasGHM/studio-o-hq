--!nocheck
-- The how-to-play guide, played to the end by a bot that presses the battle's real buttons on a phone:
-- every step can be done, it is short, it can be skipped anywhere, and it opens by itself only once.
local C = require("../lib/check")
local R = require("./roblox")
local World = require("./world")
local Saves = require("./saves")

local function press(w, name, hold)
	local b = w.gui.FightHud:FindFirstChild(name, true)
	assert(b and w.seen(b), "no button " .. name)
	local up
	local input = { UserInputType = w.env.Enum.UserInputType.Touch, UserInputState = w.env.Enum.UserInputState.Begin }
	function input:GetPropertyChangedSignal() return { Connect = function(_, fn) up = fn; return { Disconnect = function() end } end } end
	b.InputBegan:Fire(input)
	w.pass(hold or 0.1)
	input.UserInputState = w.env.Enum.UserInputState.End
	if up then up() end
end
local function card(w)
	local g = w.gui:FindFirstChild("Coach")
	local l = g and g:FindFirstChildOfClass("Frame"):FindFirstChildOfClass("TextLabel")
	return l and l.Text or ""
end
-- Does what the card says. Returns the steps seen and the seconds taken.
local function play(w)
	local seen, from, said = {}, w.now, ""
	for _ = 1, 400 do
		if not w.gui:FindFirstChild("Coach") and #seen > 0 then break end
		local t = card(w)
		if t ~= said then said = t; if t ~= "Nice!" and t ~= "" then table.insert(seen, t); w.pass(1.5) end end -- time to look
		local root, hum = w.body.HumanoidRootPart, w.body:FindFirstChildOfClass("Humanoid")
		if string.find(t, "to move") then
			hum.MoveDirection = w.env.Vector3.new(0, 0, 1)
			for _ = 1, 10 do root.CFrame = root.CFrame + w.env.Vector3.new(0, 0, 0.5); w.pass(0.05) end
			hum.MoveDirection = w.env.Vector3.zero
		elseif string.find(t, "3 hits") then
			local foe = w.trial.foe()
			root.CFrame = w.env.CFrame.new(foe.Position + w.env.Vector3.new(0, 0, 4))
			press(w, "strike")
		elseif string.find(t, "GUARD") then press(w, "guard", 1.2)
		elseif string.find(t, "ULTIMATE") then press(w, "ult")
		elseif string.find(t, "other set") then press(w, "Set2")
		elseif string.find(t, "ESCAPE") then
			if string.find(string.upper(w.gui.FightHud:FindFirstChild("dash", true):FindFirstChildOfClass("TextLabel").Text), "ESCAPE") then press(w, "dash") else w.pass(0.05) end
		elseif string.find(t, "use a skill") then press(w, "skill1") end
		w.pass(0.1)
	end
	return seen, w.now - from
end

local w = World.new(R, { touch = true, save = Saves.new })
w.start(); w.pass(3)
C.that("a new player is offered the guide", w.find("Reply1").Text == "SHOW ME")
w.tap("Reply1"); w.pass(2)
C.that("the battle's own buttons are there, the lobby's are not", w.gui:FindFirstChild("FightHud") ~= nil and not w.seen(w.find("Play")))
local seen, time = play(w)
C.that("after the prologue: only what is new", #seen == 3, table.concat(seen, " | "))
C.that("the end says where to fight and where the powers are", w.find("Speech") ~= nil and w.find("Reply1").Text == "PLAY")
C.that("everything is put away", w.gui:FindFirstChild("FightHud") == nil and w.gui:FindFirstChild("Coach") == nil and not w.trial.on() and w.seen(w.find("Play")))
C.that("remembered, so it opens by itself once", w.save.settings.guided == true)
C.that("no warnings", #w.warnings == 0, w.warnings[1])

-- From the menu: all of it.
w.tap("Reply2"); w.pass(0.2)
w.load("client/lobby/Home").hush()
w.tap("Menu"); w.tap("Door_how"); w.pass(2)
seen, time = play(w)
C.that("from the menu: all seven steps", #seen == 7, table.concat(seen, " | "))
C.that("under two minutes, with time to look", time < 120, string.format("%.0f s", time))
C.that("still no warnings", #w.warnings == 0, w.warnings[1])

-- Skipped in the middle, and the body lost in the middle.
w.load("client/lobby/Home").hush()
w.tap("Menu"); w.tap("Door_how"); w.pass(2)
w.load("client/common/Coach").skip(); w.pass(0.3)
C.that("skip: out at once", w.gui:FindFirstChild("FightHud") == nil and w.gui:FindFirstChild("Coach") == nil and w.seen(w.find("Play")))
w.load("client/lobby/Home").hush()
w.tap("Menu"); w.tap("Door_how"); w.pass(2)
w.trial.close(); w.pass(0.5)
C.that("a lost body ends it cleanly", w.gui:FindFirstChild("Coach") == nil and w.seen(w.find("Play")))
C.that("no warnings at the end", #w.warnings == 0, w.warnings[1])
local again = World.new(R, { touch = true, save = function(p) Saves.new(p); p.settings.guided = true end })
again.start(); again.pass(3)
C.that("not offered a second time", not again.find("Reply1") or again.find("Reply1").Text ~= "SHOW ME")
C.done()
