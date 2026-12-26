--!strict
-- The words of a chapter: its title, the goal, what people say, a boss's parts, tries left, and the panel
-- at the end with what was won and the choice of two skills. Owner: story framework (stream 9).
--   Talk.title(chapter, element)   Talk.message(kind, info)   Talk.step(dt)   Talk.clear()
--   Talk.cover(on)   a dark screen until the chapter is there
--   Talk.results(info, chapter)
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Text = require(Shared.api.Text)
local Looks = require(Shared.content.Looks)
local Skills = require(Shared.content.Skills)
local Book = require(Shared.story.Book)
local Picks = require(Shared.story.Picks)
local Client = script.Parent.Parent
local Coach = require(Client.common.Coach)
local FightClient = require(Client.common.FightClient)
local Hud = require(Client.common.Hud)
local Icon = require(Client.common.Icon)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Sfx = require(Client.fx.Sfx)
local Play = require(script.Parent.Play)
local Talk = {}
local t = function(key: string, args: any?): string return Text.get("story." .. key, args) end
local GREY = Color3.fromRGB(150, 154, 168)

local gui: ScreenGui? = nil
local ref: any = {}
local queue: { any } = {} -- lines still to be said
local left = 0 -- seconds the current line stays
local hush = 0 -- seconds until the next line may start, while a title or a banner is read
local bosses: { [any]: any } = {}
local lives: number? = nil
local wave: any = nil
local element = "Fire"
local temple: string? = nil
local wanted = false -- there is a goal to show
local LEFT, GOAL = 24, 330

local function gone(o: GuiObject, time: number)
	local all: { Instance } = o:GetDescendants()
	table.insert(all, o)
	for _, d: any in all do
		if d:IsA("TextLabel") then TweenService:Create(d, TweenInfo.new(time), { TextTransparency = 1, TextStrokeTransparency = 1, BackgroundTransparency = 1 }):Play()
		elseif d:IsA("Frame") then TweenService:Create(d, TweenInfo.new(time), { BackgroundTransparency = 1 }):Play() end
	end
	task.delay(time + 0.05, function() o:Destroy() end)
end
local function screen(): ScreenGui
	if gui and gui.Parent then return gui end
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Story", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 1 })
	gui = g
	-- The goal, under your own bars.
	local goal = Ui.make("Frame", g, { Name = "Goal", BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.35, Position = UDim2.fromOffset(24, 96), Size = UDim2.fromOffset(330, 0), AutomaticSize = Enum.AutomaticSize.Y, Visible = false })
	Ui.round(goal, 10)
	Ui.scale(goal, 0.7)
	Ui.make("UIPadding", goal, { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 12) })
	Ui.make("UIListLayout", goal, { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder })
	ref.goal = goal
	ref.objective = Ui.text(goal, "", 18, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 })
	ref.under = Ui.text(goal, "", 14, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium, LayoutOrder = 2 })
	local back = Ui.make("Frame", goal, { Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = Ui.PANEL, Visible = false, LayoutOrder = 3 })
	Ui.round(back, 4)
	ref.done = Ui.make("Frame", back, { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Ui.GOLD })
	Ui.round(ref.done, 4)
	ref.doneBack = back
	-- What somebody says: a card at the top, clear of the thumbs.
	local card = Ui.make("Frame", g, { Name = "Line", Position = UDim2.new(0.5, 0, 0, 104), Size = UDim2.fromOffset(530, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.1, Visible = false })
	Ui.round(card, 14)
	Ui.scale(card, 0.7)
	Ui.make("UIPadding", card, { PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 9), PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) })
	Ui.make("UIListLayout", card, { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder })
	ref.card = card
	ref.edge = Ui.line(card, Ui.GOLD, 2)
	ref.who = Ui.text(card, "", 15, { Size = UDim2.new(1, 0, 0, 18), TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamBlack, LayoutOrder = 1 })
	ref.says = Ui.text(card, "", 19, { Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, TextXAlignment = Enum.TextXAlignment.Left, Font = Enum.Font.GothamMedium, LayoutOrder = 2 })
	-- The parts of a boss, in the middle between the two health bars.
	ref.plates = Ui.make("Frame", g, { Name = "Bosses", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(84, 80) })
	Ui.make("UIListLayout", ref.plates, { Padding = UDim.new(0, 5), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	return g
end

---------------------------------------------------------------- The cover and the title
local veil: ScreenGui? = nil
function Talk.cover(on: boolean)
	if on and not veil then
		veil = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Cover", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30 })
		Ui.make("Frame", veil, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Ui.INK })
	elseif not on and veil then
		local v = veil
		veil = nil
		local f = v:FindFirstChildOfClass("Frame")
		if f then TweenService:Create(f, TweenInfo.new(0.7), { BackgroundTransparency = 1 }):Play() end
		task.delay(0.75, function() v:Destroy() end)
	end
end
function Talk.title(chapter: any, own: string)
	element, temple = own, chapter.temple
	local g = screen()
	local f = Ui.make("Frame", g, { Name = "Title", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromOffset(900, 130) })
	Ui.scale(f)
	-- A dark band, fading out to the sides, so that it reads over snow and clouds too.
	local band = Ui.make("Frame", f, { Name = "Band", BackgroundColor3 = Ui.INK, BackgroundTransparency = 0, BorderSizePixel = 0, Position = UDim2.fromOffset(0, -14), Size = UDim2.new(1, 0, 1, 4) })
	Ui.make("UIGradient", band, { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.4), NumberSequenceKeypoint.new(0.75, 0.4), NumberSequenceKeypoint.new(1, 1) }) })
	Ui.text(f, if temple then t("temple." .. temple) .. "   " .. t("chapter", { n = chapter.index }) else t("temple." .. own), 22, { TextColor3 = Ui.TINT[temple or own], TextStrokeTransparency = 0.5 })
	Ui.text(f, Text.get(chapter.name), 54, { Font = Enum.Font.GothamBlack, Position = UDim2.fromOffset(0, 34), TextStrokeTransparency = 0.4 })
	hush = 3.1
	task.delay(2.6, function() if f.Parent then gone(f, 0.6) end end)
end

---------------------------------------------------------------- Lines
-- Everything said and asked stands in one strip under the bars: wide and flat, so it is
-- never over a fight button and the fighters stand below it. Too narrow for the goal as well (a phone): the goal waits.
local function place()
	if not gui then return end
	local wide, y = gui.AbsoluteSize.X, math.max(70, Hud.under() + 10)
	local lessonX, lessonY = Coach.edge()
	ref.goal.Position = UDim2.fromOffset(LEFT, y)
	ref.goal.Visible = wanted and not lessonX
	if not ref.card.Visible then return end
	local k = (ref.card:FindFirstChildOfClass("UIScale") :: UIScale).Scale
	local long = #ref.says.Text * 11 -- how wide the words are on one line, on the safe side
	-- The fewest lines that fit between `x` and the first button in the way.
	local function try(x: number, top: number, most: number, middle: boolean): boolean
		for n = 1, most do
			local low = top + (37 + 23 * n) * k
			local right = math.min(Hud.free(low), wide) - 10
			local w = math.min((right - x) / k, 760)
			if w < 220 or n < most and (w - 60) * n < long + (n - 1) * 50 then continue end
			w = math.min(w, math.max(300, long / n + 110))
			ref.card.Size = UDim2.fromOffset(w, 0)
			ref.card.Position = UDim2.fromOffset(if middle then math.max(x, math.min((wide - w * k) / 2, right - w * k)) else x, top)
			return (w - 60) * n >= long + (n - 1) * 50
		end
		return false
	end
	if lessonX and lessonY then
		if not try(lessonX + 8, y, 3, false) then try(LEFT, lessonY + 6, 5, false) end
	elseif not (wanted and try(LEFT + GOAL * k + 10, y, 2, true)) then
		ref.goal.Visible = false
		try(LEFT, y, 5, true)
	end
end
local function speaker(who: string): (string, Color3)
	if who == "mentor" then return t("mentor." .. (temple or element)), Ui.TINT[temple or element] end
	if who == "guardian" then return t("guardian." .. (temple or element)), Ui.TINT[temple or element] end
	if who == "ash" or who == "hush" then return t(who), GREY end
	return Text.get(who), Ui.TINT[string.match(who, "%a+$") or ""] or Ui.PAPER
end
local function say()
	local l = table.remove(queue, 1)
	if not l then
		left = 0
		if ref.card then ref.card.Visible = false; place() end
		return
	end
	screen()
	local name, tint = speaker(l.who or "mentor")
	local words = Text.get(l.key, l.args)
	ref.who.Text, ref.who.TextColor3, ref.edge.Color = name, tint, tint
	ref.says.Text = words
	ref.card.Visible = true
	place()
	-- Time to read it: about 15 letters a second, a little less when more is waiting.
	left = math.clamp(#words / 15 + 1, 2.2, 6.5) * (if #queue > 1 then 0.8 else 1)
end
function Talk.line(l: any)
	-- An old line nobody has seen yet is worth less than a new one.
	if #queue >= 4 then table.remove(queue, 1) end
	table.insert(queue, l)
	if left <= 0 and hush <= 0 then say() end
end

---------------------------------------------------------------- Bosses
local function plate(m: any)
	screen()
	local b = bosses[m.id]
	if not b then
		local f = Ui.make("Frame", ref.plates, { BackgroundTransparency = 1, Size = UDim2.fromOffset(84, if (m.of or 1) > 1 then 30 else 34), LayoutOrder = m.i or 1 })
		b = { frame = f, pips = {}, phase = 0 }
		if (m.of or 1) > 1 then
			Ui.text(f, Text.get(m.name), 11, { Size = UDim2.new(1, 0, 0, 13), TextWrapped = false, TextStrokeTransparency = 0.5, TextTruncate = Enum.TextTruncate.AtEnd })
			local back = Ui.make("Frame", f, { Position = UDim2.fromOffset(0, 14), Size = UDim2.new(1, 0, 0, 5), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.2 })
			Ui.round(back, 3)
			b.fill = Ui.make("Frame", back, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Hud.ENEMY })
			Ui.round(b.fill, 3)
		end
		for n = 1, m.phases do
			local p = Ui.make("Frame", f, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, (n - (m.phases + 1) / 2) * 20, 0, if b.fill then 26 else 12), Size = UDim2.fromOffset(if b.fill then 7 else 11, if b.fill then 7 else 11), Rotation = 45, BackgroundColor3 = Ui.GOLD })
			Ui.line(p, Ui.INK, 1.5)
			b.pips[n] = p
		end
		if m.phases < 2 then for _, p in b.pips do p.Visible = false end end
		bosses[m.id] = b
	end
	-- One diamond for each part still to beat.
	for n, p in b.pips do p.BackgroundColor3 = if m.phase > 0 and n > #b.pips - (#b.pips - m.phase + 1) and n >= m.phase then Ui.GOLD else Ui.PANEL end
	if b.phase > 0 and m.phase > b.phase then
		Hud.banner(t("phase", { n = m.phase }), Ui.GOLD, 1.4)
		hush = 1.5
		Sfx.play("count", nil, 0.8)
	end
	b.phase = m.phase
end
local function sweepBosses()
	for id, b in bosses do b.frame:Destroy(); bosses[id] = nil end
end

---------------------------------------------------------------- What the server says
function Talk.message(kind: string, m: any)
	if kind == "line" then Talk.line(m)
	elseif kind == "objective" then
		screen()
		ref.objective.Text = Text.get(m.key, m.args)
		wanted = true
	elseif kind == "step" then
		screen()
		sweepBosses()
		lives, wave = m.lives, nil
		if m.again then table.clear(queue); say() end
		wanted = m.objective ~= nil
		if m.objective then
			ref.objective.Text = Text.get(m.objective)
			ref.objective.TextColor3 = Ui.GOLD
			TweenService:Create(ref.objective, TweenInfo.new(1.6), { TextColor3 = Ui.PAPER }):Play()
			if not m.again and m.n > 1 then Sfx.play("click", nil, 1.3) end
		end
	elseif kind == "bossbar" then plate(m)
	elseif kind == "boss" then
		local b = bosses[m.id]
		if b and m.mode == "shift" and m.phase and m.phase ~= b.phase then plate({ id = m.id, phase = m.phase, phases = #b.pips })
		elseif b and m.mode == "dead" then plate({ id = m.id, phase = 0, phases = #b.pips }) end
	elseif kind == "wave" then wave = if m.of > 1 then m else nil
	elseif kind == "lives" then lives = m.left
	elseif kind == "failed" then
		Hud.banner(t("failed"), Ui.PAPER, 1.8)
		Sfx.play("lose")
	elseif kind == "hint" then Talk.line({ key = m.key, who = "mentor" })
	elseif kind == "wrong" then
		Hud.feed(t("wrong"))
		Sfx.play("block")
	elseif kind == "safe" then
		local i = FightClient.info()
		if i and m.id == i.you then Hud.feed(t("safe", { n = m.n, of = m.of })) end
	elseif kind == "lesson" then
		screen()
		Coach.at = Vector2.new(LEFT, math.max(70, Hud.under() + 10))
		Coach.say(m)
		place()
	end
end

local tick = 0
function Talk.step(dt: number)
	if not gui then return end
	if hush > 0 then
		hush -= dt
		if hush <= 0 and left <= 0 then say() end
	elseif left > 0 then
		left -= dt
		if left <= 0 then say() end
	end
	tick -= dt
	if tick > 0 then return end
	tick = 0.2
	local i, now = FightClient.info(), Play.stage()
	if not i or not now then return end
	place()
	-- Tries, waves, how far the goal is: only what is true now.
	local st, said = now.step, {}
	if wave then table.insert(said, t("wave", { n = wave.n, of = wave.of })) end
	if lives then table.insert(said, t("lives", { n = lives })) end
	local far = Play.toGoal()
	if far and far > 12 then table.insert(said, t("far", { n = math.floor(far / 5 + 0.5) * 5 })) end
	ref.under.Text = table.concat(said, "   ")
	ref.under.Visible = #said > 0
	ref.doneBack.Visible = st ~= nil and st.hold ~= nil
	if st and st.hold then ref.done.Size = UDim2.fromScale(math.clamp(now.hold / st.hold.time, 0, 1), 1) end
	for id, b in bosses do
		local s, f = i.states[id], i.fighters[id]
		if b.fill and s and f then b.fill.Size = UDim2.fromScale(math.clamp(s.hp / math.max(1, s.maxHp or f.maxHp or 1), 0, 1), 1) end
	end
end
function Talk.clear()
	table.clear(queue)
	table.clear(bosses)
	left, hush, lives, wave, wanted = 0, 0, nil, nil, false
	if gui then gui:Destroy(); gui = nil end
	table.clear(ref)
end

---------------------------------------------------------------- The end of a chapter
local panels: ScreenGui? = nil
local function panel(width: number): Frame
	if panels then panels:Destroy() end
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "StoryEnd", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 3 })
	panels = g
	local f = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.06 })
	Ui.round(f, 18)
	Ui.scale(f, 0.6)
	Ui.make("UIPadding", f, { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) })
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, 9), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	return f
end
-- Choose two of the element's three basic skills. done() runs when the server has them.
function Talk.pick(e: string, done: () -> ())
	local f = panel(640)
	Ui.text(f, t("pick", { name = e }), 22, { Font = Enum.Font.GothamBlack, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	local row = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 190) })
	Ui.make("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	local chosen: { string } = {}
	local cards: { [string]: any } = {}
	local take: TextButton
	local busy = false
	local function show()
		for id, c in cards do
			local on = table.find(chosen, id) ~= nil
			c.line.Color, c.line.Thickness = if on then Ui.GOLD else Ui.MUTE, if on then 4 else 1
			c.card.BackgroundTransparency = if on then 0 else 0.35
		end
		take.BackgroundColor3 = if #chosen == 2 then Ui.GOLD else Ui.MUTE
	end
	for n, id in Skills.of("skill", e, "basic") do
		local s: any = Skills.ById[id]
		local b = Ui.make("TextButton", row, { Name = id, LayoutOrder = n, Text = "", Size = UDim2.fromOffset(188, 190), BackgroundColor3 = Ui.INK, AutoButtonColor = true })
		Ui.round(b, 12)
		local box = Ui.make("Frame", b, { BackgroundTransparency = 1, Position = UDim2.fromOffset(70, 14), Size = UDim2.fromOffset(48, 48) })
		Icon.draw(box, id, Ui.TINT[e], 48)
		Ui.text(b, s.name, 18, { Position = UDim2.fromOffset(8, 70), Size = UDim2.new(1, -16, 0, 24) })
		Ui.text(b, s.says, 14, { Position = UDim2.fromOffset(12, 98), Size = UDim2.new(1, -24, 0, 80), TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium, TextYAlignment = Enum.TextYAlignment.Top })
		cards[id] = { card = b, line = Ui.line(b, Ui.MUTE, 1) }
		b.Activated:Connect(function()
			if busy then return end
			Sfx.play("click", nil, 1.2)
			local at = table.find(chosen, id)
			if at then table.remove(chosen, at)
			else
				if #chosen == 2 then table.remove(chosen, 1) end
				table.insert(chosen, id)
			end
			show()
		end)
	end
	take = Ui.button(f, t("take"), Ui.MUTE, function()
		if busy or #chosen ~= 2 then return end
		busy = true
		local good = Save.call("claim", e, chosen)
		busy = false
		if good then done() end
	end)
	take.LayoutOrder = 9
	show()
end
function Talk.results(info: any, chapter: any)
	Talk.clear()
	Sfx.music(nil)
	Sfx.play(if info.won then "win" else "lose")
	local picked = info.element == nil
	local again: () -> ()
	local function draw()
		local f = panel(480)
		Ui.text(f, t(if info.won then "cleared" else "failed"), 36, { Font = Enum.Font.GothamBlack, TextColor3 = if info.won then Ui.GOLD else Ui.PAPER })
		Ui.text(f, Text.get(chapter.name), 18, { TextColor3 = Ui.MUTE })
		local time = math.floor(info.time)
		Ui.text(f, t("time", { t = string.format("%d:%02d", time // 60, time % 60) }) .. "     " .. t("losses", { n = info.losses + 1 }), 16, { Font = Enum.Font.GothamMedium })
		local paid = info.paid
		if paid and paid.essence > 0 then Ui.text(f, t("reward", { n = paid.essence }), 28, { Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD }) end
		-- What is new, in the order it matters.
		if info.element then Ui.text(f, t("won", { name = info.element }), 22, { TextColor3 = Ui.TINT[info.element] }) end
		if info.slot then Ui.text(f, t("slot"), 18) end
		for _, id in info.items or {} do
			local u: any, look: any = Skills.UltById[id], Looks.ById[id]
			if u then Ui.text(f, t("ult", { name = u.name }), 18, { TextColor3 = Ui.TINT[u.element] })
			elseif look then Ui.text(f, t("look", { name = look.name }), 18) end
		end
		local busy = false
		local function go(name: string, ...: any)
			if busy then return end
			busy = true
			if not Save.call(name, ...) then busy = false end
		end
		if not picked then
			Ui.button(f, t("choose"), Ui.GOLD, function() Talk.pick(info.element, function() picked = true; draw() end) end)
			return -- the two skills first, then onward
		end
		if info.next then
			Ui.text(f, Text.get(Book.ById[info.next].name), 16, { TextColor3 = Ui.MUTE })
			Ui.button(f, t("next"), Ui.GOLD, function() go("chapter", info.next) end)
		end
		local row = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44) })
		for n, x in { { "again", function() go("chapter", chapter.id) end }, { "home", function() go("home") end } } :: { any } do
			local b = Ui.button(row, t(x[1]), if info.next or n == 1 then Ui.INK else Ui.GOLD, x[2])
			b.Size, b.Position, b.TextSize = UDim2.new(0.5, -5, 1, 0), UDim2.new(if n == 1 then 0 else 0.5, if n == 1 then 0 else 5, 0, 0), 15
			if info.next or n == 1 then b.TextColor3 = Ui.PAPER end
		end
	end
	again = draw
	-- The choice may already be made, or the save may show one still open from before.
	local d = Save.data()
	local open = d and Picks.pending(d)
	if not info.element and open then info = table.clone(info); info.element = open; picked = false end
	again()
end
Bus.on("fight", function(what) if what == "start" and panels then panels:Destroy(); panels = nil end end)
return Talk
