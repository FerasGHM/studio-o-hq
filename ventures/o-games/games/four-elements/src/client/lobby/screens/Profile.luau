--!strict
-- The player's own page: their battles, what they own and what they wear.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Flags = require(Shared.content.Flags)
local Looks = require(Shared.content.Looks)
local Modes = require(Shared.content.Modes)
local Record = require(Shared.economy.Record)
local Skills = require(Shared.content.Skills)
local Rules = require(Shared.content.Market)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Screen = {}
local say = Panel.say
local tab = "battles" -- battles | looks
Bus.on("close", function(name) if name == "profile" then tab = "battles" end end) -- opens at the battles every time
local function count(t: { [string]: any }): number
	local n = 0
	for _ in t do n += 1 end
	return n
end

-- What the player wears; a tap puts it on or takes it off.
local function looks(body: Frame, d: any)
	local mine = {}
	for _, l in Looks.List do if l.place ~= "emote" and Rules.owns(d, l.id) then table.insert(mine, l) end end
	if #mine == 0 then
		Panel.words(body, say(if Flags.modes.story then "noLooks" else "noLooksShop"), 18, Ui.MUTE, { Size = UDim2.new(1, 0, 0, 80) })
		return
	end
	local grid = Panel.scroll(body, UDim2.fromOffset(190, 116), 10, { Size = UDim2.new(1, 6, 1, 0) })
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

-- The same three numbers for each kind of battle played so far.
-- Guardian Fights come last, in their own colour: they are not part of the total.
local ORDER = { "duel", "2v2", "3v3", "brawl", "pc", "guardian" }
local WHERE = { played = 0.52, won = 0.74, lost = 0.96 } -- right edge of each column
local function battles(body: Frame, record: any)
	local list = {}
	for _, id in ORDER do if (id ~= "guardian" or Flags.modes.guardian) and record.modes[id].played > 0 then table.insert(list, id) end end
	if #list == 0 then
		Panel.words(body, say("noBattles"), 18, Ui.MUTE, { Size = UDim2.new(1, 0, 0, 60) })
		return
	end
	local function number(parent: Instance, key: string, text: string, size: number, tint: Color3, y: number)
		Ui.text(parent, text, size, { TextColor3 = tint, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(WHERE[key], 0, 0, y), Size = UDim2.fromOffset(120, 26), TextXAlignment = Enum.TextXAlignment.Right })
	end
	for key in WHERE do number(body, key, say("column_" .. key), 16, Ui.MUTE, 0) end
	for i, id in list do
		local m, apart = record.modes[id], id == "guardian"
		local row = Panel.card(body, if apart then Ui.GOLD else Ui.MUTE, false)
		row.Name, row.Position, row.Size = "Row_" .. id, UDim2.fromOffset(1, 28 + (i - 1) * 47), UDim2.new(1, -2, 0, 41)
		Panel.heading(row, if apart then say("guardianFights") else Modes.ById[id].name, 19, if apart then Ui.GOLD else nil, { Position = UDim2.fromOffset(16, 8), Size = UDim2.new(0.4, 0, 0, 25) })
		-- First of twelve is rare, so a Brawl also shows how often it was close.
		if id == "brawl" and m.top3 > 0 then Panel.words(row, say("top3", { n = m.top3 }), 16, Ui.MUTE, { Position = UDim2.fromOffset(84, 11), Size = UDim2.fromOffset(120, 20) }) end
		number(row, "played", Panel.money(m.played), 19, Ui.PAPER, 7)
		number(row, "won", Panel.money(m.won), 19, Panel.GO, 7)
		number(row, "lost", Panel.money(m.lost), 19, Ui.PAPER, 7)
	end
end

function Screen.draw(body: Frame)
	local d = Save.data()
	local record = Record.of(d)
	local total = record.total
	-- Who this is and what they own.
	local left = Panel.card(body, Ui.TINT[d.start], false)
	left.Size = UDim2.new(0, 330, 1, -4)
	Panel.pad(left, 20)
	Panel.heading(left, Players.LocalPlayer.DisplayName, 28, nil, { Size = UDim2.new(1, 0, 0, 36) })
	local title = d.looks.worn.title and Looks.ById[d.looks.worn.title]
	Panel.words(left, if title then title.name else say("noTitle"), 17, if title then Ui.GOLD else Ui.MUTE, { Position = UDim2.fromOffset(0, 40) })
	for i, e in { "Fire", "Water", "Earth", "Air" } do
		local have = table.find(d.elements, e) ~= nil
		local chip = Ui.make("Frame", left, { Name = "Element_" .. e, Position = UDim2.fromOffset((i - 1) * 73, 78), Size = UDim2.fromOffset(68, 40), BackgroundColor3 = if have then Ui.TINT[e] else Panel.DEEP })
		Ui.round(chip, 10)
		Ui.text(chip, e, 17, { TextColor3 = if have then Ui.INK else Ui.MUTE, Size = UDim2.fromScale(1, 1) })
	end
	local lines = {
		{ say("skillsOwned"), say("of", { got = count(d.skills), n = #Skills.List }) },
		{ say("ultsOwned"), say("of", { got = count(d.ults), n = #Skills.Ultimates }) },
	}
	if Flags.modes.story then table.insert(lines, { say("templesAwake"), say("of", { got = #d.story.temples, n = 3 }) }) end
	if Flags.modes.guardian then table.insert(lines, { say("guardiansBeaten"), say("of", { got = count(d.guardians), n = 12 }) }) end
	-- What played minus won minus lost leaves over, and battles walked out of; only when there are any.
	for _, x in { { "drawn", total.drawn }, { "leftEarly", total.left }, { "earlier", record.earlier } } :: { { any } } do
		if x[2] > 0 then table.insert(lines, { say(x[1]), Panel.money(x[2]) }) end
	end
	for i, l in lines do
		Panel.words(left, l[1], 18, Ui.MUTE, { Position = UDim2.fromOffset(0, 100 + i * 41), Size = UDim2.new(0.76, 0, 0, 26) })
		Ui.text(left, l[2], 21, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 98 + i * 41), Size = UDim2.new(0.34, 0, 0, 28), TextXAlignment = Enum.TextXAlignment.Right })
	end
	-- All battles together, in large numbers.
	for i, x in { { "battlesPlayed", total.played, Ui.GOLD }, { "battlesWon", total.won, Panel.GO }, { "battlesLost", total.lost, Ui.PAPER } } :: { { any } } do
		local c = Panel.card(body, x[3], false)
		c.Name, c.Position, c.Size = "Total_" .. x[1], UDim2.fromOffset(348 + (i - 1) * 202, 1), UDim2.fromOffset(194, 98)
		Ui.text(c, Panel.money(x[2]), 38, { Font = Enum.Font.GothamBlack, TextColor3 = x[3], Position = UDim2.fromOffset(0, 12) })
		Ui.text(c, say(x[1]), 17, { Font = Panel.BODY, TextColor3 = Ui.MUTE, Position = UDim2.fromOffset(0, 62) })
	end
	for i, id in { "battles", "looks" } do
		local b = Panel.button(body, say("tab_" .. id), Ui.GOLD, 160, 46, function() tab = id; Panel.redraw() end, tab ~= id)
		b.Name, b.Position = "Tab_" .. id, UDim2.fromOffset(348 + (i - 1) * 170, 112)
	end
	if tab == "looks" then
		local shop = Panel.button(body, say("toShop"), Ui.PAPER, 130, 46, function() Bus.fire("open", "shop") end, true)
		shop.Name, shop.AnchorPoint, shop.Position = "ToShop", Vector2.new(1, 0), UDim2.new(1, 0, 0, 112)
	end
	local area = Ui.make("Frame", body, { Name = "Area", BackgroundTransparency = 1, Position = UDim2.fromOffset(348, 172), Size = UDim2.new(1, -348, 1, -172) })
	if tab == "looks" then looks(area, d) else battles(area, record) end
end
return Screen
