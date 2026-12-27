--!strict
-- Which two of an element's three basic skills to keep: right after buying it, or back in the lobby for somebody who
-- won it in the story and left before choosing. Closing it leaves it open for the next visit.
local Shared = game:GetService("ReplicatedStorage").Shared
local Skills = require(Shared.content.Skills)
local Picks = require(Shared.story.Picks)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Face = require(script.Parent.Skills)
local Pick = {}
local say = Panel.say
local element: string? = nil
local chosen: { string } = {}
local busy = false

function Pick.pending(): string? return Picks.pending(Save.data()) end

function Pick.draw(body: Frame)
	local e = Pick.pending()
	if not e then return end
	if e ~= element then element, chosen = e, {} end
	Panel.heading(body, say("pickWon", { element = e, n = #chosen }), 24, Ui.TINT[e])
	Panel.words(body, say("pickWonSays"), 17, Ui.MUTE, { Position = UDim2.fromOffset(0, 36), Size = UDim2.new(1, 0, 0, 24) })
	for i, id in Skills.of("skill", e, "basic") do
		local at = table.find(chosen, id)
		local c = Panel.card(body, Ui.TINT[e], at ~= nil, function()
			if busy then return end
			if at then table.remove(chosen, at) else
				if #chosen == 2 then table.remove(chosen, 1) end
				table.insert(chosen, id)
			end
			Panel.redraw()
		end)
		c.Name, c.Position, c.Size = id, UDim2.fromOffset((i - 1) * 319, 82), UDim2.fromOffset(306, 210)
		Face.face(c, Skills.ById[id])
		if at then Panel.tick(c, Panel.GO, 32, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -12) }) end
	end
	local take = Panel.button(body, say("keep"), if #chosen == 2 then Panel.GO else Ui.MUTE, 340, 70, function()
		if busy or #chosen ~= 2 then return end
		busy = true
		local good = Save.call("claim", e, table.clone(chosen))
		busy = false
		-- The new save may arrive a moment after the answer, so the answer decides.
		if good then Panel.back() else Panel.tell(say("tryAgain")) end
	end)
	take.Name, take.AnchorPoint, take.Position, take.TextSize = "Keep", Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 330), 25
end
return Pick
