--!strict
-- Walking up to things: the signs over them, one button for whatever the player stands at, the practice
-- rings, the battle spots, the mentors, the board of fastest times and the Great Bell.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Modes = require(Shared.content.Modes)
local Text = require(Shared.api.Text)
local Skills = require(Shared.content.Skills)
local Temples = require(Shared.economy.Temples)
local Layout = require(Shared.lobby.Layout)
local Client = script.Parent.Parent
local Sfx = require(Client.fx.Sfx)
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Home = require(script.Parent.Home)
local Panel = require(script.Parent.Panel)
local Rigs = require(script.Parent.Rigs)
local Trial = require(script.Parent.Trial)
local World = require(script.Parent.World)
local Kit = require(script.Parent.world.Kit)
local Plaza = require(script.Parent.world.Plaza)
local Altar = require(script.Parent.screens.Skills)
local Boards = require(script.Parent.screens.Guardians)
local Story = require(script.Parent.screens.Story)
local Nav = {}
local say = Panel.say
local Y = Layout.COURT.floor
local TIPS = 3
local dummies: { [string]: Trial.Dummy } = {}
local pads: { [string]: any } = {}
local padSigns: { [string]: TextLabel } = {}
local setSigns: { [number]: BillboardGui } = {}
local ring: string? = nil -- the element whose practice ring the player is in
local near: string? = nil -- the station the button is for
local on: string? = nil -- the battle spot they stand on
local asked: string? = nil -- the move to start with, when they came from "Try"

local function root(): BasePart?
	local body = Players.LocalPlayer.Character
	return body and body:FindFirstChild("HumanoidRootPart") :: BasePart?
end
-- The spot in front of a temple's thing, facing it.
local function before(e: string, out: number): CFrame
	return Plaza.frame(Layout.Temples[e].way, 0, out, Y + 3.2)
end

---------------------------------------------------------------- Practice rings
local function bench(e: string): boolean
	if not dummies[e] then
		local at = Plaza.frame(Layout.Temples[e].way, 0, Layout.RING.out + 5, Y + 3.2) * CFrame.Angles(0, math.pi, 0)
		local m = Rigs.make("dummy", e, at, workspace)
		if not m then return false end
		dummies[e] = { model = m, at = at }
	end
	local x, z = Layout.at(Layout.Temples[e].way, 0, Layout.RING.out)
	Trial.open(Vector3.new(x, Y + 0.3, z), { dummies[e] })
	return Trial.on()
end
local function enter(e: string)
	if not bench(e) then return end
	local skills, ult = Skills.of("skill", e, "basic"), Skills.of("ult", e, "basic")[1]
	local want = asked
	asked = nil
	if want and Skills.ById[want] and not table.find(skills, want) then skills[1] = want end
	if want and Skills.UltById[want] then ult = want end
	Trial.hold(skills, ult, e)
end
local function rings(at: Vector3)
	local inside = nil
	for e, t in Layout.Temples do
		local x, z = Layout.at(t.way, 0, Layout.RING.out)
		local reach = Layout.RING.radius + (if ring == e then 9 else 0) -- a push should not end the practice
		if (Vector3.new(x, at.Y, z) - at).Magnitude < reach then inside = e end
	end
	if inside == ring then return end
	if ring then Trial.close() end
	ring = inside
	if inside then enter(inside) end
end
-- "Try": to that temple's ring, with the move on the buttons.
function Nav.try(id: string)
	local it = (Skills.ById[id] or Skills.UltById[id]) :: any
	if not it then return end
	Panel.close()
	asked = id
	if ring then Trial.close(); ring = nil end
	World.place(before(it.element, Layout.RING.out - 6))
end

-- The guide's lesson in a practice ring. Until Nav.leave the plaza's own prompts wait. `gone` runs when the
-- player's body is lost. False when it cannot open.
local lesson: { element: string, gone: () -> () }? = nil
function Nav.practise(e: string, kit: any, drill: any, each: (any, { any }, any, number) -> (), gone: () -> ()): boolean
	if ring then Trial.close(); ring = nil end
	Home.prompt(nil)
	near, on = nil, nil
	World.place(before(e, Layout.RING.out - 6))
	if not bench(e) then return false end
	lesson = { element = e, gone = gone }
	Trial.teach(kit, drill, each)
	return true
end
function Nav.leave()
	lesson = nil
	Trial.close()
	-- Back to the plaza, looking at the battle spots.
	local x, z = Layout.at(Layout.Ways.battle, 0, 27)
	World.place(CFrame.lookAt(Vector3.new(x, 3.4, z), Vector3.new(x * 2, 3.4, z * 2)))
end
local function watch(at: Vector3)
	local l = lesson :: { element: string, gone: () -> () }
	if not Trial.on() then l.gone(); return end
	local x, z = Layout.at(Layout.Temples[l.element].way, 0, Layout.RING.out)
	if (Vector3.new(x, at.Y, z) - at).Magnitude > 24 then World.place(before(l.element, Layout.RING.out - 6)) end
end

---------------------------------------------------------------- Mentors
function Nav.talk(e: string, n: number?)
	local t, d, at = Layout.Temples[e], Save.data(), n or 1
	local replies: { Home.Reply } = {}
	local open = Temples.open(d)
	if e == d.start and #open > 0 then
		table.insert(replies, { text = say("nextChapter"), main = true, fn = function() Home.hush(); if #open == 1 then Story.play(open[1]) else Bus.fire("open", "story") end end })
	end
	table.insert(replies, { text = say("another"), fn = function() Nav.talk(e, at % TIPS + 1) end })
	table.insert(replies, { text = say("bye"), fn = Home.hush })
	Home.speak(t.mentor, Ui.TINT[e], say("tip_" .. e .. at), replies)
end

---------------------------------------------------------------- One button for where the player stands
local function use(s: Layout.Station): (string?, (() -> ())?)
	local d, e = Save.data(), s.element
	if s.id == "mentor" and e then return say("talkTo", { name = Layout.Temples[e].mentor }), function() Nav.talk(e) end end
	if s.id == "roost" and e then
		local t = Layout.Temples[e]
		return say("look"), function() Home.toast(say(if World.awake(d, e) then "roostAwake" else "roostAsleep", { guardian = t.guardian })) end
	end
	if s.id == "altar" and e then return say("openAltar"), function() Altar.open(e) end end
	-- The mirror opens the shop until looks can be tried on.
	local screen = if s.opens == "tryon" then "shop" else s.opens
	if not screen then return nil, nil end
	return say("use_" .. s.id), function() Bus.fire("open", screen, if s.id == "vip" or s.id == "limited" then s.id else nil) end
end
local function stations(at: Vector3)
	local best, dist = nil :: Layout.Station?, math.huge
	for _, s in Layout.Stations do
		local d = math.sqrt((s.x - at.X) ^ 2 + (s.z - at.Z) ^ 2)
		if d < s.radius and d < dist then best, dist = s, d end
	end
	local key = if best and not ring then best.id .. (best.element or "") else nil
	if key == near then return end
	-- Walking away from a mentor ends the talk; the first guide's card stays until it is answered.
	if near and string.find(near, "mentor") then Home.hush() end
	near = key
	if best and key then Home.prompt(use(best)) else Home.prompt(nil) end
end
local function spots(at: Vector3)
	local p = Layout.padAt(at.X, at.Z)
	local id = p and p.id
	if id == on then return end
	on = id
	if id == "quick" then Bus.fire("open", "play") elseif id == "pc" then Bus.fire("open", "versus") end
end

---------------------------------------------------------------- Signs and spots
local function find(name: string): BasePart?
	local k = World.kit
	return if k then k.folder:FindFirstChild(name, true) :: BasePart? else nil
end
local function sign(name: string, text: string, tint: Color3, size: number, far: number): TextLabel?
	local at = find(name)
	return if at then Kit.sign(World.kit :: any, at, text, tint, size, far) else nil
end
-- Two lines a child can read from the Bell: what it is, and how many are in or when it starts.
local function padText(p: Layout.Pad): string
	local s = pads[p.id]
	local name = string.upper(if p.mode == "quick" then say("quick") elseif p.mode == "pc" then say("pc") else Modes.ById[p.mode].name)
	if p.mode == "quick" or p.mode == "pc" then return name end
	if not s or s.count == 0 then return name .. "\n" .. say("padEmpty") end
	if s.ends then return name .. "\n" .. Text.get("queue.spotStarts", { got = s.count, n = math.max(0, math.ceil(s.ends - workspace:GetServerTimeNow())) }) end
	return name .. "\n" .. Text.get("queue.spotWait", { got = s.count, name = Home.nameOf(s.starter) })
end
-- On a challenge spot everyone sees how many sets each fighter brings.
local function setCounts()
	local want: { [number]: number } = {}
	for _, s in pads do for id, n in s.sets do want[tonumber(id) or 0] = n end end
	for id, g in setSigns do if not want[id] then g:Destroy(); setSigns[id] = nil end end
	for id, n in want do
		local p = Players:GetPlayerByUserId(id)
		local head = p and p.Character and p.Character:FindFirstChild("Head") :: BasePart?
		if not head then continue end
		local g = setSigns[id]
		if g and g.Parent ~= head then g:Destroy(); g = nil :: any end
		if not g then
			g = Ui.make("BillboardGui", head, { Name = "Sets", Size = UDim2.fromScale(5, 1.1), StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0), MaxDistance = 70, LightInfluence = 0 })
			Ui.make("TextLabel", g, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = Ui.GOLD, TextStrokeTransparency = 0.4 })
			setSigns[id] = g
		end
		(g:FindFirstChildOfClass("TextLabel") :: TextLabel).Text = say(if n == 1 then "oneSet" else "twoSets")
	end
end

---------------------------------------------------------------- The board of fastest times
local board: Frame? = nil
local function times()
	local at = find("Times")
	if not at then return end
	if not board or not board:IsDescendantOf(workspace) then
		local g = Ui.make("SurfaceGui", at, { Face = Enum.NormalId.Back, SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud, PixelsPerStud = 40, LightInfluence = 0 })
		board = Ui.make("Frame", g, { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) })
	end
	local b = board :: Frame
	b:ClearAllChildren()
	Ui.text(b, say("timesTitle"), 44, { TextColor3 = Ui.GOLD, Position = UDim2.fromOffset(0, 14) })
	for i, g in Boards.List do
		local list = Boards.times(g.id, "Challenger", times)
		Panel.heading(b, g.name, 30, Ui.TINT[g.element], { Position = UDim2.fromOffset(24, 4 + i * 74) })
		Panel.words(b, if list and list[1] then say("fastest", { name = list[1].name, time = Boards.clock(list[1].seconds) }) else say("noTimes"), 24, Ui.PAPER, { Position = UDim2.fromOffset(24, 38 + i * 74), Size = UDim2.new(1, -40, 0, 30) })
	end
end

function Nav.start()
	Altar.try = Nav.try
	Net.Lobby.OnClientEvent:Connect(function(kind, info)
		if kind == "pad" then
			pads[info.pad] = info
			setCounts()
		elseif kind == "bell" then
			local k = World.kit
			if k then k.folder:SetAttribute("Rung", workspace:GetServerTimeNow()) end
			Sfx.play("parry", Vector3.new(0, 18, 0), 0.4)
			Home.banner(say("bell", { name = info }))
		end
	end)
end
-- Once the plaza stands.
function Nav.open()
	for _, x in { { "battle", 9 }, { "story", 8 }, { "guardian", 8 }, { "market", 5 }, { "mirror", 2.6 }, { "limited", 2.6 }, { "vip", 2.6 } } :: { { any } } do
		sign("Sign_" .. x[1], say("sign_" .. x[1]), Ui.GOLD, x[2], if x[2] > 4 then 260 else 60)
	end
	for e, t in Layout.Temples do
		sign("Sign_temple_" .. e, string.upper(t.name), Ui.TINT[e], 8, 300)
		sign("Sign_altar_" .. e, say("sign_altar"), Ui.PAPER, 2.8, 80)
		task.spawn(function()
			local m = Layout.MENTOR
			local rig = Rigs.make("mentor", e, Plaza.frame(t.way, m.side, m.out, Y + 3.3) * CFrame.Angles(0, math.pi * 0.86, 0), workspace)
			local head = rig and rig:FindFirstChild("Head") :: BasePart?
			if head then Kit.sign(World.kit :: any, head, t.mentor, Ui.TINT[e], 1.5, 60, 2.4) end
		end)
	end
	for _, p in Layout.Pads do
		local l = sign("Pad_" .. p.id, padText(p), if p.id == "quick" then Panel.GO else Ui.PAPER, if p.sides > 1 or p.places > 1 then 3 else 2, 110)
		if l then padSigns[p.id] = l end
	end
	local turn = 0
	task.spawn(function()
		while World.showing == "lobby" do
			local r = root()
			if r and lesson then
				watch(r.Position)
			elseif r and not Panel.now() then
				rings(r.Position)
				stations(r.Position)
				spots(r.Position)
			end
			for _, p in Layout.Pads do
				local l, s = padSigns[p.id], pads[p.id]
				if not l then continue end
				l.Text = padText(p)
				l.TextColor3 = if s and s.ends then Ui.GOLD elseif p.id == "quick" or (s and s.count > 0) then Panel.GO else Ui.PAPER
			end
			turn += 1
			if r and turn % 20 == 1 then
				setCounts()
				local x, z = Layout.at(Layout.Ways.guardian, 0, 78)
				if (r.Position - Vector3.new(x, 0, z)).Magnitude < 70 then times() end
			end
			task.wait(0.15)
		end
	end)
end
return Nav
