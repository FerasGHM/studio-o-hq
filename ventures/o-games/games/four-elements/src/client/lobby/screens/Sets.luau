--!strict
-- The Set Table: the one or two sets a player fights with. Tap a skill to take it or leave it.
local Shared = game:GetService("ReplicatedStorage").Shared
local Skills = require(Shared.content.Skills)
local Names = require(Shared.content.Strings.Economy)
local Text = require(Shared.api.Text)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Sets = {}
local say = Panel.say
local slot = 1
local names: { string } = {}
for key in Names do
	local n = string.match(key, "^set%.(.+)$")
	if n then table.insert(names, n) end
end
table.sort(names)

local function current(d: any): any
	return d.sets[slot] or { skills = {}, ult = d.sets[1].ult, lead = d.start, name = "" }
end
local function store(set: any)
	if #set.skills == 0 then Panel.tell(say("needSkill")); return end
	local lead = false
	for _, id in set.skills do if Skills.ById[id].element == set.lead then lead = true end end
	if not lead then set.lead = Skills.ById[set.skills[1]].element end
	Save.call("setSave", slot, { skills = set.skills, ult = if set.ult ~= "" then set.ult else nil, lead = set.lead, name = if set.name ~= "" then set.name else nil })
	Panel.redraw()
end
function Sets.name(set: any, n: number): string
	return if set and set.name ~= "" then Text.get("economy.set." .. set.name) else say("setN", { n = n })
end

function Sets.draw(body: Frame)
	local d = Save.data()
	slot = math.min(slot, d.slots)
	local set = current(d)
	local function edit(change: (any) -> ())
		local new = { skills = table.clone(set.skills), ult = set.ult, lead = set.lead, name = set.name }
		change(new)
		store(new)
	end
	local left = Ui.make("Frame", body, { BackgroundTransparency = 1, Size = UDim2.new(0, 300, 1, 0) })
	for i = 1, 2 do
		if i <= d.slots then
			local b = Panel.button(left, Sets.name(d.sets[i], i), if i == slot then Ui.GOLD else Ui.PAPER, 146, 54, function() slot = i; Panel.redraw() end, i ~= slot)
			b.Name, b.Position = "Set" .. i, UDim2.fromOffset((i - 1) * 154, 0)
		else
			local b = Panel.buy(left, "slot:2", Ui.GOLD, 146, 54, nil, function() slot = 2 end)
			b.Name, b.Position, b.TextSize = "Slot2", UDim2.fromOffset(154, 0), 16
			b.Text = say("secondSet", { n = b.Text })
			b.TextWrapped = true
		end
	end
	for i = 1, 4 do
		local id = if i == 4 then set.ult else set.skills[i]
		local it = if id then (if i == 4 then Skills.UltById[id] else Skills.ById[id]) :: any else nil
		local c = Panel.card(left, if it then Ui.TINT[it.element] else Ui.MUTE, it ~= nil and i == 4)
		c.Position, c.Size = UDim2.fromOffset(0, 66 + (i - 1) * 74), UDim2.new(1, 0, 0, 66)
		Panel.words(c, if i == 4 then say("ultimate") else say("skillN", { n = i }), 14, Ui.MUTE, { Position = UDim2.fromOffset(14, 8) })
		Panel.heading(c, if it then it.name else say("empty"), 21, if it then Ui.TINT[it.element] else Ui.MUTE, { Position = UDim2.fromOffset(14, 28) })
	end
	-- Strikes use one element; it can be any element with a skill in the set.
	local leads = {}
	for _, id in set.skills do
		local e = Skills.ById[id].element
		if not table.find(leads, e) then table.insert(leads, e) end
	end
	local lead = Panel.button(left, say("strikes", { element = set.lead }), Ui.TINT[set.lead], 146, 54, function()
		local n = table.find(leads, set.lead) or 1
		edit(function(s) s.lead = leads[n % #leads + 1] end)
	end, true)
	lead.Position, lead.TextSize, lead.TextWrapped = UDim2.fromOffset(0, 368), 16, true
	local rename = Panel.button(left, say("rename"), Ui.PAPER, 146, 54, function()
		local n = table.find(names, set.name) or 0
		edit(function(s) s.name = names[n % #names + 1] end)
	end, true)
	rename.Position, rename.TextSize = UDim2.fromOffset(154, 368), 16

	local list = Panel.scroll(body, UDim2.fromOffset(196, 104), 10, { Position = UDim2.fromOffset(318, 0), Size = UDim2.new(1, -318, 1, 0) })
	local order = 0
	local function item(it: any, on: boolean, ult: boolean)
		order += 1
		local tint = Ui.TINT[it.element]
		local c = Panel.card(list, tint, on, function()
			edit(function(s)
				if ult then s.ult = it.id; return end
				local at = table.find(s.skills, it.id)
				if at then table.remove(s.skills, at) elseif #s.skills < 3 then table.insert(s.skills, it.id) else s.skills[3] = it.id end
			end)
		end)
		c.Name, c.LayoutOrder = it.id, order
		Panel.heading(c, it.name, 19, tint, { Position = UDim2.fromOffset(12, 8), Size = UDim2.new(1, -24, 0, 24) })
		Panel.words(c, if ult then say("ultimate") .. ". " .. it.says else it.says, 14, Ui.PAPER, { Position = UDim2.fromOffset(12, 34), Size = UDim2.new(1, -24, 0, 64) })
	end
	for _, e in d.elements do
		for _, s in Skills.List do if s.element == e and d.skills[s.id] then item(s, table.find(set.skills, s.id) ~= nil, false) end end
		for _, u in Skills.Ultimates do if u.element == e and d.ults[u.id] then item(u, set.ult == u.id, true) end end
	end
end
return Sets
