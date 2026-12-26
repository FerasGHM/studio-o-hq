--!strict
-- Moves players between the three places. A ticket says what the new server must run. It is kept in
-- MemoryStore under that server's id, never in the players' own teleport data, which a client can fake.
-- Owner: matchmaking (stream 5).
local MemoryStoreService = game:GetService("MemoryStoreService")
local TeleportService = game:GetService("TeleportService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Places = (require(Shared.content.Places).of(game.GameId) :: any) :: { [string]: number }
local Types = require(Shared.api.Types)
local Data = require(script.Parent.Data)
local Travel = {}
local KEEP = 900 -- seconds a ticket is kept

-- kind of place: "match" | "story". False when the place does not exist yet or Roblox refused.
function Travel.send(players: { Player }, place: string, ticket: Types.Ticket): boolean
	local id = Places[place]
	if not id or id == 0 or #players == 0 then return false end
	local good, err = pcall(function()
		local code, serverId = TeleportService:ReserveServerAsync(id)
		MemoryStoreService:GetHashMap("tickets"):SetAsync(serverId, ticket, KEEP)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		for _, p in players do Data.save(p) end
		TeleportService:TeleportAsync(id, players, options)
	end)
	if not good then warn("travel failed", place, err) end
	return good
end
function Travel.home(players: { Player }): boolean
	if Places.lobby == 0 or #players == 0 then return false end
	return (pcall(function() TeleportService:TeleportAsync(Places.lobby, players) end))
end
-- The ticket this server was opened with, or nil when it was opened without one (a test, or the lobby).
function Travel.ticket(): Types.Ticket?
	if game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0 then return nil end
	for try = 1, 3 do
		local good, res = pcall(function() return MemoryStoreService:GetHashMap("tickets"):GetAsync(game.PrivateServerId) end)
		if good then return res end
		task.wait(try)
	end
	return nil
end
return Travel
