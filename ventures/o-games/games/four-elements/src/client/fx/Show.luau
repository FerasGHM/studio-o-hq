--!strict
-- Turns fight events (api/Events.FIGHT) into animation, effects, sound and camera shots.
-- Owner: animation and feel (stream 8). common/FightClient calls it; it never talks to the server.
--   Show.open(info)   a fight starts: dresses every fighter
--   Show.event(e)     plays one event now, or after the current hold
--   Show.hold(s)      the one place for hit stop: later events wait this many seconds. An event's own
--                     effects are never cut; velocities are not events here, so bodies obey the rules
--   Show.stop(id)     the server refused a move that was shown early
--   Show.join(id), Show.leave(id)   one fighter comes or goes during a fight
--   Show.close()
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Moves = require(ReplicatedStorage.Shared.rules.Moves)
local Acts = require(script.Parent.Acts)
local Anim = require(script.Parent.Anim)
local Aura = require(script.Parent.Aura)
local Cine = require(script.Parent.Cine)
local Director = require(script.Parent.Director)
local Epic = require(script.Parent.Epic)
local Face = require(script.Parent.Face)
local Forms = require(script.Parent.Forms)
local Fx = require(script.Parent.Fx)
local Grand = require(script.Parent.Grand)
local Ground = require(script.Parent.Ground)
local MoveFx = require(script.Parent.MoveFx)
local Palette = require(script.Parent.Palette)
local Sfx = require(script.Parent.Sfx)
local Sky = require(script.Parent.Sky)
local Tempo = require(script.Parent.Tempo)
require(script.Parent.Looks)
require(script.Parent.Scenes)
require(script.Parent.ScenesMore)
-- Each element's own ultimates.
require(script.Parent.scenes.Fire)
require(script.Parent.scenes.Water)
require(script.Parent.scenes.Earth)
require(script.Parent.scenes.Air)
local Hud = require(script.Parent.Parent.common.Hud)
local Ui = require(script.Parent.Parent.common.Ui)

local Show = {}
-- Plays the last knock-out in a look of its own (client/looks): the event, both bodies, the floor's height.
-- True = it did, and the usual win pose, slow motion and camera stay out of its way.
Show.finisher = nil :: ((any, Model, Model, number) -> boolean)?
Show.dashed = nil :: ((Model) -> ())? -- a dash was drawn: the trail a fighter wears shows behind it
local match: any = nil -- { you, fighters by id, origin }

local function rootOf(id: number): BasePart?
	local f = match and match.fighters[id]
	return if f and f.model and f.model.Parent then f.model:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end
-- The story has ledges: there info.floor(x, z, y) gives the ground under a place.
local function levelAt(at: Vector3): number
	local p = at - match.origin
	return match.origin.Y + (if match.floor then match.floor(p.X, p.Z, p.Y) else 0)
end
local function floorAt(at: Vector3): Vector3 return Vector3.new(at.X, levelAt(at) + 0.15, at.Z) end
-- Whether an event is yours to feel: always in a duel; among more fighters only when you did it or it
-- was done to you. Camera shots, shaking and hit stop belong to these events only.
function Show.mine(e: any): boolean
	return not match.many or e.id == match.you or e.from == match.you
end
-- The answer for the event being played. An effect that comes later must keep its own copy, as `own` does in the move handler.
local yours = true
local function kick(n: number) if yours then Fx.kick(n) end end
local function punch(n: number) if yours then Fx.punch(n) end end
local shot: any = {} -- the Director's shots, for your own events only
for _, name in { "launch", "contact", "wide", "orbit", "whip", "finish" } do
	shot[name] = function(...) if yours then (Director :: any)[name](...) end end
end
local owners: { [number]: number } = {} -- who fired each projectile
local UPWARD = Grand.UPWARD

local acting: { [number]: any } = {} -- the move each fighter is in the middle of
---------------------------------------------------------------- Being hit
local WHITE = Color3.new(1, 1, 1)
local used: { [number]: { [string]: number } } = {} -- skills that already hit this fighter in the running combo
local rose: { [number]: boolean } = {} -- whose move began in the air
local burns: { [number]: { hp: number, lost: number, next: number } } = {}
local look = RaycastParams.new()
look.FilterType, look.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
-- From the one who struck towards the one who was hit, level.
local function awayFrom(id: number, from: number): Vector3
	local a, b = rootOf(id), rootOf(from)
	local to = if a and b then (a.Position - b.Position) * Vector3.new(1, 0, 1) else Vector3.zero
	return if to.Magnitude > 0.1 then to.Unit elseif b then b.CFrame.LookVector else Vector3.zAxis
end
-- Another machine moves this body, so its push would show late: draw it at once (fx/Lead).
-- How far ahead of a fighter their move comes down: on the nearest living enemy in front if that one
-- stands closer than the move's usual spot (rules/Moves.ahead), so the picture lands where the hit does.
local gone: { [number]: boolean } = {}
local function aheadOf(id: number, move: string, root: BasePart, dir: Vector3): number?
	local def, me = Moves.ById[move], match.fighters[id]
	if not def or not def.shape or not me then return nil end
	local foes = {}
	for i, f in match.fighters do
		local r = rootOf(i)
		if i ~= id and f.team ~= me.team and not gone[i] and r then table.insert(foes, { x = r.Position.X, z = r.Position.Z }) end
	end
	local good, far = pcall(Moves.ahead, def, root.Position.X, root.Position.Z, dir.X, dir.Z, foes)
	return if good and far then far else def.shape.range
end
local function foesOf(id: number): { Model }
	local me, list = match.fighters[id], {}
	for i, f in match.fighters do if i ~= id and f.model and me and f.team ~= me.team and not gone[i] then table.insert(list, f.model) end end
	return list
end
local walled: { [number]: number } = {} -- when each fighter's last wall began to rise
local function push(id: number, from: number, speed: number, lift: number)
	local f, root = match.fighters[id], rootOf(id)
	if id == match.you or not root then return end
	local dir = awayFrom(id, from) * (if speed < 0 then -1 else 1)
	local all = {}
	for _, x in match.fighters do if x.model then table.insert(all, x.model) end end
	look.FilterDescendantsInstances = all
	local wall = workspace:Raycast(root.Position, dir * 27, look)
	local room = if wall then math.max(0, wall.Distance - 1.5) else 27
	local source = rootOf(from)
	if speed < 0 and source then room = math.min(room, math.max(0, ((source.Position - root.Position) * Vector3.new(1, 0, 1)).Magnitude - 4)) end
	Anim.push(f.model, dir * math.abs(speed) + Vector3.new(0, lift, 0), math.max(0, root.Position.Y - levelAt(root.Position) - 3.1), room)
end
-- The push of a landed blow. The same skill twice in one combo does not push again (rules/Fight.land).
local function shove(e: any)
	if e.stun <= 0 then return end -- a solid enemy never moves
	local def = Moves.ById[e.move]
	if e.combo <= 1 or not used[e.id] then used[e.id] = {} end
	local speed = 0
	if def then
		local last = used[e.id][e.move]
		if last and os.clock() - last > 1.5 then return end
		used[e.id][e.move] = last or os.clock()
		speed = Moves.resolve(def, rose[e.from] == true).push
	else
		for _, chain in Moves.Strikes do for _, m in chain do if m.id == e.move then speed = Moves.resolve(m, rose[e.from] == true).push end end end
	end
	push(e.id, e.from, speed, e.lift)
end
-- Standing in fire costs health without a blow: it licks at the legs and stings twice a second.
local function burn(id: number, x: any)
	local b = burns[id]
	if not x.burn or x.state == "dead" then burns[id] = nil; return end
	if not b then b = { hp = x.hp, lost = 0, next = 0 }; burns[id] = b end
	b.lost += math.clamp(b.hp - x.hp, 0, 3)
	b.hp = x.hp
	local f, root = match.fighters[id], rootOf(id)
	if not root or os.clock() < b.next then return end
	b.next = os.clock() + 0.5
	local foot = floorAt(root.Position)
	Grand.body(CFrame.new(foot + Vector3.new(0, 0.6, 0)) * UPWARD, "Fire", 5, 1.3, 9, 30, 0.4, 6)
	Grand.sparks(CFrame.new(foot + Vector3.new(0, 1, 0)) * UPWARD, "Fire", 5, 16, 40)
	Anim.recoil(f.model, 0.7)
	Fx.flash(f.model, Ui.TINT.Fire, 0.25, 2.4)
	if b.lost >= 1 then
		Fx.number(root.Position, tostring(math.floor(b.lost)), Ui.TINT.Fire, false)
		b.lost -= math.floor(b.lost)
	end
end

local handlers: { [string]: (any) -> () } = {
	move = function(e)
		-- Every move names its element, so the aura can never lag a swap.
		local mover = match.fighters[e.id]
		if mover then Aura.element(mover.model, e.element); Anim.element(mover.model, e.element) end
		local f, root = match.fighters[e.id], rootOf(e.id)
		rose[e.id] = e.air
		if not root then return end
		Anim.move(f.model, e.move, e.air, e.startup, e.active, e.recovery)
		Fx.trails(f.model, e.element, e.startup + e.active + 0.08)
		local def = Moves.ById[e.move]
		local ultimate = def ~= nil and def.ultimate == true
		local strike = def == nil
		local finisher = strike and string.sub(e.move, -1) == "4"
		if ultimate then
			Sfx.play(e.element .. "Gather", root.Position)
			if yours then Sfx.duck(e.startup + e.active + 0.6) end
		else
			Sfx.play(if strike and not finisher then "swing" else "heavy", root.Position, if e.element == "Earth" then 0.82 elseif e.element == "Air" then 1.2 else 1)
			if strike then Sfx.play(e.element .. "Swing", root.Position) end
		end
		if Moves.ById[e.move] and e.id == match.you then Hud.moveName(e.name) end
		if ultimate then
			Fx.flash(f.model, Ui.TINT[e.element], e.startup)
			Tempo.blow(function() Epic.gather(root, e.element, e.startup, true) end)
			Aura.surge(f.model, e.startup + 0.8)
			if yours then Sky.mood(e.element, 0.4, e.startup + 0.5, 0.8) end
			shot.orbit(e.id == match.you, e.startup)
		elseif not strike then
			Tempo.blow(function() Epic.gather(root, e.element, e.startup, false) end)
			Aura.surge(f.model, e.startup + e.active)
		end
		-- The effect lands with the blow, unless the move was interrupted first.
		local token = {}
		acting[e.id] = token
		local own = yours
		local function land()
			yours = own
			if acting[e.id] ~= token or not root.Parent then return end
			local flat = root.CFrame.LookVector * Vector3.new(1, 0, 1)
			local cf = CFrame.lookAt(root.Position, root.Position + (if flat.Magnitude > 0.1 then flat else Vector3.xAxis))
			Tempo.blow(function()
			local drawn = Epic.contact(e.move, e.air, { cf = cf, foot = cf - Vector3.new(0, root.Position.Y - floorAt(root.Position).Y, 0), model = f.model, root = root, element = e.element, ahead = aheadOf(e.id, e.move, root, cf.LookVector), foes = foesOf(e.id) })
			if not drawn then MoveFx.contact(e.move, e.air, root) end
			Grand.motes(cf * CFrame.new(0, 0.5, -3), e.element, if ultimate then 30 elseif strike then 5 else 14, 20, 60, 1.1)
			end)
			if def and not ultimate and def.react and def.react.radius >= 10 then shot.wide(0.34) end
			if ultimate then Sfx.play(e.element .. "Ult", root.Position) elseif not strike then Sfx.play(e.move, root.Position) end
		end
		task.delay(e.startup, function() Palette.with(f.model, e.element, land) end)
	end,
	reaction = function(e)
		local at = match.origin + Vector3.new(e.x, 0.6, e.z)
		MoveFx.wave(CFrame.new(at), e.element, 0.5, e.radius * 0.8, 0.7, 0.3)
		if e.counts.Douse or e.counts.Steam then Sfx.play("steam", at) end
		if e.radius >= 14 then kick(1) end
	end,
	hit = function(e)
		local f, from = match.fighters[e.id], match.fighters[e.from]
		local root = rootOf(e.id)
		if not root then return end
		acting[e.id] = nil
		local stop = if e.heavy then 0.13 else 0.06
		Anim.by = from and from.model
		if e.id == match.you and e.from ~= match.you then Director.struck(0.5) end -- your own view for what follows
		local before = Anim.doing(f.model)
		-- A knockdown stays airborne until the "down" event lays the body on the floor.
		if e.down then
			Anim.play(f.model, "fly", 0.06, 0.4, 0.4, true)
		elseif e.lift > 24 then
			Anim.play(f.model, "launch", 0.07, 0.35, math.max(0.3, e.stun))
		else
			Anim.play(f.model, if e.heavy then "gut" elseif e.combo % 2 == 1 then "hurtR" else "hurtL", 0.05, 0.1, math.max(0.25, e.stun - 0.15))
		end
		Anim.freeze(f.model, stop, if e.heavy then 0.35 else 0.18, 0.045)
		Anim.freeze(from.model, stop)
		Fx.flash(f.model, WHITE, 0.16, if e.heavy then 5 else 3.5)
		shove(e)
		-- Hit again in the same pose (launched while launched, thrown while flying): the pose alone would
		-- show nothing new, so the body is knocked visibly harder and rocked.
		local again = before ~= nil and before == Anim.doing(f.model)
		if again then Anim.recoil(f.model, 1) end
		Anim.jolt(f.model, awayFrom(e.id, e.from) * (if again then 1.7 elseif e.heavy then 0.9 else 0.6) + (if again then Vector3.new(0, 0.8, 0) else Vector3.zero))
		local source = rootOf(e.from)
		local away = if source then (root.Position - source.Position) * Vector3.new(1, 0, 1) else Vector3.zero
		Epic.impact(root.Position + Vector3.new(0, 0.6, 0) - (if away.Magnitude > 0.1 then away.Unit else Vector3.zero), away + Vector3.new(0, e.lift * 0.06, 0), e.element, e.heavy)
		Fx.number(root.Position, tostring(math.max(1, math.floor(e.damage + 0.5))), if e.id == match.you then Color3.fromRGB(255, 120, 110) else Ui.PAPER, e.heavy)
		-- Combos climb in pitch, so a long string can be heard building.
		Sfx.play(if e.heavy then "slam" else "punch", root.Position, math.min(1.3, 0.92 + e.combo * 0.03))
		-- The element that hit: a crackle, a splash, a crack or a slice.
		if not Moves.ById[e.move] then Sfx.play(e.element .. (if string.sub(e.move, -1) == "4" then "Heavy" else "Swing"), root.Position, 0.9) end
		if e.launch then
			Aura.ghosts(f.model, 5)
			if e.from == match.you then Hud.follow(0.9) end
		end
		if Show.mine(e) then
			if e.launch then shot.launch(e.from == match.you) elseif e.slam or (e.heavy and not e.air) then shot.contact() end
			kick(if e.heavy then 0.7 else 0.25)
			punch(if e.heavy then 5 else 1.5)
		end
	end,
	perfect = function(e)
		local root = rootOf(e.id)
		if not root then return end
		Anim.play(match.fighters[e.id].model, "parry", 0.04, 0.1, 0.25)
		-- The one whose blow was turned is thrown off it: the rules stun them, so the swing must not finish.
		local a, from = match.fighters[e.from], rootOf(e.from)
		if a and from and e.from ~= e.id then
			acting[e.from] = nil
			Anim.by = a.model -- nobody's act shapes this one
			Anim.play(a.model, "gut", 0.04, 0.14, 0.55)
			Anim.by = nil
			Anim.recoil(a.model, 1)
			Anim.jolt(a.model, awayFrom(e.from, e.id) * 0.9)
			Fx.flash(a.model, Ui.PAPER, 0.25)
		end
		MoveFx.wave(root.CFrame * CFrame.new(0, 0.5, -1.5) * CFrame.Angles(math.pi / 2, 0, 0), "Air", 1, 6, 1, 0.3)
		Sfx.play("parry", root.Position)
		punch(6)
		if e.id == match.you then Hud.moveName("PERFECT GUARD", Ui.GOLD) end
	end,
	blocked = function(e)
		local root = rootOf(e.id)
		if root then MoveFx.sparks(root.CFrame * CFrame.new(0, 0.6, -1.6) * CFrame.Angles(0, math.pi, 0), "Air", 10, 40, 50); Sfx.play("block", root.Position) end
		if not root then return end
		-- Holding a guard still costs a little health: the arms give and the body rocks back.
		local f, s = match.fighters[e.id], match.states and match.states[e.id]
		Anim.recoil(f.model, 1)
		Anim.jolt(f.model, awayFrom(e.id, e.from) * 0.5)
		Fx.flash(f.model, WHITE, 0.12, 2)
		if s and s.state == "guard" then push(e.id, e.from, 16, 0) end
	end,
	guardbreak = function(e)
		local root = rootOf(e.id)
		if root then Anim.play(match.fighters[e.id].model, "broken", 0.08, 0.5, 0.5); acting[e.id] = nil; MoveFx.impact(root.Position, root.CFrame.LookVector, "Air", true); kick(0.8); Sfx.play("shatter", root.Position) end
	end,
	chase = function(e)
		local f, root, prey = match.fighters[e.id], rootOf(e.id), rootOf(e.target)
		acting[e.id] = nil
		if not root then return end
		Anim.play(f.model, "chase", 0.05, e.time, 0.2)
		Aura.ghosts(f.model, 6)
		Aura.surge(f.model, 0.6)
		Aura.jump(f.model)
		Fx.trails(f.model, e.element, e.time + 0.2)
		local foot = floorAt(root.Position)
		Grand.blast(foot + Vector3.new(0, 1, 0), e.element, 4.5, foot.Y)
		if prey then Epic.pierce(CFrame.lookAt(root.Position, prey.Position), e.element, 4, 3, 10) end
		Sfx.play("dash", root.Position, 0.8)
		Sfx.play(e.element .. "Heavy", root.Position, 1.2)
		shot.launch(e.id == match.you)
	end,
	slam = function(e)
		local at = floorAt(match.origin + Vector3.new(e.x, 0, e.z))
		-- A victim whose own act carries it to the floor has its own landing; the shared one stays out of it.
		local victim = match.fighters[e.id] and match.fighters[e.id].model
		local act = victim and Anim.acting(victim)
		if act and Acts.All[act] and Acts.All[act].lies then return end
		Grand.blast(at + Vector3.new(0, 1.5, 0), e.element, 9, at.Y)
		Grand.pillar(at, e.element, 1.8, 20, 0.45)
		Epic.burn(at, e.element, 6, 1.6)
		Sfx.play("slam", at)
		Sfx.play("EarthHeavy", at, 0.85)
		kick(1.2)
		shot.wide(0.4)
	end,
	splat = function(e)
		local root = rootOf(e.id)
		if not root then return end
		local inward = (match.origin - root.Position) * Vector3.new(1, 0, 1)
		local cf = CFrame.lookAt(root.Position, root.Position + inward)
		for i = 0, 2 do Grand.shock(cf * CFrame.new(0, 0, i * 0.8), "Earth", 18 - i * 4, 0.35 + i * 0.05) end
		Grand.smoke(cf, 9, 3.4, 26, 60, 0.9, Color3.fromRGB(170, 150, 126))
		Grand.sparks(cf, "Earth", 22, 60, 60)
		Grand.debris(floorAt(root.Position), 10, 3, 22)
		Grand.cracks(floorAt(root.Position), "Earth", 8, 7, 1.6)
		Anim.play(match.fighters[e.id].model, "gut", 0.05, 0.2, 0.4)
		Anim.freeze(match.fighters[e.id].model, 0.12, 0.4, 0.02)
		Fx.number(root.Position, tostring(e.damage), Ui.PAPER, true)
		Sfx.play("wall", root.Position)
		Sfx.play("slam", root.Position, 0.8)
		kick(1.1)
		shot.contact()
	end,
	cine = function(e)
		acting[e.id], acting[e.from] = nil, nil
		if not yours then
			-- Two others are in their scene. You keep your own camera and see all of it from where you stand.
			local root = rootOf(e.id)
			Anim.settle(match.fighters[e.id].model)
			if root then Sfx.play(e.element .. "Ult", root.Position) end
			if Cine.play(e.move, match.fighters, e.id, e.from, e.element, e.time, e.beats, match.origin.Y + 0.15, match.origin, true) then return end
			Anim.play(match.fighters[e.id].model, "gut", 0.1, e.time, 0.3, true)
			Aura.surge(match.fighters[e.from].model, e.time)
			if root then Grand.blast(floorAt(root.Position) + Vector3.new(0, 1.5, 0), e.element, 7, floorAt(root.Position).Y) end
			return
		end
		Cine.play(e.move, match.fighters, e.id, e.from, e.element, e.time, e.beats, match.origin.Y + 0.15, match.origin)
		Hud.moveName(Moves.ById[e.move].name)
	end,
	beat = function(e)
		local root = rootOf(e.id)
		local shown = Cine.beat(e.id, e.n, e.of)
		if not root then return end
		if not shown and not yours then
			-- A blow without its scene (you came in the middle of it): every blow throws the body the other way.
			local m = match.fighters[e.id].model
			Anim.play(m, if e.n == e.of then "gut" elseif e.n % 2 == 1 then "hurtR" else "hurtL", 0.05, 0.14, 0.4, true)
			Anim.freeze(m, 0.1, 0.35, 0.045)
			Anim.jolt(m, awayFrom(e.id, e.from) * 1.1)
			Epic.impact(root.Position + Vector3.new(0, 0.6, 0), awayFrom(e.id, e.from), Moves.ById[e.move].element, false)
		end
		local torso = match.fighters[e.id].model:FindFirstChild("UpperTorso") or root
		Fx.number(torso.Position, tostring(math.max(1, math.floor(e.damage + 0.5))), if e.id == match.you then Color3.fromRGB(255, 120, 110) else Ui.PAPER, true)
		Fx.flash(match.fighters[e.id].model, WHITE, 0.16, if yours or shown then 1.4 else 4)
		Sfx.play("slam", torso.Position, 0.85 + e.n * 0.05)
	end,
	cineend = function(e)
		Cine.finish(e.id)
		-- Only the ultimate's own act may shape the fall, not that of someone else striking close by.
		Anim.by = match.fighters[e.from].model
		Anim.play(match.fighters[e.id].model, "fly", 0.05, 0.4, 0.4, true)
		Anim.by = nil
		local def = Moves.ById[e.move]
		if def then push(e.id, e.from, def.push, def.lift) end
		Anim.stop(match.fighters[e.from].model)
	end,
	swap = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		Anim.element(f.model, e.element)
		if e.cancel then Anim.stop(f.model); acting[e.id] = nil end
		if root then
			Fx.flash(f.model, Ui.TINT[e.element], if e.cancel then 0.35 else 0.2)
			Aura.ghost(f.model, e.element, if e.cancel then 0.4 else 0.28)
			Aura.element(f.model, e.element)
			Aura.surge(f.model, 0.5)
			Grand.shock(CFrame.new(floorAt(root.Position) + Vector3.new(0, 0.2, 0)) * UPWARD, e.element, if e.cancel then 22 else 14, 0.35)
			Grand.sparks(CFrame.new(root.Position) * UPWARD, e.element, 12, 34, 70)
			if e.id == match.you then shot.whip() end
			Sfx.play("swap", root.Position)
		end
		if e.id == match.you then Hud.set(e.set, e.element) end
	end,
	dash = function(e)
		local f = match.fighters[e.id]
		-- Another player's body sets off a trip later: hold the pose until it has gone, and draw it going now.
		local late = e.id ~= match.you
		Anim.play(f.model, "dash", 0.05, if late then 0.3 else 0.14, 0.14)
		Anim.dashed(f.model)
		Fx.trails(f.model, e.element, 0.22)
		Aura.ghosts(f.model, 5)
		if Show.dashed then Show.dashed(f.model) end
		if e.id == match.you then punch(-7) end
		acting[e.id] = nil
		local root = rootOf(e.id)
		if root then Sfx.play("dash", root.Position); 
			local back = CFrame.lookAt(root.Position - Vector3.new(0, 2.2, 0), root.Position - Vector3.new(e.x, 1.8, e.z))
			Grand.body(back, e.element, 9, 2, 34, 22, 0.35, 4)
			Grand.sparks(back, e.element, 8, 50, 24)
			Grand.shock(back * CFrame.new(0, 2, 0), e.element, 10, 0.25, 0.15)
		end
	end,
	escape = function(e)
		local root = rootOf(e.id)
		-- It breaks free and darts off: the dash pose, held while the body travels.
		Anim.settle(match.fighters[e.id].model)
		Anim.play(match.fighters[e.id].model, "dash", 0.03, 0.26, 0.14)
		Anim.dashed(match.fighters[e.id].model)
		Fx.trails(match.fighters[e.id].model, "Air", 0.22)
		if root then MoveFx.wave(CFrame.new(root.Position), "Air", 1, 9, 1, 0.35); Fx.flash(match.fighters[e.id].model, Ui.PAPER, 0.4); Sfx.play("AirHeavy", root.Position, 1.2) end
	end,
	down = function(e)
		local root = rootOf(e.id)
		Anim.play(match.fighters[e.id].model, "lie", 0.06, 0.6, 0.3, true)
		if root then MoveFx.land(floorAt(root.Position), true); kick(0.35); Sfx.play("fall", root.Position) end
	end,
	rise = function(e) Anim.play(match.fighters[e.id].model, "rise", 0.16, 0.06, 0.2) end,
	shot = function(e)
		owners[e.shot] = e.id
		local wind = match.wind
		Fx.shot(e.shot, match.origin + Vector3.new(e.x, e.y + 3, e.z), Vector3.new(e.dx, 0, e.dz), e.speed, e.element, if wind then Vector3.new(wind.x, 0, wind.z) else nil)
	end,
	shotback = function(e)
		owners[e.shot] = e.id
		Fx.turnShot(e.shot, Vector3.new(e.dx, 0, e.dz))
		local root = rootOf(e.id)
		if root then MoveFx.wave(root.CFrame * CFrame.new(0, 0.5, -2) * CFrame.Angles(math.pi / 2, 0, 0), "Air", 1, 8, 1, 0.3); Sfx.play("AirHeavy", root.Position, 1.3) end
	end,
	-- A defensive skill stopped something: a counter bursts, a shell pops, a gust turns it away.
	-- A blow reached someone who cannot be hurt just now (dashing, just escaped, getting up): it must not
	-- pass through as if nothing were there. A thin shell of light in their element and a dull ring.
	safe = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		if not f or not root then return end
		local el = Anim.elementOf(f.model)
		local from = rootOf(e.from)
		local toward = if from then (from.Position - root.Position) * Vector3.new(1, 0, 1) else Vector3.zero
		local face = if toward.Magnitude > 0.1 then CFrame.lookAt(root.Position, root.Position + toward) else root.CFrame
		MoveFx.wave(face * CFrame.new(0, 0.4, -1.6) * CFrame.Angles(math.pi / 2, 0, 0), el, 1.2, 4.5, 0.5, 0.28)
		Fx.flash(f.model, Ui.TINT[el] or Ui.PAPER, 0.22)
		Sfx.play("block", root.Position, 0.7)
	end,
	-- A blow or shot stopped by a raised wall that still stands: chips off the stone where it struck.
	wallhit = function(e)
		local foot = Ground.wallAt(e.cell)
		if not foot then return end
		local from = rootOf(e.from)
		local at = foot + Vector3.new(0, 3, 0)
		if from then
			local to = (from.Position - foot) * Vector3.new(1, 0, 1)
			if to.Magnitude > 0.1 then at += to.Unit * 2 end
		end
		local chip = Epic.Extra.wallChip
		if chip then
			local back = if from then (from.Position - foot) * Vector3.new(1, 0, 1) else Vector3.xAxis
			chip(Palette.of("Earth"), at, if back.Magnitude > 0.1 then back.Unit else Vector3.xAxis, foot.Y)
		else
			MoveFx.chips(at, Color3.fromRGB(120, 104, 88), 7, 16)
		end
		Sfx.play("block", at, 0.55)
	end,
	defend = function(e)
		local root = rootOf(e.id)
		if not root then return end
		-- An element's own answer: an act and a look called <Move>Answer.
		local own = e.move .. "Answer"
		if Acts.All[own] then
			local foe = rootOf(e.from)
			local dir = awayFrom(e.from, e.id)
			acting[e.id] = nil
			Anim.act(match.fighters[e.id].model, own, 0.02, if foe then foe.Position else nil)
			local cf = CFrame.lookAt(root.Position, root.Position + dir)
			Tempo.blow(function() Epic.contact(own, false, { cf = cf, foot = cf - Vector3.new(0, root.Position.Y - floorAt(root.Position).Y, 0), model = match.fighters[e.id].model, root = root, element = Moves.ById[e.move].element , foes = foesOf(e.id) }) end)
			Sfx.play("parry", root.Position)
			punch(5)
			return
		end
		local el = if e.kind == "counter" then "Fire" elseif e.kind == "shell" then "Water" else "Air"
		Anim.play(match.fighters[e.id].model, "parry", 0.04, 0.1, 0.25)
		MoveFx.wave(CFrame.new(root.Position), el, 1, 9, 1, 0.3)
		if e.kind == "counter" then Grand.blast(root.Position, el, 5, floorAt(root.Position).Y) end
		Sfx.play("parry", root.Position)
		punch(5)
	end,
	attune = function(e)
		local f = match.fighters[e.id]
		Anim.element(f.model, e.element)
		Aura.element(f.model, e.element)
		if e.id == match.you then Hud.element(e.element) end
	end,
	respawn = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		acting[e.id] = nil
		Anim.settle(f.model)
		Anim.stop(f.model)
		Aura.element(f.model, f.elements[1])
		if root then
			local at = floorAt(match.origin + Vector3.new(e.x, 0, e.z))
			Grand.pillar(at, f.elements[1], 1.6, 18, 0.5)
			Sfx.play(f.elements[1] .. "Heavy", at)
		end
	end,
	shotend = function(e)
		yours = Show.mine({ id = owners[e.shot] })
		owners[e.shot] = nil
		local at = match.origin + Vector3.new(e.x, 2.6, e.z)
		local el = Fx.endShot(e.shot)
		if not el then return end
		if Palette.hand then Palette.hand.element = el end
		if el == "Fire" then
			local foot = floorAt(at)
			Grand.blast(at, "Fire", 10, foot.Y)
			Grand.pillar(foot, "Fire", 2.6, 26, 0.6)
			Epic.burn(foot, "Fire", 8, 2)
			kick(0.7)
		end
		if el == "Water" then
			local foot = floorAt(at)
			Forms.ring(foot, "Water", 9, 2.4, 7, 0.9, 1.4)
			Grand.shock(CFrame.new(at), "Water", 20, 0.4)
			Grand.smoke(CFrame.new(foot) * CFrame.Angles(math.pi / 2, 0, 0), 8, 3, 18, 80, 1, Color3.fromRGB(206, 236, 250))
			kick(0.4)
		elseif el == "Earth" then
			Grand.blast(at, "Earth", 6, floorAt(at).Y)
			kick(0.5)
		end
		Sfx.play(if el == "Fire" then "FirebombEnd" elseif el == "Earth" then "StoneShotEnd" else el .. "Heavy", at)
		MoveFx.sparks(CFrame.new(at) * CFrame.Angles(math.pi / 2, 0, 0), el, 16, 60, 80)
		if el == "Earth" then MoveFx.chips(at, Color3.fromRGB(120, 104, 88), 8, 26) else MoveFx.jet(CFrame.new(at) * CFrame.Angles(math.pi / 2, 0, 0), el, 12, 2.6, 22, 120, 0.4) end
	end,
	-- A cell somebody stood in rises a moment after the others: small, and without the wall's sound again.
	wall = function(e)
		local f, root = match.fighters[e.id], rootOf(e.id)
		if not root then return end
		if os.clock() - (walled[e.id] or -9) > 1.2 then walled[e.id] = os.clock(); kick(0.4); Sfx.play("wall", root.Position); return end
		local late = Epic.Extra.wallLate
		if not late or not e.cells then return end
		-- The event can come some pictures before the floor update that raises the cell: wait for it.
		for _, cell in e.cells do
			local began = os.clock()
			local function try()
				local at = Ground.wallAt(cell)
				if at then late(Palette.of("Earth", f.model), floorAt(at))
				elseif os.clock() - began < 0.5 and match then task.delay(1 / 30, try) end
			end
			try()
		end
	end,
	ko = function(e)
		local f = match.fighters[e.id]
		Anim.play(f.model, "fly", 0.08, 0.3, 1, true)
		-- It lies down when it has come down, not in the air.
		local fell = os.clock()
		local function lie()
			local hum = f.model and f.model:FindFirstChildOfClass("Humanoid")
			if hum and hum.FloorMaterial == Enum.Material.Air and os.clock() - fell < 2.5 then task.delay(0.08, lie); return end
			if f.model and f.model.Parent then Anim.play(f.model, "lie", 0.06, 0.6, 0.3, true) end
		end
		task.delay(0.55, lie)
		-- Only the knockout that ends the round stops the world (the server marks it).
		if not e.last then
			kick(1)
			Sfx.play("ko", rootOf(e.id) and (rootOf(e.id) :: BasePart).Position, 1.1)
			return
		end
		yours = true
		local floor = rootOf(e.id) and levelAt((rootOf(e.id) :: BasePart).Position) or match.origin.Y
		if Show.finisher and Show.finisher(e, match.fighters[e.from].model, f.model, floor) then
			Hud.watching(true) -- nothing left to press
			Hud.banner("K.O.", Ui.GOLD, 2.4)
			Sfx.play("ko")
			Sfx.music(nil)
			return
		end
		Anim.play(match.fighters[e.from].model, "win", 0.5, 0.4, 1, true)
		kick(1.4)
		Tempo.slow(0.22, 0.9)
		shot.finish(e.from == match.you)
		Hud.banner("K.O.", Ui.GOLD, 2.4)
		Sfx.play("ko")
		Sfx.music(nil)
	end,
}

local waiting: { any } = {}
local held = 0 -- until when later events wait
local function play(e: any)
	local fn = handlers[e.type]
	if not fn then return end
	yours = Show.mine(e)
	-- Everything this event draws wears the theme of whoever did it.
	local by = match.fighters[e.from or owners[e.shot] or e.id]
	Palette.hand = if by and by.model then { model = by.model, element = e.element or Moves.ById[e.move or ""] and Moves.ById[e.move].element } else nil
	local good, err = pcall(fn, e)
	Palette.hand = nil
	if not good then warn("event", e.type, err) end
end
function Show.hold(seconds: number) held = math.max(held, os.clock() + seconds) end
function Show.event(e: any)
	if not match then return end
	if waiting[1] or os.clock() < held then table.insert(waiting, e) else play(e) end
end
RunService.PreRender:Connect(function()
	while match and waiting[1] and os.clock() >= held do play(table.remove(waiting, 1)) end
end)
function Show.stop(id: number)
	acting[id] = nil
	local f = match and match.fighters[id]
	if f and f.model then Anim.stop(f.model) end
end
-- Guard poses and ultimate glow, from each snapshot. `raised` = your own guard, before the server confirms it.
function Show.snapshot(s: any, raised: boolean)
	for i, x in s do
		gone[i] = x.state == "dead"
		local model = match and match.fighters[i] and match.fighters[i].model
		if model then
			burn(i, x)
			Aura.power(model, math.clamp(x.ult / 100, 0, 1))
			Anim.guard(model, x.state == "guard" or (i == match.you and raised))
		end
	end
end

-- Jumps and landings, read from the body itself because a jump never reaches the rules.
local function footfall(model: Model, you: boolean)
	local hum, root = model:WaitForChild("Humanoid") :: Humanoid, model:WaitForChild("HumanoidRootPart") :: BasePart
	if you then
		hum.Jumping:Connect(function(on) if on then Sfx.play("jump", root.Position) end end)
	end
	-- Roblox plays its own jump and landing on top; footsteps stay.
	for _, name in { "Jumping", "Landing" } do
		task.spawn(function()
			local s = root:WaitForChild(name, 5)
			if s and s:IsA("Sound") then s.Volume = 0 end
		end)
	end
	local up, fall = false, 0
	local con: RBXScriptConnection
	con = RunService.Heartbeat:Connect(function()
		if not match or not root:IsDescendantOf(workspace) then con:Disconnect(); return end
		local y = root.Position.Y - levelAt(root.Position)
		fall = math.min(fall, root.AssemblyLinearVelocity.Y)
		if y > 5 and not up then
			up, fall = true, 0
			if not Cine.active(model) and not Anim.acting(model) then Aura.jump(model) end -- not for a body that was launched
		elseif up and y < 3.6 then
			up = false
			local force = math.clamp((-fall - 40) / 70, 0, 1)
			Sfx.play("land", root.Position)
			if not Anim.acting(model) then Aura.land(model, force) end
			if force > 0.45 then Sfx.play("EarthSwing", root.Position, 0.9); if you or not match.many then Fx.kick(0.25 * force) end end
		end
	end)
end

function Show.open(info: any)
	match = info
	held = 0
	table.clear(waiting)
	table.clear(acting)
	table.clear(owners)
	table.clear(used)
	table.clear(rose)
	table.clear(burns)
	local n = 0
	for _ in info.fighters do n += 1 end
	match.many = n > 2 or info.mode == "brawl"
	for i in info.fighters do Show.join(i) end
end
-- One fighter comes into the running fight, or goes. FightClient has them in its list at both calls.
function Show.join(id: number)
	local f = match and match.fighters[id]
	if not f or not f.model then return end
	local e = f.elements[1]
	Anim.attach(f.model, e)
	Aura.attach(f.model, e)
	Face.attach(f.model)
	Grand.keep(f.model)
	footfall(f.model, id == match.you)
	Fx.outline(f.model, if id == match.you then Color3.new(1, 1, 1) elseif f.team == match.fighters[match.you].team then Color3.fromRGB(120, 200, 255) else Color3.fromRGB(255, 96, 80))
end
local function undress(model: Model)
	Anim.detach(model); Aura.detach(model); Face.detach(model); Grand.keep(model, false); Fx.unline(model)
end
function Show.leave(id: number)
	acting[id], used[id], rose[id], burns[id] = nil, nil, nil, nil
	local f = match and match.fighters[id]
	if not f or not f.model then return end
	Cine.finish(id)
	undress(f.model)
end
function Show.close()
	if not match then return end
	local over = match
	match = nil
	table.clear(waiting)
	table.clear(acting) -- what a move still had to show is dropped
	Cine.finish()
	Director.stop()
	Tempo.reset()
	Sky.clear()
	for _, f in over.fighters do
		if f.model then undress(f.model) end
	end
end
return Show
