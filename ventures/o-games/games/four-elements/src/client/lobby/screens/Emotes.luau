--!strict
-- The emote wheel. Roblox's own body script plays the four free ones and shows them to everyone;
-- looks that stream 7 and 8 draw later are played by whoever draws them, on the same message.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Looks = require(Shared.content.Looks)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Emotes = {}
local BUILT: { [string]: string } = { Wave = "wave", Clap = "cheer", Laugh = "laugh" }

function Emotes.can(id: string): boolean
	local l = Looks.ById[id]
	return id == "Sit" or BUILT[id] ~= nil or (l ~= nil and l.ready)
end
function Emotes.draw(body: Frame)
	local n = 0
	for _, id in Save.data().looks.emotes do
		if not Emotes.can(id) then continue end
		local c = Panel.card(body, Ui.GOLD, false, function() Panel.close(); Save.call("emote", id) end)
		c.Position, c.Size = UDim2.fromOffset(n % 4 * 239, n // 4 * 160), UDim2.fromOffset(230, 148)
		Ui.text(c, Looks.ById[id].name, 26, { Size = UDim2.fromScale(1, 1) })
		n += 1
	end
	-- Which emotes are here is chosen in client/looks/Market.
	local more = Panel.button(body, Panel.say("screen_wheel"), Ui.PAPER, 230, 50, function() Panel.open("wheel") end, true)
	more.Name, more.AnchorPoint, more.Position = "ChooseEmotes", Vector2.new(0, 1), UDim2.fromScale(0, 1)
end
function Emotes.start()
	Net.Lobby.OnClientEvent:Connect(function(kind, info)
		if kind ~= "emote" or info.userId ~= Players.LocalPlayer.UserId then return end
		local body = Players.LocalPlayer.Character
		local hum = body and body:FindFirstChildOfClass("Humanoid")
		if not hum then return end
		if info.id == "Sit" then hum.Sit = true elseif BUILT[info.id] then pcall(function() (hum :: any):PlayEmote(BUILT[info.id]) end) end
	end)
end
return Emotes
