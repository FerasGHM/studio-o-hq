--!strict
-- How to play: the first fight's own lesson (rules/Lesson, common/Coach) on a dummy in the player's temple,
-- on this device only. Under two minutes, can be skipped at every step, and opens again from the menu.
--   School.start("full" | "short", after?)   short: only what the first fight has not taught
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Skills = require(Shared.content.Skills)
local Layout = require(Shared.lobby.Layout)
local Lesson = require(Shared.rules.Lesson)
local Client = script.Parent.Parent
local Coach = require(Client.common.Coach)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Home = require(script.Parent.Home)
local Nav = require(script.Parent.Nav)
local Panel = require(script.Parent.Panel)
local School = {}
local say = Panel.say
local running: {}? = nil

-- What the player holds: their own first set, and another element beside it, so switching can be shown
-- to someone who owns one set only.
local function kit(d: any): any
	local mine = if d.tester and d.tester.on then d.tester.sets else d.sets
	local sets = {}
	for i, s in mine do if i <= 2 then sets[i] = { skills = table.clone(s.skills), ult = s.ult, lead = s.lead, name = "" } end end
	if sets[1].ult == "" then sets[1].ult = Skills.of("ult", sets[1].lead, "basic")[1] end
	if not sets[2] then
		local e = if sets[1].lead == "Fire" then "Water" else "Fire"
		sets[2] = { skills = Skills.of("skill", e, "basic"), ult = Skills.of("ult", e, "basic")[1], lead = e, name = "" }
	end
	return { sets = sets }
end
-- Once seen or skipped, it does not open by itself again.
function School.seen()
	local d = Save.data()
	if d.settings.guided then return end
	d.settings.guided = true
	task.spawn(Save.call, "setting", "guided", true)
end
function School.on(): boolean return running ~= nil end

function School.start(kind: string, after: (() -> ())?)
	if running then return end
	Panel.close()
	Home.hush()
	local d = Save.data()
	local e = d.start
	local me = {}
	local drill = { drill = "stand" }
	local lesson: Lesson.Lesson
	local found: RBXScriptConnection
	local function stop(skipped: boolean)
		if running ~= me then return end
		running = nil
		found:Disconnect()
		Coach.close()
		Nav.leave()
		School.seen()
		-- One line each: where to fight, where the powers are.
		Home.speak(Layout.Temples[e].mentor, Ui.TINT[e], say(if skipped then "schoolSkipped" else "schoolDone"), {
			{ text = say("play"), main = true, fn = function() Home.hush(); Bus.fire("open", "play") end },
			{ text = say("goOn"), fn = function() Home.hush(); if after then after() end end },
		})
	end
	if not Nav.practise(e, kit(d), drill, function(fight, events, input, dt)
		if running ~= me then return end
		local said = lesson:step(fight, events, input, dt)
		if not said then return end
		if said.step == "end" then stop(false) else Coach.say(said) end
	end, function() stop(true) end) then
		if after then after() end
		return
	end
	running = me
	lesson = Lesson.new(if kind == "short" then "rest" else "guide", 1, drill)
	Coach.connect(function() stop(true) end)
	found = Net.Queue.OnClientEvent:Connect(function(what) if what == "found" then stop(true); Home.hush() end end)
end
return School
