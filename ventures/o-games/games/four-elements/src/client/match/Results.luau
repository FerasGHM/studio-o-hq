--!strict
-- What a battle came to: the outcome, what it paid and why, and your numbers. After a Brawl round it
-- stands beside the podium with everybody's points until the next round starts.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Text = require(Shared.api.Text)
local Modes = require(Shared.content.Modes)
local Client = script.Parent.Parent
local Sfx = require(Client.fx.Sfx)
local Ui = require(Client.common.Ui)
local Results = {}
local gui: ScreenGui? = nil
local t = function(key: string, args: any?): string return Text.get("match." .. key, args) end

function Results.hide()
	if gui then gui:Destroy(); gui = nil end
end
Bus.on("fight", function(what) if what == "start" then Results.hide() end end)

local function panel(g: Instance, at: UDim2, anchor: Vector2, width: number): Frame
	local f = Ui.make("Frame", g, { AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(width, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.06 })
	Ui.round(f, 18)
	Ui.scale(f)
	Ui.make("UIPadding", f, { PaddingTop = UDim.new(0, 18), PaddingBottom = UDim.new(0, 18), PaddingLeft = UDim.new(0, 24), PaddingRight = UDim.new(0, 24) })
	Ui.make("UIListLayout", f, { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center })
	return f
end
-- Left words, right number.
local function line(f: Instance, left: string, right: string, size: number, color: Color3)
	local r = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, size + 6) })
	Ui.text(r, left, size, { TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color, Font = Enum.Font.GothamMedium, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(0.72, 0, 1, 0) })
	Ui.text(r, right, size, { TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color, TextWrapped = false })
end
local function pay(f: Instance, r: any)
	local paid = r.paid or { essence = 0, lines = {}, quests = {}, fights = 0 }
	Ui.text(f, if paid.essence > 0 then t("essence", { n = paid.essence }) else t("unpaid"), 26, { Font = Enum.Font.GothamBlack, TextColor3 = if paid.essence > 0 then Ui.GOLD else Ui.MUTE })
	if #paid.lines > 1 then for _, l in paid.lines do line(f, Text.get(l.label), "+" .. l.essence, 14, Ui.MUTE) end end
	for _, q in paid.quests do
		local mode = q.arg and Modes.ById[q.arg]
		local key = "economy.quest." .. q.id .. (if q.id == "winMode" and q.need == 1 then "1" else "")
		line(f, Text.get(key, { n = q.need, element = q.arg, mode = if mode then mode.name else nil }), t("quest", { got = math.min(q.got, q.need), need = q.need }), 14, if q.got >= q.need then Ui.GOLD else Ui.PAPER)
	end
end
local function stats(f: Instance, r: any)
	local s = r.stats or {}
	local row = Ui.make("Frame", f, { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 46) })
	Ui.make("UIListLayout", row, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder })
	local list = {
		{ "statDamage", s.damage or 0 }, { "statKos", s.kos or 0 }, { "statCombo", s.maxCombo or 0 }, { "statPerfect", s.perfect or 0 }, { "statReactions", s.reactions or 0 },
	}
	for _, x in list do
		local c = Ui.make("Frame", row, { BackgroundTransparency = 1, Size = UDim2.new(1 / #list, 0, 1, 0) })
		Ui.text(c, tostring(math.floor(x[2] :: number + 0.5)), 22, { Font = Enum.Font.GothamBlack })
		Ui.text(c, t(x[1] :: string), 12, { Position = UDim2.fromOffset(0, 28), TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium, TextWrapped = false })
	end
end
local function countdown(l: TextLabel, key: string, seconds: number)
	task.spawn(function()
		for n = math.ceil(seconds), 0, -1 do
			if not l.Parent then return end
			l.Text = t(key, { n = n })
			task.wait(1)
		end
	end)
end

-- `leave` runs when the player presses the button; `info.home` seconds later the server does it anyway.
function Results.show(r: any, leave: () -> ())
	Results.hide()
	local g = Ui.make("ScreenGui", Players.LocalPlayer:WaitForChild("PlayerGui"), { Name = "Results", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 3 })
	gui = g
	Sfx.play(if r.won then "win" else "lose")
	if r.rows then
		local f = panel(g, UDim2.new(1, -16, 0.5, 0), Vector2.new(1, 0.5), 380)
		Ui.text(f, if r.place == 1 then t("first") else t("place", { n = r.place }), 32, { Font = Enum.Font.GothamBlack, TextColor3 = if r.place <= 3 then Ui.GOLD else Ui.PAPER })
		for i, x in r.rows do
			if i > 6 and i ~= r.place then continue end
			line(f, i .. "   " .. x.name, t(if x.points == 1 then "point" else "points", { n = x.points }), 16, if i == r.place then Ui.GOLD else Ui.PAPER)
		end
		pay(f, r)
		local l = Ui.text(f, "", 14, { TextColor3 = Ui.MUTE })
		if r.wait then countdown(l, "nextIn", r.wait) end
		local b = Ui.button(f, t("home"), Ui.INK, function() Results.hide(); leave() end)
		b.TextColor3, b.TextSize = Ui.PAPER, 15
		return
	end
	local f = panel(g, UDim2.fromScale(0.5, 0.5), Vector2.new(0.5, 0.5), 480)
	Ui.text(f, t(if r.draw then "draw" elseif r.won then "win" else "loss"), 42, { Font = Enum.Font.GothamBlack, TextColor3 = if r.won then Ui.GOLD else Ui.PAPER })
	local mine = r.team or 1
	Ui.text(f, t("score", { a = r.wins[mine], b = r.wins[3 - mine] }), 24, { Font = Enum.Font.GothamBlack })
	if r.why == "left" and r.won then Ui.text(f, t("left"), 15, { TextColor3 = Ui.MUTE, Font = Enum.Font.GothamMedium }) end
	stats(f, r)
	pay(f, r)
	Ui.button(f, t(if r.home then "home" else "continue"), Ui.GOLD, function() Results.hide(); leave() end)
	if r.home then countdown(Ui.text(f, "", 13, { TextColor3 = Ui.MUTE }), "homeIn", r.home - 2.6) end
end
return Results
