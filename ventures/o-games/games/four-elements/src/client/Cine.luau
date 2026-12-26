--!strict
-- Plays an ultimate as a short film: a list of camera shots, poses for both fighters,
-- how high each floats, and effects, all on one clock. The clock is bent so that the
-- film's own blows always fall on the beats the server deals damage on.
-- Scenes live in Scenes.luau; add an ultimate there, not here.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Anim = require(script.Parent.Anim)
local Aura = require(script.Parent.Aura)
local Quality = require(script.Parent.Quality)
local Director = require(script.Parent.Director)
local Fx = require(script.Parent.Fx)
local Grand = require(script.Parent.Grand)
local Scene = require(script.Parent.Scene)
local Sky = require(script.Parent.Sky)
local Tempo = require(script.Parent.Tempo)
local Cine = {}

export type Set = {
	-- fixed for the whole scene
	a: Vector3, b: Vector3, dir: Vector3, side: Vector3, gap: number, el: string, -- floor under caster and victim
	caster: Model, victim: Model,
	-- live: chest of each body as it is drawn, wherever it floats
	from: () -> Vector3, to: () -> Vector3,
	bag: { any }, -- anything a scene wants to keep between events
}
export type Scene = {
	length: number, beats: { number },
	shots: { { t: number, cam: (k: number, s: Set) -> (Vector3, Vector3, number?, number?) } }, -- each runs until the next
	caster: { { any } }, victim: { { any } }, -- { time, clip, startup, active, recovery, hold? }
	rise: { { number } }, lift: { { number } }, -- { time, height } for caster and victim
	acts: { { any } }, -- { time, function(set) }
	path: ((who: string, t: number, s: Set) -> Vector3)?, -- "caster" or "victim": drawn away from where the rules hold them; replaces rise and lift
	stop: ((s: Set) -> ())?,
	beat: ((s: Set, n: number, of: number) -> ())?, -- each blow the server deals
}
local scenes: { [string]: Scene } = {}
function Cine.add(id: string, s: Scene) scenes[id] = s end
function Cine.has(id: string): boolean return scenes[id] ~= nil end

local now: { victim: number, from: number, set: Set, scene: Scene, finish: () -> () }? = nil
function Cine.active(): boolean return now ~= nil end
function Cine.holds(id: number): boolean return now ~= nil and (now.victim == id or now.from == id) end

local function curve(keys: { { number } }, t: number): number
	for i = 2, #keys do
		if t < keys[i][1] then
			local a, b = keys[i - 1], keys[i]
			local k = (t - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * k * k * (3 - 2 * k)
		end
	end
	return keys[#keys][2]
end

-- Two dark bands slide in and the fight HUD steps aside.
local bars: ScreenGui? = nil
local function band(on: boolean)
	local pg = Players.LocalPlayer:FindFirstChild("PlayerGui")
	if not pg then return end
	local hud = pg:FindFirstChild("FightHud") :: ScreenGui?
	if hud then hud.Enabled = not on end
	for _, name in { "TouchGui", "Coach" } do
		local g = pg:FindFirstChild(name) :: ScreenGui?
		if g then g.Enabled = not on end
	end
	if not bars then
		local g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder, g.ScreenInsets = "CineBars", true, false, 20, Enum.ScreenInsets.None
		for i = 0, 1 do
			local f = Instance.new("Frame")
			f.Name, f.BackgroundColor3, f.BorderSizePixel = tostring(i), Color3.new(), 0
			f.AnchorPoint, f.Position, f.Size = Vector2.new(0, i), UDim2.fromScale(0, i), UDim2.fromScale(1, 0)
			f.Parent = g
		end
		g.Parent = pg
		bars = g
	end
	for _, f in (bars :: ScreenGui):GetChildren() do
		if f.Name ~= "0" and f.Name ~= "1" then continue end
		TweenService:Create(f, TweenInfo.new(0.16, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, if on then 0.1 else 0) }):Play()
	end
end

-- The dark bands before the scene itself, while the power is gathered.
function Cine.open(time: number)
	if now then return end
	band(true)
	task.delay(time, function() if not now then band(false) end end)
end
-- One white picture on the greatest blow of a scene; never more than one a second.
local whitened = 0
function Cine.white()
	if not bars or os.clock() - whitened < 1 then return end
	whitened = os.clock()
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3, f.Size, f.BackgroundTransparency, f.ZIndex = 0, Color3.new(1, 1, 1), UDim2.fromScale(1, 1), if Quality.calm then 0.6 else 0.08, 5
	f.Parent = bars
	-- Two drawn frames, however long they take, and gone.
	local seen, con = 0, nil :: RBXScriptConnection?
	con = RunService.PreRender:Connect(function()
		seen += 1
		if seen > 2 then
			if con then con:Disconnect() end
			f:Destroy()
		end
	end)
end

function Cine.play(id: string, fighters: { any }, victimId: number, fromId: number, element: string, time: number, beats: { number }, floorY: number, origin: Vector3): boolean
	local scene = scenes[id] or scenes.Any
	local caster, victim = fighters[fromId].model :: Model, fighters[victimId].model :: Model
	local ra, rb = caster and caster:FindFirstChild("HumanoidRootPart") :: BasePart?, victim and victim:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not scene or not ra or not rb then return false end
	if now then now.finish() end
	Tempo.reset()
	Tempo.sweep()

	local flat = (rb.Position - ra.Position) * Vector3.new(1, 0, 1)
	local dir = if flat.Magnitude > 0.5 then flat.Unit else ra.CFrame.LookVector
	-- The ground each of them really stands over: a story map's floor may be far above the arena's.
	local rules = RaycastParams.new()
	local bodies = {}
	for _, f in fighters do if f.model then table.insert(bodies, f.model) end end
	rules.FilterDescendantsInstances, rules.RespectCanCollide = bodies, true
	local function ground(root: BasePart): Vector3
		local hit = workspace:Raycast(root.Position, Vector3.new(0, -90, 0), rules)
		local y = if hit and math.abs(hit.Position.Y - floorY) > 1 then hit.Position.Y + 0.15 else floorY
		return Vector3.new(root.Position.X, y, root.Position.Z)
	end
	local a, b = ground(ra), ground(rb)
	local side = dir:Cross(Vector3.yAxis)
	-- Film from the side with more arena in it.
	if ((a + b) / 2 + side * 20 - origin).Magnitude > ((a + b) / 2 - side * 20 - origin).Magnitude then side = -side end
	local function chest(m: Model, root: BasePart): () -> Vector3
		local torso = m:FindFirstChild("UpperTorso") :: BasePart?
		return function() return (torso or root).Position end
	end
	local set: Set = { a = a, b = b, dir = dir, side = side, gap = flat.Magnitude, el = element, caster = caster, victim = victim, from = chest(caster, ra), to = chest(victim, rb), bag = {} }

	-- Scene time for a real time: straight lines between matching beats.
	local real, film = { 0 }, { 0 }
	if #beats == #scene.beats then
		for i, x in beats do table.insert(real, x); table.insert(film, scene.beats[i]) end
	elseif #beats > 0 then
		table.insert(real, beats[#beats]); table.insert(film, scene.beats[#scene.beats])
	end
	table.insert(real, math.max(time, real[#real] + 0.1)); table.insert(film, scene.length)
	local function clock(t: number): number
		for i = 2, #real do
			if t <= real[i] then return film[i - 1] + (film[i] - film[i - 1]) * (t - real[i - 1]) / math.max(1e-3, real[i] - real[i - 1]) end
		end
		return scene.length
	end

	local s, over = 0, false
	local function drawn(who: string): Vector3
		if scene.path then return scene.path(who, s, set) end
		return Vector3.new(0, curve(if who == "caster" then scene.rise else scene.lift, s), 0)
	end
	-- Each fighter gets a small clean light from the camera's side, so faces and clothes
	-- keep their own colours whatever the sky and the effects are doing.
	local keys: { Part } = {}
	for i = 1, 2 do
		local host = Grand.holder(CFrame.new(a))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = Color3.fromRGB(255, 246, 236), 12, 0.32, false, host
		keys[i] = host
	end
	Scene.lamps(Grand.INK[element][3], 0.3)
	Fx.rim(true)
	local function finish()
		if over then return end
		over = true
		if now and now.finish == finish then now = nil end
		-- The last picture stays a moment longer, then the camera comes home.
		Director.yield()
		Tempo.after(0.3, function() if not now then Director.stop() end end)
		local ha, hb = drawn("caster"), drawn("victim")
		Tempo.run(0.28, function(k)
			if now then return end
			local left = (1 - k) * (1 - k)
			Anim.offset(caster, ha * left)
			Anim.offset(victim, hb * left)
		end)
		if scene.stop then pcall(scene.stop, set) end
		for _, l in keys do l:Destroy() end
		Scene.lamps(nil, 0.7)
		Fx.rim(false)
		band(false)
	end
	now = { victim = victimId, from = fromId, set = set, scene = scene, finish = finish }
	band(true)
	Sky.mood(element, 0.35, time - 0.4, 0.9)
	Aura.surge(caster, time)
	-- Reduced camera motion: one still picture from the side, wide enough for the whole scene.
	local high = 0
	for _, list in { scene.rise, scene.lift } do for _, x in list do high = math.max(high, x[2]) end end
	local far = math.max(19 + set.gap * 0.4, (high + 10) * 1.05, (scene :: any).stand or 0)
	-- Big shapes need air above them too.
	high = math.max(high, far * 0.8 - 10)
	local still = Quality.calm
	Director.play(function()
		if still then
			local mid = (a + b) / 2
			return mid + side * far - dir * far * 0.25 + Vector3.new(0, 3 + high * 0.3, 0), mid + Vector3.new(0, 2 + high * 0.5, 0)
		end
		local shot, till = scene.shots[1], scene.length
		for i, x in scene.shots do
			if s >= x.t then shot = x; till = if scene.shots[i + 1] then scene.shots[i + 1].t else scene.length end
		end
		return shot.cam(math.clamp((s - shot.t) / (till - shot.t), 0, 1), set)
	end, 99, 10, 0.01, if still then 0.01 else 0.3, true)

	local queue: { { at: number, fn: () -> () } } = {}
	for _, x in scene.acts do table.insert(queue, { at = x[1], fn = function() x[2](set) end }) end
	for who, list in { [caster] = scene.caster, [victim] = scene.victim } do
		for _, x in list do table.insert(queue, { at = x[1], fn = function() if x.act then Anim.act(who, x.act, x[2], if who == caster then set.to() else set.from()) else Anim.play(who, x[2], x[3], x[4], x[5], x[6]) end end }) end
	end
	table.sort(queue, function(x, y) return x.at < y.at end)
	local t, at = 0, 1
	Tempo.run(time, function(_, dt)
		if over then return end
		t += dt
		s = clock(t)
		while queue[at] and queue[at].at <= s do
			local good, err = pcall(queue[at].fn)
			if not good then warn("scene", id, err) end
			at += 1
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		for i, at in { set.from(), set.to() } do
			local to = eye - at
			keys[i].CFrame = CFrame.new(at + (if to.Magnitude > 0.1 then to.Unit * 4.5 else Vector3.zero) + Vector3.new(0, 2.5, 0))
		end
		Anim.offset(caster, drawn("caster"))
		Anim.offset(victim, drawn("victim"))
	end, finish)
	return true
end
-- The server says it is over (or cut short).
function Cine.finish() if now then now.finish() end end
function Cine.beat(n: number, of: number) if now and now.scene.beat then now.scene.beat(now.set, n, of) end end
return Cine
