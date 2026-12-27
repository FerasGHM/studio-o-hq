--!strict
-- The stage in front of the Great Bell: what is new in the shop, each worn by the player's own body on a stand
-- with its name and price. The list is shared/content/Market.featured; change it there and the stage follows.
-- Drawing the bodies: client/looks/Showcase. Where the stands are: shared/lobby/Layout.figure.
--   Stage.open()       once the plaza stands
--   Stage.near(at)     the thing on show the player stands before, or nil
local Shared = game:GetService("ReplicatedStorage").Shared
local Market = require(Shared.content.Market)
local Layout = require(Shared.lobby.Layout)
local Client = script.Parent.Parent
local Showcase = require(Client.looks.Showcase)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Panel)
local World = require(script.Parent.World)
local Kit = require(script.Parent.world.Kit)
local Stage = {}
local say = Panel.say

function Stage.near(at: Vector3): Market.Item?
	local list = Market.featured()
	local best, dist = nil :: Market.Item?, Layout.STAGE.reach
	for n, item in list do
		local d = ((Layout.figure(n, #list).Position - at) * Vector3.new(1, 0, 1)).Magnitude
		if d < dist then best, dist = item, d end
	end
	return best
end
function Stage.open()
	local k = World.kit :: Kit.Kit
	local list = Market.featured()
	for n, item in list do
		task.spawn(Showcase.put, item, Layout.figure(n, #list), k.folder)
		local over = k.folder:FindFirstChild("Sign_show" .. n) :: BasePart?
		if not over then continue end
		local limited = item.look ~= nil and item.look.limited == true
		local price = say(if limited then "stageLimited" else "stagePrice", { n = item.robux })
		Kit.sign(k, over, item.name .. "\n" .. price, if limited then Ui.PAPER else Ui.GOLD, 1.7, 90)
	end
end
return Stage
