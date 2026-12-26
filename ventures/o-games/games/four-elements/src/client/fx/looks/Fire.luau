--!strict
-- Fire's effects: what each move of this element draws. Only the Fire stream edits this file.
-- Everything a move shows takes its colours, textures and sounds from Palette.of("Fire", model).
--   LOOK[id](c)                                  at contact, also when it hits nobody. c: Epic.Ctx
--   AIR[id] = "IdAir"                            the airborne version's name in LOOK
--   START[id](model, root, dir, time)            the wind-up, for the startup the rules give
--   LAND[id](by, at, dir, floor, victim, hold)   the blow landing on a body (needs an act with that id)
--   STOPPED[id](by, foe, at, dir, floor)         the blow met by a guard
-- An entry here replaces the older one of the same id in Epic.luau.
--
-- The shape language: fire is drawn as tongues with a clean edge (Fire.tongue), thrown the way
-- the blow goes and out through the back of whoever it hits; soft flame only fills them. What it
-- touched stays black, with embers in it.
local Fx = script.Parent.Parent
local Anim = require(Fx.Anim)
local Aura = require(Fx.Aura)
local Director = require(Fx.Director)
local Shake = require(Fx.Fx)
local Grand = require(Fx.Grand)
local Palette = require(Fx.Palette)
local Quality = require(Fx.Quality)
local Scars = require(Fx.Scars)
local Sfx = require(Fx.Sfx)
local Sky = require(Fx.Sky)
local Tempo = require(Fx.Tempo)
local Wind = require(Fx.Wind)
local Players = game:GetService("Players")
type Look = Palette.Look
local V, rnd, UPWARD = Vector3.new, math.random, Grand.UPWARD
local FLAT = V(1, 0, 1)

local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function yours(m: Model?): boolean return m ~= nil and Players.LocalPlayer.Character == m end
local function facing(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + dir) end
local function level(at: Vector3, floor: number): Vector3 return V(at.X, floor, at.Z) end
local function limb(m: Model, name: string): Vector3
	local p = m:FindFirstChild(name) :: BasePart?
	return if p then p.Position else Anim.where(m)
end

---------------------------------------------------------------- The kit
local Fire = {}
-- One tongue of flame along the look of `cf`: broad at the root, waving, with a long point that
-- curls up. It shoots out, lets go of its root and burns off from the back. `curl`: how far the
-- tip rises. Drawn a little behind the bodies as the lens sees them, so they stay readable.
local PIECES = 3
function Fire.tongue(look: Look, cf: CFrame, long: number, wide: number, time: number, curl: number?, wait: number?)
	local eye = workspace.CurrentCamera.CFrame.Position
	local shy = cf.Position - eye
	if shy.Magnitude > 4 then cf += shy.Unit * 1.4 end
	local up = cf:VectorToObjectSpace(Vector3.yAxis) * (curl or long * 0.22)
	-- outer flame and white-hot heart: { width, colour at the root, colour at the tip, reach, pieces }.
	-- Four beams in all, three on slower devices: a whole move has to stay within 120.
	local layers = { { 1, look.ink[3], look.ink[4], 1, PIECES }, { 0.5, look.ink[1], look.ink[2], 0.6, 1 } }
	if not Quality.at(3) then table.remove(layers, 2) end
	Tempo.after(wait or 0, function()
		local host = Grand.holder(cf)
		local sets = {}
		for n, l in layers do
			local set = { spots = {}, beams = {}, wide = wide * l[1], reach = l[4], pieces = l[5] }
			for i = 1, l[5] + 1 do set.spots[i] = Grand.spot(host) end
			for i = 1, l[5] do
				local x = Instance.new("Beam")
				x.Attachment0, x.Attachment1 = set.spots[i], set.spots[i + 1]
				x.Color = ColorSequence.new(l[2]:Lerp(l[3], (i - 1) / l[5]), l[2]:Lerp(l[3], i / l[5]))
				x.Transparency = NumberSequence.new(if n == 1 then 0.06 else 0)
				x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments, x.ZOffset = 0.35, 0, true, 6, n * 0.12
				x.Parent = host
				set.beams[i] = x
			end
			table.insert(sets, set)
		end
		local way, side = rnd() * 6.3, if rnd() < 0.5 then -1 else 1
		local sway = math.min(wide * 0.55, long * 0.13)
		local function place(q: number, k: number): Vector3 -- along the tongue, 0 to 1; the wave runs out to the tip
			local w = math.sin(q * 5.2 - k * 5 + way) * sway * q
			return V(w * side, w * 0.6, -long * q) + up * q * q
		end
		-- how broad it is there: swells just after the root, then a long thin point
		local function fat(q: number): number return math.min(1, 0.5 + q * 2.6) * (1 - q) ^ 0.8 * 1.25 end
		Tempo.run(time, function(k)
			local head = out(math.min(1, k * 2.6)) * (1 + 0.14 * k)
			local tail = math.max(0, (k - 0.2) / 0.8) ^ 1.4
			local w = math.min(1, k * 9) * (1 - math.max(0, (k - 0.4) / 0.6) ^ 2 * 0.75)
			for _, s in sets do
				local tip = head * s.reach
				local root = math.min(tip - 0.03, tail * 1.1 * s.reach)
				local was: Vector3? = nil
				for i, spot in s.spots do
					local u = (i - 1) / s.pieces
					local q = root + (tip - root) * u
					local p = place(q, k)
					local t = place(q + 0.03, k) - place(q - 0.03, k)
					spot.CFrame = CFrame.lookAt(p, p + t) * CFrame.Angles(0, math.pi / 2, 0)
					if was then
						local x, c = s.beams[i - 1], (p - was).Magnitude / 3
						x.CurveSize0, x.CurveSize1 = c, c
						x.Width0, x.Width1 = s.wide * w * fat(u - 1 / s.pieces), s.wide * w * (if i > s.pieces then 0 else fat(u))
					end
					was = p
				end
			end
		end, function() host:Destroy() end)
	end)
end
-- Many tongues inside a cone round the look of `cf`. None comes between the lens and what is in the
-- middle of the cone: those are thrown out on the far side instead.
function Fire.fan(look: Look, cf: CFrame, n: number, spread: number, long: number, wide: number, time: number, curl: number?)
	local count = Quality.n(n)
	local eye = cf:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Unit
	for i = 1, count do
		local q, r = i * 2.4 + rnd(), math.sqrt((i - 0.4) / count) * math.rad(spread)
		-- where it leans, in the plane of the blow: right by -cos, up by sin
		if -math.cos(q) * eye.X + math.sin(q) * eye.Y > 0.1 then q += math.pi end
		Fire.tongue(look, cf * CFrame.Angles(math.sin(q) * r, math.cos(q) * r, 0) * CFrame.new(0, 0, -rnd() * long * 0.12), long * (0.65 + rnd() * 0.6), wide * (0.7 + rnd() * 0.6), time * (0.75 + rnd() * 0.5), curl, rnd() * 0.05)
	end
end
-- Tongues in a ring, leaning outward, on the far side of it as the lens sees it.
function Fire.crown(look: Look, at: Vector3, r: number, n: number, high: number, wide: number, time: number, lean: number?)
	local count = Quality.n(n)
	local eye = ((workspace.CurrentCamera.CFrame.Position - at) * FLAT).Unit
	for i = 1, count do
		local q = (i + rnd() * 0.5) / count * math.pi * 2
		local d = V(math.cos(q), 0, math.sin(q))
		if d:Dot(eye) > 0.1 then d = (d - eye * 2 * d:Dot(eye)).Unit end
		Fire.tongue(look, facing(at + d * r, (d * (lean or 0.7) + Vector3.yAxis).Unit), high * (0.65 + rnd() * 0.6), wide * (0.7 + rnd() * 0.6), time * (0.8 + rnd() * 0.4), 0.01, rnd() * 0.05)
	end
end
-- Ground burnt black, soft at its edge, with embers that go out in it. A few at a time.
local burnt: { { host: Part, gone: boolean } } = {}
function Fire.scorch(look: Look, at: Vector3, r: number, long: number?, dir: Vector3?)
	local _, _, y = Scars.ground(at)
	local go = if dir then dir else CFrame.Angles(0, rnd() * 6, 0).LookVector
	local half = (long or r * 2) / 2
	local host = Grand.holder(facing(V(at.X, y + 0.05, at.Z), go))
	local one = { host = host, gone = false }
	local strips = {}
	for i = 1, 2 do
		local a = Grand.spot(host, CFrame.fromMatrix(V((rnd() - 0.5) * r * 0.4, 0.015 * i, half), -Vector3.zAxis, Vector3.xAxis))
		local b = Grand.spot(host, CFrame.fromMatrix(V((rnd() - 0.5) * r * 0.4, 0.015 * i, -half), -Vector3.zAxis, Vector3.xAxis))
		local x = Instance.new("Beam")
		x.Attachment0, x.Attachment1, x.Width0, x.Width1, x.Segments = a, b, r * 2, r * 2, 1
		x.Texture, x.TextureMode, x.TextureLength, x.TextureSpeed = Grand.TEX.glow, Enum.TextureMode.Stretch, 1, 0
		x.Color, x.LightEmission, x.LightInfluence = ColorSequence.new(look.ink[5]:Lerp(Color3.new(), 0.45)), 0, 1
		x.Transparency = NumberSequence.new(0.1)
		x.Parent = host
		strips[i] = x
	end
	local embers = Grand.emitter(host, { tex = "dot", color = { look.ink[2], look.ink[3], look.ink[4] }, size = { 0.16, 0.12, 0 }, clear = { 0, 0, 1 }, life = { 0.7, 1.5 }, speed = { 1, 4 }, spread = 40, rate = Quality.n(6), fall = V(0, 3, 0), turn = 90, glow = 0.8 })
	embers.EmissionDirection = Enum.NormalId.Top
	host.Size = V(r, 0.05, half * 1.4)
	table.insert(burnt, one)
	local function heal()
		if one.gone then return end
		one.gone = true
		local i = table.find(burnt, one)
		if i then table.remove(burnt, i) end
		embers.Enabled = false
		Tempo.run(1.2, function(k) for _, x in strips do x.Transparency = NumberSequence.new(0.1 + 0.9 * k) end end, function() host:Destroy() end)
	end
	if #burnt > 9 then local first = burnt[1]; first.gone = true; table.remove(burnt, 1); first.host:Destroy() end
	Tempo.after(3.4, function() embers.Enabled = false end)
	Tempo.after(7.4, heal)
end
-- Flame streaming off a part of the body for `time` seconds, against the way it moves.
function Fire.stream(look: Look, m: Model, name: string, time: number, size: number, back: Vector3)
	local owed, long = 0, 0
	Tempo.run(time, function(_, dt)
		if not m.Parent then return end
		owed += dt; long += dt
		if owed > 0.04 then
			owed = 0
			local at = limb(m, name)
			Grand.body(facing(at, back), "Fire", 2, size, 16, 24, 0.34, 9)
		end
		if long > 0.09 then
			long = 0
			Fire.tongue(look, facing(limb(m, name), back), size * 3.4, size * 0.9, 0.3, size * 0.8)
		end
	end)
end
-- Everything a clean hit shares: the star for as long as it is held, then fire that comes out a
-- good way behind the body and is gone before the body gets there. At the bodies themselves there is
-- only the star, a ring and sparks: they are what one has to see.
local BEYOND = 2.6
function Fire.through(look: Look, at: Vector3, dir: Vector3, hold: number, big: number, n: number)
	Wind.star(look, at, 4.2 * big, hold)
	Sfx.play(look.sound.crack, at, 1.2 - 0.15 * big)
	local cf = facing(at + dir * BEYOND, dir)
	Tempo.after(hold * 0.6, function()
		Fire.fan(look, cf, n, 30, 5.2 * big, 1.6 * big, 0.26, big * 0.8)
		if big > 1.2 then Grand.body(cf, "Fire", 4 + 2 * big, 1.1 * big, 44, 20, 0.3) end
		Grand.sparks(cf, "Fire", 10 * big, 80, 26, 40, 0.5)
		Wind.arc(look, facing(at, dir), { r0 = 0.6 * big, r1 = 2.7 * big, from = rnd(), sweep = 0.86, spin = 0.5, wide = 0.36 * big, time = 0.22, back = -1.5 * big })
	end)
end
-- How far ahead the first body stands, plus a clear step behind it; without one, just past the hands.
local function past(cf: CFrame, me: Model, reach: number): number
	local best = nil
	for _, m in Anim.bodies() do
		local to = cf:PointToObjectSpace(Anim.where(m))
		if m ~= me and to.Z < 0 and to.Z > -reach and math.abs(to.X) < 5 and (not best or -to.Z < best) then best = -to.Z end
	end
	return if best then best + BEYOND else 2.6
end
-- Both slide apart when a guard holds.
local function apart(by: Model, foe: Model, dir: Vector3, floor: number, look: Look, b: number, f: number)
	Tempo.after(0.08, function()
		Tempo.run(0.6, function(k)
			local far = if k < 0.4 then out(k / 0.4) else 1 - ((k - 0.4) / 0.6) ^ 2 * (3 - 2 * (k - 0.4) / 0.6)
			Anim.offset(by, dir * -b * far); Anim.offset(foe, dir * f * far)
		end, function() Anim.offset(by, Vector3.zero); Anim.offset(foe, Vector3.zero) end)
		for _, m in { by, foe } do Wind.dust(look, CFrame.new(level(m:GetPivot().Position, floor + 0.3)) * UPWARD, 4, 1.6, 12, 85, 0.5) end
	end)
end

return function(Epic: any)
	local LOOK, AIR, START, LAND, STOPPED = {} :: any, {} :: any, {} :: any, {} :: any, {} :: any

	-- The ground catches fire under a thrown body, never under the one who threw it.
	local function lit(victim: Model, floor: number, wait: number)
		Tempo.after(wait, function() Epic.burn(level(Anim.where(victim), floor), "Fire", 2.4, 1.5) end)
	end

	---------------------------------------------------------------- Strikes
	LOOK.FireStrike1 = function(c)
		local look = Palette.of("Fire", c.model)
		Wind.streaks(look, c.cf * CFrame.new(0.4, 0.6, 1.5), 4, 0.9, 4.5, 60, 0.16)
		Wind.dust(look, c.foot * CFrame.new(0, 0.3, 1.6) * CFrame.Angles(0.4, math.pi, 0), 3, 1.3, 16, 36, 0.45)
	end
	LAND.FireStrike1 = function(by, at, dir, _, _, hold) Fire.through(Palette.of("Fire", by), at + V(0, 0.4, 0), dir, hold, 0.7, 2) end
	LOOK.FireStrike2 = function(c)
		local look = Palette.of("Fire", c.model)
		-- one flat crescent, left to right, with a darker one under it
		local cf = c.cf * CFrame.new(0, 0.7, -0.6) * CFrame.Angles(-math.pi / 2, 0, 0) * CFrame.Angles(0, 0.14, 0)
		Wind.arc(look, cf, { r0 = 2.6, r1 = 4, from = 0.42, sweep = 0.36, spin = -1, wide = 1.5, time = 0.24, dark = true })
		Wind.arc(look, cf * CFrame.new(0, 0, 0.1), { r0 = 2.5, r1 = 3.8, from = 0.42, sweep = 0.34, spin = -1, wide = 0.7, time = 0.22 })
		Grand.sparks(c.cf * CFrame.new(-1, 0.6, -2.6) * CFrame.Angles(0, -1.2, 0), "Fire", 8, 60, 24)
	end
	LAND.FireStrike2 = function(by, at, dir, _, _, hold)
		local side = dir:Cross(Vector3.yAxis) -- the hook leaves to the attacker's right
		Fire.through(Palette.of("Fire", by), at + V(0, 0.5, 0), (dir * 0.45 + side).Unit, hold, 0.8, 2)
	end
	LOOK.FireStrike3 = function(c)
		local look = Palette.of("Fire", c.model)
		Wind.streaks(look, c.cf * CFrame.new(0, 0.2, 1), 6, 1.2, 6, 80, 0.18)
		Wind.dust(look, c.foot * CFrame.new(0, 0.3, 0.8) * CFrame.Angles(0.3, math.pi, 0), 4, 1.6, 20, 40, 0.5)
	end
	LAND.FireStrike3 = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		Fire.through(look, at - V(0, 0.6, 0), dir, hold, 1, 3)
		if not victim then return end
		-- the heels plough back
		Tempo.after(hold, function()
			local dig = Scars.groove(level(Anim.where(victim), floor), 1.5)
			Tempo.run(0.28, function() dig(level(Anim.where(victim), floor)) end)
			Wind.dust(look, facing(level(Anim.where(victim), floor + 0.4), dir + V(0, 0.3, 0)), 6, 2, 26, 30, 0.6)
		end)
	end
	LOOK.FireStrike4 = function(c)
		local look = Palette.of("Fire", c.model)
		-- over the top and down: the crescent stands upright, in line with the blow
		local cf = c.cf * CFrame.new(0.5, 0.4, -0.8) * CFrame.Angles(0, -math.pi / 2, 0)
		Wind.arc(look, cf, { r0 = 3.2, r1 = 4.8, from = 0.3, sweep = 0.42, spin = 0.8, wide = 2.2, time = 0.3, dark = true })
		Wind.arc(look, cf * CFrame.new(0, 0, 0.1), { r0 = 3.1, r1 = 4.6, from = 0.3, sweep = 0.4, spin = 0.8, wide = 1, time = 0.28 })
		Fire.stream(look, c.model, "RightHand", 0.16, 1.1, (V(0, 1, 0) - c.cf.LookVector * 0.6).Unit)
		if not Anim.striking(c.cf.Position + c.cf.LookVector * 4) then return end
		Tempo.after(0.24, function()
			local at = (c.foot * CFrame.new(0, 0, -3.4)).Position
			Scars.crack(facing(at, c.cf.LookVector), 4, 4, 200)
			Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, 6, 2.2, 20, 80, 0.7)
		end)
	end
	LAND.FireStrike4 = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		Fire.through(look, at + V(0, 0.3, 0), (dir - V(0, 0.55, 0)).Unit, hold, 1.5, 4)
		Tempo.after(hold, function()
			local foot = level(at + dir * 2.2, floor)
			Fire.crown(look, foot + dir, 1.6, 5, 5, 1.8, 0.34, 1)
			Grand.shock(CFrame.new(foot + V(0, 0.4, 0)) * UPWARD, "Fire", 17, 0.36)
			Grand.smoke(CFrame.new(foot + V(0, 0.6, 0)) * UPWARD, 5, 2.6, 12, 60, 1.1)
			Fire.scorch(look, foot + dir, 3)
			for i = -1, 1 do local a = facing(foot, dir) * CFrame.Angles(0, i * 1.3, 0); Scars.slab((a * CFrame.new(0, 0, -2.6)).Position, a.LookVector, 2.5, 0.6) end
			Scars.rubble(foot, dir, 3, 30, 1.3)
			Sfx.play("EarthHeavy", foot, 1.15, 0.7)
			if victim then Wind.tumble(look, victim, floor, dir, "FireFelled", 0.24, 0.4, 0.72) end
		end)
	end

	---------------------------------------------------------------- Ember Rush
	START.EmberRush = function(model, root, dir, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position, 1.3)
		local foot = root.Position - V(0, 2.9, 0)
		for i = 0, 2 do
			Tempo.after(i * time * 0.24, function() Wind.arc(look, CFrame.new(foot + V(0, 0.3 + i * 0.9, 0)) * UPWARD, { r0 = 5.5 - i, r1 = 1.2, from = i / 3, sweep = 0.4, spin = 2.4, wide = 0.45, time = time * 0.6, dark = i == 1 }) end)
		end
		-- the back foot lights before he goes
		Tempo.after(time * 0.4, function()
			Fire.stream(look, model, "RightFoot", time * 0.6, 0.8, (V(0, 0.5, 0) - dir).Unit)
			Fire.scorch(look, foot - dir * 1.5, 1.4)
		end)
		if yours(model) then Director.coil(model, dir, time) end
	end
	LOOK.EmberRush = function(c)
		local look = Palette.of("Fire", c.model)
		local dir = c.cf.LookVector
		Aura.ghosts(c.model, 6)
		Aura.surge(c.model, 0.7)
		-- what the push-off leaves
		local from = c.foot * CFrame.new(0, 0, 1.4)
		Fire.fan(look, facing(from.Position + V(0, 0.7, 0), (V(0, 0.45, 0) - dir).Unit), 4, 30, 6, 1.9, 0.3)
		for _, s in { -1, 1 } do Scars.slab((from * CFrame.new(s * 1.3, 0, 0.4)).Position, (-dir + c.cf.RightVector * s * 0.6).Unit, 2.4, 0.7) end
		Wind.dust(look, facing(from.Position + V(0, 0.4, 0), (V(0, 0.4, 0) - dir).Unit), 7, 2.2, 32, 34, 0.7)
		Fire.scorch(look, from.Position, 2.4)
		Fire.stream(look, c.model, "LeftFoot", 0.3, 1.25, (V(0, 0.15, 0) - dir).Unit)
		-- the track, and the skid at the end of it
		local dig: ((Vector3) -> ())? = nil
		local last, begun = from.Position, 0
		Tempo.run(0.75, function(k)
			if not c.root.Parent then return end
			local here = level(c.root.Position, c.foot.Position.Y)
			if (here - last).Magnitude > 3 then
				Fire.scorch(look, (here + last) / 2, 1.3, (here - last).Magnitude + 1.6, (here - last).Unit)
				last = here
			end
			if k > 0.5 then
				dig = dig or Scars.groove(here, 1)
				if dig then dig(here) end
				begun += 1
				if begun % 4 == 1 and c.root.AssemblyLinearVelocity.Magnitude > 5 then Wind.dust(look, facing(here + V(0, 0.4, 0), dir + V(0, 0.5, 0)), 2, 1.6, 16, 30, 0.6) end
			end
		end)
	end
	LAND.EmberRush = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		Fire.through(look, at - V(0, 0.3, 0), (dir + V(0, 0.25, 0)).Unit, hold, 1.6, 5)
		if victim and (yours(by) or yours(victim)) then
			Director.thrown(by, victim, dir, hold)
			Shake.kick(0.4)
			Sky.dim(0.14, hold + 0.1, 0.35)
			Tempo.after(hold, function() Shake.kick(1) end)
		end
		Tempo.after(hold, function()
			Sfx.play(look.sound.rush, at, 1.15)
			local foot = level(at, floor)
			Fire.crown(look, foot + dir * 3, 1.8, 4, 4.4, 1.6, 0.3, 1)
			Fire.scorch(look, foot + dir * 2, 3)
			Scars.crack(facing(foot, dir), 5, 3, 60)
			Scars.rubble(foot, dir, 3, 34, 1.2)
			if victim then Wind.tumble(look, victim, floor, dir, "EmberCarried", 0.44, 0.5, 0.72); lit(victim, floor, 0.5) end
		end)
	end
	STOPPED.EmberRush = function(by, foe, at, dir, floor)
		local look = Palette.of("Fire", by)
		Wind.star(look, at, 4.5, 0.08)
		Sfx.play(look.sound.crack, at, 1.25)
		Anim.act(by, "EmberStopped", 0.01, at)
		Anim.freeze(foe, 0.08, 0.25)
		-- the fire splits on the guard and goes by on both sides
		for _, s in { -1, 1 } do Fire.fan(look, facing(at, dir) * CFrame.Angles(0, s * 0.9, 0) * CFrame.new(0, 0, -1.6), 3, 16, 5, 1.4, 0.28) end
		if yours(by) or yours(foe) then Shake.kick(0.5) end
		apart(by, foe, dir, floor, look, 1.8, 1.8)
	end

	---------------------------------------------------------------- Flare Burst
	START.FlareBurst = function(model, root, dir, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position)
		local foot = root.Position - V(0, 2.9, 0)
		-- a spark between the hands that becomes a small sun
		local sun = Grand.sun("Fire", 0.85)
		Tempo.run(time, function(k)
			local a, b = limb(model, "RightHand"), limb(model, "LeftHand")
			sun.set((a + b) / 2 - dir * 0.2, math.max(0, (k - 0.25) / 0.75) ^ 0.6)
		end, sun.stop)
		for i = 0, 3 do
			Tempo.after(i * time * 0.18, function()
				Wind.arc(look, CFrame.new(root.Position) * CFrame.Angles(i * 1.3, i * 2, 0), { r0 = 6, r1 = 0.9, from = i / 4, sweep = 0.34, spin = 2.2, wide = 0.42, time = time * 0.5, dark = i % 2 == 1 }, function() return CFrame.new(limb(model, "RightHand")) * CFrame.Angles(i * 1.3, i * 2, 0) end)
			end)
		end
		Wind.dust(look, facing(foot + dir * 5 + V(0, 0.4, 0), -dir + V(0, 0.1, 0)), 6, 1.6, 26, 40, 0.4)
		if yours(model) then Director.coil(model, dir, time) end
	end
	LOOK.FlareBurst = function(c)
		local look = Palette.of("Fire", c.model)
		local dir = c.cf.LookVector
		local mouth = c.cf * CFrame.new(0, 0.5, -2.6)
		Aura.surge(c.model, 0.6)
		Sfx.play(look.sound.rush, mouth.Position, 0.8)
		-- At the hands a flash and two rings; the fire itself breaks out behind whoever stands in it.
		local clear = past(c.cf, c.model, 15)
		for j = 0, 1 do Wind.arc(look, mouth * CFrame.new(0, 0, -j * 1.2), { r0 = 0.8, r1 = 3.4 + j * 1.6, from = j * 0.4, sweep = 0.88, spin = 0.5, wide = 0.6 - j * 0.15, time = 0.24, back = -3, dark = j == 1 }) end
		for i = 0, 1 do
			Tempo.after(i * 0.05, function()
				local from = c.cf * CFrame.new(0, 0.3, -clear - i * 3)
				Fire.fan(look, from, 5 - i, 26 + i * 8, 9 + i * 3, 2.9 + i * 0.5, 0.28, 1.8)
				Grand.body(from, "Fire", 6, 2.4 + i, 70, 18, 0.34, 14)
			end)
		end
		Grand.sparks(mouth, "Fire", 26, 130, 26, 14, 0.8)
		Grand.light((mouth * CFrame.new(0, 1, -5)).Position, look.ink[3], 50, 8, 0.6)
		-- the floor in front of him
		Fire.scorch(look, (c.foot * CFrame.new(0, 0, -10)).Position, 5, 14, dir)
		for _, x in { { -3.2, 9 }, { 3.6, 11 }, { 0.4, 14 } } do
			Tempo.after(0.3, function() Epic.burn((c.foot * CFrame.new(x[1], 0, -x[2])).Position, "Fire", 2.4, 1.6) end)
		end
		Scars.crack(c.foot * CFrame.new(0, 0, -2), 10, 3, 50)
		-- it shoves him back: two heels in the ground
		for _, s in { -1, 1 } do Scars.slab((c.foot * CFrame.new(s * 0.9, 0, 2.6)).Position, -dir, 1.9, 0.6) end
		Wind.dust(look, c.foot * CFrame.new(0, 0.4, 1.8) * CFrame.Angles(0.4, math.pi, 0), 7, 2.2, 30, 46, 0.7)
	end
	LAND.FlareBurst = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		Fire.through(look, at, (dir + V(0, 0.15, 0)).Unit, hold, 1.8, 4)
		if victim and (yours(by) or yours(victim)) then
			Director.thrown(by, victim, dir, hold)
			Shake.kick(0.5)
			Sky.dim(0.16, hold + 0.12, 0.4)
			Tempo.after(hold, function() Shake.kick(1.2) end)
		end
		Tempo.after(hold, function()
			local foot = level(at, floor)
			for i = -2, 2 do local a = facing(foot, dir) * CFrame.Angles(0, i * 0.55, 0); Scars.slab((a * CFrame.new(0, 0, -3)).Position, a.LookVector, 2.8, 0.65) end
			Scars.rubble(foot, dir, 5, 44, 1.5)
			Grand.smoke(facing(foot + V(0, 1.4, 0), dir + V(0, 0.3, 0)), 6, 3.4, 24, 34, 1.3)
			if victim then
				-- he trails fire until he hits the ground
				Fire.stream(look, victim, "UpperTorso", 0.4, 1.2, (V(0, 0.3, 0) - dir).Unit)
				Wind.tumble(look, victim, floor, dir, "FlareThrown", 0.58, 0.78, 1.05)
				Tempo.after(0.46, function() Fire.scorch(look, level(Anim.where(victim), floor), 2.6) end)
			end
		end)
	end
	STOPPED.FlareBurst = function(by, foe, at, dir, floor)
		local look = Palette.of("Fire", by)
		Sfx.play(look.sound.crack, at, 1.2)
		Anim.act(by, "FlareStopped", 0.01, at)
		Anim.freeze(foe, 0.1, 0.3)
		for _, s in { -1, 1 } do Fire.fan(look, facing(at, dir) * CFrame.Angles(0, s * 1, 0) * CFrame.new(0, 0, -2), 3, 18, 6, 1.7, 0.28) end
		if yours(by) or yours(foe) then Shake.kick(0.6) end
		apart(by, foe, dir, floor, look, 1.4, 2.4)
	end

	---------------------------------------------------------------- Cinder Kick
	-- A tall column of tongues round `at`, each ring of them later and higher.
	local function column(look: Look, at: Vector3, r: number, high: number, time: number)
		for i = 0, 2 do
			Tempo.after(i * 0.05, function()
				Fire.crown(look, at + V(0, i * high * 0.26, 0), r * (1 - i * 0.2), 4 - i, high * (0.66 - i * 0.08), 2.2, time, 0.2)
				Wind.arc(look, CFrame.new(at + V(0, 0.6 + i * high * 0.3, 0)) * UPWARD, { r0 = r * 0.8, r1 = r * 1.9, from = i * 0.37, sweep = 0.5, spin = 1.7, wide = 0.9 - i * 0.15, time = 0.34, back = -4, dark = i == 1 })
			end)
		end
	end
	START.CinderKick = function(model, root, dir, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position, 1.6)
		local foot = root.Position - V(0, 2.8, 0)
		Fire.stream(look, model, "RightFoot", time, 0.7, (V(0, 0.4, 0) - dir).Unit)
		Wind.arc(look, CFrame.new(foot) * UPWARD, { r0 = 4.4, r1 = 1, from = rnd(), sweep = 0.5, spin = 3, wide = 0.4, time = time })
	end
	LOOK.CinderKick = function(c)
		local look = Palette.of("Fire", c.model)
		local dir = c.cf.LookVector
		Aura.surge(c.model, 0.6)
		Sfx.play(look.sound.rush, c.cf.Position, 1.2)
		-- the crescent the heel cuts, from the floor to over his head
		local plane = c.cf * CFrame.new(0.4, 0.8, -0.6) * CFrame.Angles(0, -math.pi / 2, 0)
		Wind.arc(look, plane, { r0 = 3.4, r1 = 5.4, from = 0.86, sweep = 0.4, spin = -1.1, wide = 2.4, time = 0.34, dark = true })
		Wind.arc(look, plane * CFrame.new(0, 0, 0.1), { r0 = 3.3, r1 = 5.2, from = 0.86, sweep = 0.38, spin = -1.1, wide = 1.1, time = 0.3 })
		Fire.stream(look, c.model, "RightFoot", 0.34, 1.15, (V(0, -1, 0) - dir * 0.3).Unit)
		-- the floor it was drawn along
		local at = (c.foot * CFrame.new(0, 0, -1.6)).Position
		Fire.scorch(look, at, 1.5, 6, dir)
		for i = 0, 2 do Fire.tongue(look, facing((c.foot * CFrame.new(rnd() - 0.5, 0, -i * 1.2)).Position, (dir * 0.5 + V(0, 1, 0)).Unit), 3 + i * 1.1, 1.2, 0.3, 0.01, i * 0.025) end
		Scars.crack(c.foot * CFrame.new(0, 0, -1.2), 5, 3, 60)
		Wind.dust(look, facing(at + V(0, 0.3, 0), (dir + V(0, 0.7, 0)).Unit), 5, 1.8, 22, 34, 0.6)
		-- and where he comes down
		Tempo.after(0.47, function()
			if Anim.acting(c.model) ~= "CinderKick" then return end
			local here = level(Anim.where(c.model), c.foot.Position.Y)
			Wind.dust(look, CFrame.new(here + V(0, 0.3, 0)) * UPWARD, 6, 1.8, 16, 82, 0.6)
						Sfx.play("thump", here, 1.2, 0.6)
		end)
	end
	LAND.CinderKick = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		local foot = level(at + dir * 0.8, floor)
		Fire.through(look, at + V(0, 0.9, 0), (V(0, 1, 0) + dir * 0.3).Unit, hold, 1.4, 3)
		if yours(by) or (victim and yours(victim)) then
			Shake.kick(0.4)
			Sky.dim(0.12, hold + 0.08, 0.3)
			Tempo.after(hold, function() Shake.kick(0.9) end)
		end
		Tempo.after(hold, function()
			column(look, foot + dir * 2.4, 1.6, 11, 0.36)
			Fire.scorch(look, foot + dir, 3)
			Epic.burn(foot + dir, "Fire", 2.6, 1.4)
			for i = -1, 1 do local a = facing(foot, dir) * CFrame.Angles(0, i * 1.2, 0); Scars.slab((a * CFrame.new(0, 0, -2.6)).Position, a.LookVector, 2.3, 0.7) end
			Scars.rubble(foot, V(0, 1, 0), 3, 36, 1.2)
			if not victim then return end
			-- he goes up trailing it
			Fire.stream(look, victim, "UpperTorso", 0.3, 1.1, -Vector3.yAxis)
			Tempo.after(0.92, function()
				if Anim.acting(victim) ~= "CinderLaunched" then return end
				local here = level(Anim.where(victim), floor)
				if Anim.where(victim).Y - floor < 5 then
					Wind.dust(look, CFrame.new(here + V(0, 0.3, 0)) * UPWARD, 8, 2, 18, 80, 0.7)
					Sfx.play("thump", here, 0.95, 0.8)
				end
			end)
		end)
	end
	STOPPED.CinderKick = function(by, foe, at, dir, floor)
		local look = Palette.of("Fire", by)
		Wind.star(look, at, 4.2, 0.08)
		Sfx.play(look.sound.crack, at, 1.25)
		Anim.act(by, "CinderStopped", 0.01, at)
		Anim.freeze(foe, 0.08, 0.25)
		for _, s in { -1, 1 } do Fire.fan(look, facing(at, (dir * 0.4 + V(0, 1, 0) + dir:Cross(V(0, 1, 0)) * s * 0.9).Unit), 3, 14, 4.2, 1.2, 0.28) end
		if yours(by) or yours(foe) then Shake.kick(0.45) end
		apart(by, foe, dir, floor, look, 1.6, 1.2)
	end

	---------------------------------------------------------------- Comet Drive
	START.CometDrive = function(model, root, dir, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position, 0.85)
		local foot = root.Position - V(0, 2.9, 0)
		-- the sun he throws himself behind
		local sun = Grand.sun("Fire", 1)
		Tempo.run(time, function(k) sun.set(limb(model, "RightHand") - dir * 0.5, math.max(0, (k - 0.15) / 0.85) ^ 0.7) end, sun.stop)
		for i = 0, 3 do
			Tempo.after(i * time * 0.18, function()
				Wind.arc(look, CFrame.new(limb(model, "RightHand")) * CFrame.Angles(i * 1.7, i * 2.3, 0), { r0 = 7, r1 = 1.2, from = i / 5, sweep = 0.36, spin = 2.4, wide = 0.5, time = time * 0.5, dark = i % 2 == 1 }, function() return CFrame.new(limb(model, "RightHand")) * CFrame.Angles(i * 1.7, i * 2.3, 0) end)
			end)
		end
		-- the ground gives way under the back foot
		Tempo.after(time * 0.45, function()
			Scars.crack(facing(foot - dir * 1.4, -dir), 5, 5, 300)
			Fire.crown(look, foot - dir * 1.2, 1.6, 3, 2.6, 1.1, time * 0.6, 0.4)
			Wind.dust(look, CFrame.new(foot + V(0, 0.3, 0)) * UPWARD, 5, 1.8, 14, 84, 0.6)
		end)
		if yours(model) then Director.coil(model, dir, time) end
	end
	LOOK.CometDrive = function(c)
		local look = Palette.of("Fire", c.model)
		local dir, side = c.cf.LookVector, c.cf.RightVector
		local ground = c.foot.Position.Y
		Aura.ghosts(c.model, 8)
		Aura.surge(c.model, 0.9)
		Sfx.play(look.sound.rush, c.cf.Position, 0.7)
		-- what is left where he stood
		local from = c.foot * CFrame.new(0, 0, 1.6)
		Fire.fan(look, facing(from.Position + V(0, 1, 0), (V(0, 0.4, 0) - dir).Unit), 6, 40, 9, 2.6, 0.32)
		Grand.shock(CFrame.new(from.Position + V(0, 0.4, 0)) * UPWARD, "Fire", 18, 0.36)
		for i = -1, 1 do local a = from * CFrame.Angles(0, math.pi + i * 0.8, 0); Scars.slab((a * CFrame.new(0, 0, -2)).Position, a.LookVector, 2.8, 0.75) end
		Scars.rubble(from.Position, -dir, 4, 36, 1.4)
		Fire.scorch(look, from.Position, 3)
		Wind.dust(look, facing(from.Position + V(0, 0.5, 0), (V(0, 0.4, 0) - dir).Unit), 9, 2.8, 38, 40, 0.8)
		-- the comet: a sun on the fist, its tail along both sides of him
		local sun = Grand.sun("Fire", 1.35)
		local owed, last, n, dig = 0, from.Position, 0, nil :: ((Vector3) -> ())?
		local skid = 0
		Tempo.run(0.3, function(k, dt)
			if not c.root.Parent then return end
			local fist = limb(c.model, "RightHand") + dir * 0.6
			sun.set(fist, math.min(1, 0.5 + k * 4) * (if k > 0.85 then (1 - k) / 0.15 else 1))
			owed += dt
			if owed > 0.045 then
				owed = 0
				n += 1
				local s = if n % 2 == 1 then 1 else -1
				Fire.tongue(look, facing(limb(c.model, "LowerTorso") + side * s * 0.8 - dir * 1.6, (side * s * 0.2 + V(0, 0.1, 0) - dir).Unit), 8, 2, 0.22, 0.9)
				if n % 2 == 1 then
					-- rings he has gone through hang behind him
					Wind.arc(look, facing(fist, dir), { r0 = 1.4, r1 = 4.6, from = n * 0.19, sweep = 0.8, spin = 0.6, wide = 0.5, time = 0.26, dark = n % 4 == 1 })
				end
			end
			local here = level(c.root.Position, ground)
			if (here - last).Magnitude > 4 then
				Fire.scorch(look, (here + last) / 2, 1.7, (here - last).Magnitude + 2, (here - last).Unit)
				local s = if n % 4 < 2 then 1 else -1
				Scars.slab(here + side * s * 2, (side * s + dir * 0.4).Unit, 2, 0.8)
				last = here
			end
		end, function()
			sun.stop()
			-- the brakes
			Tempo.run(0.42, function(k, dt)
				if not c.root.Parent or Anim.acting(c.model) ~= "CometDrive" then return end
				local here = level(c.root.Position, ground)
				dig = dig or Scars.groove(here, 1.4)
				if dig then dig(here) end
				skid += dt
				if skid > 0.05 and k < 0.7 then
					skid = 0
					Wind.dust(look, facing(here + V(0, 0.4, 0) + dir, dir + V(0, 0.5, 0)), 3, 2, 22, 34, 0.7)
				end
			end)
			if c.root.Parent then Fire.fan(look, facing(limb(c.model, "RightHand") + dir * 0.6, dir), 2, 14, 5, 1.6, 0.26) end
		end)
	end
	LAND.CometDrive = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		Fire.through(look, at, (dir + V(0, 0.12, 0)).Unit, hold, 2.2, 5)
		if victim and (yours(by) or yours(victim)) then
			Director.thrown(by, victim, dir, hold)
			Shake.kick(0.6)
			Sky.dim(0.2, hold + 0.1, 0.45)
			Tempo.after(hold, function() Shake.kick(1.4) end)
		end
		Tempo.after(hold, function()
			local foot = level(at, floor)
			Sfx.play("EarthHeavy", foot, 1.1, 0.8)
			Fire.crown(look, foot + dir * 3.5, 2.2, 5, 6.5, 2.2, 0.34, 1)
			Grand.shock(CFrame.new(at) * CFrame.lookAt(Vector3.zero, dir).Rotation, "Fire", 22, 0.36)
			for i = -2, 2 do local a = facing(foot, dir) * CFrame.Angles(0, i * 0.6, 0); Scars.slab((a * CFrame.new(0, 0, -5.5)).Position, a.LookVector, 3, 0.7) end
			Scars.crack(facing(foot, dir), 9, 4, 70)
			Scars.rubble(foot, dir, 5, 46, 1.6)
			Fire.scorch(look, foot + dir * 3, 4, 13, dir)
			Grand.smoke(facing(foot + V(0, 1.2, 0), dir + V(0, 0.3, 0)), 6, 3.2, 28, 30, 1.2)
			if victim then
				Fire.stream(look, victim, "LowerTorso", 0.3, 1.2, (V(0, 0.3, 0) - dir).Unit)
				Wind.tumble(look, victim, floor, dir, "CometThrown", 0.42, 0.88, 1.12)
				for _, t in { 0.36, 0.56, 0.8 } do lit(victim, floor, t) end
			end
		end)
	end

	---------------------------------------------------------------- Backdraft
	-- The stance draws the fire in along the floor: everything runs towards him, nothing leaves.
	LOOK.Backdraft = function(c)
		local look = Palette.of("Fire", c.model)
		Sfx.play(look.sound.inhale, c.cf.Position, 0.8)
		local spark = Grand.sun("Fire", 0.5)
		local n, owed = 0, 0.2
		Tempo.run(0.8, function(k, dt)
			if not c.root.Parent then return end
			if Anim.acting(c.model) ~= "Backdraft" then spark.stop(); return end
			spark.set(limb(c.model, "RightHand"), math.min(1, k * 5))
			owed += dt
			if owed < 0.13 then return end
			owed = 0
			n += 1
			local foot = level(Anim.where(c.model), c.foot.Position.Y)
			Wind.arc(look, CFrame.new(foot + V(0, 0.3 + (n % 3) * 0.7, 0)) * UPWARD, { r0 = 6, r1 = 1.6, from = n * 0.31, sweep = 0.4, spin = 1.5, wide = 0.5, time = 0.34, dark = n % 2 == 0 })
			for i = 0, Quality.n(2) - 1 do
				local q = n * 0.9 + i * 2.6
				local d = V(math.cos(q), 0, math.sin(q))
				Fire.tongue(look, facing(foot + d * 5 + V(0, 0.15, 0), (V(0, 0.12, 0) - d).Unit), 3.4, 0.8, 0.3, 0.3)
			end
		end, spark.stop)
	end
	LOOK.BackdraftAnswer = function(c)
		local look = Palette.of("Fire", c.model)
		local dir = c.cf.LookVector
		Aura.surge(c.model, 0.9)
		Sfx.play(look.sound.rush, c.cf.Position, 0.9)
		local plane = c.cf * CFrame.new(0.5, 0.6, -0.8) * CFrame.Angles(0, -math.pi / 2, 0)
		Wind.arc(look, plane, { r0 = 2.8, r1 = 4.6, from = 0.84, sweep = 0.42, spin = -1, wide = 2, time = 0.36, dark = true })
		Wind.arc(look, plane * CFrame.new(0, 0, 0.1), { r0 = 2.7, r1 = 4.4, from = 0.84, sweep = 0.4, spin = -1, wide = 1, time = 0.32 })
		Fire.stream(look, c.model, "RightHand", 0.5, 1.2, -Vector3.yAxis)
		Tempo.after(0.14, function()
			-- all he drew in goes up with him
			column(look, c.foot.Position, 2.2, 14, 0.42)
			Grand.shock(CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, "Fire", 20, 0.4)
			Fire.scorch(look, c.foot.Position, 3.6)
			for i = 0, 2 do local a = facing(c.foot.Position, dir) * CFrame.Angles(0, i * 1.6 + 1.6, 0); Scars.slab((a * CFrame.new(0, 0, -3.4)).Position, a.LookVector, 2.5, 0.7) end
			Wind.dust(look, CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, 9, 2.4, 28, 84, 0.8)
		end)
		Tempo.after(0.62, function()
			if Anim.acting(c.model) ~= "BackdraftAnswer" then return end
			Wind.dust(look, CFrame.new(c.foot.Position + V(0, 0.3, 0)) * UPWARD, 6, 1.8, 16, 82, 0.6)
			Sfx.play("thump", c.foot.Position, 1.1, 0.7)
		end)
	end
	LAND.BackdraftAnswer = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Fire", by)
		Fire.through(look, at + V(0, 0.8, 0), (V(0, 1, 0) + dir * 0.6).Unit, hold, 1.5, 3)
		if victim and (yours(by) or yours(victim)) then
			Director.thrown(by, victim, dir, hold)
			Shake.kick(0.5)
			Sky.dim(0.18, hold + 0.1, 0.4)
			Tempo.after(hold, function() Shake.kick(1.1) end)
		end
		Tempo.after(hold, function()
			Scars.rubble(level(at, floor), dir, 4, 36, 1.3)
			if victim then
				Fire.stream(look, victim, "UpperTorso", 0.36, 1.1, (V(0, -0.8, 0) - dir).Unit)
				Wind.tumble(look, victim, floor, dir, "BackdraftThrown", 0.7, 0.94, 1.12)
				Tempo.after(0.56, function() Fire.scorch(look, level(Anim.where(victim), floor), 2.4) end)
			end
		end)
	end
	return { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
end
