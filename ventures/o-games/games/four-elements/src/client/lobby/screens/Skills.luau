--!strict
-- The Altar of Skills as a screen: every skill and ultimate of an element, to try on a dummy or to buy,
-- and the element itself when it is not owned yet.
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Flags = require(Shared.content.Flags)
local List = require(Shared.content.Skills)
local Layout = require(Shared.lobby.Layout)
local Economy = require(Shared.economy.Economy)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Screen = {}
local say = Panel.say
Screen.ELEMENTS = { "Fire", "Water", "Earth", "Air" }
Screen.try = function(_id: string) end -- set by Nav: walks the player to the practice ring with this move
local tab: string? = nil
local shown: any = nil
local picks: { string } = {}

-- One skill or ultimate, the same in this screen and in the first five minutes.
function Screen.face(c: Instance, it: any)
	local tint = Ui.TINT[it.element]
	Panel.heading(c, it.name, 21, tint, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 26) })
	Panel.words(c, if it.job then say("job_" .. it.job) else say("ultimate"), 16, Ui.GOLD, { Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 0, 18) })
	Panel.words(c, it.says, 16, Ui.PAPER, { Position = UDim2.fromOffset(14, 60), Size = UDim2.new(1, -28, 0, 62) })
end

-- A new skill goes straight into the first set that has room, so nobody has to know about sets yet.
function Screen.take(it: any)
	if not List.ById[it.id] then return end
	for slot, set in Save.data().sets do
		if #set.skills < 3 then
			local skills = table.clone(set.skills)
			table.insert(skills, it.id)
			Save.call("setSave", slot, { skills = skills, ult = if set.ult ~= "" then set.ult else nil, lead = set.lead, name = if set.name ~= "" then set.name else nil })
			return
		end
	end
end

function Screen.draw(body: Frame, args: any)
	local d = Save.data()
	if args ~= shown then shown = args; if args then tab = args end; picks = {} end
	local e = tab or d.start
	local tabs = Panel.row(body, 54, 10)
	for i, x in Screen.ELEMENTS do
		local b = Panel.button(tabs, x, Ui.TINT[x], 150, 54, function() tab = x; picks = {}; Panel.redraw() end, x ~= e)
		b.Name, b.LayoutOrder = "Tab_" .. x, i
	end
	local owned = table.find(d.elements, e) ~= nil
	local basics = List.of("skill", e, "basic")
	if not owned then
		local ready = #picks == 2
		local box = Panel.row(body, 54, 10, { Position = UDim2.fromOffset(660, 0), Size = UDim2.fromOffset(288, 54) })
		Panel.buy(box, "element:" .. e, Ui.GOLD, 280, 54, picks).Name = "BuyElement"
		Panel.words(body, say(if Flags.modes.story then (if ready then "elementReady" else "elementPick") else (if ready then "elementReadyBuy" else "elementPickBuy"), { element = e, temple = Layout.Temples[e].name }), 17, Ui.MUTE, { Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 0, 24) })
	end
	local top = if owned then 66 else 94
	local grid = Panel.scroll(body, UDim2.fromOffset(227, if owned then 199 else 185), 9, { Position = UDim2.fromOffset(0, top), Size = UDim2.new(1, 6, 1, -top) })
	local n = 0
	local function item(it: any, id: string)
		n += 1
		local have = Economy.owns(d, id)
		local picked = table.find(picks, it.id) ~= nil
		local c = Panel.card(grid, Ui.TINT[e], have or picked)
		c.Name, c.LayoutOrder = it.id, n
		Screen.face(c, it)
		local foot = Panel.row(c, 50, 8, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 12, 1, -10), Size = UDim2.new(1, -24, 0, 50) })
		local try = Panel.button(foot, say("try"), Ui.PAPER, 64, 50, function() Screen.try(it.id) end, true)
		try.Name = "Try"
		if have then
			Ui.text(foot, say("yours"), 18, { TextColor3 = Ui.TINT[e], Size = UDim2.fromOffset(130, 50) })
		elseif owned then
			Panel.buy(foot, id, Ui.GOLD, 131, 50, nil, function() Screen.take(it) end).Name = "Buy"
		elseif table.find(basics, it.id) then
			Panel.button(foot, say(if picked then "picked" else "pick"), Ui.TINT[e], 131, 50, function()
				local at = table.find(picks, it.id)
				if at then table.remove(picks, at) else
					if #picks == 2 then table.remove(picks, 1) end
					table.insert(picks, it.id)
				end
				Panel.redraw()
			end, not picked).Name = "Pick"
		end
	end
	for _, s in List.List do if s.element == e then item(s, "skill:" .. s.id) end end
	for _, u in List.Ultimates do if u.element == e then item(u, "ult:" .. u.id) end end
end
-- Used by the altars: opens at that temple's element.
function Screen.open(element: string?) Bus.fire("open", "skills", element) end
return Screen
