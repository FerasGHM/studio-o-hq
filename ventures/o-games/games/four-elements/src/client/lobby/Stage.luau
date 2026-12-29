--!strict
-- The stage in front of the Great Bell: things from the shop, each worn by the player's own body on a stand with
-- its name and price. First the limited items and VIP, then others from the whole shop, in turns; nothing changes
-- while the player stands near. The lists are Market.featured and Market.picks; the stage follows them.
-- Drawing the bodies: client/looks/Showcase. Where the stands are: shared/lobby/Layout.
--   Stage.open()       once the plaza stands
--   Stage.near(at)     the thing on show the player stands before, or nil
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Market = require(Shared.content.Market)
local Layout = require(Shared.lobby.Layout)
local Client = script.Parent.Parent
local Showcase = require(Client.looks.Showcase)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Panel)
local World = require(script.Parent.World)
local Kit = require(script.Parent.world.Kit)
local Plaza = require(script.Parent.world.Plaza)
local Stage = {}
local say = Panel.say
local TURN = 14 -- seconds each group of things stays
local shown: { Market.Item } = {}
local signs: { TextLabel } = {}
local rings: { { BasePart } } = {} -- the light round each stand: bright gold under a limited thing
local PLAIN, BRIGHT = Color3.fromRGB(128, 112, 96), Color3.fromRGB(255, 176, 40)
local stops: { () -> () } = {}

function Stage.near(at: Vector3): Market.Item?
	local best, dist = nil :: Market.Item?, Layout.STAGE.reach
	for n, item in shown do
		local x, z = Layout.stand(n)
		local d = math.sqrt((at.X - x) ^ 2 + (at.Z - z) ^ 2)
		if d < dist then best, dist = item, d end
	end
	return best
end
-- Every group of things there is to show this player now, at most one for each stand.
local function groups(): { { Market.Item } }
	local d = Save.data()
	local out = {}
	for _, list in { Market.featured(d), Market.picks(d) } do
		for i = 1, #list, Layout.STANDS do
			local from = math.max(1, math.min(i, #list - Layout.STANDS + 1)) -- no stand stays empty for a rest
			table.insert(out, table.move(list, from, math.min(#list, from + Layout.STANDS - 1), 1, {}))
		end
	end
	return out
end
local function put(list: { Market.Item })
	for _, stop in stops do stop() end
	table.clear(stops)
	shown = list
	local k = World.kit :: Kit.Kit
	for n = 1, Layout.STANDS do
		local item, l = list[n], signs[n]
		if item then table.insert(stops, Showcase.put(item, Plaza.stand(n), k.folder)) end
		local limited = item ~= nil and item.look ~= nil and item.look.limited == true
		for _, p in rings[n] do p.Color = if limited then BRIGHT else PLAIN end
		if not l then continue end
		l.Text = if item then item.name .. "\n" .. say(if limited then "stageLimited" else "stagePrice", { n = item.robux }) else ""
		l.TextColor3 = if limited then Ui.GOLD else Ui.PAPER
	end
end
function Stage.open()
	local k = World.kit :: Kit.Kit
	for n = 1, Layout.STANDS do
		rings[n] = {}
		for _, p in k.folder:GetChildren() do if p.Name == "Ring_show" .. n then table.insert(rings[n], p :: BasePart) end end
		local over = k.folder:FindFirstChild("Sign_show" .. n) :: BasePart?
		if over then signs[n] = Kit.sign(k, over, "", Ui.PAPER, 2.5, 120, if n % 2 == 0 then 2.7 else 0) end -- in two rows, so they can be large
	end
	task.spawn(function()
		local turn = 0
		while World.showing == "lobby" do
			local all = groups()
			local body = Players.LocalPlayer.Character
			local root = body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
			if #all == 0 then put({})
			elseif turn == 0 or #all > 1 and not (root and Stage.near(root.Position)) then
				turn += 1
				put(all[(turn - 1) % #all + 1])
			end
			task.wait(TURN)
		end
	end)
end
return Stage
