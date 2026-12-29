--!strict
-- Who the player fights beside: up to three people from this lobby.
local Players = game:GetService("Players")
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Flags = require(game:GetService("ReplicatedStorage").Shared.content.Flags)
local Panel = require(script.Parent.Parent.Panel)
local Party = {}
local say = Panel.say
Party.members = {} :: { { id: number, name: string } } -- kept up to date by Home
local asked: { [number]: number } = {}

function Party.draw(body: Frame)
	local me = Players.LocalPlayer
	Panel.words(body, say(if Flags.modes.guardian then "partySays" else "partyBattles"), 18, Ui.MUTE, { Size = UDim2.new(1, -220, 0, 48) })
	if #Party.members > 0 then
		local b = Panel.button(body, say("leaveParty"), Ui.PAPER, 200, 50, function() Save.call("party", "leave"); Panel.redraw() end, true)
		b.AnchorPoint, b.Position = Vector2.new(1, 0), UDim2.fromScale(1, 0)
	end
	local grid = Panel.scroll(body, UDim2.fromOffset(306, 74), 10, { Position = UDim2.fromOffset(0, 64), Size = UDim2.new(1, 6, 1, -64) })
	local n = 0
	for _, p in Players:GetPlayers() do
		if p == me then continue end
		n += 1
		local with = false
		for _, m in Party.members do if m.id == p.UserId then with = true end end
		local waiting = asked[p.UserId] ~= nil and os.clock() - asked[p.UserId] < 20
		local c = Panel.card(grid, if with then Panel.GO else Ui.MUTE, with)
		Panel.heading(c, p.DisplayName, 20, nil, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -140, 1, 0) })
		if with then
			Ui.text(c, say("inParty"), 17, { TextColor3 = Panel.GO, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 110, 1, 0) })
		else
			local b = Panel.button(c, say(if waiting then "invited" else "invite"), Ui.GOLD, 110, 48, function()
				if Save.call("party", "invite", p.UserId) == true then asked[p.UserId] = os.clock() end
				Panel.redraw()
			end, waiting)
			b.AnchorPoint, b.Position, b.TextSize = Vector2.new(1, 0.5), UDim2.new(1, -12, 0.5, 0), 17
		end
	end
	if n == 0 then Panel.words(body, say("alone"), 20, nil, { Position = UDim2.fromOffset(0, 80) }) end
end
return Party
