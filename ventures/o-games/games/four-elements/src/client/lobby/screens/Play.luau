--!strict
-- Play: Quick Match in the mode played last, and Versus PC with its eight levels and the still dummy.
local Shared = game:GetService("ReplicatedStorage").Shared
local Arenas = require(Shared.content.Arenas)
local Modes = require(Shared.content.Modes)
local Economy = require(Shared.economy.Economy)
local Text = require(Shared.api.Text)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Play = {}
local say = Panel.say
Play.Modes = { "duel", "2v2", "3v3", "brawl" }
local TINT: { [string]: Color3 } = { duel = Ui.TINT.Fire, ["2v2"] = Ui.TINT.Water, ["3v3"] = Ui.TINT.Earth, brawl = Ui.TINT.Air }
local chosen: string? = nil
local level: number? = nil
local arena = 0 -- 0 = any

function Play.mode(): string
	local d = Save.data()
	local last = chosen or (d and d.settings.mode)
	return if last and table.find(Play.Modes, last) then last else "duel"
end
-- The level the game suggests. The hidden number stays on the server; until it is sent along, fights played decide.
function Play.suggested(d: any): number
	return d.suggested or Economy.botLevel({ fights = d.fights, skill = {} } :: any)
end
function Play.find(mode: string)
	if Save.call("play", mode) == true then Panel.close() else Panel.redraw() end
end

function Play.draw(body: Frame, args: any)
	local d = Save.data()
	local mode = Play.mode()
	local left = Ui.make("Frame", body, { BackgroundTransparency = 1, Size = UDim2.new(0, 580, 1, 0) })
	Panel.heading(left, say("quick"), 24)
	Panel.words(left, say("quickSays"), 17, Ui.MUTE, { Position = UDim2.fromOffset(0, 32), Size = UDim2.new(1, 0, 0, 24) })
	for i, id in Play.Modes do
		local m, on = Modes.ById[id], id == mode
		local c = Panel.card(left, TINT[id], on, function() chosen = id; Panel.redraw() end)
		c.Name = "Mode_" .. id
		c.Position, c.Size = UDim2.fromOffset((i - 1) % 2 * 294, 66 + (i - 1) // 2 * 142), UDim2.fromOffset(284, 132)
		Panel.heading(c, m.name, 27, TINT[id], { Position = UDim2.fromOffset(18, 12) })
		Panel.words(c, say("mode_" .. id), 17, Ui.PAPER, { Position = UDim2.fromOffset(18, 50), Size = UDim2.new(1, -36, 0, 70) })
	end
	local go = Panel.button(left, say("find"), Panel.GO, 578, 84, function() Play.find(mode) end)
	go.Name, go.Position, go.TextSize = "Find", UDim2.fromOffset(0, 384), 32

	local right = Panel.card(body, Ui.GOLD, args == "pc")
	right.Position, right.Size = UDim2.new(1, -352, 0, 0), UDim2.new(0, 352, 1, -8)
	Panel.pad(right, 18)
	Panel.heading(right, say("pc"), 24, Ui.GOLD)
	local best = Play.suggested(d)
	local at = level or best
	Panel.words(right, if at == 0 then say("dummySays") elseif at < best then say("pcEasy") else say("pcSays"), 17, Ui.MUTE, { Position = UDim2.fromOffset(0, 34), Size = UDim2.new(1, 0, 0, 68) })
	for n = 0, 8 do
		local b = Panel.button(right, if n == 0 then say("dummy") else tostring(n), if n == at then Ui.GOLD else Ui.INK, if n == 0 then 312 else 72, 54, function() level = n; Panel.redraw() end)
		b.Name = "Level" .. n
		b.Position = if n == 0 then UDim2.fromOffset(0, 230) else UDim2.fromOffset((n - 1) % 4 * 80, 108 + (n - 1) // 4 * 61)
		if n ~= at then b.TextColor3 = if n == best then Ui.GOLD else Ui.PAPER; Ui.line(b, if n == best then Ui.GOLD else Ui.MUTE, 1.5) end
	end
	local ready = {} :: { Arenas.Arena }
	for _, a in Arenas do if a.ready and table.find(a.modes, "pc") then table.insert(ready, a) end end
	if arena > #ready then arena = 0 end
	if #ready > 1 then
		Panel.button(right, say("arena", { name = if arena == 0 then say("anyArena") else ready[arena].name }), Ui.PAPER, 312, 48, function() arena = (arena + 1) % (#ready + 1); Panel.redraw() end, true).Position = UDim2.fromOffset(0, 298)
	end
	local start = Panel.button(right, if at == 0 then say("practise") else say("fightPc", { n = at }), Ui.GOLD, 312, 70, function()
		if Save.call("pc", at, if arena > 0 then ready[arena].id else nil) == true then Panel.close() else Panel.tell(Text.get("queue.why_travel")) end
	end)
	start.Name, start.AnchorPoint, start.Position, start.TextSize = "StartPc", Vector2.new(0, 1), UDim2.fromScale(0, 1), 24
end
return Play
