--!strict
-- The menu: nine doors, each one tap away from anywhere in the lobby.
local Bus = require(game:GetService("ReplicatedStorage").Shared.api.Bus)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Menu = {}
local T = Ui.TINT
Menu.List = {
	{ "play", Panel.GO }, { "sets", T.Water }, { "skills", T.Fire },
	{ "story", Color3.fromRGB(186, 150, 255) }, { "guardians", Color3.fromRGB(255, 92, 92) }, { "shop", Ui.GOLD },
	{ "quests", T.Earth }, { "profile", T.Air }, { "settings", Ui.MUTE },
} :: { { any } }

function Menu.draw(body: Frame)
	local d = Save.data()
	local done = 0
	for _, q in d.quests.list do if q.paid then done += 1 end end
	local more: { [string]: string } = { quests = Panel.say("of", { got = done, n = #d.quests.list }) }
	for i, x in Menu.List do
		local id, tint = x[1], x[2]
		local c = Panel.card(body, tint, id == "play", function() Bus.fire("open", id) end)
		c.Name = "Door_" .. id
		c.Position, c.Size = UDim2.fromOffset((i - 1) % 3 * 320, (i - 1) // 3 * 160), UDim2.fromOffset(306, 148)
		local gem = Ui.make("Frame", c, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(40, 44), Size = UDim2.fromOffset(26, 26), Rotation = 45, BackgroundColor3 = tint })
		Ui.round(gem, 6)
		Panel.heading(c, Panel.say("screen_" .. id), 27, tint, { Position = UDim2.fromOffset(70, 26), Size = UDim2.new(1, -80, 0, 36) })
		Panel.words(c, more[id] or Panel.say("door_" .. id), 17, Ui.PAPER, { Position = UDim2.fromOffset(24, 78), Size = UDim2.new(1, -44, 0, 56) })
	end
end
return Menu
