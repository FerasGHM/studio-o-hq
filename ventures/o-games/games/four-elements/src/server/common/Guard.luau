--!strict
-- Checks on everything a client sends: known name, right types and ranges, not too often.
-- A bad message is dropped and counted. Stream 3 adds removal of repeated offenders.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Remotes = require(Shared.api.Remotes)
local Analytics = require(script.Parent.Analytics)
local Guard = {}
local windows: { [Player]: { [string]: { t: number, n: number } } } = {}
local dropped: { [Player]: number } = {}

local function tooOften(p: Player, name: string, rate: number): boolean
	local mine = windows[p] or {}
	windows[p] = mine
	local w = mine[name] or { t = 0, n = 0 }
	mine[name] = w
	local now = os.clock()
	if now - w.t >= 1 then w.t, w.n = now, 0 end
	w.n += 1
	return w.n > rate
end
function Guard.drop(p: Player, name: string)
	dropped[p] = (dropped[p] or 0) + 1
	Analytics.log(p, "input_dropped", { remote = name })
end
function Guard.dropped(p: Player): number return dropped[p] or 0 end
function Guard.forget(p: Player) windows[p], dropped[p] = nil, nil end

-- Listens to a client event; `fn` only ever sees messages that passed.
function Guard.on(name: string, fn: (Player, ...any) -> ())
	Net[name].OnServerEvent:Connect(function(p: Player, ...)
		if tooOften(p, name, Remotes.Events[name].rate or 20) or not Remotes.valid(name, select("#", ...), ...) then
			Guard.drop(p, name)
			return
		end
		fn(p, ...)
	end)
end
function Guard.action(p: Player, name: any, n: number, ...: any): boolean
	if not tooOften(p, "Action", Remotes.Events.Action.rate or 10) and Remotes.validAction(name, n, ...) then return true end
	Guard.drop(p, "Action")
	return false
end
return Guard
