--!strict
-- One player's side of a fight, the same in every place: reads the controls, shows your own moves
-- before the server answers (Guess), passes events on to fx/Show and keeps the camera on the target.
-- Owner: match (stream 4). Usage:
--   FightClient.start(ended)   once per place; `ended(info)` runs after a fight's last seconds
--   FightClient.info()         the current fight or nil
-- A place may set, before a fight starts:
--   FightClient.ground = function(info) -> grid, baseAt, scene?    the floor and scenery; nil grid = none.
--                                       Without it the arena named in info.arena is used
--   FightClient.body = function(info, fighter) -> Model?           draws a fighter the server gave no body
--   FightClient.leave = function()                                 the LEAVE button of the training dummy
-- With no living enemy within 60 studs (story) the camera and the turning are Roblox's own.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage.Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Text = require(Shared.api.Text)
local Push = require(Shared.body.Push)
local Snap = require(Shared.body.Snap)
local Arenas = require(Shared.content.Arenas)
local Fight = require(Shared.rules.Fight)
local Guess = require(Shared.rules.Guess)
local fx = script.Parent.Parent.fx
local Anim = require(fx.Anim)
local Camera = require(fx.Camera)
local Ground = require(fx.Ground)
local Sfx = require(fx.Sfx)
local Show = require(fx.Show)
local Coach = require(script.Parent.Coach)
local Hud = require(script.Parent.Hud)
local Marks = require(script.Parent.Marks)
local Target = require(script.Parent.Target)
local Toast = require(script.Parent.Toast)
local Ui = require(script.Parent.Ui)

local FightClient = {}
FightClient.ground = nil :: ((any) -> (number?, ((number, number) -> string)?, any?))?
FightClient.body = nil :: ((any, any) -> Model?)?
FightClient.leave = function() end
FightClient.backdrop = false -- true: the camera circles an arena whenever no fight is on
local REACH = 60 -- studs: farther than this a story enemy does not take the camera
local player = Players.LocalPlayer
local match: any = nil
local guess: Guess.Guess? = nil
local guarding = 0 -- when the guard button went down; 0 while it is up
local target: number?, lock: number? = nil, nil -- the opponent the camera and body face; the one held by a tap
local looked = 0 -- when the target was last chosen
local coming: { [number]: { e: any, since: number, kept: { any } } } = {} -- knocked out and on the way back, see below
local built = "" -- which floor stands
local ended: (any) -> () = function() end

local function rootOf(id: number?): BasePart?
	local f = match and id and match.fighters[id]
	return if f and f.model and f.model.Parent then f.model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
function FightClient.info(): any return match end
local function stateOf(id: number): any return match.states[id] end
local function dead(id: number): boolean local s = stateOf(id); return s ~= nil and s.state == "dead" end

---------------------------------------------------------------- Who you face
-- After a knockout in Teams you see through a teammate who is still standing.
local function eyes(): number
	if match.mode ~= "2v2" and match.mode ~= "3v3" or not dead(match.you) then match.eyes = nil; return match.you end
	if match.eyes and match.fighters[match.eyes] and not dead(match.eyes) then return match.eyes end
	for id, f in match.fighters do
		if id ~= match.you and f.team == match.fighters[match.you].team and not dead(id) then
			match.eyes = id
			return id
		end
	end
	return match.you
end
local function enemies(of: number): { Target.Seen }
	local list = {}
	for id, f in match.fighters do
		if f.team ~= match.fighters[of].team then
			local root = rootOf(id)
			if root then table.insert(list, { id = id, x = root.Position.X, z = root.Position.Z, down = dead(id) or coming[id] ~= nil }) end
		end
	end
	return list
end
local faced = 0 -- when the present opponent was taken
-- A newly faced enemy keeps the view for STAY seconds, and one just left does not get it back for BACK,
-- so it never flips between two.
local STAY, BACK, left = 0.9, 2.2, nil :: number?
local function face(id: number?)
	if id == target then return end
	left, target, faced = target, id, os.clock()
	local mine, foe = match.fighters[match.you], id and match.fighters[id]
	if mine.model then Push.aim(mine.model, if foe then foe.model else nil) end
	Hud.target(foe)
	Marks.target(id, lock ~= nil and lock == id)
end
local function aim()
	local who = eyes()
	local me = rootOf(who)
	if not me then return end
	local go = me.CFrame.LookVector
	if who == match.you then
		local hum = (me.Parent :: Instance):FindFirstChildOfClass("Humanoid")
		if hum and hum.MoveDirection.Magnitude > 0.3 then go = hum.MoveDirection end
	end
	if lock and (not match.fighters[lock] or dead(lock)) then lock = nil end
	local id = Target.pick(enemies(who), me.Position.X, me.Position.Z, go.X, go.Z, target, lock, os.clock() - faced)
	if id and not match.mode then -- the story: far or fallen enemies let go of the view
		local root = rootOf(id)
		if not root or dead(id) or (root.Position - me.Position).Magnitude > REACH + (if target == id then 8 else 0) then id = nil end
	end
	-- After a knockout in a team battle you may look through the very fighter you faced: then move on at once.
	if not lock and target and target ~= who and id and match.fighters[target] and match.fighters[target].team ~= match.fighters[who].team and not dead(target) and not coming[target] and os.clock() - faced < (if id == left then BACK else STAY) then return end
	face(id)
end
-- Tap an enemy to hold on to it, tap it again to let go.
local function hold(id: number?)
	if not id then return end
	lock = if lock == id then nil else id
	target = nil
	Sfx.play("click", nil, 1.3)
	aim()
end
local function tap(at: Vector2)
	if not match or match.over then return end
	local cam = workspace.CurrentCamera
	local best: number?, near = nil, 70
	for _, o in enemies(match.you) do
		local root = rootOf(o.id)
		if not root or o.down then continue end
		local p, seen = cam:WorldToViewportPoint(root.Position)
		local d = (Vector2.new(p.X, p.Y) - at).Magnitude
		if seen and d < near then best, near = o.id, d end
	end
	if best then hold(best) end
end
UserInputService.TouchTapInWorld:Connect(function(at: Vector2, handled: boolean) if not handled then tap(at) end end)

---------------------------------------------------------------- Controls
-- Nobody jumps while stunned, thrown or lying. Roblox's space bar and gamepad ask nobody, so the body
-- itself is told. During your own move you may: a Guardian's wave does not wait for its end.
local function mayJump(): boolean return not (guess and guess:held()) end
local jumper: Humanoid?, jumps = nil, true
local function jumping(hum: Humanoid?, on: boolean)
	if not hum or hum == jumper and on == jumps then return end
	jumper, jumps = hum, on
	hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, on)
end
local function press(kind: string, value: any)
	if kind == "home" then FightClient.leave(); return end
	if not match or match.over then return end
	if kind == "jump" then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and hum.FloorMaterial ~= Enum.Material.Air and mayJump() then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
		return
	end
	Net.Press:FireServer(kind, value)
	if kind == "guard" then guarding = if value then os.clock() else 0 end
	if guess then guess:press(kind, value, os.clock()) end
end
-- Keyboard, mouse and gamepad. 1 and 2 pick a set.
local KEY: { [Enum.KeyCode]: { any } } = {
	[Enum.KeyCode.Q] = { "dash", true }, [Enum.KeyCode.G] = { "ult", true }, [Enum.KeyCode.E] = { "skill", 1 }, [Enum.KeyCode.R] = { "skill", 2 }, [Enum.KeyCode.C] = { "skill", 3 },
	[Enum.KeyCode.One] = { "swap", 1 }, [Enum.KeyCode.Two] = { "swap", 2 }, [Enum.KeyCode.DPadLeft] = { "swap", 1 }, [Enum.KeyCode.DPadRight] = { "swap", 2 },
	[Enum.KeyCode.ButtonX] = { "strike", true }, [Enum.KeyCode.ButtonB] = { "dash", true }, [Enum.KeyCode.ButtonY] = { "skill", 1 }, [Enum.KeyCode.ButtonR1] = { "skill", 2 }, [Enum.KeyCode.ButtonR2] = { "skill", 3 }, [Enum.KeyCode.ButtonR3] = { "ult", true },
}
UserInputService.InputBegan:Connect(function(i, handled)
	if handled or not match then return end
	if i.UserInputType == Enum.UserInputType.MouseButton1 then press("strike", true); return end
	if i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonL2 then press("guard", true); return end
	if i.KeyCode == Enum.KeyCode.X or i.KeyCode == Enum.KeyCode.ButtonSelect then Coach.skip(); return end
	if (i.KeyCode == Enum.KeyCode.T or i.KeyCode == Enum.KeyCode.ButtonL1) and not match.over then
		local me = rootOf(match.you)
		if me then hold(Target.next(enemies(match.you), me.Position.X, me.Position.Z, target)) end
		return
	end
	local k = KEY[i.KeyCode]
	if k and (k[1] ~= "swap" or match.fighters[match.you].kit.sets[k[2]]) then press(k[1], k[2]) end
end)
UserInputService.InputEnded:Connect(function(i)
	if match and (i.KeyCode == Enum.KeyCode.F or i.KeyCode == Enum.KeyCode.ButtonL2) then press("guard", false) end
end)

-- Roblox's own chat, player list and health bar would sit on top of the fight HUD.
local function coreGui(on: boolean)
	for _, kind in { Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList, Enum.CoreGuiType.EmotesMenu } do
		pcall(function() StarterGui:SetCoreGuiEnabled(kind, on) end)
	end
end
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
-- Roblox's jump arrow lies under STRIKE and comes back whenever TouchGui is rebuilt or the character
-- changes, so from the first fight on it is put away again each time it shows, also behind the results.
local noArrow = false
local arrows: { [Instance]: RBXScriptConnection } = {}
local function arrow(b: Instance)
	if b.Name ~= "JumpButton" or not b:IsA("GuiObject") or arrows[b] then return end
	arrows[b] = b:GetPropertyChangedSignal("Visible"):Connect(function() if noArrow and b.Visible then b.Visible = false end end)
	b.Destroying:Connect(function() arrows[b] = nil end)
	if noArrow then b.Visible = false end
end
local function hideArrow()
	noArrow = true
	for b in arrows do (b :: GuiObject).Visible = false end
end

---------------------------------------------------------------- Coming back after a knockout
-- The news travels faster than the body, which another machine moves. Until the body stands at its new
-- place nobody sees it: otherwise it would get up where it fell and leap across the arena.
local NEAR, LONGEST = 10, 1 -- studs from the new place; seconds after which it is shown wherever it is
local STRUCK = { hit = true, ko = true, cine = true, down = true } -- done to them by someone else: shows them at once
local function hide(id: number, on: boolean)
	local f = match.fighters[id]
	for _, d in if f and f.model then f.model:GetDescendants() else {} do
		if d:IsA("BasePart") or d:IsA("Decal") then (d :: any).LocalTransparencyModifier = if on then 1 else 0 end
	end
end
local function arrive(id: number)
	local c = coming[id]
	coming[id] = nil
	if not c or not match.fighters[id] then return end
	hide(id, false)
	Marks.down(id, false)
	Show.event(c.e)
	-- What it began meanwhile, unless that is over by now.
	for _, x in c.kept do if os.clock() - x.at < 0.35 then Show.event(x.e) end end
	if id == match.you then Hud.watching(false); Hud.note(""); match.backAt = nil end
end
local function arrivals()
	for id, c in coming do
		local root = rootOf(id)
		local off = if root then root.Position - match.origin - Vector3.new(c.e.x, 0, c.e.z) else Vector3.zero
		if (off * Vector3.new(1, 0, 1)).Magnitude < NEAR or os.clock() - c.since > LONGEST then arrive(id) end
	end
end

---------------------------------------------------------------- What the server says
-- Your own body obeys the rules through your own client; everything else about an event is for show.
local function take(e: any)
	if e.type == "impulse" then
		local by = e.from and match.fighters[e.from]
		if e.id == match.you then Push.hit(match.fighters[e.id].model, e.x, e.y, e.z, by and (by.model or match.fighters[e.id].model), e.pull) end
		return
	end
	if e.type == "respawn" then
		coming[e.id] = { e = e, since = os.clock(), kept = {} }
		hide(e.id, true)
		arrivals()
		return
	end
	Show.event(e)
	if e.type == "ko" then
		Hud.fallen(e.id, true)
		Marks.down(e.id, true)
		if e.id == match.you and match.mode ~= "duel" and match.mode ~= "pc" and not e.last then Hud.watching(true) end
	elseif (e.type == "hit" or e.type == "beat") and match.dummy and e.from == match.you then
		-- The training read-out: everything one combo did.
		if e.combo <= 1 then match.dealt = 0 end
		match.dealt = (match.dealt or 0) + e.damage
		match.most = math.max(match.most or 0, match.dealt)
		Hud.damage(match.dealt, match.most)
	end
end
local function onEvents(batch: { any }, time: number?)
	if not match then return end
	for _, e in batch do
		-- A fighter this client has not been told about yet, or no longer: nothing to show it on.
		if e.id and not match.fighters[e.id] or e.from and not match.fighters[e.from] then continue end
		if coming[e.id] and STRUCK[e.type] then arrive(e.id) end
		local was = guess and guess.state
		if not (guess and guess:event(e, os.clock())) then
			-- Someone still on the way back may already strike or dash: shown when the body is there,
			-- not where it fell.
			local c = coming[e.id]
			if c and (e.type == "move" or e.type == "dash" or e.type == "swap") then table.insert(c.kept, { e = e, at = os.clock() }) else take(e) end
		end
		if match and guess and guess.state ~= was then match.told = time; jumping(jumper, mayJump()) end
	end
end

local function predict()
	if not match or match.over or not guess then return end
	local model = match.fighters[match.you].model
	local hum = model and model:FindFirstChildOfClass("Humanoid")
	local root = rootOf(match.you)
	if not hum or not root then return end
	local go = if hum.MoveDirection.Magnitude > 0.1 then hum.MoveDirection else root.CFrame.LookVector
	go = (go * Vector3.new(1, 0, 1)).Unit
	local e = guess:step(os.clock(), hum.FloorMaterial ~= Enum.Material.Air, go.X, go.Z)
	if e then
		take(e)
		-- Your own client moves your body, so a dash can also leave at once.
		if e.type == "dash" then Push.hit(model, go.X * Fight.K.DASH_SPEED, 0, go.Z * Fight.K.DASH_SPEED) end
	end
	if guess:refused(os.clock(), player:GetNetworkPing() * 2 + 0.25) then Show.stop(match.you) end
end

local function onSnapshot(b: buffer)
	if not match or match.over then return end
	local s, clock, time = Snap.open(b, match.fighters[match.you].kit.sets)
	local me: any = s[match.you]
	if not me then return end
	for id, x: any in s do
		if match.fighters[id] then x.maxHp = match.fighters[id].maxHp; match.states[id] = x else s[id] = nil end
	end
	-- Snapshots travel on their own and may be overtaken by a blow; then your state is what the blow made it.
	if guess then guess:snapshot(me, os.clock(), match.told ~= nil and time < match.told - 1e-3) end
	match.state = me.state
	jumping(jumper, mayJump())
	Push.gravity(match.fighters[match.you].model, me.gravity)
	if guess then
		if guess.pending[1] then me.set, me.element = guess.set, guess.element end -- a swap the server has not answered yet
	end
	if match.dummy then clock = nil end
	Hud.snapshot(me, if target then s[target] else nil, clock)
	Marks.snapshot(s)
	-- Your own guard rises with the button; the server confirms within a few snapshots.
	Show.snapshot(s, guarding > 0 and me.state == "idle" and me.guard > 5 and os.clock() - guarding < 0.3)
end

-- Everyone's bodies, so that yours keeps its distance from each of them.
local function crowd()
	local all = {}
	for _, f in match.fighters do if f.model and f.model:FindFirstChild("HumanoidRootPart") then table.insert(all, f.model) end end
	local mine = match.fighters[match.you].model
	if mine then Push.crowd(mine, all) end
end
local function adopt(info: any, f: any)
	if not f.model and FightClient.body then f.model = FightClient.body(info, f) end
end
local function floor(info: any)
	local grid: number?, base: any, scene: any = nil, nil, nil
	if FightClient.ground then grid, base, scene = FightClient.ground(info)
	else for _, a in Arenas do if a.id == (info.arena or "PlazaRing") then grid, base = a.grid, a.ground end end end
	local key = if grid then tostring(info.origin) .. (info.arena or "") else ""
	if key == built and key ~= "" then return end -- the next round stands on the same floor
	built = key
	if grid then Ground.build(info.origin, base, grid, scene) end
end

local function count(info: any)
	local last = info.rounds and info.rounds > 1 and info.wins and info.wins[1] == info.rounds - 1 and info.wins[2] == info.rounds - 1
	if info.rounds and info.rounds > 1 and not info.dummy then
		Hud.banner(Text.get(if last then "match.finalRound" else "match.round", { n = info.round }), Ui.GOLD, 1)
		task.wait(1)
	end
	for n = info.countdown - (if info.rounds and info.rounds > 1 and not info.dummy then 1 else 0), 1, -1 do
		if match ~= info then return end
		Hud.banner(tostring(n), Ui.PAPER, 0.8)
		Sfx.play("count")
		task.wait(1)
	end
	if match ~= info then return end
	Hud.banner(Text.get(if info.mode == "brawl" then "match.brawl" else "match.fight"), Ui.GOLD, 0.8)
	Sfx.play("fight")
	Sfx.music("fight")
end
local function open(info: any)
	if match then FightClient.stop() end
	-- Lists with gaps travel with their numbers as text.
	local fighters = {}
	for id, f in info.fighters do fighters[tonumber(id) :: number] = f end
	info.fighters = fighters
	match = info
	match.states = {}
	guarding, target, lock = 0, nil, nil
	for _, f in fighters do adopt(info, f) end
	local you = fighters[info.you]
	guess = Guess.new(info.you, you.kit)
	Bus.fire("fight", "start", info)
	coreGui(false)
	hideArrow()
	floor(info)
	Sfx.music(nil)
	if (info.round or 1) == 1 then Sfx.battle() end
	if you.model then Push.attach(you.model, nil) end
	crowd()
	Hud.open(info)
	Show.open(info)
	Marks.open(info)
	aim()
	if info.countdown > 0 then task.spawn(count, info) else Sfx.music("fight") end
end
function FightClient.stop()
	if not match then return end
	local over = match
	match, guess, target, lock = nil, nil, nil, nil
	Show.close()
	Coach.close()
	Marks.close()
	Hud.close()
	for _, f in over.fighters do if f.model then Push.detach(f.model) end end
	table.clear(coming)
	jumping(jumper, true)
	coreGui(true)
	local cam = workspace.CurrentCamera
	if cam.CameraType == Enum.CameraType.Scriptable then cam.CameraType = Enum.CameraType.Custom end
end

-- Someone joined, or a Trainee took over a seat: the card replaces whoever had that number.
local function seat(f: any)
	if match.fighters[f.id] then Show.leave(f.id); Marks.leave(f.id) end
	adopt(match, f)
	match.fighters[f.id] = f
	match.states[f.id] = nil
	if target == f.id then target = nil end
	Show.join(f.id)
	Marks.join(f)
	crowd()
end
local function gone(id: number)
	if not match.fighters[id] or id == match.you then return end
	Show.leave(id)
	Marks.leave(id)
	match.fighters[id], match.states[id] = nil, nil
	if lock == id then lock = nil end
	if target == id then target = nil end
	crowd()
end
local function score(info: any)
	Hud.board(info.rows, match.you)
	if info.fallen and match.fighters[info.fallen] and match.fighters[info.by] then
		Hud.feed(Text.get("match.feed", { by = match.fighters[info.by].name, fallen = match.fighters[info.fallen].name }))
		if info.fallen == match.you then match.backAt = os.clock() + info.back end
	end
	local said = {}
	for _, g in info.gains or {} do
		if g.id == match.you then table.insert(said, Text.get(if g.why == "ko" then "match.gainKo" elseif g.why == "assist" then "match.gainAssist" else "match.gainStreak", { n = g.points })) end
	end
	if said[1] then Hud.gain(table.concat(said, "   ")) end
end

---------------------------------------------------------------- Every frame
local sent = 0
local podium: any = nil
local function free(me: BasePart, hum: Humanoid)
	local cam = workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType, cam.CameraSubject = Enum.CameraType.Custom, hum end
	hum.AutoRotate = match.state == nil or match.state == "idle"
	return (me.CFrame.LookVector * Vector3.new(1, 0, 1)).Unit
end
local function frame(dt: number)
	if not match then
		if podium then
			local at = podium.origin
			workspace.CurrentCamera.CameraType = Enum.CameraType.Scriptable
			workspace.CurrentCamera.CFrame = CFrame.lookAt(at + Vector3.new(math.sin(os.clock() * 0.25) * 5, 8, 24), at + Vector3.new(0, 6, 0))
		elseif FightClient.backdrop then Camera.idle(Vector3.zero) end
		return
	end
	if os.clock() - looked > 0.12 then looked = os.clock(); aim() end
	local mine, me, foe = rootOf(match.you), rootOf(eyes()), rootOf(target)
	if not mine or not me then return end
	local hum = (mine.Parent :: Instance):FindFirstChildOfClass("Humanoid") :: Humanoid
	arrivals()
	jumping(hum, mayJump())
	local dir: Vector3
	if foe then
		dir = Camera.fight(me, foe, match.origin, dt, Hud.clear())
		Ground.see(workspace.CurrentCamera.CFrame.Position, me.Position, foe.Position)
		hum.AutoRotate = false
		local s = match.state
		if me == mine and s ~= "stun" and s ~= "knocked" and s ~= "down" and s ~= "held" and s ~= "dead" and not match.over then
			me.CFrame = me.CFrame:Lerp(CFrame.lookAt(me.Position, me.Position + dir), 1 - math.exp(-dt * 16))
		end
	else
		dir = free(mine, hum)
	end
	if match.backAt then Hud.note(Text.get("match.back", { n = math.max(1, math.ceil(match.backAt - os.clock())) }))
	elseif match.eyes then Hud.note(Text.get("match.watching", { name = match.fighters[match.eyes].name })) end
	sent += dt
	if sent > 1 / 30 then
		sent = 0
		local go = hum.MoveDirection
		Net.Steer:FireServer(go.X, go.Z, dir.X, dir.Z)
	end
end

local function finish(info: any)
	Coach.close()
	if not match then return end
	match.over = true
	local mine = match
	if info.why == "time" and not info.rows then Hud.banner(Text.get("match.timeUp"), Ui.GOLD, 2) end
	task.wait(if info.rows then 0.2 else 2.6)
	if match ~= mine then return end
	local models = {}
	for i, id in info.top or {} do models[i] = mine.fighters[id] end
	FightClient.stop()
	if info.top then
		podium = { origin = mine.origin }
		for i, f in models do
			if f.model and f.model.Parent then Anim.attach(f.model, f.elements[1]); Anim.play(f.model, if i == 1 then "win" else "parry", 0.5, 0.4, 1, true) end
		end
	end
	Bus.fire("fight", "end", info)
	ended(info)
end
function FightClient.start(done: (any) -> ())
	ended = done
	Hud.connect(press)
	Coach.connect(function() press("skip", true) end)
	local gui = player:WaitForChild("PlayerGui")
	gui.DescendantAdded:Connect(arrow)
	for _, d in gui:GetDescendants() do arrow(d) end
	Net.Events.OnClientEvent:Connect(onEvents)
	Net.Snapshot.OnClientEvent:Connect(onSnapshot)
	Net.Ground.OnClientEvent:Connect(function(b) if match then Ground.update(b) end end)
	Net.Match.OnClientEvent:Connect(function(kind, info)
		if kind == "start" then podium = nil; open(info)
		elseif kind == "end" then finish(info)
		elseif not match then return
		elseif kind == "away" then
			Toast.show(Text.get("match.away"), 15)
			FightClient.leave()
		elseif kind == "lesson" then Coach.say(info)
		elseif kind == "seat" then seat(info)
		elseif kind == "gone" then gone(info.id)
		elseif kind == "score" then score(info)
		elseif kind == "round" then
			local team = match.fighters[match.you].team
			match.over = true
			Hud.wins(info.wins, team)
			if info.final then return end
			if info.time then Hud.banner(Text.get("match.timeUp"), Ui.GOLD, 1.2); task.wait(1.3) else task.wait(1.6) end
			if match then Hud.banner(Text.get(if info.winner == 0 then "match.roundDraw" elseif info.winner == team then "match.roundWon" else "match.roundLost"), if info.winner == team then Ui.GOLD else Ui.PAPER, 1.4) end
		end
	end)
	RunService.PreAnimation:Connect(predict)
	RunService:BindToRenderStep("Fight", Enum.RenderPriority.Camera.Value + 1, frame)
	task.spawn(Sfx.load)
end
return FightClient
