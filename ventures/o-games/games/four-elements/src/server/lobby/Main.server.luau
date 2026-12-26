--!strict
-- The Lobby place. Owner: lobby (stream 6). Matchmaking plugs in through queue/Queue,
-- the story and the Guardian Fights through their gates.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Push = require(Shared.body.Push) -- registers the collision groups the practice rings use
local Rules = require(Shared.content.Market)
local Server = script.Parent.Parent
local Actions = require(Server.common.Actions)
local Boot = require(Server.common.Boot)
local Data = require(Server.common.Data)
local Queue = require(script.Parent.queue.Queue)
local Rigs = require(script.Parent.Rigs)
local Spots = require(script.Parent.Spots)
local Chapters = require(Server.story.gate.Gate)
local Guardians = require(Server.story.guardians.gate.Gate)

Rigs.start()
Queue.start()
Chapters.start(Queue.party)
Guardians.start(Queue.party)
Spots.start()
-- Everyone sees an emote, so the server checks that it is owned.
Actions.on("emote", function(p, id)
	local d = Data.get(p)
	if not d or not Rules.owns(d, id) then return false end
	Net.Lobby:FireAllClients("emote", { userId = p.UserId, id = id })
	return true
end)
-- Players walk through each other: thirty of them share one plaza.
local function body(p: Player)
	p.CharacterAdded:Connect(Push.group)
	if p.Character then Push.group(p.Character) end
end
Players.PlayerAdded:Connect(body)
for _, p in Players:GetPlayers() do body(p) end

Boot.start({
	joined = function(p)
		Queue.joined(p)
		Spots.tell(p)
		-- The Great Bell rings once for everyone who has finished the story.
		local d = Data.get(p)
		if d and d.story.done.Finale2 and not d.learned.bell then
			Data.change(p, function(save) save.learned.bell = true end)
			task.delay(8, function() if p.Parent then Net.Lobby:FireAllClients("bell", p.DisplayName) end end)
		end
	end,
	leaving = Queue.leave,
})
