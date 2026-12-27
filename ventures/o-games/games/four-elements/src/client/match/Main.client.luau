--!strict
-- The Match place on the player's side: fights, their results, and each arena's scenery. In a server
-- opened without a ticket it also shows the temporary home screen (Menu).
local Client = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Text = require(Shared.api.Text)
local Arenas = require(Shared.content.Arenas)
local Save = require(Client.common.Save)
local Toast = require(Client.common.Toast)
local FightClient = require(Client.common.FightClient)
local Ground = require(Client.fx.Ground)
local Menu = require(script.Parent.Menu)
local Results = require(script.Parent.Results)
local Life = require(script.Parent.stages.Life)
local Sceneries = require(script.Parent.Sceneries)

local leaving = false
local function leave()
	FightClient.stop()
	if FightClient.backdrop then
		task.spawn(Save.call, "home")
		Menu.home()
		return
	end
	if leaving then return end
	leaving = true
	-- Roblox may refuse a journey: ask again until this place closes.
	task.spawn(function()
		while true do
			Toast.show(Text.get("match.leaving"), 9)
			Save.call("home")
			task.wait(10)
		end
	end)
end
FightClient.ground = function(info)
	for _, a in Arenas do
		if a.id == info.arena then return a.grid, a.ground, Sceneries[a.id] end
	end
	return nil
end
FightClient.leave = leave
Toast.start()
require(Client.looks.Looks).start()
Life.start() -- before the fight itself, so an arena knows the round when it is built
FightClient.start(function(info) Results.show(info, leave) end)

-- The server says which kind it is once it has read its ticket.
while not workspace:GetAttribute("Host") do task.wait() end
if workspace:GetAttribute("Host") == "practice" then
	FightClient.backdrop = true
	Ground.build(Vector3.zero, Arenas[1].ground) -- the arena behind the menu
	Menu.boot()
else
	Save.load()
end
