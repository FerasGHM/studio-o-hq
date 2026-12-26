--!strict
-- The one request channel from client to server. Each stream registers its own requests; names and
-- argument checks are in api/Remotes.Actions. One request at a time per player.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Remotes = require(Shared.api.Remotes)
local Guard = require(script.Parent.Guard)
local Actions = {}
local handlers: { [string]: (Player, ...any) -> any } = {}
local busy: { [Player]: boolean } = {}

function Actions.on(name: string, fn: (Player, ...any) -> any)
	assert(Remotes.Actions[name], "action not listed in api/Remotes: " .. name)
	assert(not handlers[name], "action registered twice: " .. name)
	handlers[name] = fn
end
function Actions.start()
	Net.Action.OnServerInvoke = function(p: Player, name: any, ...: any)
		if busy[p] or not Guard.action(p, name, select("#", ...), ...) then return false end
		local fn = handlers[name]
		if not fn then return false end
		busy[p] = true
		local good, res = pcall(fn, p, ...)
		busy[p] = nil
		if not good then warn("action failed", name, res); return false end
		return res
	end
end
function Actions.forget(p: Player) busy[p] = nil end
return Actions
