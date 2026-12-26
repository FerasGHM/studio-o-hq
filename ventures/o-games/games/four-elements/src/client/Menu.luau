--!strict
-- Home, first element choice, unlocks, skill loadout and results.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage.Shared.Moves)
local Net = require(ReplicatedStorage.Shared.Net)
local Progress = require(ReplicatedStorage.Shared.Progress)
local Ui = require(script.Parent.Ui)
local Sfx = require(script.Parent.Sfx)
local Quality = require(script.Parent.Quality)
local Menu = {}
local gui = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Menu", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets })
local ABOUT: { [string]: string } = { Fire = "Fast pressure. Sets the ground alight.", Water = "Pulls and control. Douses fire into steam.", Earth = "Slow, heavy hits. Raises walls, makes mud.", Air = "Launches and chases. Fans flames, clears steam." }
local view: any = nil
local lost = false -- the server could not load this player's save

local function sheet(width: number): Frame
	gui:ClearAllChildren()
	local f = Ui.make("Frame", gui, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.06 })
	Ui.round(f, 18)
	Ui.scale(f)
	Ui.make("UIPadding", f, { PaddingTop = UDim.new(0, 22), PaddingBottom = UDim.new(0, 22), PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) })
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	return f
end
local function row(parent: Instance, height: number): Frame
	local r = Ui.make("Frame", parent, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height) })
	Ui.make("UIListLayout", r, { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 12), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	return r
end
local function card(parent: Instance, w: number, h: number, title: string, body: string, tint: Color3, lit: boolean, click: (() -> ())?): TextButton
	local b = Ui.make("TextButton", parent, { Text = "", Size = UDim2.fromOffset(w, h), BackgroundColor3 = Ui.INK, AutoButtonColor = click ~= nil })
	Ui.round(b, 14)
	Ui.line(b, tint, if lit then 3 else 1)
	Ui.text(b, title, 18, { TextColor3 = tint, Position = UDim2.fromOffset(0, 12) })
	Ui.text(b, body, 13, { Font = Enum.Font.GothamMedium, TextColor3 = Ui.MUTE, Position = UDim2.fromOffset(10, 40), Size = UDim2.new(1, -20, 1, -48), TextYAlignment = Enum.TextYAlignment.Top })
	if click then b.Activated:Connect(function() Sfx.play("click"); click() end) end
	return b
end
local function call(name: string, a: any, b: any?): any
	local good, res = pcall(function() return Net.Action:InvokeServer(name, a, b) end)
	return if good then res else false
end
local function take(v: any)
	view = v
	if v.unsaved ~= nil then lost = v.unsaved == true end
end
local function refresh(v: any, show: () -> ()) if type(v) == "table" then take(v) end show() end
-- Without this, a failed load looks exactly like losing everything.
local function warnLost(f: Instance)
	if not lost then return end
	local box = Ui.make("Frame", f, { Name = "Unsaved", BackgroundColor3 = Ui.INK, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Ui.round(box, 12)
	Ui.line(box, Ui.GOLD, 2)
	Ui.make("UIPadding", box, { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
	Ui.make("UIListLayout", box, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	Ui.text(box, "Roblox couldn't load your progress", 18, { TextColor3 = Ui.GOLD, AutomaticSize = Enum.AutomaticSize.Y })
	Ui.text(box, "Anything you saved before is safe. Leave and rejoin to get it back. Nothing from this visit is saved.", 16, { Font = Enum.Font.GothamMedium, AutomaticSize = Enum.AutomaticSize.Y })
end

function Menu.hide() gui.Enabled = false end

local function pickElement(title: string, owned: { string }, action: string)
	local f = sheet(760)
	warnLost(f)
	Ui.text(f, title, 28, { Font = Enum.Font.GothamBlack })
	local r = row(f, 108)
	for _, e in Moves.ELEMENTS do
		if not table.find(owned, e) then card(r, 166, 104, e, ABOUT[e], Ui.TINT[e], true, function() refresh(call(action, e), Menu.home) end) end
	end
end
local function skillText(m: any): string
	return string.format("%d damage · %ds cooldown%s%s", m.damage * (m.hits or 1), m.cooldown, if m.breaksGuard then " · breaks guard" else "", if m.air then "\nIn the air: " .. (m.air.name or m.name) else "")
end

-- One element at a time: six skills (three equipped) above three ultimates (one equipped).
local tab: string? = nil
function Menu.skills()
	local d = view.data
	local e: string = if tab and table.find(d.elements, tab) then tab else d.elements[1]
	local f = sheet(700)
	local left, great = view.pending.skill, view.pending.ultimate or 0
	if #d.elements > 1 then
		local tabs = row(f, 44)
		for _, x in d.elements do
			local b = Ui.button(tabs, string.upper(x), if x == e then Ui.TINT[x] else Ui.INK, function() tab = x; Menu.skills() end)
			b.Size, b.TextSize = UDim2.new(1 / #d.elements, -12, 1, 0), 16
			if x ~= e then b.TextColor3 = Ui.TINT[x] end
		end
	end
	Ui.text(f, if left > 0 then "Pick a new skill (" .. left .. " left)" else "Skills: take 3 into the fight  (" .. #d.loadout[e] .. " / 3)", 20, { Font = Enum.Font.GothamBlack, TextColor3 = if left > 0 then Ui.GOLD else Ui.PAPER })
	for line = 0, 1 do
		local r = row(f, 84)
		for n = 1, 3 do
			local m = Moves.Skills[e][line * 3 + n]
			local owned, slot = d.skills[m.id], table.find(d.loadout[e], m.id)
			local b = card(r, 208, 82, m.name, if owned or left > 0 then skillText(m) else "Locked", if owned or left > 0 then Ui.TINT[e] else Ui.MUTE, slot ~= nil, function()
				if not owned then
					if left > 0 then refresh(call("skill", m.id), Menu.skills) end
					return
				end
				local ids = table.clone(d.loadout[e])
				if slot then table.remove(ids, slot) elseif #ids < 3 then table.insert(ids, m.id) else ids[3] = m.id end
				if #ids > 0 then refresh(call("loadout", e, ids), Menu.skills) end
			end)
			b.BackgroundTransparency = if owned then 0 else 0.5
		end
	end
	local open = Progress.hasUltimate(d)
	Ui.text(f, if great > 0 then "Pick a new ultimate (" .. great .. " left)" elseif open then "Ultimate: take 1" else "Ultimates open at level 4", 20, { Font = Enum.Font.GothamBlack, TextColor3 = if great > 0 then Ui.GOLD else Ui.PAPER })
	local r = row(f, 74)
	for _, m in Moves.Ultimates[e] do
		local owned, on = d.ults[m.id] and open, d.ult[e] == m.id and open
		local b = card(r, 208, 72, m.name, if on then "Equipped" elseif owned then "Tap to equip" elseif great > 0 then "Tap to unlock" else "Locked", if owned or great > 0 then Ui.TINT[e] else Ui.MUTE, on, function()
			if owned and not on then refresh(call("equip", m.id), Menu.skills) elseif not owned and great > 0 then refresh(call("ultimate", m.id), Menu.skills) end
		end)
		b.BackgroundTransparency = if owned then 0 else 0.5
	end
	Ui.button(f, "BACK", Ui.PAPER, Menu.home)
end

local function muted(kind: string): boolean
	local m = view.data and view.data.mute
	return m ~= nil and m[kind] == true
end
function Menu.home()
	gui.Enabled = true
	Sfx.music("menu")
	for _, kind in { "music", "sound" } do Sfx.set(kind, not muted(kind)) end
	Quality.calm = muted("motion")
	if view.choose then return pickElement("Choose your first element", {}, "choose") end
	if view.pending.element > 0 then return pickElement("A new element is yours", view.data.elements, "element") end
	local d = view.data
	local f = sheet(420)
	Ui.text(f, "FOUR ELEMENTS", 36, { Font = Enum.Font.GothamBlack })
	warnLost(f)
	Ui.text(f, "Level " .. d.level .. "  ·  " .. d.xp .. " / " .. Progress.need(d.level) .. " XP", 16, { TextColor3 = Ui.GOLD })
	local status
	Ui.button(f, "FIGHT", Ui.TINT[d.elements[1]], function()
		if call("bot") ~= true then status.Text = "Every arena is busy. Try again in a moment." end
	end)
	Ui.button(f, "DUEL A PLAYER", Ui.PAPER, function()
		if call("duel") == "waiting" then status.Text = "Waiting for another player. You can still press Fight." end
	end)
	local fresh = if (view.pending.ultimate or 0) > 0 then "NEW ULTIMATE READY" elseif view.pending.skill > 0 then "NEW SKILL READY" else nil
	Ui.button(f, fresh or "SKILLS", if fresh then Ui.GOLD else Ui.MUTE, Menu.skills)
	local sounds = row(f, 44)
	for _, kind in { "music", "sound", "motion" } do
		local b
		local function label() b.Text = (if kind == "motion" then "CAMERA MOTION" else string.upper(kind)) .. (if muted(kind) then ": OFF" else ": ON") end
		b = Ui.button(sounds, "", Ui.INK, function()
			local on = muted(kind)
			d.mute = d.mute or {}
			d.mute[kind] = if on then nil else true
			if kind == "motion" then Quality.calm = not on else Sfx.set(kind, on) end
			label()
			task.spawn(call, "mute", kind, not on)
		end)
		b.Size, b.TextColor3, b.TextSize = UDim2.new(if kind == "motion" then 0.46 else 0.27, -8, 1, 0), Ui.PAPER, 13
		label()
	end
	status = Ui.text(f, "", 13, { TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium })
end

function Menu.result(r: any)
	view = { data = r.data, pending = r.pending }
	gui.Enabled = true
	Sfx.play(if r.won then "win" else "lose")
	if r.levels > 0 then task.delay(2.6, Sfx.play, "level") end
	local f = sheet(420)
	Ui.text(f, if r.won then "VICTORY" else "DEFEATED", 40, { Font = Enum.Font.GothamBlack, TextColor3 = if r.won then Ui.GOLD else Ui.PAPER })
	Ui.text(f, string.format("Best combo %d  ·  Reactions %d  ·  Perfect guards %d", r.stats.maxCombo, r.stats.reactions, r.stats.perfect), 14, { TextColor3 = Ui.MUTE })
	Ui.text(f, "+" .. math.floor(r.xp) .. " XP" .. (if r.levels > 0 then "   LEVEL " .. r.data.level .. "!" else ""), 22, { TextColor3 = Ui.GOLD })
	Ui.button(f, "CONTINUE", Ui.TINT[r.data.elements[1]], Menu.home)
end
function Menu.boot()
	local f = sheet(320)
	Ui.text(f, "Loading", 24)
	view = call("hello")
	while type(view) ~= "table" do task.wait(1); view = call("hello") end
	take(view)
	Menu.home()
end
return Menu
