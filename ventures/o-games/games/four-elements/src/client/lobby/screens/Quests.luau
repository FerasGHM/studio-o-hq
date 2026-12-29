--!strict
-- Today's three quests. The same words are used by the small card on the lobby screen.
local Shared = game:GetService("ReplicatedStorage").Shared
local Modes = require(Shared.content.Modes)
local Pay = require(Shared.content.Pay)
local Words = require(Shared.content.Strings.Economy)
local Text = require(Shared.api.Text)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Quests = {}
local say = Panel.say

function Quests.text(q: any): string
	-- Some quests have their own words for a size, such as "Win a match".
	local key = "quest." .. q.id
	if Words[key .. q.need] then key ..= q.need end
	local mode = Modes.ById[q.arg or ""]
	return Text.get("economy." .. key, { n = q.need, mode = if mode then mode.name else q.arg, element = q.arg })
end
-- Seconds until 00:00 UTC, when new ones come.
function Quests.left(): number return 86400 - workspace:GetServerTimeNow() % 86400 end

function Quests.draw(body: Frame)
	local d = Save.data()
	local left = Quests.left()
	Panel.words(body, say("questsSays", { n = Pay.quest, h = math.floor(left / 3600), m = math.floor(left % 3600 / 60) }), 18, Ui.MUTE, { Size = UDim2.new(1, 0, 0, 26) })
	for i, q in d.quests.list do
		local c = Panel.card(body, if q.paid then Panel.GO else Ui.GOLD, q.paid)
		c.Position, c.Size = UDim2.fromOffset(0, 42 + (i - 1) * 136), UDim2.new(1, -1, 0, 124)
		Panel.pad(c, 20)
		Panel.heading(c, Quests.text(q), 24, nil, { Size = UDim2.new(1, -160, 0, 32) })
		Ui.text(c, if q.paid then say("questPaid") else "+" .. Pay.quest, 24, { TextColor3 = if q.paid then Panel.GO else Ui.GOLD, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(150, 32), TextXAlignment = Enum.TextXAlignment.Right })
		Panel.bar(c, q.got / q.need, if q.paid then Panel.GO else Ui.GOLD, { Position = UDim2.fromOffset(0, 54), Size = UDim2.new(1, -120, 0, 18) })
		Ui.text(c, say("of", { got = q.got, n = q.need }), 19, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 48), Size = UDim2.fromOffset(110, 28) })
	end
	if #d.quests.list == 0 then Panel.words(body, say("noQuests"), 22, nil, { Position = UDim2.fromOffset(0, 60) }) end
end
return Quests
