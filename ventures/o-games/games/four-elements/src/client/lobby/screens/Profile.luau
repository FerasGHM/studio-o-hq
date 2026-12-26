--!strict
-- The player's own page: what they have done and what they wear.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Looks = require(Shared.content.Looks)
local Skills = require(Shared.content.Skills)
local Rules = require(Shared.content.Market)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Screen = {}
local say = Panel.say
local function count(t: { [string]: any }): number
	local n = 0
	for _ in t do n += 1 end
	return n
end

function Screen.draw(body: Frame)
	local d = Save.data()
	local left = Panel.card(body, Ui.TINT[d.start], false)
	left.Size = UDim2.new(0, 330, 1, -4)
	Panel.pad(left, 20)
	Panel.heading(left, Players.LocalPlayer.DisplayName, 28, nil, { Size = UDim2.new(1, 0, 0, 36) })
	local title = d.looks.worn.title and Looks.ById[d.looks.worn.title]
	Panel.words(left, if title then title.name else table.concat(d.elements, ", "), 17, Ui.GOLD, { Position = UDim2.fromOffset(0, 38) })
	local lines = {
		{ say("fights"), Panel.money(d.fights) },
		{ say("wins"), Panel.money(d.stats.wins or 0) },
		{ say("skillsOwned"), say("of", { got = count(d.skills), n = #Skills.List }) },
		{ say("ultsOwned"), say("of", { got = count(d.ults), n = #Skills.Ultimates }) },
		{ say("templesAwake"), say("of", { got = #d.story.temples, n = 3 }) },
		{ say("guardiansBeaten"), say("of", { got = count(d.guardians), n = 12 }) },
	}
	for i, l in lines do
		Panel.words(left, l[1], 18, Ui.MUTE, { Position = UDim2.fromOffset(0, 46 + i * 46), Size = UDim2.new(0.66, 0, 0, 26) })
		Ui.text(left, l[2], 21, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 44 + i * 46), Size = UDim2.new(0.34, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Right })
	end
	Panel.heading(body, say("wearing"), 24, nil, { Position = UDim2.fromOffset(352, 0), Size = UDim2.fromOffset(300, 40) })
	local shop = Panel.button(body, say("toShop"), Ui.GOLD, 200, 46, function() Bus.fire("open", "shop") end, true)
	shop.AnchorPoint, shop.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	local mine = {}
	for _, l in Looks.List do if l.place ~= "emote" and Rules.owns(d, l.id) then table.insert(mine, l) end end
	if #mine == 0 then
		Panel.words(body, say("noLooks"), 18, Ui.MUTE, { Position = UDim2.fromOffset(352, 62), Size = UDim2.new(1, -352, 0, 80) })
		return
	end
	local grid = Panel.scroll(body, UDim2.fromOffset(190, 116), 10, { Position = UDim2.fromOffset(352, 58), Size = UDim2.new(1, -346, 1, -58) })
	for i, l in mine do
		local on = d.looks.worn[l.place] == l.id
		local kind = string.match(l.place, "^%w+") :: string
		local c = Panel.card(grid, Ui.TINT[string.match(l.place, ":(%w+)$") or ""] or Ui.GOLD, on, function()
			Save.call("wear", l.place, if on then nil else l.id)
			Panel.redraw()
		end)
		c.LayoutOrder = i
		Panel.heading(c, l.name, 19, nil, { Position = UDim2.fromOffset(12, 12), Size = UDim2.new(1, -24, 0, 24) })
		Panel.words(c, say("kind_" .. kind), 17, Ui.MUTE, { Position = UDim2.fromOffset(12, 40) })
		Panel.words(c, say(if on then "worn" else "wear"), 17, Ui.GOLD, { Position = UDim2.fromOffset(12, 80) })
	end
end
return Screen
