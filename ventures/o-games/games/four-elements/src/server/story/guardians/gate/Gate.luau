--!strict
-- The Guardian Gate's requests, answered in the lobby: start a fight, read a board.
-- The lobby calls Gate.start(party) before Boot.start; party(player) lists the player's whole party,
-- the player included. This folder is built into the Lobby and Story places, so it requires only common,
-- shared and itself. Owner: Guardian Fights (stream 10).
local Server = script.Parent.Parent.Parent.Parent
local Actions = require(Server.common.Actions)
local Config = require(Server.common.Config)
local Data = require(Server.common.Data)
local Travel = require(Server.common.Travel)
local Shared = game:GetService("ReplicatedStorage").Shared
local Levels = require(Shared.content.Guardians.Levels)
local Net = require(Shared.api.Net)
local Rewards = require(Shared.economy.Rewards)
local Types = require(Shared.api.Types)
local Times = require(script.Parent.Times)
local Gate = {}
local leaving: { [Player]: boolean } = {} -- travel takes seconds; a second press must not start a second fight

function Gate.start(party: (Player) -> { Player })
	Actions.on("guardian", function(p: Player, guardian: string, level: string): boolean
		if not Config.on("guardian") or not Levels.parse(Levels.key(guardian, level)) then return false end
		local team = party(p)
		if #team == 0 or #team > Levels.TEAM then return false end
		local seats: { Types.Seat } = {}
		for _, mate in team do
			local save = Data.get(mate)
			if not save or leaving[mate] then return false end
			if not Rewards.guardianOpen(save, guardian, level) then
				-- Everyone in the party needs the level open.
				Net.Toast:FireClient(p, "guardians.closed", { name = mate.Name })
				return false
			end
			table.insert(seats, { team = 1, userId = mate.UserId })
		end
		for _, mate in team do leaving[mate] = true end
		local sent = Travel.send(team, "story", { kind = "guardian", mode = Levels.key(guardian, level), seats = seats, source = "guardian", back = game.JobId, made = os.time() })
		task.delay(if sent then 15 else 0, function() for _, mate in team do leaving[mate] = nil end end)
		return sent
	end)
	Actions.on("times", function(_p: Player, guardian: string, level: string): any
		if not Levels.parse(Levels.key(guardian, level)) then return false end
		return Times.read(guardian, level)
	end)
end
return Gate
