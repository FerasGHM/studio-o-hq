--!strict
-- TEMPORARY. The fight rules still think in elements, not sets: one tab per element, each with its
-- own skills and ultimate. This turns a kit into that shape. Deleted when stream 1 lands sets.
local Shared = game:GetService("ReplicatedStorage").Shared
local Moves = require(Shared.rules.Moves)
local Types = require(Shared.api.Types)
local OldKit = {}
function OldKit.from(kit: Types.Kit): ({ string }, { [string]: { string } }, { [string]: string })
	local elements: { string }, loadout: { [string]: { string } }, ults: { [string]: string } = {}, {}, {}
	for _, set in kit.sets do
		local ids = table.clone(set.skills)
		table.sort(ids, function(a, b) -- the lead element's skills first
			local x, y = Moves.ById[a], Moves.ById[b]
			return x ~= nil and y ~= nil and x.element == set.lead and y.element ~= set.lead
		end)
		for _, id in ids do
			local m = Moves.ById[id]
			if not m then continue end -- one of the three new defensive skills: not playable yet
			if not loadout[m.element] then loadout[m.element] = {}; table.insert(elements, m.element) end
			local list = loadout[m.element]
			if #list < 3 and not table.find(list, id) then table.insert(list, id) end
		end
		local u = Moves.ById[set.ult]
		if u then ults[u.element] = u.id end
	end
	if #elements == 0 then
		local lead = kit.sets[1].lead
		elements[1], loadout[lead] = lead, { Moves.Skills[lead][1].id }
	end
	return elements, loadout, ults
end
return OldKit
