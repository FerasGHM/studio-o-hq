--!strict
-- The menu: the big doors, how to play, and everything else one level deeper behind MORE.
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Flags = require(Shared.content.Flags)
local Client = script.Parent.Parent.Parent
local Icon = require(Client.common.Icon)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Sets = require(script.Parent.Sets)
local Party = require(script.Parent.Party)
local Menu = {}
Menu.how = function() end -- set by Lobby: starts the guide
local say = Panel.say
local T = Ui.TINT
local VIOLET = Color3.fromRGB(186, 150, 255)

-- A picture for each door, so nobody has to read. `like` borrows the picture of a move.
local function picture(c: Instance, id: string, tint: Color3, size: number, x: number)
	local f = Ui.make("Frame", c, { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, x, 0.5, 0), Size = UDim2.fromOffset(size, size) })
	local like = ({ story = "Pillar", sets = "Inferno", profile = "Sunfall", settings = "Quake" } :: { [string]: string })[id]
	if like then Icon.draw(f, like, tint, size); return end
	if id == "play" then -- two crossed swords
		for s = -1, 1, 2 do
			Ui.round(Ui.make("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = UDim2.fromOffset(size * 0.13, size * 1.02), Rotation = s * 45, BackgroundColor3 = tint }), size * 0.06)
			Ui.round(Ui.make("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5 - s * 0.24, 0.69), Size = UDim2.fromOffset(size * 0.36, size * 0.1), Rotation = s * 45, BackgroundColor3 = Ui.GOLD }), size * 0.05)
		end
		return
	end
	if id == "shop" then -- a coin with Essence on it
		Ui.round(Ui.make("Frame", f, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = tint }), size / 2)
		Ui.round(Ui.make("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.42, 0.42), Rotation = 45, BackgroundColor3 = Ui.INK }), size * 0.08)
		return
	end
	local mark = ({ how = "?", more = "...", party = "+", emotes = "!" } :: { [string]: string })[id]
	local b = Ui.make("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.94, 0.94), BackgroundColor3 = tint, Rotation = if mark then 0 else 45 })
	Ui.round(b, if mark then size / 2 else size * 0.16)
	if mark then Ui.text(b, mark, size * 0.6, { Font = Enum.Font.GothamBlack, TextColor3 = Ui.INK, Size = UDim2.fromScale(1, 1), TextWrapped = false }) else b.Size = UDim2.fromScale(0.62, 0.62) end
end
local function door(body: Instance, id: string, tint: Color3, x: number, y: number, w: number, h: number, words: string, go: (() -> ())?)
	local c = Panel.card(body, tint, true, go or function() Bus.fire("open", id) end)
	c.Name, c.Position, c.Size = "Door_" .. id, UDim2.fromOffset(x, y), UDim2.fromOffset(w, h)
	local big = h > 130
	picture(c, id, tint, if big then 84 else 54, if big then 82 else 58)
	local left = if big then 156 else 106
	Panel.heading(c, say("menu_" .. id), if big then 34 else 24, tint, { Position = UDim2.new(0, left, 0.5, if big then -42 else -32), Size = UDim2.new(1, -left - 10, 0, if big then 42 else 30) })
	Panel.words(c, words, if big then 19 else 17, Ui.PAPER, { Position = UDim2.new(0, left, 0.5, if big then 4 else 2), Size = UDim2.new(1, -left - 14, 0, 46) })
end

function Menu.draw(body: Frame)
	door(body, "play", Panel.GO, 0, 0, if Flags.modes.story then 466 else 948, 172, say("door_play"))
	if Flags.modes.story then door(body, "story", VIOLET, 482, 0, 466, 172, say("door_story")) end
	door(body, "sets", T.Fire, 0, 186, 466, 172, say("door_sets"), Sets.openMine)
	door(body, "shop", Ui.GOLD, 482, 186, 466, 172, say("door_shop"))
	door(body, "how", T.Air, 0, 372, 466, 104, say("door_how"), function() Menu.how() end)
	door(body, "more", Ui.MUTE, 482, 372, 466, 104, say("door_more"))
end

Menu.More = {}
function Menu.More.draw(body: Frame)
	local done, list = 0, Save.data().quests.list
	for _, q in list do if q.paid then done += 1 end end
	local n = #Party.members
	for i, x in {
		{ "quests", T.Earth, say("of", { got = done, n = #list }) }, { "profile", T.Air, say("door_profile") },
		{ "party", T.Water, if n > 1 then say("partyN", { n = n }) else say("door_party") }, { "emotes", Ui.GOLD, say("door_emotes") },
		{ "settings", Ui.MUTE, say("door_settings") },
	} :: { { any } } do
		door(body, x[1], x[2], (i - 1) % 2 * 482, (i - 1) // 2 * 150, 466, 128, x[3])
	end
end
return Menu
