--!strict
-- A new player's first minutes: walk to an element and try it, keep two of its three skills and one of its
-- two ultimates. Nothing is timed, and every choice can be taken back until the last one.
--   Choice.run()   returns once the save exists
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Skills = require(Shared.content.Skills)
local Client = script.Parent.Parent
local Sfx = require(Client.fx.Sfx)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Panel = require(script.Parent.Panel)
local Rigs = require(script.Parent.Rigs)
local Trial = require(script.Parent.Trial)
local World = require(script.Parent.World)
local Kit = require(script.Parent.world.Kit)
local Room = require(script.Parent.world.Room)
local Face = require(script.Parent.screens.Skills)
local Choice = {}
local say = Panel.say
local NEAR = 17 -- studs from a dummy at which its element is in the player's hands
local gui: ScreenGui
local card: Frame? = nil
local element = nil :: string? -- the stand the player is at
local picked: { string } = {}
local ult: string? = nil
local stage = "walk" -- walk | skills | ult | done

local function root(): BasePart?
	local body = Players.LocalPlayer.Character
	return body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function fresh(name: string, props: { [string]: any }): Frame
	if card then card:Destroy() end
	local f = Ui.make("Frame", gui, { Name = name, BackgroundColor3 = Ui.PANEL, BackgroundTransparency = 0.04 })
	for k, v in props do (f :: any)[k] = v end
	Ui.round(f, 18)
	card = f
	return f
end

---------------------------------------------------------------- 1. Walk up and try
local draw: () -> ()
local function go(e: string)
	local s = Room.Stands[e]
	World.place(s.frame * CFrame.new(0, 3.2, -15))
end
local function title(text: string)
	local old = gui:FindFirstChild("Title")
	if old then old:Destroy() end
	local f = Ui.make("Frame", gui, { Name = "Title", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 12), Size = UDim2.fromOffset(780, 52), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.2 })
	Panel.scale(f, 1000, 520, 1.2)
	Ui.round(f, 26)
	Ui.text(f, text, 25, { Font = Enum.Font.GothamBlack, Size = UDim2.fromScale(1, 1) })
end
local function walk()
	title(if element then element .. ": " .. say("about_" .. element) else say("chooseElement"))
	-- The four names on the left are also the quick way there.
	local side = fresh("Elements", { BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 74), Size = UDim2.fromOffset(250, 460) })
	Panel.scale(side, 1000, 520, 1.2)
	for i, e in Room.Order do
		local on = e == element
		local b = Panel.button(side, e, Ui.TINT[e], 150, 50, function() go(e) end, not on)
		b.Name, b.Position = "Go_" .. e, UDim2.fromOffset(0, (i - 1) * 58)
	end
	if not element then return end
	local e = element :: string
	-- One button and nothing more, so the player's own fighter stays in sight.
	local f = Panel.button(gui, say("chooseThis", { element = e }), Panel.GO, 330, 58, function()
		-- The first two skills and the first ultimate are chosen already, so NEXT works at once; a tap changes them.
		local first = Skills.of("skill", e, "basic")
		stage, picked, ult = "skills", { first[1], first[2] }, Skills.of("ult", e, "basic")[1]
		draw()
	end)
	f.Name, f.AnchorPoint, f.Position, f.TextSize = "Choose", Vector2.new(0.5, 1), UDim2.new(0.42, 0, 1, -14), 23
	Panel.scale(f, 1000, 520, 1.2)
	-- It goes away with the next drawing.
	local mine = side
	mine.Destroying:Connect(function() f:Destroy() end)
end

---------------------------------------------------------------- 2 and 3. Two skills, one ultimate
local function camera(e: string)
	local s = Room.Stands[e]
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	-- From the side, with the pair in the open left half of the screen.
	local mid = (s.frame * CFrame.new(0, 3.4, -21)).Position
	local eye = (s.frame * CFrame.new(12, 8, -3)).Position
	local look = CFrame.lookAt(eye, mid)
	cam.CFrame = look * CFrame.new(5.5, 0, 0)
end
local function watch(e: string, id: string)
	local s = Room.Stands[e]
	Trial.watch(id, table.find(Room.Order, e) :: number, -s.frame.LookVector)
end
local function pick(list: { any }, chosen: (string) -> boolean, tap: (string) -> (), ready: boolean, head: string, nextText: string, forward: () -> (), back: () -> ())
	local e = element :: string
	title(head)
	local n = #list
	local f = fresh("Pick", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -14, 0.5, 26), Size = UDim2.fromOffset(440, 82 + n * 122) })
	Panel.scale(f, 1000, 540, 1.2)
	Ui.line(f, Ui.TINT[e], 2)
	for i, it in list do
		local on = chosen(it.id)
		local c = Panel.card(f, Ui.TINT[e], on, function() tap(it.id); draw(); watch(e, it.id) end)
		c.Name, c.Position, c.Size = it.id, UDim2.fromOffset(12, 12 + (i - 1) * 122), UDim2.new(1, -24, 0, 114)
		Face.face(c, it)
		if on then Panel.tick(c, Panel.GO, 32, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 8) }) end
	end
	local b = Panel.button(f, say("back"), Ui.PAPER, 130, 56, back, true)
	b.Name, b.AnchorPoint, b.Position = "Back", Vector2.new(0, 1), UDim2.new(0, 12, 1, -10)
	local g = Panel.button(f, nextText, if ready then Panel.GO else Ui.MUTE, 276, 56, function() if ready then forward() end end)
	g.Name, g.AnchorPoint, g.Position, g.TextSize = "Next", Vector2.new(1, 1), UDim2.new(1, -12, 1, -10), 23
end
function draw()
	if stage == "walk" then walk(); return end
	local e = element :: string
	if stage == "skills" then
		local list = {}
		for _, id in Skills.of("skill", e, "basic") do table.insert(list, Skills.ById[id]) end
		pick(list, function(id) return table.find(picked, id) ~= nil end, function(id)
			local at = table.find(picked, id)
			-- The last two tapped are kept, so there are always two.
			table.remove(picked, at or 1)
			table.insert(picked, id)
		end, #picked == 2, say("pickSkills", { n = #picked }), say("next"), function()
			stage = "ult"
			draw()
		end, function()
			stage = "walk"
			workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
			go(e)
			Trial.hold(Skills.of("skill", e, "basic"), Skills.of("ult", e, "basic")[1], e)
			draw()
		end)
	elseif stage == "ult" then
		local list = {}
		for _, id in Skills.of("ult", e, "basic") do table.insert(list, Skills.UltById[id]) end
		pick(list, function(id) return ult == id end, function(id) ult = id end, ult ~= nil, say("pickUlt"), say("begin"), function()
			Save.call("choose", e, picked, ult)
			if Save.data() then
				stage = "done"
				Sfx.play("win")
			else
				title(say("tryAgain"))
			end
		end, function()
			stage = "skills"
			draw()
		end)
	end
end

function Choice.run()
	World.show("room", Room.SPAWN)
	task.spawn(Save.call, "roomOpen") -- only counted: how many new players get this far
	gui = Ui.make("ScreenGui", Players.LocalPlayer.PlayerGui, { Name = "Choice", ResetOnSpawn = false, IgnoreGuiInset = true, ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets, DisplayOrder = 4 })
	stage, element, picked, ult = "walk", nil, {}, nil
	draw()
	local dummies: { Trial.Dummy }, actors: { Trial.Actor } = {}, {}
	local all = Instance.new("Folder")
	all.Name, all.Parent = "ChoicePeople", workspace
	for _, e in Room.Order do
		local s = Room.Stands[e]
		local at = s.dummy * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, math.pi, 0)
		local dummy, fighter = Rigs.make("dummy", e, at, all), Rigs.make("fighter", e, s.fighter * CFrame.new(0, 3, 0), all)
		if dummy then table.insert(dummies, { model = dummy, at = at }) end
		if fighter then table.insert(actors, { model = fighter, element = e }) end
		local spot = (World.kit :: any).folder:FindFirstChild("Stand_" .. e, true)
		if spot then Kit.sign(World.kit :: any, spot, string.upper(e), Ui.TINT[e], 4, 200) end
	end
	local ready = #dummies == #Room.Order
	local shown: string? = nil
	while stage ~= "done" do
		local r = root()
		if r and stage == "walk" then
			-- A new body after a fall needs a new practice.
			if ready and not Trial.on() then Trial.open((Room.SPAWN * CFrame.new(0, -4, -17)).Position, dummies, actors); shown = nil; element = nil end
			local best, dist = element, if element then NEAR + 5 else NEAR
			for _, e in Room.Order do
				local d = (Room.Stands[e].dummy.Position - r.Position).Magnitude
				if d < dist - (if best and best ~= e then 5 else 0) then best, dist = e, d end
			end
			-- A move that carries the player across the room does not change the element under their thumb.
			if best ~= shown and best and not (shown and Trial.busy()) then
				element, shown = best, best
				Trial.hold(Skills.of("skill", best, "basic"), Skills.of("ult", best, "basic")[1], best)
				draw()
			end
		elseif stage ~= "walk" and shown ~= nil then
			-- Choosing: the buttons go, the camera stands to the side.
			shown = nil
			Trial.hold(nil)
			local e: any = element
			camera(e)
			watch(e, Skills.of("skill", e, "basic")[1])
		end
		task.wait(0.1)
	end
	Trial.close()
	all:Destroy()
	gui:Destroy()
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
end
return Choice
