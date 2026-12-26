--!strict
-- Into the story: answers "chapter" (from the lobby's gate, or CONTINUE at the end of a chapter) and
-- "claim" (the two skills that come with a won element). Owner: story framework (stream 9).
-- Built into the Lobby and Story places at the same path, so it may only require common, shared and this folder.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Types = require(Shared.api.Types)
local Book = require(Shared.story.Book)
local Picks = require(Shared.story.Picks)
local common = script.Parent.Parent.Parent.common
local Actions = require(common.Actions)
local Data = require(common.Data)
local Travel = require(common.Travel)
local Gate = {}
Gate.MOST = 2 -- players in a chapter

-- party = everyone in this player's party, the player included (the lobby passes Queue.party).
function Gate.start(party: (Player) -> { Player })
	Actions.on("chapter", function(p: Player, id: string): boolean
		local go = { p }
		for _, o in party(p) do if o ~= p and o.Parent then table.insert(go, o) end end
		if #go > Gate.MOST then Net.Toast:FireClient(p, "story.many"); return false end
		for _, o in go do
			local d = Data.get(o)
			if not d or not Book.may(d, id) then
				if o ~= p then Net.Toast:FireClient(p, "story.notYet", { name = o.DisplayName }) end
				return false
			end
			if Travel.moving(o) then return false end
		end
		local seats: { Types.Seat } = {}
		for _, o in go do table.insert(seats, { team = 1, userId = o.UserId, party = 1 }) end
		return Travel.send(go, "story", { kind = "story", mode = id, seats = seats, source = "story", made = os.time() })
	end)
	Actions.on("claim", function(p: Player, element: string, list: { string }): boolean
		if not Data.get(p) then return false end
		return Data.change(p, function(d) return Picks.claim(d, element, list) end)
	end)
end
return Gate
