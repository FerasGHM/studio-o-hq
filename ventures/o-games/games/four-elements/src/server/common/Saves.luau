--!strict
-- The save requests every place answers: first element, buying with Essence, building sets, settings.
-- Owner: economy (stream 2).
local Shared = game:GetService("ReplicatedStorage").Shared
local Text = require(Shared.api.Text)
local Economy = require(Shared.economy.Economy)
local Profile = require(Shared.economy.Profile)
local Pay = require(Shared.content.Pay)
local Picks = require(Shared.story.Picks)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Config = require(script.Parent.Config)
local Data = require(script.Parent.Data)
local Saves = {}
local SETTINGS = { music = "boolean", sound = "boolean", motion = "boolean", flashes = "boolean", standardLooks = "boolean", guided = "boolean", quality = "number", controls = "number" }

-- `inFight` tells whether the player is in a fight now; saves are not changed during one.
function Saves.start(inFight: (Player) -> boolean)
	Actions.on("hello", function(p)
		local until_ = os.clock() + 55
		while not Data.loaded(p) and p.Parent and os.clock() < until_ do task.wait(0.1) end
		return if Data.loaded(p) then Data.view(p) else false
	end)
	Actions.on("roomOpen", function(p)
		if Data.loaded(p) and not Data.get(p) then Analytics.log(p, "room_open") end
		return true
	end)
	Actions.on("choose", function(p, element, picks, ult)
		local new = if Data.loaded(p) and not Data.get(p) then Profile.new(element, picks, ult) else nil
		-- The prologue pays for the third skill; without the story the player starts with that much.
		if new and not Config.on("story") then new.essence += Pay.story.prologue end
		if new then Data.create(p, new) end
		return Data.view(p)
	end)
	Actions.on("buy", function(p, item, picks)
		local good, why = false, "busy" :: string?
		if Data.get(p) and not inFight(p) then
			-- An element without a choice of skills comes with its first two, and the choice stays open ("claim").
			local kind, id = Economy.split(item)
			local later = kind == "element" and (picks == nil or #picks == 0)
			good, why = Data.change(p, function(save)
				local bought, no = Economy.buy(save, item, os.time(), if later then nil else picks)
				if bought and later then Picks.offer(save, id) end
				return bought, no
			end)
			if good then Data.saveSoon(p) end
		end
		local view = Data.view(p)
		if not good then view.why = why end
		return view
	end)
	Actions.on("setSave", function(p, slot, set)
		if not inFight(p) and Data.get(p) then Data.change(p, function(d) return Economy.saveSet(d, slot, set) end) end
		return Data.view(p)
	end)
	-- The private test version; Profile refuses both anywhere else.
	Actions.on("test", function(p, on)
		if not inFight(p) and Data.get(p) then Data.change(p, function(d) return Profile.test(d, on) end) end
		return Data.view(p)
	end)
	Actions.on("testSave", function(p, slot, set)
		if not inFight(p) and Data.get(p) then Data.change(p, function(d) return Profile.testSave(d, slot, set) end) end
		return Data.view(p)
	end)
	Actions.on("startOver", function(p)
		if inFight(p) or not Data.startOver(p) then return false end
		-- Out and in again: everything in this place still knows the old player.
		p:Kick(Text.get("platform.startedOver"))
		return true
	end)
	Actions.on("setting", function(p, key, value)
		if SETTINGS[key] ~= type(value) or not Data.get(p) then return false end
		Data.change(p, function(d) d.settings[key] = value end)
		return true
	end)
end
return Saves
