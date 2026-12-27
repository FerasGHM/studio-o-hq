--!strict
-- What players wear: requests to change it, and telling everyone in the server. Owner: shop (stream 7).
-- Rules: shared/content/Market. Drawing: client/looks. Started by Receipts.
local GroupService = game:GetService("GroupService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Looks = require(Shared.content.Looks)
local Market = require(Shared.content.Market)
local Profile = require(Shared.economy.Profile)
local Actions = require(script.Parent.Actions)
local Data = require(script.Parent.Data)
local Wardrobe = {}
local shown: { [Player]: string } = {} -- what was last sent about each player

-- What everyone sees of a player: the looks worn, and the elements owned (client/looks/Halo), as "Fire,Water".
local function seen(d: any): { [string]: string }
	local worn = Market.worn(d)
	worn.elements = table.concat(if Profile.testing(d) then Profile.ELEMENTS else d.elements, ",")
	return worn
end
local function show(p: Player)
	local d = Data.get(p)
	if not d or not p.Parent then return end
	local worn = seen(d)
	local text = HttpService:JSONEncode(worn)
	if shown[p] == text then return end
	shown[p] = text
	Net.Looks:FireAllClients(p.UserId, worn)
end
-- Asked fresh, because Player:IsInGroup remembers the answer from before they joined.
local function inGroup(p: Player): boolean
	if Looks.GROUP == 0 then return false end
	local good, groups = pcall(function() return GroupService:GetGroupsAsync(p.UserId) end)
	if not good then return false end
	for _, g in groups do if g.Id == Looks.GROUP then return true end end
	return false
end

function Wardrobe.start()
	Actions.on("wear", function(p, place, id)
		if Data.get(p) then Data.change(p, function(d) return Market.wear(d, place, id) end) end
		return Data.view(p)
	end)
	Actions.on("emotes", function(p, ids)
		if Data.get(p) then Data.change(p, function(d) return Market.setWheel(d, ids) end) end
		return Data.view(p)
	end)
	Actions.on("group", function(p)
		local d = Data.get(p)
		if d and not Market.bought(d, "Salute") and inGroup(p) and Data.get(p) then Data.change(p, Market.group) end
		return Data.view(p)
	end)
	-- Everyone sees an emote, so the server checks that it is owned. In the lobby, and beside the results of a
	-- battle; during one, every client ignores it (client/looks/Looks).
	Actions.on("emote", function(p, id)
		local d = Data.get(p)
		local l = Looks.ById[id]
		if not d or not l or l.place ~= "emote" or not Market.owns(d, id) then return false end
		Net.Lobby:FireAllClients("emote", { userId = p.UserId, id = id })
		return true
	end)
	Data.onChange(show)
	local function join(p: Player)
		for other in shown do
			local d = Data.get(other)
			if d and other ~= p then Net.Looks:FireClient(p, other.UserId, seen(d)) end
		end
		while p.Parent and not Data.loaded(p) do task.wait(0.25) end
		show(p)
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end
	Players.PlayerRemoving:Connect(function(p) shown[p] = nil end)
end
return Wardrobe
