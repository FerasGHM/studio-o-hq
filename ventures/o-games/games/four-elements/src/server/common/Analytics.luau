--!strict
-- What happens in the game, sent to Roblox analytics. Stream 3 fills this in; the names are fixed
-- in api/Events.ANALYTICS so every stream can already call it.
local Events = require(game:GetService("ReplicatedStorage").Shared.api.Events)
local Analytics = {}
function Analytics.log(_p: Player?, name: string, _fields: { [string]: any }?)
	assert(table.find(Events.ANALYTICS, name), "unknown analytics event " .. name)
end
return Analytics
