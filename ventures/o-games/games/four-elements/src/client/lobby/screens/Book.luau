--!strict
-- The guide to read: a list of topics on the left, one page of short lines on the right. Opened at the big book by
-- the arrival point, from the menu's How to play, and from there on to the practice. Its pages: shared/lobby/Book.
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Pages = require(Shared.lobby.Book)
local Client = script.Parent.Parent.Parent
local Icon = require(Client.common.Icon)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Book = {}
Book.practice = function() end -- set by Lobby: starts the practice on a dummy
local say = Panel.say
local at = 1

local function device(): number
	local p = UserInputService.PreferredInput
	return if p == Enum.PreferredInput.Touch then 1 elseif p == Enum.PreferredInput.Gamepad then 3 else 2
end
local function turn(to: number) at = to; Panel.redraw() end

function Book.draw(body: Frame)
	local pages = Pages.pages()
	local page = pages[at]
	local list = Panel.column(body, 8, { Size = UDim2.new(0, 226, 1, 0) })
	for i, p in pages do
		local b = Panel.button(list, say("book_" .. p.id), Ui.GOLD, 226, 62, function() turn(i) end, i ~= at)
		b.Name, b.LayoutOrder = "Topic_" .. p.id, i
	end
	local right = Ui.make("Frame", body, { Name = "Page", BackgroundTransparency = 1, Position = UDim2.fromOffset(246, 0), Size = UDim2.new(1, -246, 1, 0) })
	for i, r in page.rows do
		local tint = if r.tint then Ui.TINT[r.tint] else Ui.GOLD
		local c = Panel.card(right, tint, false)
		c.Name, c.Position, c.Size = "Line_" .. r.key, UDim2.fromOffset(0, (i - 1) * 102), UDim2.new(1, 0, 0, 94)
		local pic = Ui.make("Frame", c, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 48, 0.5, 0), Size = UDim2.fromOffset(52, 52) })
		Icon.draw(pic, r.icon, tint, 52)
		local key, n = "book_" .. page.id .. "_" .. r.key, r.n or {}
		if r.keys then
			n = table.clone(n)
			n.key = say(key .. "_" .. device())
		end
		Panel.heading(c, say(key .. "_t"), 22, tint, { Position = UDim2.fromOffset(98, 8), Size = UDim2.new(1, -112, 0, 26) })
		Panel.words(c, say(key, n), 18, Ui.PAPER, { Position = UDim2.fromOffset(98, 36), Size = UDim2.new(1, -112, 0, 50) })
	end
	if page.practice then
		local b = Panel.button(right, say("bookPractice"), Panel.GO, 340, 54, function() Panel.close(); Book.practice() end)
		b.Name, b.Position = "Practice", UDim2.fromOffset(0, 414)
	end
	if at < #pages then
		local b = Panel.button(right, say("next"), Ui.GOLD, 200, 54, function() turn(at + 1) end)
		b.Name, b.AnchorPoint, b.Position = "NextPage", Vector2.new(1, 0), UDim2.new(1, 0, 0, 414)
	end
end
return Book
