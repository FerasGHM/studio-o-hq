--!nocheck
-- A new player from the first second to the plaza, played by a bot that taps the real buttons of the real
-- screens: how long it takes, and that what they chose is what they get. Only Roblox itself is imitated.
local C = require("../lib/check")
local R = require("./roblox")
local World = require("./world")
local STORY = { story = true, guardian = true }
local w = World.new(R, { touch = true, modes = STORY })

local tapped = 0
local function read() w.pass(3) end -- a moment to look before every tap
w.start()
w.pass(2)
C.that("the client starts without warnings", #w.warnings == 0, w.warnings[1])
C.that("a new player starts in the Choice Room", w.world.showing == "room", tostring(w.world.showing))
C.that("the title screen is gone", w.gui:FindFirstChild("Veil") == nil)

-- Tries every element: walks there, uses each of its moves once.
local firstHit
for _, e in { "Fire", "Water", "Earth", "Air" } do
	read()
	w.tap("Go_" .. e); tapped += 1
	w.pass(0.5)
	for _, b in w.gui.Trial:GetDescendants() do
		if b.ClassName == "TextButton" and b.Name ~= "JUMP" then
			b.InputBegan:Fire({ UserInputType = w.env.Enum.UserInputType.Touch })
			w.pass(2.5)
			if not firstHit and w.hits > 0 then firstHit = w.now end
		end
	end
	C.that(e .. ": the practice buttons hold three skills and an ultimate", #w.gui.Trial.Frame:GetChildren() >= 6)
end
C.that("first hit within 60 seconds of joining", firstHit ~= nil and firstHit < 60, firstHit and string.format("%.0f s", firstHit) or "no hit")
-- A move that carries the player next to another dummy keeps the element in hand until it is over.
w.tap("Go_Air"); w.pass(2.5)
for _, b in w.gui.Trial:GetDescendants() do if b.ClassName == "TextButton" and string.find(string.lower(b.Name), "skystep") then b.InputBegan:Fire({ UserInputType = w.env.Enum.UserInputType.Touch }) end end
w.pass(0.1)
local earth = w.load("client/lobby/world/Room").Stands.Earth.dummy.Position
w.body.HumanoidRootPart.CFrame = w.env.CFrame.new(earth + w.env.Vector3.new(3, 3, 0))
w.pass(0.5)
C.that("a leap into another stand keeps the element", string.find(w.find("Choose").Text, "Air") ~= nil, w.find("Choose").Text)
w.pass(4)
C.that("staying there changes it", string.find(w.find("Choose").Text, "Earth") ~= nil, w.find("Choose").Text)
read()
w.tap("Go_Water"); w.pass(0.5)
w.tap("Choose"); read()
w.tap("Next"); w.pass(0.2)
C.that("two skills are chosen already: NEXT works at once", w.gui.Choice.Pick:FindFirstChild("Geyser") == nil and w.gui.Choice.Pick:FindFirstChild("Abyss") ~= nil)
w.tap("Back"); w.pass(0.2)
w.tap("Geyser"); w.pass(4)
w.tap("TideShell"); w.pass(4)
w.tap("TideWhip"); w.pass(4) -- a third one replaces the first
w.tap("Next"); read()
w.tap("Abyss"); w.pass(6)
w.tap("Next"); w.pass(1)
local d = w.save
C.that("the save holds what was chosen", d and d.start == "Water" and d.skills.TideShell and d.skills.TideWhip and not d.skills.Geyser and d.ults.Abyss == true)
C.that("the prologue was asked for", w.called.chapter == 1)
w.pass(20)
C.that("the lobby opens when the prologue cannot", w.world.showing == "lobby", tostring(w.world.showing))
C.that("the practice is over", w.gui:FindFirstChild("Trial") == nil and w.gui:FindFirstChild("Choice") == nil)
C.that("PLAY is on the screen", w.find("Play") ~= nil and w.find("Play").Visible)
-- The prologue lasts about two minutes in the bot simulation's timing; it is another place, so it is added here.
local PROLOGUE = 120
C.that("lobby reached in under 5 minutes, with the prologue", w.now + PROLOGUE < 300, string.format("%.0f s + %d s of prologue", w.now, PROLOGUE))

-- Back from the prologue: the mentor leads to the third skill, which costs what the prologue paid.
local w2 = World.new(R, { touch = true, modes = STORY, save = function(p) p.story.done.Prologue = 1; p.essence = 150 end })
w2.start()
w2.pass(3)
C.that("the mentor offers the guide first", w2.find("Speech") ~= nil and w2.find("Reply1").Text == "SHOW ME")
w2.tap("Reply2"); w2.pass(0.3)
C.that("skipping it is remembered", w2.save.settings.guided == true)
C.that("then the mentor speaks of the third skill", w2.find("Speech") ~= nil and w2.find("Reply1").Text ~= "SHOW ME")
w2.tap("Reply1"); w2.pass(0.5)
C.that("the altar opens at the own element", w2.find("Buy") ~= nil)
w2.tap("Buy"); w2.pass(0.2)
C.that("buying asks again", w2.save.essence == 150)
w2.tap("Buy"); w2.pass(0.5)
C.that("the third skill is bought and in the set", w2.save.essence == 0 and #w2.save.sets[1].skills == 3, w2.save.essence .. " left, " .. #w2.save.sets[1].skills .. " in the set")
C.that("then the mentor points at PLAY", w2.find("Speech") ~= nil and w2.find("Reply1").Text == "PLAY")
-- As released, without the story: straight from the choice to the lobby, the mentor and the third skill.
local w3 = World.new(R, { touch = true })
local choose = w3.answers.choose
w3.answers.choose = function(...) local v = choose(...); w3.save.essence = 150; return if type(v) == "table" and v.data then w3.answers.hello() else v end -- as server/common/Saves gives it (tests/game/run_released.luau)
w3.start(); w3.pass(2)
w3.tap("Go_Water"); w3.pass(0.5); w3.tap("Choose"); w3.pass(0.5)
w3.tap("Geyser"); w3.pass(4); w3.tap("TideShell"); w3.pass(4); w3.tap("Next"); w3.pass(0.5); w3.tap("Abyss"); w3.pass(6)
w3.tap("Next")
w3.pass(3)
C.that("without the story: straight on to the first battle", w3.called.play == 1 and w3.last[2] == "duel" and w3.world.showing == "room")
C.that("without the story: the Choice Room is counted once", w3.called.roomOpen == 1)
w3.pass(35)
C.that("without the story: when no battle opens, into the lobby, no prologue asked for", w3.called.chapter == nil and w3.world.showing == "lobby", tostring(w3.world.showing))
C.that("without the story: the mentor offers the guide", w3.find("Reply1") ~= nil and w3.find("Reply1").Text == "SHOW ME")
w3.tap("Reply2"); w3.pass(0.3); w3.tap("Reply1"); w3.pass(0.5); w3.tap("Buy"); w3.pass(0.2); w3.tap("Buy"); w3.pass(0.5)
C.that("without the story: the third skill is bought", w3.save.essence == 0 and #w3.save.sets[1].skills == 3)
C.that("without the story: no warnings", #w3.warnings == 0, w3.warnings[1])
-- Back from the first battle: no lesson again, straight to the third skill, once.
local w4 = World.new(R, { touch = true, save = function(p) p.essence = 350; p.fights = 1; p.learned.fight = true end })
w4.start(); w4.pass(3)
C.that("after the first battle: the third skill, not the guide", w4.find("Reply1") ~= nil and w4.find("Reply1").Text == "TAKE ME THERE", w4.find("Reply1") and w4.find("Reply1").Text)
-- Only taps on green buttons: the fewest a new player needs before the first battle.
local w5 = World.new(R, { touch = true })
w5.start(); w5.pass(2)
for _, b in { "Go_Fire", "Choose", "Next", "Next" } do w5.tap(b); w5.pass(0.5) end
C.that("four taps lead to the first battle", w5.called.play == 1 and #w5.save.sets[1].skills == 2 and w5.save.sets[1].ult ~= "")
C.that("no warnings", #w4.warnings + #w5.warnings == 0 and #w2.warnings == 0 and #w.warnings == 0, w2.warnings[1] or w.warnings[1])
C.done()
