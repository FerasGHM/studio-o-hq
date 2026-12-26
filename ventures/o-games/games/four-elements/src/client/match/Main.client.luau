--!strict
-- The Match place on the player's side: fights, their results, and each arena's scenery. In a server
-- opened without a ticket it also shows the temporary home screen (Menu).
local Client = script.Parent.Parent
local Shared = game:GetService("ReplicatedStorage").Shared
local Arenas = require(Shared.content.Arenas)
local Save = require(Client.common.Save)
local FightClient = require(Client.common.FightClient)
local Ground = require(Client.fx.Ground)
local Menu = require(script.Parent.Menu)
local Results = require(script.Parent.Results)
local Sceneries = require(script.Parent.Sceneries)

local function leave()
	task.spawn(Save.call, "home")
	FightClient.stop()
	if FightClient.backdrop then Menu.home() end
end
FightClient.ground = function(info)
	for _, a in Arenas do
		if a.id == info.arena then return a.grid, a.ground, Sceneries[a.id] end
	end
	return nil
end
FightClient.leave = leave
FightClient.start(function(info) Results.show(info, leave) end)

-- A private server id means a ticket brought us here, and the fight is about to start.
if game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0 then
	FightClient.backdrop = true
	Ground.build(Vector3.zero, Arenas[1].ground) -- the arena behind the menu
	Menu.boot()
else
	Save.load()
end
