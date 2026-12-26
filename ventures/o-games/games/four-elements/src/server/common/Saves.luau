--!strict
-- The save requests every place answers: first element, buying with Essence, building sets, settings.
-- Owner: economy (stream 2).
local Shared = game:GetService("ReplicatedStorage").Shared
local Economy = require(Shared.economy.Economy)
local Profile = require(Shared.economy.Profile)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Data = require(script.Parent.Data)
local Saves = {}
local SETTINGS = { music = "boolean", sound = "boolean", motion = "boolean", flashes = "boolean", standardLooks = "boolean", quality = "number", controls = "number" }

-- `inFight` tells whether the player is in a fight now; saves are not changed during one.
function Saves.start(inFight: (Player) -> boolean)
	Actions.on("hello", function(p)
		local until_ = os.clock() + 55
		while not Data.loaded(p) and p.Parent and os.clock() < until_ do task.wait(0.1) end
		return if Data.loaded(p) then Data.view(p) else false
	end)
	Actions.on("choose", function(p, element, picks, ult)
		local new = if Data.loaded(p) and not Data.get(p) then Profile.new(element, picks, ult) else nil
		if new and Data.create(p, new) then Analytics.log(p, "element_chosen", { element = element }) end
		return Data.view(p)
	end)
	Actions.on("buy", function(p, item, picks)
		local d = Data.get(p)
		if d and not inFight(p) then
			local cost, first = Economy.price(d, item), next(d.bought) == nil
			if Data.change(p, function(save) return Economy.buy(save, item, os.time(), picks) end) then
				Data.saveSoon(p)
				Analytics.log(p, "essence_out", { item = item, essence = cost })
				if first then Analytics.log(p, "first_purchase", { item = item }) end
			end
		end
		return Data.view(p)
	end)
	Actions.on("setSave", function(p, slot, set)
		if not inFight(p) and Data.get(p) then Data.change(p, function(d) return Economy.saveSet(d, slot, set) end) end
		return Data.view(p)
	end)
	Actions.on("setting", function(p, key, value)
		if SETTINGS[key] ~= type(value) or not Data.get(p) then return false end
		Data.change(p, function(d) d.settings[key] = value end)
		return true
	end)
end
return Saves
