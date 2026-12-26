--!strict
-- The Set Table: the one or two sets a player fights with. Tap a place, then the skill for it.
-- In the private test version it also edits the tester's two free sets, with everything open.
local Shared = game:GetService("ReplicatedStorage").Shared
local Skills = require(Shared.content.Skills)
local Names = require(Shared.content.Strings.Economy)
local Bus = require(Shared.api.Bus)
local Text = require(Shared.api.Text)
local Icon = require(script.Parent.Parent.Parent.common.Icon)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Sets = {}
local say = Panel.say
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }
local slot = 1
local place: number? = nil -- the place being filled: 1 to 3 a skill, 4 the ultimate
local tab: string? = nil -- the element shown while everything is open
local names: { string } = {}
for key in Names do
	local n = string.match(key, "^set%.(.+)$")
	if n then table.insert(names, n) end
end
table.sort(names)

local function current(d: any): any
	return d.sets[slot] or { skills = {}, ult = d.sets[1].ult, lead = d.start, name = "" }
end
-- The free sets, looked at like a save that owns everything; nil outside the test version or while switched off.
local function free(d: any): any
	if not (d.tester and d.tester.on) then return nil end
	return { elements = ELEMENTS, slots = 2, sets = d.tester.sets, start = d.start, free = true }
end
local function store(set: any)
	if #set.skills == 0 then Panel.tell(say("needSkill")); return end
	local lead = false
	for _, id in set.skills do if Skills.ById[id].element == set.lead then lead = true end end
	if not lead then set.lead = Skills.ById[set.skills[1]].element end
	Save.call(if free(Save.data()) then "testSave" else "setSave", slot, { skills = set.skills, ult = if set.ult ~= "" then set.ult else nil, lead = set.lead, name = if set.name ~= "" then set.name else nil })
	Panel.redraw()
end
function Sets.name(set: any, n: number): string
	return if set and set.name ~= "" then Text.get("economy.set." .. set.name) else say("setN", { n = n })
end

function Sets.draw(body: Frame)
	local d = free(Save.data()) or Save.data()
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
			local b = Panel.button(left, Sets.name(d.sets[i], i), if i == slot then Ui.GOLD else Ui.PAPER, 146, 54, function() slot = i; place = nil; tab = nil; Panel.redraw() end, i ~= slot)
			b.Name, b.Position = "Set" .. i, UDim2.fromOffset((i - 1) * 154, 0)
		else
			local b = Panel.buy(left, "slot:2", Ui.GOLD, 146, 54, nil, function() slot = 2; place = nil end)
			b.Name, b.Position, b.TextSize = "Slot2", UDim2.fromOffset(154, 0), 16
			b.Text = say("secondSet", { n = b.Text })
			b.TextWrapped = true
		end
	end
	-- Tap a place, then what goes into it: the list shows only what fits there.
	if not place then place = math.min(#set.skills + 1, 3) end
	local at = place :: number
	for i = 1, 4 do
		local id = if i == 4 then set.ult else set.skills[i]
		local it = if id then (if i == 4 then Skills.UltById[id] else Skills.ById[id]) :: any else nil
		local on = i == at
		local c = Panel.card(left, if on then Ui.GOLD elseif it then Ui.TINT[it.element] else Ui.MUTE, on, function() place = i; tab = if it then it.element else tab; Panel.redraw() end)
		c.Name = "Place" .. i
		c.Position, c.Size = UDim2.fromOffset(0, 66 + (i - 1) * 74), UDim2.new(1, 0, 0, 66)
		if it then Icon.draw(Ui.make("Frame", c, { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 13), Size = UDim2.fromOffset(40, 40) }), it.id, Ui.TINT[it.element], 40) end
		Panel.words(c, if i == 4 then say("ultimate") else say("skillN", { n = i }), 16, if on then Ui.GOLD else Ui.MUTE, { Position = UDim2.fromOffset(66, 8), Size = UDim2.new(1, -76, 0, 20) })
		Panel.heading(c, if it then it.name else say("empty"), 21, if it then Ui.TINT[it.element] else Ui.MUTE, { Position = UDim2.fromOffset(66, 28), Size = UDim2.new(1, -76, 0, 28) })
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
	if d.free then
		local back = Panel.button(left, say("testOff"), Ui.PAPER, 146, 54, function() Save.call("test", false); Panel.close() end, true)
		back.Name, back.Position, back.TextSize, back.TextWrapped = "TestOff", UDim2.fromOffset(154, 368), 16, true
	else
		local rename = Panel.button(left, say("rename"), Ui.PAPER, 146, 54, function()
			local n = table.find(names, set.name) or 0
			edit(function(s) s.name = names[n % #names + 1] end)
		end, true)
		rename.Position, rename.TextSize = UDim2.fromOffset(154, 368), 16
		local more = Panel.button(left, say("moreSkills"), Ui.GOLD, 300, 50, function() Bus.fire("open", "skills") end)
		more.Name, more.Position = "MoreSkills", UDim2.fromOffset(0, 432)
	end

	local top = 0
	local shown = d.elements
	if d.free then
		local e = tab or set.lead
		top, shown = 64, { e }
		local tabs = Panel.row(body, 54, 8, { Position = UDim2.fromOffset(321, 0), Size = UDim2.new(1, -321, 0, 54) })
		for i, x in ELEMENTS do
			local b = Panel.button(tabs, x, Ui.TINT[x], 150, 54, function() tab = x; Panel.redraw() end, x ~= e)
			b.Name, b.LayoutOrder = "Tab_" .. x, i
		end
	end
	local list = Panel.scroll(body, UDim2.fromOffset(301, 122), 10, { Position = UDim2.fromOffset(318, top), Size = UDim2.new(1, -318, 1, -top) })
	local order = 0
	local function item(it: any, on: boolean, ult: boolean)
		order += 1
		local tint = Ui.TINT[it.element]
		local c = Panel.card(list, tint, on, function()
			local held = if ult then nil else table.find(set.skills, it.id)
			if held then place = held; Panel.redraw(); return end -- already taken: that place is chosen
			local put = math.min(at, #set.skills + 1)
			-- The next empty place comes by itself.
			if not ult then place = if #set.skills < 3 and put > #set.skills then math.min(put + 1, 3) else put end
			edit(function(s) if ult then s.ult = it.id else s.skills[put] = it.id end end)
		end)
		c.Name, c.LayoutOrder = it.id, order
		if on then Panel.tick(c, Panel.GO, 26, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 6) }) end
		Icon.draw(Ui.make("Frame", c, { BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 10), Size = UDim2.fromOffset(40, 40) }), it.id, tint, 40)
		Panel.heading(c, it.name, 21, tint, { Position = UDim2.fromOffset(62, 16), Size = UDim2.new(1, -100, 0, 28) })
		Panel.words(c, it.says, 17, Ui.PAPER, { Position = UDim2.fromOffset(14, 58), Size = UDim2.new(1, -26, 0, 58) })
	end
	for _, e in shown do
		if at < 4 then
			for _, s in Skills.List do if s.element == e and (d.free or d.skills[s.id]) then item(s, table.find(set.skills, s.id) ~= nil, false) end end
		else
			for _, u in Skills.Ultimates do if u.element == e and (d.free or d.ults[u.id]) then item(u, set.ult == u.id, true) end end
		end
	end
end
-- The test version's button in the lobby: everything open, at once.
function Sets.openAll()
	tab, place = nil, nil
	if not free(Save.data()) then Save.call("test", true) end
	if free(Save.data()) then Panel.open("test") end
end
-- The powers from anywhere: the player's own, or everything in the test version once it is switched on.
function Sets.openMine() Panel.open(if free(Save.data()) then "test" else "sets") end
return Sets
