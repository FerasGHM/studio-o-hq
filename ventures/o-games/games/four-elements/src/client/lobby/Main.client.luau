--!strict
-- The Lobby place on the player's side. Owner: lobby (stream 6).
local Client = script.Parent.Parent
require(Client.common.Platform).start()
local Save = require(Client.common.Save)

Save.load()
