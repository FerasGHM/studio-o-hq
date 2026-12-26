--!strict
-- The Story Gate as a screen: how far each temple is, what can be played now, and what opens next.
local Shared = game:GetService("ReplicatedStorage").Shared
local Prices = require(Shared.content.Prices)
local Chapters = Shared.content.Chapters
local Layout = require(Shared.lobby.Layout)
local Temples = require(Shared.economy.Temples)
local Save = require(script.Parent.Parent.Parent.common.Save)
local Ui = require(script.Parent.Parent.Parent.common.Ui)
local Panel = require(script.Parent.Parent.Panel)
local Story = {}
local say = Panel.say
local names: { [string]: string } = {}
for _, part in { require(Chapters.Around), require(Chapters.Fire), require(Chapters.Water), require(Chapters.Earth), require(Chapters.Air) } :: { any } do
	for _, c in part do names[c.id] = c.name end
end

function Story.name(id: string): string
	local e, n = Temples.split(id)
	return names[id] or (if e then say("chapterOf", { temple = Layout.Temples[e].name, n = n }) else say("chapter_" .. id))
end
local function cleared(d: any, e: string): number
	local n = 0
	for i = 1, Temples.LENGTH do if d.story.done[e .. i] then n += 1 end end
	return n
end
function Story.play(id: string): boolean
	local good = Save.call("chapter", id) == true
	if good then Panel.close() else Panel.tell(say("notOpen")) end
	return good
end

function Story.draw(body: Frame)
	local d = Save.data()
	local open = Temples.open(d)
	local function chapter(parent: Instance, id: string, w: number): TextButton
		local b = Panel.button(parent, say("playChapter", { name = Story.name(id) }), Panel.GO, w, 52, function() Story.play(id) end)
		b.Name, b.TextSize, b.TextWrapped = "Play_" .. id, 16, true
		return b
	end
	-- The four temples, the player's own last.
	local order = {}
	for _, e in Temples.ELEMENTS do if e ~= d.start then table.insert(order, e) end end
	table.insert(order, d.start)
	for i, e in order do
		local t, home, n = Layout.Temples[e], e == d.start, cleared(d, e)
		local awake = table.find(d.story.temples, e) ~= nil
		local c = Panel.card(body, Ui.TINT[e], awake)
		c.Position, c.Size = UDim2.fromOffset((i - 1) * 239, 0), UDim2.fromOffset(230, 300)
		Panel.heading(c, t.name, 24, Ui.TINT[e], { Position = UDim2.fromOffset(16, 14), Size = UDim2.new(1, -32, 0, 30) })
		Panel.words(c, if home then say("homeSays", { mentor = t.mentor }) elseif awake then say("awake", { guardian = t.guardian }) else say("templeSays", { guardian = t.guardian, element = e }), 16, Ui.PAPER, { Position = UDim2.fromOffset(16, 50), Size = UDim2.new(1, -32, 0, 106) })
		if not home or Temples.finished(d) then
			Panel.words(c, say("chapters", { n = n }), 17, Ui.MUTE, { Position = UDim2.fromOffset(16, 172), Size = UDim2.new(1, -32, 0, 20) })
			Panel.bar(c, n / Temples.LENGTH, Ui.TINT[e], { Position = UDim2.fromOffset(16, 196), Size = UDim2.new(1, -32, 0, 14) })
		end
		for _, id in open do
			if Temples.split(id) == e then
				local b = chapter(c, id, 198)
				b.AnchorPoint, b.Position = Vector2.new(0, 1), UDim2.new(0, 16, 1, -16)
			end
		end
	end
	-- Everything that belongs to no temple, and the next gate.
	local foot = Panel.card(body, Ui.GOLD, false)
	foot.Position, foot.Size = UDim2.fromOffset(0, 314), UDim2.new(1, -1, 0, 156)
	Panel.pad(foot, 18)
	local played = #d.story.temples
	local need = Prices.templeFights[math.min(3, played + 1)]
	local line = if Temples.finished(d) then say("storyDone") elseif not d.story.done.Prologue then say("prologueSays") elseif played >= 3 then say("finaleSays") elseif Temples.gate(d) then say("gateOpen") else say("gateNeeds", { n = need })
	Panel.heading(foot, line, 21, Ui.GOLD, { Size = UDim2.new(1, 0, 0, 28) })
	if d.story.done.Prologue and played < 3 and not Temples.gate(d) then
		Panel.bar(foot, d.fights / need, Ui.GOLD, { Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, -120, 0, 18) })
		Ui.text(foot, say("of", { got = d.fights, n = need }), 19, { TextColor3 = Ui.GOLD, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 40), Size = UDim2.fromOffset(110, 28) })
		Panel.words(foot, say("gateHow"), 16, Ui.MUTE, { Position = UDim2.fromOffset(0, 78), Size = UDim2.new(1, 0, 0, 40) })
	end
	local r = Panel.row(foot, 52, 12, { Position = UDim2.fromOffset(0, 60) })
	for _, id in open do if not Temples.split(id) then chapter(r, id, 260) end end
end
return Story
