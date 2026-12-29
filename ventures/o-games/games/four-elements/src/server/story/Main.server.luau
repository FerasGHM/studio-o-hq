--!strict
-- The Story place: chapters and Guardian Fights. Owner: story framework (stream 9).
-- Travel.ticket() says which chapter or Guardian to run; kind "guardian" goes to guardians/Guardians, which
-- returns the same table of functions as Runner.start.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = script.Parent.Parent
local Boot = require(Server.common.Boot)
local Data = require(Server.common.Data)
local Guard = require(Server.common.Guard)
local Travel = require(Server.common.Travel)
local Gate = require(script.Parent.gate.Gate)
local Guardians = require(script.Parent.guardians.Guardians)
local Runner = require(script.Parent.Runner)
local Profile = require(game:GetService("ReplicatedStorage").Shared.economy.Profile)

local ticket = Travel.ticket()
if not ticket and RunService:IsStudio() then
	-- Pressing Play in Studio: the chapter named in the workspace attribute "Chapter", or the prologue; or the
	-- Guardian Fight in the attribute "Guardian", such as "EmberFox:Challenger".
	local seats = {}
	if #Players:GetPlayers() == 0 then Players.PlayerAdded:Wait() end
	for _, p in Players:GetPlayers() do table.insert(seats, { team = 1, userId = p.UserId }) end
	local guardian = workspace:GetAttribute("Guardian")
	ticket = { kind = if guardian then "guardian" else "story", mode = guardian or workspace:GetAttribute("Chapter") or "Prologue", seats = seats, source = "story", made = os.time() } :: any
end
if not ticket then Travel.turnAway(); return end
local host: any = nil
if ticket then
	host = if ticket.kind == "guardian" then (Guardians.run :: any)(ticket) else Runner.start(ticket)
end
-- CONTINUE after a chapter takes everyone in this server along.
Gate.start(function(_: Player): { Player } return Players:GetPlayers() end)

Guard.on("Press", function(p, kind, value) if host then host.press(p, kind, value) end end)
Guard.on("Steer", function(p, mx, mz, fx, fz) if host then host.steer(p, mx, mz, fx, fz) end end)
Boot.start({
	inFight = function(p) return host ~= nil and host.inFight(p) end,
	joined = function(p)
		-- In Studio nobody comes from the lobby, where the first element is chosen; without one no chapter starts.
		if RunService:IsStudio() and not Data.get(p) then Data.create(p, Profile.new(workspace:GetAttribute("Element") or "Fire")) end
		if host then host.joined(p) else Travel.home({ p }) end
	end,
	leaving = function(p) if host then host.leaving(p) end end,
})
RunService.Heartbeat:Connect(function(dt)
	if not host then return end
	local good, err = pcall(host.step, dt)
	if not good then warn("story error:", err) end
end)
