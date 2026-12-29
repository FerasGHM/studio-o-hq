--!nocheck
-- Plays one move in the real Match place on the pretend Roblox (tests/match) and writes every body, effect
-- and camera of every frame as JSON, for film.cjs to draw. The whole client runs, so poses, throws, hit stop,
-- effects and camera are the game's own.
--   lune run tools/film/film.luau <move> <out.json> [who=me|foe|third] [gap=6] [air=0] [guard=0] [before=0.15] [time=2] [miss=0] [then=<move>,<seconds>]
--     move    a skill or ultimate id, or strikes such as "AirStrikes" (all four)
--     quality 1, 2 or 3: how much is drawn, as on slower devices (3)
--     calm    1 = with "reduced camera motion"
--     who     whose screen it is: the one who strikes (me) or the one who is struck (foe),
--             or somebody else's, 24 studs to the side (third): bots 2 and 3 of a 2v2 fight, bot 4 waits far off
--     air     studs both start above the floor; air=me only the attacker, air=foe only the victim
--     guard   1 = the victim blocks;  miss = 1: nobody is in reach
--     then    a second press, for a combo
--     foe     seconds after the press: the other one throws a strike then, on either screen (to see a defensive skill answer)
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local Room = require("../../tests/match/room")
local World = require("../../tests/match/roblox")
local Moves = require("../../src/shared/rules/Moves")
local Skills = require("../../src/shared/content/Skills")
local args = process.args
local move, out = args[1], args[2]
local o = { who = "me", gap = "6", air = "0", guard = "0", before = "0.15", time = "2", miss = "0", mode = "duel" }
for i = 3, #args do local k, v = string.match(args[i], "^(%w+)=(.+)$"); o[k] = v end
local mine, third = o.who == "me", o.who == "third"

---------------------------------------------------------------- Particles are thrown here, because the pretend Roblox draws nothing
local film = {}
local emitters, puffs = {}, {}
local make = World.new
function World.new(options)
	local w = make(options)
	local old = w.client.env.Instance.new
	w.client.env.Instance = { new = function(class, parent)
		local x = old(class, parent)
		if class == "ParticleEmitter" then
			emitters[x] = 0
			w.raw(x).own.Emit = function(_, n) film.throw(w, x, n) end
		end
		return x
	end }
	film.w = w
	-- The player's own client guesses its moves from its set: keep hold of that, to give it the filmed set too.
	local Guess = w.client.load("shared/rules/Guess")
	local guessed = Guess.new
	Guess.new = function(...) local g = guessed(...); if mine then film.guess = g end; return g end
	local Session = w.server.load("server/fight/Session")
	local new = Session.new
	Session.new = function(...) film.session = new(...); return film.session end
	return w
end
local rnd = math.random
function film.throw(w, e, n)
	local a = e.Parent
	if not a then return end
	local R = w.roblox
	local V3 = R.Vector3
	local cf = if a.ClassName == "Attachment" then a.WorldCFrame else a.CFrame
	local size = if a.ClassName == "Attachment" then nil else a.Size
	local dirs = { Front = V3.new(0, 0, -1), Back = V3.new(0, 0, 1), Top = V3.new(0, 1, 0), Bottom = V3.new(0, -1, 0), Left = V3.new(-1, 0, 0), Right = V3.new(1, 0, 0) }
	local way = dirs[e.EmissionDirection.Name]
	local ball = e.Shape.Name == "Sphere"
	for _ = 1, n do
		if #puffs > 2500 then return end
		local s = e.SpreadAngle
		local d = (R.CFrame.lookAt(V3.zero, way + V3.new(0, 1e-5, 0)) * R.CFrame.Angles(math.rad((rnd() * 2 - 1) * s.Y), math.rad((rnd() * 2 - 1) * s.X), 0)).LookVector
		local at = V3.zero
		if size then at = V3.new((rnd() - 0.5) * size.X, (rnd() - 0.5) * size.Y, (rnd() - 0.5) * size.Z) end
		local life, speed = e.Lifetime, e.Speed
		table.insert(puffs, {
			e = e, on = if e.LockedToPart then a else nil, at = cf * at, v = cf:VectorToWorldSpace(d) * (speed.Min + rnd() * (speed.Max - speed.Min)),
			t = 0, life = life.Min + rnd() * (life.Max - life.Min), q = math.rad(e.Rotation.Min + rnd() * (e.Rotation.Max - e.Rotation.Min)), w = math.rad(e.RotSpeed.Min + rnd() * (e.RotSpeed.Max - e.RotSpeed.Min)),
			drag = e.Drag, fall = e.Acceleration, id = film.kindOf(e),
		})
	end
end
-- What does not change over a particle's life is written once.
local kinds, kindIds = {}, setmetatable({}, { __mode = "k" })
local function seq(s) local l = {}; for _, k in s.Keypoints do table.insert(l, { math.round(k.Time * 1e3) / 1e3, math.round(k.Value * 1e3) / 1e3 }) end return l end
local function hues(s) local l = {}; for _, k in s.Keypoints do table.insert(l, { k.Time, math.round(k.Value.R * 255), math.round(k.Value.G * 255), math.round(k.Value.B * 255) }) end return l end
function film.kindOf(e)
	if kindIds[e] then return kindIds[e] end
	table.insert(kinds, { tex = tostring(e.Texture), size = seq(e.Size), clear = seq(e.Transparency), color = hues(e.Color), squash = seq(e.Squash), face = e.Orientation.Name, front = e.ZOffset, bright = e.Brightness, glow = e.LightEmission })
	kindIds[e] = #kinds
	return #kinds
end
local function age(w, dt)
	local rate = w.client.load("client/fx/Tempo").rate
	dt *= rate
	for e, owed in emitters do
		if w.raw(e).dead then emitters[e] = nil; continue end
		if e.Enabled and e.Rate > 0 and e:IsDescendantOf(w.workspace) then
			owed += e.Rate * dt
			local n = math.floor(owed)
			if n > 0 then film.throw(w, e, n) end
			emitters[e] = owed - n
		end
	end
	for i = #puffs, 1, -1 do
		local p = puffs[i]
		p.t += dt
		if p.t >= p.life or w.raw(p.e).dead then puffs[i] = puffs[#puffs]; puffs[#puffs] = nil; continue end
		p.v = p.v * 0.5 ^ (p.drag * dt) + p.fall * dt
		p.at += p.v * dt
		p.q += p.w * dt
	end
end

---------------------------------------------------------------- The match
local def = Moves.ById[move]
local element = if def then def.element else string.match(move, "^(%a+)Strike")
local w = Room.open({ mode = if third then "2v2" else "duel", arena = "PlazaRing", people = 1, sets = 1, seed = 3, still = { true }, screen = require("@lune/roblox").Vector2.new(1280, 720) })
if o.calm == "1" then w.client.load("client/fx/Quality").calm = true end
if o.quality then w.client.load("client/fx/Quality").level = tonumber(o.quality) end
w.run(20, function() return film.session and film.session.ready end)
local s = film.session
local striker, victim = if third then 2 elseif mine then 1 else 2, if third then 3 elseif mine then 2 else 1
local ask = {}
for id, foe in if third then { [2] = 3, [3] = 2, [4] = 3 } else { [2] = 1 } do
local brain = s.entries[id].brain
brain.foe = foe -- or its lunges run through the player instead of stopping in front
brain.input = function(_, fight, f)
	local you = fight.fighters[foe]
	local dx, dz = you.x - f.x, you.z - f.z
	local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
	local i = { moveX = 0, moveZ = 0, faceX = dx / d, faceZ = dz / d, guard = id == victim and o.guard == "1" }
	if id == striker or mine then
		for k, v in ask do i[k] = v end
		table.clear(ask)
	end
	return i
end
end
s.countdown = 0
local function arm(id, skills, ult)
	for _, f in { s.fight.fighters[id] } do
		f.sets = { { skills = skills, ult = ult, lead = Moves.ById[skills[1]].element } }
		f.set, f.element = 1, Moves.ById[skills[1]].element
	end
	if id == 1 and film.guess then film.guess.sets, film.guess.set, film.guess.element = s.fight.fighters[id].sets, 1, Moves.ById[skills[1]].element end
end
local second = if o["then"] then string.split(o["then"], ",") else nil
local basic = Skills.of("skill", element, "basic")
local list = { if def and not def.ultimate then move else basic[1], basic[2], if second and Moves.ById[second[1]] and not Moves.ById[second[1]].ultimate then second[1] else nil }
if list[1] == list[2] then list[2] = basic[1] end
arm(striker, list, if def and def.ultimate then move else Skills.of("ult", element, "basic")[1])
arm(victim, Skills.of("skill", if element == "Fire" then "Earth" else "Fire", "basic"), if element == "Fire" then "Upheaval" else "Inferno")
local Fx = { Anim = w.client.load("client/fx/Anim"), Aura = w.client.load("client/fx/Aura") }
for _, id in { striker, victim } do
	local f, m = s.fight.fighters[id], s.entries[id].model
	f.ult, f.energy = 100, 100
	Fx.Anim.element(m, f.element); Fx.Aura.element(m, f.element)
end
w.run(1.2)
w.floorY = film.session.origin.Y -- the pretend floor ray answers with the real floor from here on
local gap = tonumber(o.gap)
if o.miss == "1" then gap = 45 end
local function put(id, x, high)
	local at = s.origin + w.roblox.Vector3.new(x, 3.1 + high, 0)
	local root = s.entries[id].model.HumanoidRootPart
	root.CFrame = w.roblox.CFrame.lookAt(at, at + w.roblox.Vector3.new(if x < 0 then 1 else -1, 0, 0))
	root.AssemblyLinearVelocity = w.roblox.Vector3.new(0, if high > 0 then 22 else 0, 0)
	local e = s.entries[id]
	if e.x then e.x, e.z = x, 0 end
	e.put = s.fight.time
end
local Guard = w.server.load("server/common/Guard")
Guard.moved = function(_, x, z) return x, z end
Guard.gap = function() return 0 end
put(striker, -gap / 2, 0); put(victim, gap / 2, 0)
if third then
	local R, root = w.roblox, s.entries[1].model.HumanoidRootPart
	local at = s.origin + R.Vector3.new(0, 3.1, 24)
	root.CFrame = R.CFrame.lookAt(at, s.origin + R.Vector3.new(0, 3.1, 0))
	local e = s.entries[1]
	if e.x then e.x, e.z = 0, 24 end
	e.put = s.fight.time
	put(4, 60, 0)
end
if mine and o.guard == "1" then w.run(0.5) end
w.run(0.9)
for _, f in s.fight.fighters do f.ult, f.energy, f.guard = 100, 100, 100; table.clear(f.cds) end
if mine and o.guard == "1" then s.fight.fighters[2].guardT = 1 end
local high = tonumber(o.air) or 14
if o.air ~= "0" then
	put(striker, -gap / 2, if o.air == "foe" then 0 else high); put(victim, gap / 2, if o.air == "me" then 0 else high)
	w.run(0.06)
end
local function click() -- the player's own strike
	local uis, E = w.services.UserInputService, w.roblox.Enum
	uis.InputBegan:Fire({ UserInputType = E.UserInputType.MouseButton1, KeyCode = E.KeyCode.World0 }, false)
end
local function press(id)
	local d = Moves.ById[id]
	local what, value = "strike", true
	if d and d.ultimate then what = "ult" elseif d then what, value = "skill", table.find(s.fight.fighters[striker].sets[1].skills, id) end
	if mine then
		local uis, E = w.services.UserInputService, w.roblox.Enum
		if what == "strike" then click()
		else uis.InputBegan:Fire({ UserInputType = E.UserInputType.Keyboard, KeyCode = E.KeyCode[if what == "ult" then "G" else ({ "E", "R", "C" })[value]] }, false) end
	else ask[what] = value end
end

---------------------------------------------------------------- Every frame
local JOINTS = { "Root", "Waist", "Neck", "RightShoulder", "RightElbow", "RightWrist", "LeftShoulder", "LeftElbow", "LeftWrist", "RightHip", "RightKnee", "RightAnkle", "LeftHip", "LeftKnee", "LeftAnkle" }
local joints = {}
local function limbs(m)
	if joints[m] then return joints[m] end
	local l = {}
	for _, d in m:GetDescendants() do if d.ClassName == "Motor6D" and table.find(JOINTS, d.Name) then l[table.find(JOINTS, d.Name)] = d end end
	joints[m] = l
	return l
end
-- The pretend bodies do not follow their joints by themselves.
local function pose(m)
	local root = m:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local base = root.CFrame:Inverse()
	for _, j in limbs(m) do
		local part = j.Part1
		w.raw(part).offset = base * (j.Part0.CFrame * j.C0 * j.Transform * j.C1:Inverse())
	end
end
local function r3(x) return math.round(x * 1000) / 1000 end
local function nums(cf) local t = { cf:GetComponents() }; for i, x in t do t[i] = r3(x) end return t end
local frames, shapes = {}, { Ball = 1, Cylinder = 2 }
local rec, start = false, 0
local seen = {}
local Camera = w.workspace.CurrentCamera
local function shoot()
	local f = { t = r3(w.t - start), cam = nums(Camera.CFrame), fov = r3(Camera.FieldOfView), bodies = {}, parts = {}, beams = {}, puffs = {} }
	for _, id in { striker, victim } do
		local m, list = s.entries[id].model, {}
		-- A body left out of a shot is drawn far under the floor.
		local gone = m.UpperTorso.LocalTransparencyModifier >= 1
		for _, j in limbs(m) do table.insert(list, nums(if gone then j.Part1.CFrame - w.roblox.Vector3.new(0, 500, 0) else j.Part1.CFrame)) end
		table.insert(f.bodies, list)
	end
	for _, folder in w.workspace:GetChildren() do
		if folder.ClassName ~= "Folder" then continue end
		local n = folder.Name
		if n ~= "Epic" and n ~= "Grand" and n ~= "Fx" and n ~= "Scars" and n ~= "Forms" and n ~= "MoveFx" and n ~= "ReactiveGround" then continue end
		for _, d in if n == "ReactiveGround" then folder:GetChildren() else folder:GetDescendants() do
			local c = d.ClassName
			if n == "ReactiveGround" and not (c == "Part" and d.Material.Name == "Slate" and math.abs(d.Size.Z - 2.7) < 0.001) then continue end -- of the arena only the walls earth raises
			if c == "Part" or c == "WedgePart" or c == "CornerWedgePart" or c == "MeshPart" then
				local clear = 1 - (1 - d.Transparency) * (1 - (d.LocalTransparencyModifier or 0))
				if clear < 0.98 then
					local z, k = d.Size, d.Color
					table.insert(f.parts, { nums(d.CFrame), { r3(z.X), r3(z.Y), r3(z.Z) }, { math.round(k.R * 255), math.round(k.G * 255), math.round(k.B * 255) }, r3(clear), if c == "CornerWedgePart" then 4 elseif c == "WedgePart" then 3 else shapes[d.Shape.Name] or 0, if d.Material.Name == "Neon" then 1 else 0 })
				end
			elseif c == "Beam" and d.Enabled and d.Attachment0 and d.Attachment1 and math.max(d.Width0, d.Width1) > 0.01 then
				table.insert(f.beams, { a = nums(d.Attachment0.WorldCFrame), b = nums(d.Attachment1.WorldCFrame), c0 = r3(d.CurveSize0), c1 = r3(d.CurveSize1), w0 = r3(d.Width0), w1 = r3(d.Width1), n = d.Segments, color = hues(d.Color), clear = seq(d.Transparency), face = d.FaceCamera, tex = tostring(d.Texture), z = r3(d.ZOffset or 0) })
			end
		end
	end
	for _, p in puffs do
		local at = if p.on and p.on.Parent then (if p.on.ClassName == "Attachment" then p.on.WorldPosition else p.on.Position) else p.at
		table.insert(f.puffs, { p.id, r3(at.X), r3(at.Y), r3(at.Z), r3(p.t / p.life), r3(p.q), r3(p.v.X), r3(p.v.Y), r3(p.v.Z) })
	end
	local dim = Camera:FindFirstChild("Dim")
	f.dim = if dim then r3(dim.Brightness) else 0
	f.text = table.concat(seen, "  ")
	table.insert(frames, f)
end
w.each(function() if rec then shoot() end end)
w.services.RunService.PostSimulation:Connect(function(dt)
	for _, e in s.entries do if e.model then pose(e.model) end end
	age(w, dt)
end)
local Show = w.client.load("client/fx/Show")
local event = Show.event
Show.event = function(e)
	-- The client foretells its own move from the skills it was sent, which are not the ones put in place here.
	if e.type == "move" and mine and def and e.move ~= move and Moves.ById[e.move] and not (second and e.move == second[1]) then return end
	if e.type ~= "reaction" then table.insert(seen, e.type .. (if e.move then ":" .. tostring(e.move) else "")); if #seen > 6 then table.remove(seen, 1) end end return event(e)
end
local contact = if def then Moves.resolve(def, o.air ~= "0" and o.air ~= "foe").startup else Moves.Strikes[element][1].startup
start = w.t + tonumber(o.before) + contact -- time 0 is contact
rec = true
w.run(tonumber(o.before))
if string.find(move, "Strikes") then
	press(move)
	local last = w.t
	w.each(function() if w.t - last > 0.1 and w.t - start < 1.6 then last = w.t; press(move) end end)
else press(move) end
-- foe=<seconds after the key>: the other one throws a strike then (to see a defensive skill answer)
if o.foe then
	w.task.delay(tonumber(o.foe), function()
		if mine then ask.strike = true else click() end
	end)
end
if second then w.task.delay(tonumber(second[2]), function() press(second[1]) end) end
w.run(tonumber(o.time) + contact)
rec = false
w.run(10)
-- Nothing may stay behind.
local left = {}
for _, n in { "Epic", "Grand", "Fx", "Forms" } do local f = w.workspace:FindFirstChild(n); if f and #f:GetChildren() > 0 then table.insert(left, n .. " " .. #f:GetChildren()) end end
for _, e in w.errors do print("ERROR " .. string.sub(e, 1, 900)) end
for _, e in w.warnings do print("WARNING " .. string.sub(e, 1, 600)) end
local sizes = {}
for _, j in limbs(s.entries[1].model) do local z = j.Part1.Size; table.insert(sizes, { j.Name, z.X, z.Y, z.Z }) end
local most = { 0, 0, 0 }
for _, f in frames do most = { math.max(most[1], #f.parts), math.max(most[2], #f.beams), math.max(most[3], #f.puffs) } end
fs.writeFile(out, serde.encode("json", { move = move, sizes = sizes, kinds = kinds, floor = s.origin.Y, frames = frames, colors = { element, if element == "Fire" then "Earth" else "Fire" } }))
print(string.format("%s: %d frames; at most %d parts, %d beams, %d particles%s", move, #frames, most[1], most[2], most[3], if left[1] then "; STILL THERE AFTER 10 s: " .. table.concat(left, ", ") else ""))
process.exit(if w.errors[1] then 1 else 0)
