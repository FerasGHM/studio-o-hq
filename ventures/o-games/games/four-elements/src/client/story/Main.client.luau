--!strict
-- The Story place on the player's side. Owner: story (stream 9).
local Client = script.Parent.Parent
require(Client.common.Platform).start()
local Save = require(Client.common.Save)

Save.load()
