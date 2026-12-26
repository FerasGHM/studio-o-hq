--!strict
-- How smoothly the game runs: what each player's device reports once a minute, and how long this
-- server itself takes for a step. The server's budget is 8 ms with a full fight.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Remotes = require(game:GetService("ReplicatedStorage").Shared.api.Remotes)
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Measure = require(script.Parent.Measure)
local Performance = { usual = 0, slow = 0 } -- ms, over the last full minute
local EVERY = 55 -- seconds; the client reports every 60
local lastSaid: { [Player]: number } = {}

local function round(ms: number): number return math.floor(ms * 10 + 0.5) / 10 end
function Performance.start()
	if Remotes.Actions.performance then
		Actions.on("performance", function(p, device, usual, slow)
			local now = os.clock()
			if lastSaid[p] and now - lastSaid[p] < EVERY then return false end
			lastSaid[p] = now
			Analytics.log(p, "performance", { device = device, slow = round(slow), usual = Measure.fps(usual), ping = Measure.ping(p:GetNetworkPing()) })
			return true
		end)
	end
	Players.PlayerRemoving:Connect(function(p) lastSaid[p] = nil end)
	local list, from = {}, os.clock()
	RunService.Heartbeat:Connect(function()
		table.insert(list, (Stats :: any).HeartbeatTimeMs)
		if os.clock() - from < 60 then return end
		table.sort(list)
		Performance.usual, Performance.slow = list[math.ceil(#list / 2)], list[math.ceil(#list * 0.95)]
		list, from = {}, os.clock()
		-- Exposed for a look in Studio or the developer console.
		workspace:SetAttribute("ServerMs", round(Performance.usual))
		workspace:SetAttribute("ServerMsSlow", round(Performance.slow))
		Analytics.log(nil, "performance", { device = "server, " .. #Players:GetPlayers() .. " players", slow = round(Performance.slow), usual = if Performance.usual <= 8 then "within 8 ms" else "over 8 ms", ping = "-" })
	end)
end
return Performance
