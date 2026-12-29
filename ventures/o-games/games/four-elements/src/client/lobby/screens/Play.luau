--!strict
-- Play: tap a way to fight and it starts. Versus PC and the Guardian Fights are one tap further.
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Flags = require(Shared.content.Flags)
local Arenas = require(Shared.content.Arenas)
local Modes = require(Shared.content.Modes)
local Text = require(Shared.api.Text)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Play = {}
local say = Panel.say
Play.Modes = { "duel", "2v2", "3v3", "brawl" }
local TINT: { [string]: Color3 } = { duel = Ui.TINT.Fire, ["2v2"] = Ui.TINT.Water, ["3v3"] = Ui.TINT.Earth, brawl = Ui.TINT.Air }
local RED = Color3.fromRGB(255, 92, 92)
local arena = 0 -- 0 = any

-- One dot per fighter: how big the fight is, without reading.
local function people(c: Instance, id: string, tint: Color3)
	local function dots(x: number, n: number, color: Color3)
		for i = 1, n do
			local at = UDim2.fromOffset(x + (i - 1) * 22, 74)
			Ui.round(Ui.make("Frame", c, { Position = at, Size = UDim2.fromOffset(14, 14), BackgroundColor3 = color }), 7)
			Ui.round(Ui.make("Frame", c, { Position = at + UDim2.fromOffset(-2, 17), Size = UDim2.fromOffset(18, 16), BackgroundColor3 = color }), 7)
		end
	end
	if id == "brawl" then dots(22, 8, tint); return end
	local n = Modes.ById[id].size
	dots(22, n, Ui.TINT.Water)
	Panel.heading(c, "VS", 18, Ui.MUTE, { Position = UDim2.fromOffset(28 + n * 22, 80), Size = UDim2.fromOffset(34, 22) })
	dots(70 + n * 22, n, RED)
end

function Play.draw(body: Frame)
	for i, id in Play.Modes do
		local c = Panel.card(body, TINT[id], true, function()
			if Save.call("play", id) == true then Panel.close() else Panel.redraw() end
		end)
		c.Name = "Mode_" .. id
		c.Position, c.Size = UDim2.fromOffset((i - 1) % 2 * 298, (i - 1) // 2 * 198), UDim2.fromOffset(286, 186)
		Panel.heading(c, Modes.ById[id].name, 32, TINT[id], { Position = UDim2.fromOffset(20, 16), Size = UDim2.new(1, -30, 0, 40) })
		people(c, id, TINT[id])
		Panel.words(c, say("mode_" .. id), 18, Ui.PAPER, { Position = UDim2.fromOffset(20, 124), Size = UDim2.new(1, -34, 0, 50) })
	end
	local friends = Panel.button(body, say("withFriends"), Ui.TINT.Water, if Flags.modes.guardian then 584 else 948, 72, function() Bus.fire("open", "party") end, true)
	friends.Name, friends.Position, friends.TextSize = "Friends", UDim2.fromOffset(0, 398), 24
	for i, x in { { "versus", Ui.GOLD, "pc", "pcSays" }, { "guardians", RED, "screen_guardians", "door_guardians" } } :: { { any } } do
		if x[1] == "guardians" and not Flags.modes.guardian then continue end
		local c = Panel.card(body, x[2], true, function() Bus.fire("open", x[1]) end)
		c.Name = "Open_" .. x[1]
		c.Position, c.Size = UDim2.fromOffset(612, (i - 1) * 242), UDim2.fromOffset(336, if Flags.modes.guardian then 228 else 384)
		Panel.heading(c, say(x[3]), 32, x[2], { Position = UDim2.fromOffset(20, 40), Size = UDim2.new(1, -30, 0, 40) })
		Panel.words(c, say(x[4]), 20, Ui.PAPER, { Position = UDim2.fromOffset(20, 92), Size = UDim2.new(1, -40, 0, 100) })
		if Flags.modes.guardian then continue end
		-- The eight levels, the one that suits the player lit.
		local best = Save.data().botLevel or 1
		for n = 1, 8 do
			local l = Panel.heading(c, tostring(n), 26, if n == best then Ui.INK else Ui.GOLD, { Position = UDim2.fromOffset(20 + (n - 1) % 4 * 75, 206 + (n - 1) // 4 * 78), Size = UDim2.fromOffset(66, 66), TextXAlignment = Enum.TextXAlignment.Center, BackgroundTransparency = if n == best then 0 else 0.85, BackgroundColor3 = Ui.GOLD })
			Ui.round(l, 14)
		end
	end
end

-- Versus PC: the level that suits the player is one big button; the others start with one tap too.
Play.Versus = {}
function Play.Versus.draw(body: Frame)
	local ready = {} :: { Arenas.Arena }
	for _, a in Arenas do if a.ready and table.find(a.modes, "pc") then table.insert(ready, a) end end
	if arena > #ready then arena = 0 end
	local function fight(level: number)
		if Save.call("pc", level, if arena > 0 then ready[arena].id else nil) == true then Panel.close() else Panel.tell(Text.get("queue.why_travel")) end
	end
	local best = Save.data().botLevel or 1 -- the server works it out
	local go = Panel.button(body, say("fightPc", { n = best }), Panel.GO, 948, 112, function() fight(best) end)
	go.Name, go.TextSize = "StartPc", 38
	Panel.words(body, say("pcLevels"), 21, Ui.PAPER, { Position = UDim2.fromOffset(0, 134), Size = UDim2.new(1, 0, 0, 28) })
	for n = 1, 8 do
		local b = Panel.button(body, tostring(n), if n == best then Panel.GO else Ui.GOLD, 228, 78, function() fight(n) end, true)
		b.Name, b.TextSize, b.Position = "Level" .. n, 34, UDim2.fromOffset((n - 1) % 4 * 240, 172 + (n - 1) // 4 * 90)
	end
	local dummy = Panel.button(body, say("dummy"), Ui.PAPER, 468, 84, function() fight(0) end, true)
	dummy.Name, dummy.TextSize, dummy.Position = "Level0", 23, UDim2.fromOffset(0, 372)
	if #ready > 1 then
		local b = Panel.button(body, say("arena", { name = if arena == 0 then say("anyArena") else ready[arena].name }), Ui.PAPER, 468, 84, function() arena = (arena + 1) % (#ready + 1); Panel.redraw() end, true)
		b.Name, b.TextSize, b.Position = "Arena", 23, UDim2.fromOffset(480, 372)
	end
end
return Play
