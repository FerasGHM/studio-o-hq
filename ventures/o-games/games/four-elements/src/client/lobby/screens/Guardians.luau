--!strict
-- The Guardian Gate as a screen: four Guardians, three levels each, what beating them gives, fastest times.
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Pay = require(Shared.content.Pay) :: any
local Looks = require(Shared.content.Looks)
local Bosses = Shared.content.Guardians
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Screen = {}
local say = Panel.say
Screen.List = { require(Bosses.EmberFox), require(Bosses.FrostStag), require(Bosses.SandWyrm), require(Bosses.ThunderRoc) } :: { any }
Screen.Levels = { "Challenger", "Champion", "Legend" }
-- The three looks of each Guardian, by level: trail, aura, finisher.
local PRIZE: { [string]: { string } } = { EmberFox = { "EmberPaw", "EmberFoxAura", "Foxfire" }, FrostStag = { "FrostHoof", "FrostStagAura", "Shatter" }, SandWyrm = { "Dune", "SandWyrmAura", "Sinkhole" }, ThunderRoc = { "StormFeather", "ThunderRocAura", "Thunderclap" } }
local level = 1
Bus.on("close", function(name) if name == "guardians" then level = 1 end end)
local times: { [string]: any } = {} -- "EmberFox:Challenger" -> list, or false when there is none

-- Fastest clears, asked for once a minute at most. Also used by the board at the gate.
function Screen.times(id: string, lv: string, got: () -> ()): any
	local key = id .. ":" .. lv
	local old = times[key]
	if old and os.clock() - old.at < 60 then return old.list end
	times[key] = { at = os.clock(), list = if old then old.list else false }
	task.spawn(function()
		local list = Save.call("times", id, lv)
		if type(list) == "table" then times[key].list = list; got() end
	end)
	return times[key].list
end
function Screen.clock(s: number): string return string.format("%d:%04.1f", s // 60, s % 60) end

function Screen.draw(body: Frame)
	local d = Save.data()
	local tabs = Panel.row(body, 54, 10)
	for i, l in Screen.Levels do
		local b = Panel.button(tabs, say("level_" .. l), Ui.GOLD, 170, 54, function() level = i; Panel.redraw() end, i ~= level)
		b.Name, b.LayoutOrder = "Tab_" .. l, i
	end
	local lv = Screen.Levels[level]
	Panel.words(body, say("levelSays_" .. lv), 17, Ui.MUTE, { Position = UDim2.fromOffset(556, 4), Size = UDim2.new(1, -556, 0, 50) })
	for i, g in Screen.List do
		local tint = Ui.TINT[g.element]
		local beaten = d.guardians[g.id .. ":" .. lv] ~= nil
		local open = level == 1 or d.guardians[g.id .. ":" .. Screen.Levels[level - 1]] ~= nil
		local c = Panel.card(body, tint, beaten)
		c.Name, c.Position, c.Size = g.id, UDim2.fromOffset((i - 1) * 239, 68), UDim2.new(0, 230, 1, -70)
		Panel.heading(c, g.name, 24, tint, { Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 30) })
		Panel.words(c, say("guardian_" .. g.id), 16, Ui.PAPER, { Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 104) })
		local prize = Looks.ById[PRIZE[g.id][level]]
		Panel.words(c, if beaten then say("beaten") else say("prize", { look = prize.name, kind = say("kind_" .. prize.place), n = Panel.money(Pay.guardianFirst[lv]) }), 16, Ui.GOLD, { Position = UDim2.fromOffset(16, 162), Size = UDim2.new(1, -32, 0, 66) })
		local list = Screen.times(g.id, lv, Panel.redraw)
		local best = if list and list[1] then say("fastest", { name = list[1].name, time = Screen.clock(list[1].seconds) }) else say("noTimes")
		Panel.words(c, best, 17, Ui.MUTE, { Position = UDim2.fromOffset(16, 236), Size = UDim2.new(1, -32, 0, 44) })
		local b = if open then Panel.button(c, say("fightGuardian"), Panel.GO, 198, 58, function()
			if Save.call("guardian", g.id, lv) == true then Panel.close() else Panel.tell(say("notOpen")) end
		end) else Panel.button(c, say("beatFirst", { level = say("level_" .. Screen.Levels[level - 1]) }), Ui.MUTE, 198, 58, function() end, true)
		b.Name, b.AnchorPoint, b.Position, b.TextWrapped = "Fight", Vector2.new(0, 1), UDim2.new(0, 16, 1, -16), true
		if not open then b.TextSize = 16 end
	end
end
return Screen
