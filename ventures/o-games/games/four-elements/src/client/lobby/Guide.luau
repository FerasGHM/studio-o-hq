--!strict
-- Straight after the prologue, or after the first element when the story is off: the player's mentor walks
-- them to the Altar of Skills in their own temple, where the third basic skill costs exactly what the player has by then. After that PLAY takes over.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Flags = require(Shared.content.Flags)
local Skills = require(Shared.content.Skills)
local Economy = require(Shared.economy.Economy)
local Layout = require(Shared.lobby.Layout)
local Client = script.Parent.Parent
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Home = require(script.Parent.Home)
local Panel = require(script.Parent.Panel)
local School = require(script.Parent.School)
local World = require(script.Parent.World)
local Plaza = require(script.Parent.world.Plaza)
local Guide = {}
local say = Panel.say
local Y = Layout.COURT.floor

-- The third basic skill of the first element, while it is the next thing to do.
function Guide.third(d: any): string?
	if not d or d.fights > 0 or Flags.modes.story and not d.story.done.Prologue then return nil end
	for _, id in Skills.of("skill", d.start, "basic") do
		local cost = Economy.price(d, "skill:" .. id)
		if cost and d.essence >= cost then return id end
	end
	return nil
end
-- Where this player arrives: by their own temple while the mentor waits for them, else beside the Bell.
function Guide.spawn(d: any): CFrame
	if Guide.third(d) then return Plaza.frame(Layout.Temples[d.start].way, 0, 104, Y + 3.2) end
	-- Around the steps, facing the Battle Gate, never two players on one spot.
	local a = (Players.LocalPlayer.UserId % 12) / 12 * math.pi * 2
	local at, w = Vector3.new(math.cos(a) * 25, 3.4, math.sin(a) * 25), Layout.Ways.battle
	return CFrame.lookAt(at, at + Vector3.new(w.x, 0, w.z))
end

-- First the guide, for everyone who has not seen it; then the third skill.
function Guide.start()
	local d = Save.data()
	if d.settings.guided or d.fights >= Home.NEW then Guide.skill(); return end
	Home.speak(Layout.Temples[d.start].mentor, Ui.TINT[d.start], say("schoolOffer"), {
		{ text = say("showMe"), main = true, fn = function() School.start(if d.learned.fight or d.story.done.Prologue then "short" else "full", Guide.skill) end },
		{ text = say("skip"), fn = function() Home.hush(); School.seen(); Guide.skill() end },
	})
end
function Guide.skill()
	local d = Save.data()
	local id = Guide.third(d)
	if not id then
		if d.fights < Home.NEW then Home.toast(say("welcome")) end
		return
	end
	local e = d.start
	local t, tint = Layout.Temples[e], Ui.TINT[e]
	-- Lights on the floor, running to the altar.
	local lights = Instance.new("Folder")
	lights.Name, lights.Parent = "GuideLights", workspace
	local list: { BasePart } = {}
	for i = 1, 8 do
		local p = Ui.make("Part", lights, { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = tint, Size = Vector3.new(2.4, 0.2, 1.4), CFrame = Plaza.frame(t.way, 15.5, 108 + i * 5, Y + 0.3) })
		if i >= 7 then p.CFrame = Plaza.frame(t.way, if i == 7 then 12 else 7, 108 + i * 6, Y + 0.3) end
		table.insert(list, p)
	end
	local stop: () -> ()
	local function open()
		Home.hush()
		World.place(Plaza.frame(t.way, 0, Layout.ALTAR.out - 9, Y + 3.2))
		Bus.fire("open", "skills", e)
	end
	Home.speak(t.mentor, tint, say("guideAltar_" .. e, { skill = Skills.ById[id].name }), {
		{ text = say("takeMe"), main = true, fn = open },
		{ text = say("later"), fn = function() Home.hush(); stop() end },
	})
	local running = true
	local off = Bus.on("profile", function(new)
		if running and new.skills[id] then
			stop()
			Panel.close()
			Home.speak(t.mentor, tint, say("guidePlay"), { { text = say("play"), main = true, fn = function() Home.hush(); Bus.fire("open", "play") end }, { text = say("later"), fn = Home.hush } })
		elseif running and not Guide.third(new) then stop() end
	end)
	function stop()
		if not running then return end
		running = false
		off()
		lights:Destroy()
	end
	task.spawn(function()
		while running do
			local now = os.clock()
			for i, p in list do p.Transparency = 0.15 + 0.7 * ((i / #list - now * 0.9) % 1) end
			task.wait()
		end
	end)
end
return Guide
