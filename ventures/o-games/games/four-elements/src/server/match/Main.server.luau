--!strict
-- The Match place. A ticket (common/Travel) says which match this server runs: Room. Without one nothing
-- runs and everyone is sent to the lobby; only in Studio it is the practice server: Practice.
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Boot = require(Server.common.Boot)
local Data = require(Server.common.Data)
local Guard = require(Server.common.Guard)
local Travel = require(Server.common.Travel)

local ticket = Travel.ticket()
if not (ticket and ticket.kind == "match") and not RunService:IsStudio() then
	workspace:SetAttribute("Host", "away")
	Travel.turnAway()
	return
end
local host: any = if ticket and ticket.kind == "match" then require(script.Parent.Room).start(ticket) else require(script.Parent.Practice).start()
workspace:SetAttribute("Host", if ticket then "room" else "practice") -- tells each client whether to show the home screen

Guard.on("Press", function(p, kind, value)
	local b = host.battleOf(p)
	if b and b.session then b.session:press(p, kind, value) end
end)
Guard.on("Steer", function(p, mx, mz, fx, fz)
	local b = host.battleOf(p)
	if b and b.session then b.session:steer(p, mx, mz, fx, fz) end
end)
Boot.start({
	inFight = function(p) return host.battleOf(p) ~= nil end,
	joined = host.joined,
	leaving = host.leaving,
})

-- Test controls exist only in builds made from test.project.json, never in the release build.
local dev = Server:FindFirstChild("Dev")
if dev and RunService:IsStudio() then
	(require(dev) :: any)({ Data = Data, matchOf = setmetatable({}, { __index = function(_, p) local b = host.battleOf(p); return b and b.session end }) })
end

RunService.Heartbeat:Connect(function(dt)
	local good, err = pcall(host.step, dt)
	if not good then warn("match error:", err) end
end)
