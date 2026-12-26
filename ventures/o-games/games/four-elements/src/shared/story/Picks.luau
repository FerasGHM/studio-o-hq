--!strict
-- The two basic skills that come with an element won in the story. The save gets the first two at once, so
-- nobody loses anything by leaving; the choice stays open until it is made. Pure; called inside Data.change.
local Types = require("../api/Types")
local Profile = require("../economy/Profile")
local Skills = require("../content/Skills")
local Picks = {}
type P = Types.Profile

function Picks.offer(p: P, element: string) p.learned["pick:" .. element] = true end
-- The element whose skills are still to be chosen, if any.
function Picks.pending(p: P): string?
	for _, e in Profile.ELEMENTS do if p.learned["pick:" .. e] and table.find(p.elements, e) then return e end end
	return nil
end
function Picks.claim(p: P, element: string, list: { string }): boolean
	if not p.learned["pick:" .. element] then return false end
	local two = Profile.basics(element, list)
	if not two then return false end
	p.learned["pick:" .. element] = nil
	local spare = {}
	for _, id in two do if not p.skills[id] then table.insert(spare, id) end end
	for _, id in Skills.of("skill", element, "basic") do
		-- What was not chosen goes back, unless it was bought since.
		if table.find(two, id) or not p.skills[id] or p.bought["skill:" .. id] then continue end
		p.skills[id] = nil
		local new = table.remove(spare, 1)
		for _, s in p.sets do
			local at = table.find(s.skills, id)
			if at then
				local put = new
				if put and table.find(s.skills, put) then put = nil end
				if put then s.skills[at] = put else table.remove(s.skills, at) end
			end
		end
		if new then p.skills[new] = true end
	end
	for _, id in two do p.skills[id] = true end
	-- A set must keep a skill, and be led by the element of one.
	for _, s in p.sets do
		if #s.skills == 0 then s.skills = { two[1] } end
		local led = false
		for _, id in s.skills do if Skills.ById[id].element == s.lead then led = true end end
		if not led then s.lead = Skills.ById[s.skills[1]].element end
	end
	return true
end
return Picks
