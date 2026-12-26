--!strict
-- The Match place on the player's side. For now also the home screen of the first test version;
-- stream 4 replaces Menu with the round and result screens once the lobby exists.
local Client = script.Parent.Parent
require(Client.common.Platform).start()
local Map = require(game:GetService("ReplicatedStorage").Shared.rules.Map)
local FightClient = require(Client.common.FightClient)
local Ground = require(Client.fx.Ground)
local Menu = require(script.Parent.Menu)

FightClient.backdrop = true
FightClient.start(Menu.result)
Ground.build(Vector3.zero, Map.baseAt) -- the arena behind the menu
Menu.boot()
