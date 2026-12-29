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

-- A new player's whole first visit in the version without the story, on the real buttons: the first element, the
-- guide, the practice, the third skill and the way into the first battle.
do
	local v = World.new(R, { touch = true })
	local choose = v.answers.choose
	v.answers.choose = function(...) choose(...); v.save.essence = 150; return v.answers.hello() end -- as common/Saves gives it
	v.start(); v.pass(2)
	v.tap("Go_Earth"); v.pass(0.5); v.tap("Choose"); v.pass(0.5)
	v.tap("Pillar"); v.pass(4); v.tap("Bulwark"); v.pass(4); v.tap("Next"); v.pass(0.5); v.tap("Upheaval"); v.pass(6); v.tap("Next"); v.pass(35) -- the first battle does not open here
	C.that("first visit: from the choice into the lobby, with the guide on offer", v.world.showing == "lobby" and v.called.chapter == nil and v.find("Reply1") ~= nil and v.find("Reply1").Text == "SHOW ME")
	v.tap("Reply1"); v.pass(2)
	-- Roblox shows its jump arrow again by itself, on top of STRIKE.
	local jump = v.make("TextButton", "JumpButton")
	local touch = v.make("ScreenGui", "TouchGui"); touch.Parent = v.gui
	jump.Parent = touch; v.gui.DescendantAdded:Fire(jump); v.pass(0.1)
	local first = jump.Visible
	jump.Visible = true; v.pass(0.1)
	C.that("first visit: Roblox's jump arrow stays away while practising", first == false and jump.Visible == false)
	local steps, took = play(v)
	C.that("first visit: and is back afterwards", jump.Visible == true)
	C.that("first visit: all seven steps are taught", #steps == 7, table.concat(steps, " | "))
	C.that("first visit: in under two minutes", took < 120, string.format("%.0f s", took))
	C.that("first visit: the end offers a battle", v.find("Reply1") ~= nil and v.find("Reply1").Text == "PLAY" and v.save.settings.guided == true)
	v.tap("Reply2"); v.pass(0.5)
	C.that("first visit: then the mentor leads to the third skill", v.find("Reply1") ~= nil and v.find("Reply1").Text ~= "PLAY")
	v.tap("Reply1"); v.pass(0.5); v.tap("Buy"); v.pass(0.2); v.tap("Buy"); v.pass(0.5)
	C.that("first visit: which the player can pay", #v.save.sets[1].skills == 3 and v.save.essence == 0)
	C.that("first visit: and to PLAY", v.find("Reply1") ~= nil and v.find("Reply1").Text == "PLAY")
	v.tap("Reply1"); v.pass(0.3); v.tap("Mode_duel"); v.pass(0.3)
	C.that("first visit: which looks for a battle", v.called.play == 2 and v.last[2] == "duel")
	C.that("first visit: no warnings", #v.warnings == 0, v.warnings[1])
end

-- From the menu: all of it.
w.tap("Reply2"); w.pass(0.2)
w.load("client/lobby/Home").hush()
w.tap("Menu"); w.tap("Door_how"); w.tap("Practice"); w.pass(2)
seen, time = play(w)
C.that("from the menu: all seven steps", #seen == 7, table.concat(seen, " | "))
C.that("under two minutes, with time to look", time < 120, string.format("%.0f s", time))
C.that("still no warnings", #w.warnings == 0, w.warnings[1])

-- Skipped in the middle, and the body lost in the middle.
w.load("client/lobby/Home").hush()
w.tap("Menu"); w.tap("Door_how"); w.tap("Practice"); w.pass(2)
w.load("client/common/Coach").skip(); w.pass(0.3)
C.that("skip: out at once", w.gui:FindFirstChild("FightHud") == nil and w.gui:FindFirstChild("Coach") == nil and w.seen(w.find("Play")))
w.load("client/lobby/Home").hush()
w.tap("Menu"); w.tap("Door_how"); w.tap("Practice"); w.pass(2)
w.trial.close(); w.pass(0.5)
C.that("a lost body ends it cleanly", w.gui:FindFirstChild("Coach") == nil and w.seen(w.find("Play")))
C.that("no warnings at the end", #w.warnings == 0, w.warnings[1])
local again = World.new(R, { touch = true, save = function(p) Saves.new(p); p.settings.guided = true end })
again.start(); again.pass(3)
C.that("not offered a second time", not again.find("Reply1") or again.find("Reply1").Text ~= "SHOW ME")

-- Wherever the player walks in a temple's ring: the picture turns to the dummy, both are in it, and no scenery
-- of any temple stands between them and the camera. With the real camera.
local r = World.new(R, { touch = true, view = w.env.Vector2.new(852, 393), save = function(p) Saves.new(p); p.settings.guided = true end })
r.start(); r.pass(3)
local V3, CF, Layout = r.env.Vector3, r.env.CFrame, r.load("shared/lobby/Layout")
local parts = {}
for _, p in r.workspace:GetDescendants() do
	if p:IsA("BasePart") and p.Transparency < 0.9 and p.Name ~= "Floor" and not p:FindFirstAncestorWhichIsA("Model") then table.insert(parts, p) end
end
local function blocked(from, to)
	for i = 0, 24 do
		local at = from:Lerp(to, i / 25)
		for _, p in parts do
			if (p.Position - at).Magnitude > p.Size.Magnitude / 2 + 0.3 then continue end
			local q = p.CFrame:PointToObjectSpace(at)
			if math.abs(q.X) < p.Size.X / 2 + 0.2 and math.abs(q.Y) < p.Size.Y / 2 + 0.2 and math.abs(q.Z) < p.Size.Z / 2 + 0.2 then return true end
		end
	end
	return false
end
local cam, away, hid, turned = r.workspace.CurrentCamera, {}, {}, 0
for e, t in Layout.Temples do
	assert(r.load("client/lobby/Nav").practise(e, { sets = { { skills = {}, ult = "", lead = e } } }, { drill = "stand" }, function() end, function() end))
	local x, z = Layout.at(t.way, 0, Layout.RING.out)
	local root, foe = r.body.HumanoidRootPart, r.trial.foe()
	for _, out in { 3, 8, 13, 17 } do for a = 0, 7 do
		root.CFrame = CF.new(x + math.cos(a * math.pi / 4) * out, foe.Position.Y, z + math.sin(a * math.pi / 4) * out)
		r.pass(2)
		local where = string.format("%s %d %d", e, out, a)
		for _, b in { root, foe } do
			local p = cam.CFrame:PointToObjectSpace(b.Position)
			local up = math.tan(math.rad(cam.FieldOfView / 2))
			if p.Z > -2 or math.abs(p.X / p.Z) > up * 852 / 393 or math.abs(p.Y / p.Z) > up then table.insert(away, where) end
			if blocked(cam.CFrame.Position, b.Position) then table.insert(hid, where) end
		end
		local to = (foe.Position - root.Position) * V3.new(1, 0, 1)
		if to.Magnitude > 1 and root.CFrame.LookVector:Dot(to.Unit) > 0.95 then turned += 1 end
	end end
	r.load("client/lobby/Nav").leave(); r.pass(0.2)
end
C.that("the scenery was really looked at", #parts > 500, tostring(#parts))
C.that("player and dummy are always in the picture", #away == 0, table.concat(away, ", "))
C.that("no scenery hides them", #hid == 0, table.concat(hid, ", "))
C.that("the player always faces the dummy", turned == 128, turned .. " of 128")
C.that("afterwards the usual camera is back", cam.CameraType == r.env.Enum.CameraType.Custom)
C.done()
