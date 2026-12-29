--!strict
-- The Lobby place on the player's side. Owner: lobby (stream 6).
local Client = script.Parent.Parent
require(Client.common.Platform).start()
require(script.Parent.Lobby).start()
