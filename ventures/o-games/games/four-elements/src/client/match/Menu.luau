--!strict
-- TEMPORARY home screen: first element, skills and sets, results. It lets the whole game be played in
-- the Match place alone until the lobby (stream 6) replaces it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Bus = require(Shared.api.Bus)
local Economy = require(Shared.economy.Economy)
local Skills = require(Shared.content.Skills)
local Moves = require(Shared.rules.Moves)
local Arenas = require(Shared.content.Arenas)
local Brain = require(Shared.rules.Brain)
local Client = script.Parent.Parent
local Quality = require(Client.fx.Quality)
local Sfx = require(Client.fx.Sfx)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Menu = {}
local gui = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Menu", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets })
local shown: (() -> ())? = nil -- the screen to draw again when the save changes
local ABOUT: { [string]: string } = { Fire = "Fast pressure. Sets the ground alight.", Water = "Pulls and control. Douses fire into steam.", Earth = "Slow, heavy hits. Raises walls, makes mud.", Air = "Launches and chases. Fans flames, clears steam." }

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
-- Without this, a failed load looks exactly like losing everything.
local function warnLost(f: Instance)
	if not Save.lost() then return end
	local box = Ui.make("Frame", f, { Name = "Unsaved", BackgroundColor3 = Ui.INK, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y })
	Ui.round(box, 12)
	Ui.line(box, Ui.GOLD, 2)
	Ui.make("UIPadding", box, { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) })
	Ui.make("UIListLayout", box, { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
	Ui.text(box, "Roblox couldn't load your progress", 18, { TextColor3 = Ui.GOLD, AutomaticSize = Enum.AutomaticSize.Y })
	Ui.text(box, "Anything you saved before is safe. Leave and rejoin to get it back. Nothing from this visit is saved.", 16, { Font = Enum.Font.GothamMedium, AutomaticSize = Enum.AutomaticSize.Y })
end

function Menu.hide() gui.Enabled, shown = false, nil end

local function pickElement(title: string, owned: { string }, choose: (string) -> ())
	shown = nil
	local f = sheet(760)
	warnLost(f)
	Ui.text(f, title, 28, { Font = Enum.Font.GothamBlack })
	local r = row(f, 108)
	for _, e in Moves.ELEMENTS do
		if not table.find(owned, e) then card(r, 166, 104, e, ABOUT[e], Ui.TINT[e], true, function() choose(e); Menu.home() end) end
	end
end
local function price(item: string): string
	local cost, why = Economy.price(Save.data(), item)
	return if cost then cost .. " Essence" elseif why == "fights" then "Needs more fights" else "Locked"
end

-- One set at a time: tap an owned skill to take it or leave it, tap another one to buy it.
local BUSY = "Every arena is busy. Try again in a moment."
local slot, tab = 1, nil :: string?
function Menu.skills()
	shown = Menu.skills
	local d = Save.data()
	slot = math.min(slot, d.slots)
	local set = d.sets[slot] or { skills = {}, ult = d.sets[1].ult, lead = d.start, name = "" }
	local e: string = if tab and table.find(d.elements, tab) then tab else d.elements[1]
	local f = sheet(700)
	local function save(skills: { string }, ult: string)
		if #skills == 0 then return end
		local lead = set.lead
		local found = false
		for _, id in skills do if Skills.ById[id].element == lead then found = true end end
		Save.call("setSave", slot, { skills = skills, ult = ult, lead = if found then lead else Skills.ById[skills[1]].element, name = if set.name ~= "" then set.name else nil })
	end
	local tabs = row(f, 44)
	for i = 1, d.slots do
		local b = Ui.button(tabs, "SET " .. i, if i == slot then Ui.GOLD else Ui.INK, function() slot = i; Menu.skills() end)
		b.Size, b.TextSize = UDim2.fromOffset(92, 44), 16
		if i ~= slot then b.TextColor3 = Ui.GOLD end
	end
	for _, x in d.elements do
		local b = Ui.button(tabs, string.upper(x), if x == e then Ui.TINT[x] else Ui.INK, function() tab = x; Menu.skills() end)
		b.Size, b.TextSize = UDim2.fromOffset(100, 44), 16
		if x ~= e then b.TextColor3 = Ui.TINT[x] end
	end
	Ui.text(f, "Set " .. slot .. ": " .. #set.skills .. " / 3 skills   ·   " .. d.essence .. " Essence", 20, { Font = Enum.Font.GothamBlack })
	local list = {}
	for _, s in Skills.List do if s.element == e then table.insert(list, s) end end
	for line = 0, 1 do
		local r = row(f, 84)
		for n = 1, 3 do
			local s = list[line * 3 + n]
			if not s then continue end
			local owned, at = d.skills[s.id], table.find(set.skills, s.id)
			local playable = Moves.ById[s.id] ~= nil
			local b = card(r, 208, 82, s.name, if not playable then "Coming in this version" elseif owned then s.says else s.says .. "\n" .. price("skill:" .. s.id), if owned then Ui.TINT[e] else Ui.MUTE, at ~= nil, function()
				if not playable then return end
				if not owned then
					Save.call("buy", "skill:" .. s.id)
				else
					local ids = table.clone(set.skills)
					if at then table.remove(ids, at) elseif #ids < 3 then table.insert(ids, s.id) else ids[3] = s.id end
					save(ids, set.ult)
				end
				Menu.skills()
			end)
			b.BackgroundTransparency = if owned then 0 else 0.5
		end
	end
	Ui.text(f, "Ultimate: take 1", 20, { Font = Enum.Font.GothamBlack })
	local r = row(f, 74)
	for _, u in Skills.Ultimates do
		if u.element ~= e then continue end
		local owned, on = d.ults[u.id], set.ult == u.id
		local b = card(r, 208, 72, u.name, if on then "Equipped" elseif owned then "Tap to equip" else price("ult:" .. u.id), if owned then Ui.TINT[e] else Ui.MUTE, on, function()
			if owned then save(set.skills, u.id) else Save.call("buy", "ult:" .. u.id) end
			Menu.skills()
		end)
		b.BackgroundTransparency = if owned then 0 else 0.5
	end
	Ui.button(f, "BACK", Ui.PAPER, Menu.home)
end

local function on(kind: string): boolean
	local d = Save.data()
	return d == nil or d.settings[kind] ~= false
end
-- Versus PC: the bot's level and the arena. Level 0 is the still dummy.
local level, arena = 1, 0
function Menu.versus()
	shown = nil
	local f = sheet(620)
	Ui.text(f, "Fight the PC", 28, { Font = Enum.Font.GothamBlack })
	local levels = row(f, 48)
	for n = 0, #Brain.Levels do
		local b = Ui.button(levels, if n == 0 then "DUMMY" else tostring(n), if n == level then Ui.GOLD else Ui.INK, function() level = n; Menu.versus() end)
		b.Size, b.TextSize = UDim2.fromOffset(if n == 0 then 84 else 48, 48), 16
		if n ~= level then b.TextColor3 = Ui.PAPER end
	end
	Ui.text(f, if level == 0 then "Stands still and shows your damage. Does not count as a fight." else Brain.Levels[level].name, 15, { TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium })
	local list: { any } = { { name = "Any arena" } }
	for _, a in Arenas do if table.find(a.modes, "pc") then table.insert(list, a) end end
	for line = 0, 1 do
		local r = row(f, 48)
		for n = 1, 3 do
			local at = line * 3 + n - 1
			local a = list[at + 1]
			if not a then continue end
			local b = Ui.button(r, a.name, if at == arena then Ui.GOLD else Ui.INK, function() arena = at; Menu.versus() end)
			b.Size, b.TextSize = UDim2.fromOffset(182, 48), 14
			if at ~= arena then b.TextColor3 = Ui.PAPER end
		end
	end
	local status
	Ui.button(f, "START", Ui.TINT[Save.data().start], function()
		if Save.call("pc", level, list[arena + 1].id) ~= true then status.Text = BUSY end
	end)
	Ui.button(f, "BACK", Ui.PAPER, Menu.home)
	status = Ui.text(f, "", 13, { TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium })
end
function Menu.home()
	gui.Enabled = true
	Sfx.music("menu")
	for _, kind in { "music", "sound" } do Sfx.set(kind, on(kind)) end
	Quality.calm = not on("motion")
	local d = Save.data()
	if not d then return pickElement("Choose your first element", {}, function(e) Save.call("choose", e) end) end
	shown = Menu.home
	local f = sheet(460)
	Ui.text(f, "FOUR ELEMENTS", 36, { Font = Enum.Font.GothamBlack })
	warnLost(f)
	Ui.text(f, d.essence .. " Essence  ·  " .. d.fights .. " fights", 16, { TextColor3 = Ui.GOLD })
	local status
	Ui.button(f, "FIGHT THE PC", Ui.TINT[d.start], Menu.versus)
	local modes = row(f, 48)
	for _, m in { { "duel", "1V1" }, { "2v2", "2V2" }, { "3v3", "3V3" }, { "brawl", "FREE FOR ALL" } } do
		local b = Ui.button(modes, m[2], Ui.PAPER, function()
			local got = Save.call("play", m[1])
			status.Text = if got == "waiting" then "Waiting for another player. You can still press anything else." elseif got ~= true then BUSY else ""
		end)
		b.Size, b.TextSize = UDim2.new(0.25, -9, 1, 0), if #m[2] > 3 then 12 else 18
	end
	Ui.button(f, "SKILLS", Ui.MUTE, Menu.skills)
	if #d.elements < 4 then
		Ui.button(f, "NEW ELEMENT: " .. string.upper(price("element:" .. (if table.find(d.elements, "Fire") then if table.find(d.elements, "Water") then if table.find(d.elements, "Earth") then "Air" else "Earth" else "Water" else "Fire"))), Ui.MUTE, function()
			pickElement("Choose a new element", d.elements, function(e) Save.call("buy", "element:" .. e) end)
		end)
	end
	local sounds = row(f, 44)
	for _, kind in { "music", "sound", "motion" } do
		local b
		local function label() b.Text = (if kind == "motion" then "CAMERA MOTION" else string.upper(kind)) .. (if on(kind) then ": ON" else ": OFF") end
		b = Ui.button(sounds, "", Ui.INK, function()
			local now = not on(kind)
			Save.data().settings[kind] = now
			if kind == "motion" then Quality.calm = not now else Sfx.set(kind, now) end
			label()
			task.spawn(Save.call, "setting", kind, now)
		end)
		b.Size, b.TextColor3, b.TextSize = UDim2.new(if kind == "motion" then 0.46 else 0.27, -8, 1, 0), Ui.PAPER, 13
		label()
	end
	status = Ui.text(f, "", 13, { TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium })
end

function Menu.boot()
	Bus.on("fight", function(what) if what == "start" then Menu.hide() end end)
	Bus.on("profile", function() if gui.Enabled and shown then shown() end end)
	local f = sheet(320)
	Ui.text(f, "Loading", 24)
	Save.load()
	Menu.home()
end
return Menu
