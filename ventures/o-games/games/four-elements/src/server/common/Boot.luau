--!strict
-- What every place's server does first: loads saves, answers requests, saves on leaving.
-- A place's Main calls Boot.start once, after registering its own actions.
local Players = game:GetService("Players")
local Actions = require(script.Parent.Actions)
local Analytics = require(script.Parent.Analytics)
local Config = require(script.Parent.Config)
local Data = require(script.Parent.Data)
local Guard = require(script.Parent.Guard)
local Receipts = require(script.Parent.Receipts)
local Saves = require(script.Parent.Saves)
local Where = require(script.Parent.Where)
local Boot = {}
export type Hooks = { inFight: ((Player) -> boolean)?, joined: ((Player) -> ())?, leaving: ((Player) -> ())? }

function Boot.start(hooks: Hooks)
	Where.start()
	Config.start(hooks.inFight)
	Analytics.start()
	Saves.start(hooks.inFight or function() return false end)
	Receipts.start()
	Actions.start()
	local function join(p: Player)
		Data.load(p)
		if p.Parent and hooks.joined then hooks.joined(p) end
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end
	Players.PlayerRemoving:Connect(function(p)
		if hooks.leaving then
			local good, err = pcall(hooks.leaving, p)
			if not good then warn("leaving failed", err) end
		end
		Data.drop(p)
		Actions.forget(p)
		Guard.forget(p)
	end)
	-- ProfileStore saves everyone by itself when the server closes.
end
return Boot
