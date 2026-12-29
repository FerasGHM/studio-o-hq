--!strict
-- Finds the match and story places of this experience by their names, so a new place works without
-- its number being typed in and published again. A place counts when its name contains "match" or
-- "story", in any case. Numbers written in content/Places stay as they are. Owner: integration.
local AssetService = game:GetService("AssetService")
local Places = require(game:GetService("ReplicatedStorage").Shared.content.Places)
local Where = {}
local EVERY = 20 -- seconds between looks while a place is missing: it may be added while players are here

-- Fills in what is missing. list = every place of the experience, the start place included.
function Where.fill(set: Places.Set, list: { { Name: string, PlaceId: number } })
	local to: { [string]: number } = set :: any
	for _, kind in { "match", "story" } do
		if to[kind] == 0 then
			for _, place in list do
				if place.PlaceId ~= set.lobby and string.find(string.lower(place.Name), kind, 1, true) then
					to[kind] = place.PlaceId
					break
				end
			end
		end
	end
end
local function read(): { { Name: string, PlaceId: number } }
	local out = {}
	local pages = AssetService:GetGamePlacesAsync() :: any
	while true do
		for _, place in pages:GetCurrentPage() do table.insert(out, place) end
		if pages.IsFinished then return out end
		pages:AdvanceToNextPageAsync()
	end
end
function Where.start()
	if game.GameId == 0 then return end -- a file that was never saved to Roblox
	local set = Places.of(game.GameId)
	task.spawn(function()
		local said = ""
		while set.match == 0 or set.story == 0 do
			local good, res = pcall(read)
			if good then Where.fill(set, res) end
			local names = {}
			if good then for _, place in res do table.insert(names, place.Name .. " = " .. place.PlaceId) end end
			local text = if good then table.concat(names, ", ") else tostring(res)
			if text ~= said then
				said = text
				print("[places]", text, "| match", set.match, "story", set.story)
			end
			if set.match == 0 or set.story == 0 then task.wait(EVERY) end
		end
	end)
end
return Where
