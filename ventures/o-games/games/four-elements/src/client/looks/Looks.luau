--!strict
-- Puts on what players wear, as the server tells it (Net.Looks): the one place that knows who wears what.
-- Owner: shop (stream 7). Drawing: Themes, Finishers, Trails, Auras, Tags, and Play with Dances.
--   Looks.start(lobby?)     once per place; `lobby` = this is where trails, auras, titles and emotes show
--   Looks.wear(model, worn, plain?)     dresses one body; `plain` leaves its effects in the standard look
--   Looks.worn(userId), Looks.theme(model, element)     what someone wears; the theme a body has on
-- In a fight only what cannot be mistaken for a move is worn: themes repaint, trails show behind a dash, the
-- finisher waits for the blow that wins the match, and the win pose for the results.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local List = require(Shared.content.Looks)
local Client = script.Parent.Parent
local Save = require(Client.common.Save)
local Anim = require(Client.fx.Anim)
local Aura = require(Client.fx.Aura)
local Palette = require(Client.fx.Palette)
local Show = require(Client.fx.Show)
local After = require(script.Parent.After)
local Auras = require(script.Parent.Auras)
local Dances = require(script.Parent.Dances)
local Finishers = require(script.Parent.Finishers)
local Halo = require(script.Parent.Halo)
local Play = require(script.Parent.Play)
local Tags = require(script.Parent.Tags)
local Themes = require(script.Parent.Themes)
local Trails = require(script.Parent.Trails)
local Looks = {}
export type Worn = { [string]: string }
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }
local FAR = 130 -- studs from the camera: beyond this nobody's trail or aura is drawn
local WALK, DASH = 6, 0.42 -- studs a second that count as walking; seconds a dash leaves its trail
local worn: { [number]: Worn } = {}
local themed: { [Model]: { [string]: string } } = setmetatable({}, { __mode = "k" }) :: any
local NONE: Worn = {}

function Looks.worn(userId: number?): Worn return userId and worn[userId] or NONE end
function Looks.theme(model: Model, element: string): string?
	local own = themed[model]
	return own and own[element]
end
function Looks.wear(model: Model, w: Worn, plain: boolean?)
	local own: { [string]: string } = {}
	for _, e in ELEMENTS do
		local id = if plain then nil else w["theme:" .. e]
		local theme = id and Themes.All[id]
		if theme then own[e] = id :: string end
		Palette.wear(model, e, theme)
	end
	themed[model] = own
	Aura.refresh(model)
end

---------------------------------------------------------------- What is carried about: trail, aura, name
-- One body's extras. They come and go with distance, with fights and with what is worn.
type On = { model: Model, element: string, trail: Trails.On?, trailId: string?, aura: Auras.On?, auraId: string?, since: number, tag: (() -> ())?, tagKey: string?, dash: number }
local on: { [Model]: On } = {}
local function extras(model: Model, element: string): On
	local o = on[model]
	if not o then
		o = { model = model, element = element, since = 0, dash = 0 }
		on[model] = o
	end
	o.element = element
	return o
end
-- Gives a body exactly these; nil takes one off.
local function carry(o: On, trail: string?, aura: string?, name: string?, title: string?, vip: boolean)
	if o.trailId ~= trail then
		if o.trail then o.trail.stop() end
		o.trail, o.trailId = if trail then Trails.put(o.model, trail) else nil, trail
	end
	if o.auraId ~= aura then
		if o.aura then o.aura.stop() end
		o.aura, o.auraId, o.since = if aura then Auras.put(o.model, aura, o.element) else nil, aura, os.clock()
	end
	local key = if name and (title or vip) then name .. "/" .. (title or "") .. (if vip then "/vip" else "") else nil
	if o.tagKey ~= key then
		if o.tag then o.tag() end
		o.tag, o.tagKey = if key then Tags.put(o.model, name :: string, title, vip) else nil, key
	end
end
local function bare(model: Model)
	local o = on[model]
	if o then carry(o, nil, nil, nil, nil, false); on[model] = nil end
end

---------------------------------------------------------------- Fights
local match: any = nil
local struck: { [string]: any }? = nil -- who gave the last blow of the match
local dashes: { [Model]: string } = {} -- the trails of those who fight
local function plainFor(f: any): boolean
	local d = Save.data()
	local mine = match and match.fighters[match.you]
	return d ~= nil and d.settings.standardLooks == true and mine ~= nil and f.team ~= mine.team
end
local function enter(f: any)
	if not f.model then return end
	local w = Looks.worn(f.userId)
	Play.stop(f.model)
	bare(f.model)
	Looks.wear(f.model, w, plainFor(f))
	dashes[f.model] = w.trail
end
-- True for the knock-out that wins a match of rounds; Brawl, the story and training have none.
local function wins(e: any): boolean
	local by = match and match.fighters[e.from]
	return by ~= nil and match.mode ~= nil and match.mode ~= "brawl" and not match.dummy and match.wins ~= nil and match.rounds ~= nil and e.from ~= e.id and (match.wins[by.team] or 0) + 1 >= match.rounds
end
Show.finisher = function(e, winner, loser, floor)
	if not wins(e) then return false end
	struck = match.fighters[e.from]
	local id = Looks.worn((struck :: any).userId).finisher
	return id ~= nil and Finishers.play(id, winner, loser, floor)
end
Show.dashed = function(model)
	local id = dashes[model]
	if not id then return end
	local o = extras(model, "Fire")
	carry(o, id, nil, nil, nil, false)
	o.dash = os.clock() + DASH
end

---------------------------------------------------------------- The winner, beside the results
local stage: { model: Model, from: number, gui: boolean }? = nil
-- The battle just over. `winner` stands on the stage, or whoever plays an emote `till` it ends.
local after: { fighters: any, you: number, top: { number }?, winner: any, on: any, till: number, bar: boolean }? = nil
local function leave()
	after = nil
	if not stage then return end
	local m = stage.model
	stage = nil
	Play.stop(m)
	Anim.detach(m)
	bare(m)
	local cam = workspace.CurrentCamera
	if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
end
-- The pose someone wears, or the plain one; the aura and the name come along.
local function pose(f: any, plain: boolean)
	local w = Looks.worn(f.userId)
	local element = f.elements and f.elements[1] or "Fire"
	if w.pose and Dances[w.pose] then
		Play.start(f.model, w.pose, element)
	elseif plain then
		Anim.attach(f.model, element)
		Anim.play(f.model, "win", 0.5, 0.4, 1, true)
	end
	local p = if f.userId then Players:GetPlayerByUserId(f.userId) else nil
	local o = extras(f.model, element)
	o.dash = math.huge
	carry(o, nil, w.aura, if p then p.DisplayName else f.name, w.title, w.vip == "on")
end
local function ended(info: any)
	local was, by = match, struck
	match, struck = nil, nil
	if not was then return end
	if was.mode ~= nil and not was.dummy and info then after = { fighters = was.fighters, you = was.you, top = info.top, winner = nil, on = nil, till = 0, bar = false } end
	for _, f in was.fighters do if f.model and f.model.Parent then dashes[f.model] = nil; bare(f.model) end end
	if info and info.top then
		for _, id in info.top do
			local f = was.fighters[id]
			if f and f.model and f.model.Parent then pose(f, false) end
		end
		return
	end
	if was.mode == nil or was.dummy or not info or info.draw then return end
	local mine = was.fighters[was.you]
	-- Without a last blow (time ran out, someone left) the first of the winning side stands there.
	local team = if info.won then mine.team else nil
	local f: any = if by and by.model and by.model.Parent then by else nil
	if not f then
		for _, x in was.fighters do
			if x.model and x.model.Parent and (if team then x.team == team else x.team ~= mine.team) and (not f or x.id < f.id) then f = x end
		end
	end
	if not f then return end
	pose(f, true)
	if after then after.winner = f end
	stage = { model = f.model, from = os.clock(), gui = false }
end
-- The results panel fills the middle, so the winner stands in the open part to its left.
local function film()
	local s = stage
	if not s then return end
	local root = s.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local gui = Players.LocalPlayer:FindFirstChild("PlayerGui")
	local open = gui ~= nil and gui:FindFirstChild("Results") ~= nil
	if open then s.gui = true end
	if not root or not s.model.Parent or not open and (s.gui or os.clock() - s.from > 1.5) then leave(); return end
	local cam = workspace.CurrentCamera
	local view = cam.ViewportSize
	local far = 11.5
	local half = math.tan(math.rad(cam.FieldOfView / 2)) * far
	local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
	local turn = CFrame.Angles(0, 0.3 + math.sin((os.clock() - s.from) * 0.35) * 0.12, 0)
	local look = turn * (if flat.Magnitude > 0.1 then flat.Unit else Vector3.zAxis)
	local at = root.Position + look * far + Vector3.new(0, 1.4, 0)
	local cf = CFrame.lookAt(at, root.Position + Vector3.new(0, 0.3, 0))
	cam.CameraType = Enum.CameraType.Scriptable
	cam.CFrame = cf * CFrame.new(half * view.X / math.max(1, view.Y) * 0.68, 0, 0)
end

-- An emote after the battle. Its owner takes the winner's place in the picture until it is over; at Brawl's
-- podium those who stand on it play theirs where they are.
local function settle(f: any)
	if not f or not f.model or not f.model.Parent then return end
	Play.stop(f.model)
	Anim.detach(f.model)
	bare(f.model)
end
local function emote(userId: number, id: string)
	local a = after
	if not a or not After.can(id) then return end
	for i, f in a.fighters do
		if f.userId ~= userId or not f.model or not f.model.Parent then continue end
		if a.top and not table.find(a.top, i) or not a.top and not stage then return end
		if a.on and a.on ~= f then settle(a.on); if a.top then pose(a.on, true) end end
		if not a.top and a.winner ~= f then settle(a.winner) end
		settle(f)
		Finishers.back(f.model)
		pose(f, false) -- the aura and the name
		Play.stop(f.model)
		if Dances[id] then Play.start(f.model, id, f.elements and f.elements[1] or "Fire")
		elseif userId == Players.LocalPlayer.UserId then After.plain(f.model, id) end
		a.on, a.till = f, os.clock() + (Dances[id] and Dances[id].time or 3)
		if stage then stage.model = f.model end
		return
	end
end
local function afterwards()
	local a = after
	if not a then return end
	if not a.bar then
		local gui = Players.LocalPlayer:FindFirstChild("PlayerGui")
		local results = gui and gui:FindFirstChild("Results")
		if results and (stage or a.top and table.find(a.top, a.you)) then
			a.bar = true
			After.bar(results)
		end
	end
	if a.on and (os.clock() > a.till or not a.on.model.Parent) then
		local f = a.on
		a.on = nil
		settle(f)
		local back = if a.top then f else a.winner
		if not back or not back.model or not back.model.Parent then return end
		pose(back, true)
		if stage then stage.model = back.model end
	end
end

---------------------------------------------------------------- Every frame
local lobby = false
local function elementOf(p: Player): string
	local d = if p == Players.LocalPlayer then Save.data() else nil
	return if d and d.elements then d.elements[1] else ELEMENTS[p.UserId % 4 + 1]
end
-- The elements over every head: all players in the lobby, all fighters in a battle and at its results. Not in the story.
local function halos()
	local list: { [Model]: string } = {}
	if lobby then
		for _, p in Players:GetPlayers() do
			local own = Looks.worn(p.UserId).elements
			if p.Character and own then list[p.Character] = own end
		end
	else
		local now: any = if match and match.mode then match else after
		for _, f in if now then now.fighters else {} do
			if f.model then list[f.model] = Looks.worn(f.userId).elements or table.concat(f.elements or {}, ",") end
		end
	end
	Halo.show(list)
end
local due = 0
local function step(dt: number)
	afterwards()
	local now, eye = os.clock(), workspace.CurrentCamera.CFrame.Position
	local again = now > due
	if again then due = now + 0.25; halos() end
	if lobby and again then
		for _, p in Players:GetPlayers() do
			local m, w = p.Character, worn[p.UserId]
			local root = m and m:FindFirstChild("HumanoidRootPart") :: BasePart?
			if not m or not w or not root then continue end
			if (root.Position - eye).Magnitude > FAR then bare(m)
			else carry(extras(m, elementOf(p)), w.trail, w.aura, p.DisplayName, w.title, w.vip == "on") end
		end
	end
	for model, o in on do
		local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not model.Parent or not root then bare(model); continue end
		if not lobby and now > o.dash + 0.5 then bare(model); continue end
		if o.trail then
			local v = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
			o.trail.step(if lobby then v.Magnitude > WALK else now < o.dash, dt)
		end
		if o.aura then o.aura.step(now - o.since, dt) end
	end
end

local begun = false
function Looks.start(inLobby: boolean?)
	if begun then return end
	begun, lobby = true, inLobby == true
	-- What is worn can change at any time in the lobby; in a fight it was settled at the start.
	Net.Looks.OnClientEvent:Connect(function(userId: number, w: Worn)
		worn[userId] = w
		local p = Players:GetPlayerByUserId(userId)
		if p and p.Character and not match then Looks.wear(p.Character, w) end
	end)
	local function follow(p: Player)
		p.CharacterAdded:Connect(function(m) if not match then Looks.wear(m, Looks.worn(p.UserId)) end end)
	end
	Players.PlayerAdded:Connect(follow)
	for _, p in Players:GetPlayers() do follow(p) end
	Players.PlayerRemoving:Connect(function(p) worn[p.UserId] = nil end)
	Bus.on("fight", function(what, info)
		if what == "start" then
			leave()
			Finishers.free()
			match, struck = info, nil
			table.clear(dashes)
			for _, f in info.fighters do enter(f) end
		elseif what == "end" then ended(info) end
	end)
	Net.Match.OnClientEvent:Connect(function(kind, f)
		if kind == "seat" and match then task.defer(function() if match and f.model then enter(f) end end) end
	end)
	Net.Lobby.OnClientEvent:Connect(function(kind, info)
		if kind ~= "emote" then return end
		if not lobby then emote(info.userId, info.id); return end
		if not Dances[info.id] then return end
		local p = Players:GetPlayerByUserId(info.userId)
		if p and p.Character then Play.start(p.Character, info.id, elementOf(p)) end
	end)
	RunService.Heartbeat:Connect(step)
	RunService:BindToRenderStep("WinnerStage", Enum.RenderPriority.Camera.Value + 3, film)
end
-- Every look that can be drawn; tests/shop/run_looks compares it with the list.
function Looks.drawn(l: List.Look): boolean
	local kind = string.match(l.place, "^%w+")
	if kind == "theme" then return Themes.All[l.id] ~= nil
	elseif kind == "finisher" then return Finishers.All[l.id] ~= nil
	elseif kind == "trail" then return Trails.All[l.id] ~= nil
	elseif kind == "aura" then return Auras.All[l.id] ~= nil
	elseif kind == "title" then return true end
	return Dances[l.id] ~= nil or l.from == "free"
end
return Looks
