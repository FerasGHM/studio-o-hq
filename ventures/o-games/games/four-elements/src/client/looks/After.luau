--!strict
-- The emote button beside the results of a battle. The emotes are those on the player's wheel.
--   After.bar(gui)      puts the button into the results' own ScreenGui, so both go together
--   After.plain(model, id)   the free emotes, which Roblox's own body script plays and shows to everyone
local Shared = game:GetService("ReplicatedStorage").Shared
local Text = require(Shared.api.Text)
local List = require(Shared.content.Looks)
local Rules = require(Shared.content.Market)
local Client = script.Parent.Parent
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Dances = require(script.Parent.Dances)
local After = {}
local PAUSE = 1.5 -- seconds between two emotes
After.PLAIN = { Wave = "wave", Clap = "cheer", Laugh = "laugh" } :: { [string]: string }

-- Sitting down is left out: the body would slide off the podium.
function After.can(id: string): boolean return After.PLAIN[id] ~= nil or Dances[id] ~= nil end
function After.plain(model: Model, id: string)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and After.PLAIN[id] then pcall(function() (hum :: any):PlayEmote(After.PLAIN[id]) end) end
end
function After.bar(gui: Instance)
	local d = Save.data()
	if not d or gui:FindFirstChild("Emotes") then return end
	local mine = {}
	for _, id in Rules.wheel(d) do if After.can(id) then table.insert(mine, id) end end
	if #mine == 0 then return end
	local rows = math.ceil(#mine / 2)
	local f = Ui.make("Frame", gui, { Name = "Emotes", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -16), Size = UDim2.fromOffset(300, 54 + rows * 52) })
	Ui.scale(f)
	local list = Ui.make("Frame", f, { Name = "List", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, rows * 52), Visible = false })
	local last = -PAUSE
	for n, id in mine do
		local b = Ui.button(list, List.ById[id].name, Ui.PAPER, function()
			if os.clock() - last < PAUSE then return end
			last = os.clock()
			list.Visible = false
			Save.call("emote", id)
		end)
		b.Name, b.TextSize = "Emote_" .. id, 16
		b.Position, b.Size = UDim2.fromOffset((n - 1) % 2 * 152, (n - 1) // 2 * 52), UDim2.fromOffset(146, 46)
	end
	local open = Ui.button(f, Text.get("shop.emote"), Ui.GOLD, function() list.Visible = not list.Visible end)
	open.Name, open.AnchorPoint, open.Position, open.Size = "Open", Vector2.new(0, 1), UDim2.fromScale(0, 1), UDim2.fromOffset(146, 48)
end
return After
