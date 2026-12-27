--!strict
-- Air's effects: what each move of this element draws. Only the Air stream edits this file.
-- Everything a move shows takes its colours, textures and sounds from Palette.of("Air", model).
--   LOOK[id](c)                                  at contact, also when it hits nobody. c: Epic.Ctx
--   AIR[id] = "IdAir"                            the airborne version's name in LOOK
--   START[id](model, root, dir, time)            the wind-up, for the startup the rules give
--   LAND[id](by, at, dir, floor, victim, hold)   the blow landing on a body (needs an act with that id)
--   STOPPED[id](by, foe, at, dir, floor)         the blow met by a guard
-- An entry here replaces the older one of the same id in Epic.luau.
local Players = game:GetService("Players")
local Fxs = script.Parent.Parent
local Anim = require(Fxs.Anim)
local Aura = require(Fxs.Aura)
local Card = require(Fxs.Card)
local Cine = require(Fxs.Cine)
local Director = require(Fxs.Director)
local Fx = require(Fxs.Fx)
local Grand = require(Fxs.Grand)
local Palette = require(Fxs.Palette)
local Quality = require(Fxs.Quality)
local Scars = require(Fxs.Scars)
local Sfx = require(Fxs.Sfx)
local Sky = require(Fxs.Sky)
local Storm = require(Fxs.Storm)
local Tempo = require(Fxs.Tempo)
local Wind = require(Fxs.Breath)
type Look = Palette.Look
type Ctx = { cf: CFrame, foot: CFrame, model: Model, root: BasePart, element: string, ahead: number?, foes: { Model }? }
local V, rnd, UP = Vector3.new, math.random, Vector3.yAxis
local FLAT = V(1, 0, 1)
-- Lay an arc's plane on the floor. In LEFT it is drawn from the right, past the front, to the
-- left (against the clock seen from above) and its front is at 0.25; in RIGHT the other way, front at 0.75.
local LEFT, RIGHT = CFrame.Angles(-math.pi / 2, 0, 0), Grand.UPWARD
-- Stand it up along the way the blow goes: from below, past the front, to above; the front is at 0.
local RISE = CFrame.Angles(0, math.pi / 2, 0)

local function yours(m: Model?): boolean return m ~= nil and Players.LocalPlayer.Character == m end
local function felt(a: Model?, b: Model?): boolean return yours(a) or yours(b) end
local function facing(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + dir) end
local function ground(at: Vector3, floor: number, dir: Vector3): CFrame return facing(V(at.X, floor, at.Z), dir) end
-- High above the floor there is no dust, no slab and no groove: only the air itself.
local HIGH = 6
local function low(c: Ctx): boolean return c.cf.Y - c.foot.Y < HIGH end
-- The floor under a place, however far down (Scars.ground gives up after eight studs).
local function bottom(at: Vector3, floor: number): number
	if floor < at.Y - 0.01 then return floor end
	for i = 1, 6 do
		local from = at - UP * 7 * i
		local _, _, y = Scars.ground(from)
		if y ~= from.Y then return y end
	end
	return at.Y - 40
end
local function out(k: number): number return 1 - (1 - k) ^ 3 end

-- A cut that follows a limb: one bright blade, a dark one inside it and a thin one racing ahead.
local function cut(look: Look, cf: CFrame, r: number, from: number, sweep: number, spin: number, wide: number, time: number, grow: number?)
	local g = grow or 1.25
	Wind.arc(look, cf, { r0 = r * 0.86, r1 = r * g, from = from, sweep = sweep, spin = spin, wide = wide, time = time })
	Wind.arc(look, cf, { r0 = r * 0.66, r1 = r * g * 0.84, from = from - 0.03, sweep = sweep * 0.8, spin = spin, wide = wide * 0.75, time = time * 1.1, dark = true })
	Wind.arc(look, cf * CFrame.new(0, 0, 0.35), { r0 = r, r1 = r * g * 1.12, from = from + 0.05, sweep = sweep * 0.6, spin = spin * 1.2, wide = wide * 0.3, time = time * 0.9 })
end
-- Dust driven out low from under a body, all round or only the way `dir` goes.
local function skirt(look: Look, foot: Vector3, n: number, size: number, speed: number, life: number)
	local arms = Quality.n(n)
	local first = rnd() * 6
	for i = 1, arms do
		local a = CFrame.new(foot + V(0, 0.5, 0)) * CFrame.Angles(0, first + i / arms * math.pi * 2, 0)
		Wind.dust(look, a * CFrame.new(0, 0, -1) * CFrame.Angles(0.1, 0, 0), 2, size, speed, 14, life, 0.12)
	end
end
-- Whether something leaving `at` along `way` would come between the lens and the fight.
local function toLens(at: Vector3, way: Vector3): boolean
	local to = (workspace.CurrentCamera.CFrame.Position - at) * FLAT
	return to.Magnitude > 0.1 and way:Dot(to.Unit) > 0.35
end
-- A ring of floor broken upwards round a blow, open on the side it is watched from.
local function broken(foot: CFrame, n: number, r: number, size: number, tip: number)
	local first = rnd() * 6
	for i = 1, n do
		local a = foot * CFrame.Angles(0, first + i / n * math.pi * 2 + rnd() * 0.4, 0)
		if toLens(foot.Position, a.LookVector) then continue end
		Scars.slab((a * CFrame.new(0, 0, -r * (0.9 + rnd() * 0.25))).Position, a.LookVector, size * (0.85 + rnd() * 0.4), tip)
	end
end
-- Loose earth thrown out of a blow, never at the lens.
local function stones(at: Vector3, n: number, wide: number, go: Vector3, out_: number, size: number)
	for _ = 1, Quality.n(n) do
		local q = rnd() * 6.3
		local way = V(math.cos(q), 0, math.sin(q))
		if toLens(at, way) then way = -way end
		Scars.chunk(at + way * wide + UP * 0.8, go * (0.75 + rnd() * 0.5) + way * out_ * (0.5 + rnd() * 0.8), size * (0.6 + rnd() * 0.8))
	end
end
-- A quick twist of air climbing round a body that has been sent up.
local function twist(look: Look, foot: Vector3, r: number, high: number, time: number)
	local rows = Quality.n(6)
	for i = 1, rows do
		local u = i / rows
		Tempo.after(u * time * 0.4, function()
			for j = 0, 1 do
				Wind.arc(look, CFrame.new(foot + V(0, high * u, 0)) * LEFT * CFrame.Angles((rnd() - 0.5) * 0.35, (rnd() - 0.5) * 0.35, 0), { r0 = r * (1.3 - 0.4 * u), r1 = r * (0.7 + 0.8 * u), from = i * 0.31 + j / 2, sweep = 0.36, spin = 2.2, wide = 0.34 + 0.4 * u, time = time * (0.6 + 0.3 * u), dark = (i + j) % 2 == 0 })
			end
		end)
	end
end
-- What the feet of a body do when the wind shoves it: two scraped lines and the dust they raise.
local function skid(look: Look, model: Model, floor: number, dir: Vector3, time: number)
	local marks, wait = {}, 0
	local side = dir:Cross(UP)
	Tempo.run(time, function(k, dt)
		local at = Anim.where(model)
		for i, s in { -0.6, 0.6 } do
			local foot = V(at.X, floor, at.Z) + side * s
			marks[i] = marks[i] or Scars.groove(foot, 0.55)
			marks[i](foot)
		end
		wait -= dt
		if wait <= 0 and k < 0.8 then
			wait = 0.05
			Wind.dust(look, ground(at, floor + 0.4, -dir) * CFrame.Angles(0.35, 0, 0), 2, 1.7, 14, 34, 0.6, 0.15)
		end
	end)
end
-- Your own wind-up: low and from beside, so the one it is meant for stands next to you, not behind your back.
local function ready(by: Model, dir: Vector3, time: number)
	local side = dir:Cross(UP)
	Director.play(function(k, s)
		local at = Anim.where(by)
		local far = math.clamp(s.gap, 3, 12)
		local mid = at + dir * far * 0.4
		return mid + side * (9 + far * 0.6 - 0.8 * k) - dir * (4 + far * 0.5) + UP * (0.4 + 0.2 * k), mid + UP * 0.8, -2 * k, -3 * k
	end, time + 0.12, 4, math.min(0.08, time * 0.5), 0.25)
end
-- Both slide back from a guard that held.
local function part(by: Model, foe: Model, dir: Vector3, mine: number, theirs: number, time: number)
	Tempo.run(time, function(k)
		if Cine.active(by) or Cine.active(foe) then return end
		local far = if k < 0.4 then out(k / 0.4) else 1 - ((k - 0.4) / 0.6) ^ 2 * (3 - 2 * (k - 0.4) / 0.6)
		Anim.offset(by, dir * -mine * far)
		Anim.offset(foe, dir * theirs * far)
	end, function()
		if not Cine.active(by) and not Cine.active(foe) then Anim.offset(by, Vector3.zero); Anim.offset(foe, Vector3.zero) end
	end)
end
-- Meeting a guard, the wind has to go round: it splits on the arms and leaves on both sides.
local function split(look: Look, at: Vector3, dir: Vector3, floor: number, n: number, size: number)
	local cf = facing(at, dir)
	for j = 0, 1 do Wind.arc(look, cf, { r0 = 0.5, r1 = 2.4 * size, from = j / 2 + 0.25, sweep = 0.36, spin = 0.25, wide = 0.55 * size, time = 0.2, back = -1.5 }) end
	for _, s in { -1, 1 } do
		local side = cf * CFrame.new(s * 1.4, 0, -0.4) * CFrame.Angles(0, -s * 0.7, 0)
		Wind.streaks(look, side, n, 1.4, 5 * size, 60, 0.2, 2.2)
		Wind.dust(look, CFrame.new(side.X, floor + 0.5, side.Z) * side.Rotation, 3, 1.9 * size, 34, 18, 0.6, 0.2)
	end
end

return function(Epic: any)
	local cutter, cutAt = nil :: Model?, 0 -- who sent the last crescent off
	local flying: { [number]: { part: BasePart, by: Model? } } = {}
	local LOOK: { [string]: (Ctx) -> () } = {}
	local AIR: { [string]: string } = {}
	local START: { [string]: (Model, BasePart, Vector3, number) -> () } = {}
	local LAND: { [string]: (Model, Vector3, Vector3, number, Model?, number) -> () } = {}
	local STOPPED: { [string]: (Model, Model, Vector3, Vector3, number) -> () } = {}

	---------------------------------------------------------------- Strikes: each one bigger than the last
	-- 1. The kick comes round from the right and the air is cut behind the heel.
	LOOK.AirStrike1 = function(c)
		local look = Palette.of("Air", c.model)
		cut(look, c.cf * CFrame.new(0, 0.9, 0) * CFrame.Angles(0.3, 0, -0.5) * LEFT, 4.6, 0.15, 0.4, 0.5, 0.8, 0.22)
		if not low(c) then return end
		Wind.dust(look, c.foot * CFrame.new(-0.4, 0.4, 0) * CFrame.Angles(0.2, math.pi / 2, 0), 4, 1.5, 18, 30, 0.45, 0.2) -- the standing foot turns in the dirt
	end
	LAND.AirStrike1 = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local side = dir:Cross(UP)
		local on = at + UP * 0.9
		Sfx.play("snap", at, 1.1)
		Wind.star(look, on, 6.6, hold + 0.03)
		Tempo.after(hold, function()
			local go = (dir * 0.7 - side).Unit
			Wind.streaks(look, facing(on, go), 9, 1.1, 8, 74, 0.2)
			cut(look, CFrame.lookAt(on - go, on, UP) * CFrame.Angles(0, 0, 0.3) * LEFT, 3.4, 0.22, 0.3, 0.4, 0.4, 0.2, 1.7)
			if at.Y - floor > HIGH then return end
			skirt(look, V(at.X, floor, at.Z), 5, 1.5, 20, 0.5)
			if victim then skid(look, victim, floor, dir, 0.3) end
		end)
		if felt(by, victim) then Fx.kick(0.3) end
	end
	-- 2. The backfist carries the same turn on, higher and wider, the other way over.
	LOOK.AirStrike2 = function(c)
		local look = Palette.of("Air", c.model)
		cut(look, c.cf * CFrame.new(0, 1, 0) * CFrame.Angles(0.34, 0, 0.32) * LEFT, 4.6, 0.02, 0.62, 0.7, 0.95, 0.26)
		if not low(c) then return end
		-- the turn itself draws the dust in a ring round the feet
		for i = 0, 2 do Wind.dust(look, c.foot * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(1.4, 0.4, 0), 2, 1.6, 20, 20, 0.5, 0.2) end
	end
	LAND.AirStrike2 = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local side = dir:Cross(UP)
		local on = at + UP * 0.8
		Sfx.play("snap", at, 1.2)
		Wind.star(look, on, 7.2, hold + 0.03)
		Tempo.after(hold, function()
			local go = (dir * 0.8 - side).Unit
			Wind.streaks(look, facing(on, go), 12, 1.4, 9, 80, 0.22)
			for j = 0, 1 do Wind.arc(look, facing(on, go), { r0 = 0.7, r1 = 3, from = j / 2, sweep = 0.48, spin = 0.5, wide = 0.6, time = 0.2, back = -2 }) end
			if at.Y - floor > HIGH then return end
			skirt(look, V(at.X, floor, at.Z), 6, 1.8, 24, 0.55)
			if victim then skid(look, victim, floor, dir, 0.32) end
		end)
		if felt(by, victim) then Fx.kick(0.36) end
	end
	-- 3. Both palms: the wind goes in at the belly and comes out of the back.
	LOOK.AirStrike3 = function(c)
		local look = Palette.of("Air", c.model)
		Wind.streaks(look, c.cf * CFrame.new(0, -0.3, 1.5), 8, 2, 5, 60, 0.18)
		if not low(c) then return end
		Scars.slab((c.foot * CFrame.new(-0.7, 0, 2.6)).Position, -c.cf.LookVector, 1.8, 0.5)
		Wind.dust(look, c.foot * CFrame.new(-0.6, 0.3, 2.2) * CFrame.Angles(0.4, math.pi, 0), 4, 1.6, 22, 34, 0.5)
	end
	LAND.AirStrike3 = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local cf, foot = facing(at - UP * 0.4, dir), ground(at, floor, dir)
		Sfx.play(look.sound.crack, at, 1.2, 0.8)
		Wind.star(look, at - UP * 0.4, 8, hold + 0.03)
		Tempo.after(hold, function()
			for j = 0, 1 do
				Wind.arc(look, cf * CFrame.new(0, 0, -1.4), { r0 = 0.7, r1 = 4, from = j / 2, sweep = 0.54, spin = 0.3, wide = 0.8, time = 0.22, back = -4 })
				Wind.arc(look, cf * CFrame.new(0, 0, -2.4), { r0 = 0.5, r1 = 2.6, from = j / 2 + 0.25, sweep = 0.5, spin = -0.4, wide = 0.5, time = 0.26, back = -8, dark = true })
			end
			Wind.streaks(look, cf * CFrame.new(0, 0, -1), 14, 2, 11, 92, 0.24, 2)
			Wind.gust(dir, 34, 0.6)
			if at.Y - floor > HIGH then return end
			Wind.dust(look, foot * CFrame.new(0, 0.5, -1) * CFrame.Angles(0.1, 0, 0), 8, 2.4, 56, 18, 0.7)
			Scars.swept(foot, 13, 4)
			if victim then skid(look, victim, floor, dir, 0.42) end
		end)
		if felt(by, victim) then Fx.kick(0.42) end
	end
	-- 4. The heel comes up from the floor and takes everything with it.
	LOOK.AirStrike4 = function(c)
		local look = Palette.of("Air", c.model)
		cut(look, c.cf * CFrame.new(0, 0.6, 0.4) * RISE, 4.9, -0.03, 0.52, 0.55, 1.05, 0.3, 1.35)
		Wind.dust(look, c.foot * CFrame.new(0, 0.3, 0.6) * Grand.UPWARD, 7, 2, 22, 60, 0.6)
		Scars.crack(c.foot * CFrame.new(0, 0, 0.5), 3.4, 3, 300)
	end
	LAND.AirStrike4 = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local foot = ground(at, floor, dir)
		Sfx.play(look.sound.crack, at)
		Wind.star(look, at + UP * 0.8, 9.5, hold + 0.03)
		Tempo.after(hold, function()
			local up = (UP + dir * 0.4).Unit
			Wind.streaks(look, CFrame.lookAt(at - UP * 2.4, at - UP * 2.4 + up, -dir), 20, 2.4, 13, 96, 0.3)
			twist(look, foot.Position + dir * 0.8, 3, 11, 0.5)
			skirt(look, foot.Position, 10, 2.4, 44, 0.8)
			Scars.crack(foot, 6.5, 5, 340)
			broken(foot, 6, 2.8, 2.4, 0.65)
			stones(foot.Position, 5, 1.6, up * 58, 9, 1) -- pulled up after the body
			Sfx.play(look.sound.rush, at, 1.25, 0.8)
			Wind.gust(up, 60, 0.9)
			Tempo.after(0.3, function() Wind.leaves(foot.Position + V(0, 9, 0), 12, 8) end)
			if victim then Wind.tumble(look, victim, floor, dir, "AirFlung", 0.6, 0.62, 0.86) end
		end)
		if felt(by, victim) and victim then
			Fx.kick(0.45)
			Tempo.after(hold, function() Fx.kick(0.9) end)
			local side = dir:Cross(UP)
			-- From the floor beside them, tilting up after the body.
			Director.play(function(k)
				local a, b = Anim.where(by), Anim.where(victim)
				local q = out(k)
				return V(a.X, floor + 1.1, a.Z) + side * (7.4 + 2.6 * q) - dir * (2.4 + q), a:Lerp(b, 0.55 + 0.25 * q) + UP * (0.8 - 0.4 * q), -4 + 12 * q, -5 * (1 - q)
			end, hold + 0.62, 4, 0.04, 0.34)
		end
	end

	-- 4, in the air: the heel comes down and the floor is where it ends.
	AIR.AirStrike4 = "AirStrike4Air"
	LOOK.AirStrike4Air = function(c)
		cut(Palette.of("Air", c.model), c.cf * CFrame.new(0, 0.2, 0.2) * CFrame.Angles(0, 0, math.pi) * RISE, 4.8, 0.02, 0.5, 0.5, 1.15, 0.3, 1.35)
	end
	LAND.AirStrike4Air = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		Sfx.play(look.sound.crack, at)
		Wind.star(look, at + UP * 0.4, 9.5, hold + 0.03)
		local fell = false
		Tempo.after(hold, function()
			local down = (dir * 0.35 - UP).Unit
			Wind.streaks(look, CFrame.lookAt(at, at + down, dir), 16, 1.8, 13, 120, 0.24)
			for j = 0, 1 do Wind.arc(look, CFrame.lookAt(at, at + down, dir), { r0 = 0.7, r1 = 4.6, from = j / 2, sweep = 0.52, spin = 0.3, wide = 0.8, time = 0.24, back = -3 }) end
			Sfx.play(look.sound.rush, at, 1.2, 0.8)
			if not victim then return end
			-- Wherever the body comes down, the floor breaks.
			Tempo.run(0.9, function(_, dt)
				if fell or dt <= 0 then return end
				local p = Anim.where(victim)
				if p.Y - floor > 2.6 then return end
				fell = true
				local foot = ground(p, floor, dir)
				Sfx.play("slam", p)
				for i = 0, 1 do
					for j = 0, 1 do Wind.arc(look, CFrame.new(foot.Position + UP * (0.6 + i)) * LEFT, { r0 = 1.6, r1 = 12 - i * 4, from = j / 2 + i * 0.2, sweep = 0.52, spin = 0.2, wide = 1.2 - i * 0.4, time = 0.36, dark = i == 1 }) end
				end
				skirt(look, foot.Position, 12, 3, 66, 0.9)
				Scars.crack(foot, 7, 6, 360)
				broken(foot, 7, 3.6, 2.5, 0.7)
				stones(foot.Position, 6, 2, UP * 38, 26, 1)
				Tempo.after(0.3, function() Wind.haze(look, foot.Position, 4, 5) end)
				if felt(by, victim) then Fx.kick(1.1) end
			end)
		end)
		if victim and felt(by, victim) then
			Fx.kick(0.5)
			local side = dir:Cross(UP)
			-- Beside the blow, then straight down after the body.
			Director.play(function(k)
				local b = Anim.where(victim)
				local q = out(k)
				return V(b.X, math.max(b.Y + 1 + 3 * q, floor + 4), b.Z) + side * (8 + 4 * q) - dir * (3 + 2 * q), V(b.X, math.max(b.Y, floor + 1.2), b.Z), 8 * q, -6 * (1 - q)
			end, hold + 0.7, 5, 0.04, 0.4)
		end
	end

	---------------------------------------------------------------- Skystep
	START.Skystep = function(model, root, dir, time)
		local look = Palette.of("Air", model)
		Sfx.play(look.sound.inhale, root.Position, 1.3)
		local foot = root.Position - UP * 2.7
		for j = 0, 1 do Wind.arc(look, CFrame.new(foot) * LEFT, { r0 = 4.6, r1 = 1.4, from = j / 2, sweep = 0.45, spin = 2, wide = 0.45, time = math.max(0.1, time * 1.3) }) end
	end
	-- He is gone: a burst where he stood, a line of air where he went.
	LOOK.Skystep = function(c)
		local look = Palette.of("Air", c.model)
		local dir = c.cf.LookVector * FLAT
		Aura.ghosts(c.model, 4)
		for j = 0, 1 do
			Wind.arc(look, CFrame.new(c.cf.Position - UP * 2.4) * LEFT, { r0 = 1.2, r1 = 6.4, from = j / 2, sweep = 0.52, spin = 0.4, wide = 0.8, time = 0.28 })
			Wind.arc(look, c.cf * CFrame.new(0, -0.4, 1) * CFrame.Angles(0.35, 0, 0), { r0 = 0.8, r1 = 3.4, from = j / 2 + 0.25, sweep = 0.5, spin = 0.5, wide = 0.55, time = 0.24, back = 2, dark = j == 1 })
		end
		-- needles of air along the way, a few at a time while he flies
		for i = 0, 2 do
			Tempo.after(i * 0.05, function()
				if c.root.Parent then Wind.streaks(look, facing(c.root.Position + dir * -5 + UP * i, (dir + UP * 0.35).Unit), 7, 1.8, 9, 90, 0.2) end
			end)
		end
		if not low(c) then return end
		skirt(look, c.foot.Position, 8, 2.1, 34, 0.7)
		Scars.crack(c.foot, 4.2, 4, 330)
		Scars.slab((c.foot * CFrame.new(0.4, 0, 1.6)).Position, -dir, 2.2, 0.6)
		Scars.swept(c.foot * CFrame.new(0, 0, -1), 11, 3)
	end
	LAND.Skystep = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local foot = ground(at, floor, dir)
		local on = (if victim then Anim.where(victim) else at) + UP * 0.9 - dir * 0.7
		Sfx.play(look.sound.crack, at, 1.1)
		Wind.star(look, on + dir * 1.2, 5, hold + 0.03)
		Tempo.after(hold, function()
			local up = (UP + dir * 0.3).Unit
			-- the knee's own path, carried on past the chin
			cut(look, facing(on - UP * 1.6, dir) * RISE, 3.8, 0.05, 0.44, 0.4, 0.9, 0.3, 1.7)
			Wind.streaks(look, CFrame.lookAt(on - UP * 3, on - UP * 3 + up, -dir), 18, 2, 12, 92, 0.28)
			twist(look, V(at.X, math.max(floor, at.Y - 4), at.Z) + dir * 0.6, 2.6, 9, 0.44)
			for j = 0, 1 do Wind.arc(look, CFrame.lookAt(on + up, on + up * 2, -dir), { r0 = 0.6, r1 = 4.4, from = j / 2, sweep = 0.52, spin = 0.3, wide = 0.75, time = 0.24, back = -3 }) end
			Sfx.play(look.sound.rush, at, 1.35, 0.8)
			Wind.gust(up, 50, 0.8)
			if at.Y - floor > HIGH then return end
			skirt(look, foot.Position, 9, 2.2, 40, 0.8)
			Scars.crack(foot, 5, 4, 340)
			broken(foot, 5, 2.6, 2.2, 0.62)
			stones(foot.Position, 4, 1.5, up * 52, 8, 0.9)
			Tempo.after(0.25, function() Wind.leaves(foot.Position + V(0, 7, 0), 10, 7) end)
			if victim then Wind.tumble(look, victim, floor, dir, "SkystepLifted", 0.6, 0.62, 0.74) end
		end)
		if victim and felt(by, victim) then
			Fx.kick(0.45)
			Tempo.after(hold, function() Fx.kick(0.9) end)
			local side = dir:Cross(UP)
			Director.play(function(k)
				local a, b = Anim.where(by), Anim.where(victim)
				local q = out(k)
				return V(b.X, math.max(floor + 1.8 + q, b.Y - 4), b.Z) + side * (7.4 + 4 * q) - dir * (3.6 + q), a:Lerp(b, 0.6) - UP * 0.4 * q, -6 + 12 * q, 6 * (1 - q)
			end, hold + 0.62, 4, 0.03, 0.34)
		end
	end

	---------------------------------------------------------------- Downburst
	-- He takes hold of the sky: it darkens, bends in over his hands, and hangs.
	START.Downburst = function(model, root, dir, time)
		local look = Palette.of("Air", model)
		Sfx.play(look.sound.inhale, root.Position, 0.7)
		local foot = root.Position - UP * 2.9
		local high = foot + UP * 15
		for i = 0, 5 do
			Tempo.after(i * time * 0.11, function()
				Wind.arc(look, CFrame.new(high - UP * i * 0.7) * LEFT * CFrame.Angles((rnd() - 0.5) * 0.3, (rnd() - 0.5) * 0.3, 0), { r0 = 13 - i, r1 = 3.4 + i * 0.4, from = i * 0.37, sweep = 0.5, spin = 1.6, wide = 1.7 - i * 0.12, time = time * 0.95, dark = i % 2 == 0 })
			end)
		end
		-- The ground gives up its dust to it.
		for i = 1, Quality.n(8) do
			local a = CFrame.new(foot) * CFrame.Angles(0, i / 8 * 6.3, 0) * CFrame.new(0, 0.4, -5)
			Wind.dust(look, CFrame.lookAt(a.Position, foot + UP * 7), 2, 1.7, 26, 16, time * 1.1, 0.25)
		end
		if yours(model) then
			ready(model, dir, time)
			Sky.dim(0.2, time, 0.3)
		end
	end
	-- And lets it fall.
	LOOK.Downburst = function(c)
		local look = Palette.of("Air", c.model)
		local mid = c.foot * CFrame.new(0, 0, -(c.ahead or 4.5))
		local foot = mid.Position
		local down = CFrame.lookAt(foot + UP * 17, foot, c.cf.LookVector)
		Sfx.play(look.sound.crack, foot, 0.8)
		-- the falling column
		Wind.streaks(look, down, 30, 6.4, 15, 150, 0.13)
		for i = 0, 3 do
			for j = 0, 1 do
				Wind.arc(look, CFrame.new(foot + UP * (14 - i * 4)) * LEFT, { r0 = 3.4 + i * 0.7, r1 = 5 + i * 1.3, from = i * 0.2 + j / 2, sweep = 0.46, spin = 1.2, wide = 1.5, time = 0.24, back = 7, dark = (i + j) % 2 == 0 })
			end
		end
		Tempo.after(0.05, function()
			-- it hits the floor and has nowhere to go but out
			-- A lens near the floor would have the rings pass in front of both bodies.
			local lens = workspace.CurrentCamera.CFrame.Position - foot
			local low = lens.Y < 5
			local most, thin = if low then math.max(4, (lens * FLAT).Magnitude - 4) else 17, if low then 0.3 else 1
			for i = 0, 2 do
				for j = 0, 1 do
					Wind.arc(look, CFrame.new(foot + UP * (0.7 + i * 0.9) * thin) * LEFT, { r0 = 2.4, r1 = math.min(most, 17 - i * 4), from = j / 2 + i * 0.2, sweep = 0.52, spin = 0.2, wide = (1.3 - i * 0.3) * thin, time = 0.42, dark = i == 1 })
				end
			end
			skirt(look, foot, 16, 3.8, 92, 1.1)
			Scars.crack(mid, 9, 7, 360)
			broken(mid, 9, 6.4, 2.9, 0.62)
			for i = 1, 5 do Scars.swept(mid * CFrame.Angles(0, i / 5 * 6.28, 0) * CFrame.new(0, 0, -3), 13, 6) end
			stones(foot, 6, 4, UP * 34, 38, 1.2)
			Wind.flatten(mid * CFrame.new(0, 0, 12), 24, 12, 0.5)
			Sfx.play(look.sound.rush, foot, 0.8)
			Tempo.after(0.3, function() Wind.haze(look, foot, 7, 7); Wind.leaves(foot + UP * 8, 14, 12) end)
		end)
		if yours(c.model) then Fx.kick(1.1) end
	end
	LAND.Downburst = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local body = if victim then Anim.where(victim) else at
		local foot = ground(body, floor, dir)
		Wind.star(look, V(body.X, floor + 1.6, body.Z), 11, hold + 0.03)
		-- its own weight of air on this body alone
		Wind.streaks(look, CFrame.lookAt(foot.Position + UP * 13, foot.Position, dir), 14, 2, 14, 130, 0.12)
		Tempo.after(0.07, function()
			for j = 0, 1 do Wind.arc(look, CFrame.new(foot.Position + UP * 0.6) * LEFT, { r0 = 1.4, r1 = 7, from = j / 2, sweep = 0.52, spin = 0.3, wide = 1, time = 0.28 }) end
			skirt(look, foot.Position, 8, 2.8, 48, 0.9)
			Scars.crack(foot, 5.5, 5, 360)
			broken(foot, 5, 3.2, 2.1, 0.7)
		end)
		-- the second, softer landing
		Tempo.after(0.4 + hold, function()
			local p = if victim then Anim.where(victim) else body
			skirt(look, V(p.X, floor, p.Z), 6, 2.2, 22, 0.8)
			Sfx.play("thump", p, 0.9)
		end)
		if victim and felt(by, victim) then
			Fx.kick(1.1)
			local side = dir:Cross(UP)
			Director.play(function(k)
				local a, b = Anim.where(by), Anim.where(victim)
				local q = out(k)
				local mid = a:Lerp(b, 0.55)
				return V(mid.X, floor + 5.5 + 3.5 * q, mid.Z) + side * (8 + 4 * q) - dir * (5 + 2 * q), V(mid.X, floor + 1.4, mid.Z), 2 + 8 * q, -7 * (1 - q)
			end, hold + 0.7, 5, 0.03, 0.4)
		end
	end

	---------------------------------------------------------------- Crescent
	START.Crescent = function(model, root, dir, time)
		local look = Palette.of("Air", model)
		Sfx.play(look.sound.inhale, root.Position, 1.1)
		-- The turn winds the air up round him, tighter and tighter.
		for i = 0, 2 do
			Tempo.after(i * time * 0.22, function()
				Wind.arc(look, CFrame.new(root.Position + UP * (i * 0.9 - 1.6)) * CFrame.Angles(0.12, 0, 0) * LEFT, { r0 = 5.4 - i * 0.6, r1 = 2.4, from = i * 0.4, sweep = 0.5, spin = 2.4, wide = 0.55, time = time * 0.95, dark = i == 1 })
			end)
		end
		skirt(look, root.Position - UP * 2.9, 5, 1.7, 18, 0.5)
		if yours(model) then ready(model, dir, time) end
	end
	LOOK.Crescent = function(c)
		local look = Palette.of("Air", c.model)
		local cf = c.cf * CFrame.new(0, 0.9, 0)
		cutter, cutAt = c.model, os.clock()
		cut(look, cf * CFrame.Angles(0.3, 0, -0.12) * LEFT, 5.6, 0.12, 0.6, 0.55, 1.5, 0.3, 1.45)
		-- what the cut throws off runs ahead of it, low
		Wind.streaks(look, cf * CFrame.new(0, 0, -2), 10, 3.4, 10, 110, 0.2, 1)
		Wind.gust(c.cf.LookVector, 40, 0.7)
		if yours(c.model) then Fx.kick(0.4) end
		if not low(c) then return end
		Wind.dust(look, c.foot * CFrame.new(0, 0.6, -2) * CFrame.Angles(0.06, 0, 0), 8, 2.6, 60, 40, 0.7)
		Scars.swept(c.foot * CFrame.new(0, 0, -2), 20, 5)
		Wind.flatten(c.foot, 30, 6, 0.4)
	end
	LAND.Crescent = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Air", by)
		local foot = ground(at, floor, dir)
		Sfx.play("snap", at, 0.9)
		Wind.star(look, at + UP * 0.3, 8.5, hold + 0.03)
		Tempo.after(hold, function()
			-- the cut goes through and comes out in two halves
			for _, s in { -1, 1 } do
				cut(look, facing(at, dir) * CFrame.new(s * 0.6, 0.2, -1.5) * CFrame.Angles(0, -s * 0.5, s * 0.22) * LEFT, 3.6, 0.22, 0.34, 0.2, 0.8, 0.26, 2)
			end
			Wind.streaks(look, facing(at, dir), 14, 2, 11, 100, 0.24, 2)
			twist(look, V(at.X, math.max(floor, at.Y - 3.4), at.Z) + dir * 1.5, 2.6, 6, 0.4)
			if at.Y - floor > HIGH then return end
			skirt(look, foot.Position, 8, 2.1, 36, 0.7)
			Scars.crack(foot, 5, 3, 60)
			if victim then skid(look, victim, floor, dir, 0.45) end
		end)
		if victim and felt(by, victim) then
			Fx.kick(0.6)
			if ((Anim.where(victim) - Anim.where(by)) * FLAT).Magnitude > 16 then return end
			local side = dir:Cross(UP)
			Director.play(function(k)
				local a, b = Anim.where(by), Anim.where(victim)
				local q = out(k)
				local far = math.max(0, ((b - a) * FLAT).Magnitude - 5) * 0.6
				return a:Lerp(b, 0.5) + side * (8 + far + 3 * q) - dir * (2.5 + far * 0.5 + 2 * q) + UP * (0.2 + 1.6 * q), a:Lerp(b, 0.6), -5 + 9 * q, -6 * (1 - q)
			end, hold + 0.4, 5, 0.03, 0.34) -- over the wind-up's own
		end
	end
	-- In flight: the shared code moves a plain bar; it is hidden and a crescent rides on it.
	local shot = (Fx :: any).shot
	Fx.shot = function(id: number, at: Vector3, dir: Vector3, speed: number, element: string, wind: Vector3?)
		shot(id, at, dir, speed, element, wind)
		local all = workspace:FindFirstChild("Fx")
		local list = if element == "Air" and all then all:GetChildren() else {}
		local p = list[#list]
		if not p or not p:IsA("BasePart") then return end
		p.Transparency = 1
		for _, x in p:GetChildren() do if x:IsA("Trail") then x.Enabled = false end end
		local by = if os.clock() - cutAt < 0.6 then cutter else nil
		local look = Palette.of("Air", by)
		flying[id] = { part = p, by = by }
		-- leaning, so that it reads as a cut from behind as well
		local lean = CFrame.Angles(0, 0, -0.6)
		for _, o in { { 4.6, 1.7, look.edge, look.soft, 0 }, { 3.8, 1.2, look.soft, look.shade, 1.1 }, { 5.4, 0.4, look.edge, look.edge, -0.8 } } do
			local r, wide, hot, cool, back = o[1] :: number, o[2] :: number, o[3] :: Color3, o[4] :: Color3, o[5] :: number
			-- half a circle bowed the way it flies, pointed at both ends
			local a = Grand.spot(p, lean * CFrame.fromMatrix(V(-r, 0, r * 0.55 + back), V(0.35, 0, -0.94), UP))
			local m = Grand.spot(p, lean * CFrame.fromMatrix(V(0, 0, -r * 0.25 + back), Vector3.xAxis, UP))
			local b = Grand.spot(p, lean * CFrame.fromMatrix(V(r, 0, r * 0.55 + back), V(0.35, 0, 0.94), UP))
			for j = 1, 2 do
				local x = Instance.new("Beam")
				x.Attachment0, x.Attachment1 = if j == 1 then a else m, if j == 1 then m else b
				x.CurveSize0, x.CurveSize1, x.Segments, x.FaceCamera = r * 0.5, r * 0.5, 10, true
				x.Color = if j == 1 then ColorSequence.new(cool, hot) else ColorSequence.new(hot, cool)
				x.Width0, x.Width1 = if j == 1 then 0 else wide, if j == 1 then wide else 0
				x.LightEmission, x.LightInfluence, x.Parent = 0.2, 0, p
			end
		end
		local floor = nil :: number?
		local wait = 0
		Tempo.run(2.4, function(_, dt)
			if not p.Parent then return end
			wait -= dt
			if wait > 0 then return end
			wait = 0.04
			local here = p.Position
			if not floor then local _, _, y = Scars.ground(here); floor = y end
			local go = p.CFrame.LookVector
			-- The grass parts under it.
			for _, s in { -1, 1 } do Wind.dust(look, ground(here, (floor or here.Y) + 0.4, go) * CFrame.new(s * 1.6, 0, 0) * CFrame.Angles(0.12, -s * 0.9, 0), 2, 2, 26, 16, 0.6, 0.15) end
			Wind.streaks(look, facing(here - go * 3, go), 2, 3, 7, 90, 0.16, 1.5)
		end)
	end

	-- Far from the one who sent it, the cut brings its own landing along.
	local ended = (Fx :: any).endShot
	Fx.endShot = function(id: number): string?
		local s = flying[id]
		flying[id] = nil
		local here = if s and s.part.Parent then s.part.Position else nil
		local go = if s and s.part.Parent then s.part.CFrame.LookVector * FLAT else Vector3.zAxis
		if s and here and s.by then
			local by, who, best = s.by, nil :: Model?, 9
			for _, m in Anim.bodies() do
				local far = ((Anim.where(m) - here) * FLAT).Magnitude
				if m ~= by and far < best then who, best = m, far end
			end
			local doing = who and Anim.doing(who)
			if who and (doing == "hurtR" or doing == "hurtL" or doing == "gut") then
				local at = Anim.where(who)
				local _, _, floor = Scars.ground(at)
				Anim.act(who, "CrescentCut", 0.02, at - go * 6)
				LAND.Crescent(by, at - go, go, floor, who, 0.07)
			end
		end
		return ended(id)
	end

	---------------------------------------------------------------- Deflect
	-- A wheel of wind stands in front of him for as long as the stance lasts.
	LOOK.Deflect = function(c)
		local look = Palette.of("Air", c.model)
		local live, wait, n = 0, 0, 0
		Tempo.run(0.8, function(_, dt)
			local act = Anim.acting(c.model)
			if (act ~= "Deflect" and act ~= "DeflectAir") or not c.root.Parent then return end
			live += dt
			wait -= dt
			if wait > 0 then return end
			wait = 0.085
			n += 1
			local i = n
			local tilt = CFrame.Angles((rnd() - 0.5) * 0.25, (rnd() - 0.5) * 0.35, 0)
			local function on(): CFrame return CFrame.lookAt(c.root.Position, c.root.Position + c.root.CFrame.LookVector) * CFrame.new(0, 0.3, -2.3) * tilt end
			-- wide rim, dark middle, a thin line racing inside
			Wind.arc(look, on(), { r0 = 3.5, r1 = 3.9, from = i * 0.37, sweep = 0.42, spin = -2.2, wide = 0.75, time = 0.34, dark = i % 3 == 0 }, on)
			Wind.arc(look, on(), { r0 = 2, r1 = 2.5, from = i * 0.37 + 0.5, sweep = 0.36, spin = -2.9, wide = 0.4, time = 0.3, dark = i % 2 == 0 }, on)
			if i % 3 == 1 then Wind.dust(look, c.foot * CFrame.Angles(0, i * 1.9, 0) * CFrame.new(1.8, 0.4, 0), 2, 1.5, 22, 18, 0.5, 0.25) end
		end)
		skirt(look, c.foot.Position, 6, 1.7, 20, 0.5)
	end
	-- The blow is taken round and given back.
	LOOK.DeflectAnswer = function(c)
		local look = Palette.of("Air", c.model)
		local dir = c.cf.LookVector
		local on = c.cf * CFrame.new(0, 0.4, -2.4)
		Sfx.play(look.sound.crack, on.Position, 1.15)
		Wind.star(look, on.Position, 7, 0.12)
		-- the striker is the nearest body in front
		local who, best = nil :: Model?, 16
		for _, m in c.foes or Anim.bodies() do
			local to = (Anim.where(m) - c.root.Position) * FLAT
			if m ~= c.model and to.Magnitude > 0.1 and to.Magnitude < best and to.Unit:Dot(dir) > 0.6 then who, best = m, to.Magnitude end
		end
		for j = 0, 1 do
			Wind.arc(look, on, { r0 = 3.4, r1 = 1.2, from = j / 2, sweep = 0.5, spin = -2, wide = 0.8, time = 0.12 })
		end
		Tempo.after(0.07, function()
			for i = 0, 2 do
				for j = 0, 1 do Wind.arc(look, on * CFrame.new(0, 0, -i * 1.6), { r0 = 0.8, r1 = 4.8 - i * 0.8, from = j / 2 + i * 0.2, sweep = 0.52, spin = -0.6, wide = 0.9 - i * 0.2, time = 0.24 + i * 0.05, back = -4, dark = i == 1 }) end
			end
			Wind.streaks(look, on, 18, 3, 12, 96, 0.26, 2.4)
			Wind.dust(look, c.foot * CFrame.new(0, 0.6, -2) * CFrame.Angles(0.08, 0, 0), 9, 2.8, 64, 22, 0.8)
			Scars.swept(c.foot * CFrame.new(0, 0, -1), 16, 6)
			Scars.slab((c.foot * CFrame.new(0.5, 0, 2)).Position, -dir, 2, 0.55)
			Wind.gust(dir, 50, 0.9)
			Sfx.play(look.sound.rush, on.Position, 1.2, 0.8)
			if who then skid(look, who, c.foot.Position.Y, dir, 0.4) end
		end)
		if who then
			Anim.act(who, "DeflectThrown", 0.03, c.root.Position)
			Tempo.run(0.5, function(k)
				if Cine.active(who) then return end
				Anim.offset(who, dir * 1.6 * (if k < 0.4 then out(k / 0.4) else 1 - (k - 0.4) / 0.6))
			end, function() if not Cine.active(who) then Anim.offset(who, Vector3.zero) end end)
		end
		if felt(c.model, who) then Fx.kick(0.6); Sky.dim(0.14, 0.14, 0.3) end
	end

	---------------------------------------------------------------- Ultimates: the breath before, and a miss (a hit is a film in scenes/Air.luau)
	local function overture(title: string, model: Model, root: BasePart, dir: Vector3, time: number, insert: number?)
		local look = Palette.of("Air", model)
		local me = Players.LocalPlayer.Character
		Sfx.play(look.sound.inhale, root.Position, 0.7)
		-- In a fight of two the other one looks too; with more, nobody else's camera is taken.
		if yours(model) or (me and #Anim.bodies() <= 2 and (me:GetPivot().Position - root.Position).Magnitude < 26) then
			if insert then
				Director.face(model, dir, time + 0.06, math.min(insert, time * 0.7))
			else -- flat on the floor beside the hand that is about to push off
				local side = dir:Cross(UP)
				Director.play(function(k)
					local at = Anim.where(model)
					return at + side * (6.4 + 4.6 * k) + dir * (3 - k) - UP * (2.2 - 0.6 * k), at + dir * (0.8 + 2.2 * k) - UP * (0.9 - 0.5 * k), -6 + 2 * k, 7 - 5 * k
				end, time + 0.06, 8, 0.01, 0.12)
			end
			Cine.open(time + 0.3)
			Card.show(title, look.ink[3], time)
			Sky.veil(look.ink[3], 0.06, 0.16, time + 0.4, 0.5)
		end
	end
	START.Skybreaker = function(model, root, dir, time)
		local look = Palette.of("Air", model)
		overture("Skybreaker", model, root, dir, time)
		local foot = root.Position - UP * 2.9
		-- The wind runs in along the floor and lies down under his feet.
		for i = 0, 3 do
			Tempo.after(i * time * 0.18, function()
				for j = 0, 1 do Wind.arc(look, CFrame.new(foot + UP * 0.15) * LEFT, { r0 = 8 - i, r1 = 1.6, from = j / 2 + i * 0.2, sweep = 0.45, spin = 1.2, wide = 0.35, time = time * 0.6, dark = i % 2 == 1 }) end
			end)
		end
		skirt(look, foot, 6, 1.6, 14, 0.6)
		Scars.crack(facing(foot, dir), 3.6, 4, 330)
	end
	START.StormEye = function(model, root, dir, time)
		local look = Palette.of("Air", model)
		overture("Eye of the Storm", model, root, dir, time, 0.6)
		local foot = root.Position - UP * 2.9
		for i = 0, 4 do
			Tempo.after(i * time * 0.16, function()
				Wind.arc(look, CFrame.new(foot + UP * (0.6 + i * 0.8)) * LEFT, { r0 = 5, r1 = 3.4, from = i * 0.37, sweep = 0.5, spin = 1.1, wide = 0.6, time = time * 0.7, dark = i % 2 == 1 })
			end)
		end
		Tempo.after(time * 0.4, function() Wind.leaves(foot + UP * 3, 12, 8) end)
	end
	-- On the attacker's own screen contact runs just before the server's word that it hit, and with it the
	-- film, so what is only for a miss waits that long.
	local function missed(c: Ctx, fn: () -> ())
		Tempo.after(0.1, function() if not Cine.active(c.model) and c.root.Parent then fn() end end)
	end
	LOOK.Skybreaker = function(c)
		missed(c, function()
			local look = Palette.of("Air", c.model)
			local dir = c.cf.LookVector * FLAT
			Aura.ghosts(c.model, 9)
			skirt(look, c.foot.Position, 10, 2.8, 50, 0.9)
			Scars.crack(c.foot, 5, 5, 330)
			Scars.swept(c.foot, 30, 5)
			for i = 0, 3 do Tempo.after(i * 0.06, function() if c.root.Parent then Wind.streaks(look, facing(c.root.Position - dir * 4, dir), 8, 2, 11, 120, 0.2, 2) end end) end
			Tempo.after(0.14, function()
				if not c.root.Parent then return end
				local at = c.root.Position
				cut(look, facing(at + UP, dir) * RISE, 5, 0.05, 0.5, 0.4, 1.3, 0.32, 1.5)
				Wind.streaks(look, CFrame.lookAt(at - UP * 2, at + UP, -dir), 18, 2, 14, 110, 0.3)
				for i = 0, 2 do Tempo.after(i * 0.05, function() for j = 0, 1 do Wind.arc(look, CFrame.new(at + UP * (4 + i * 7)) * LEFT, { r0 = 1, r1 = 6 + i, from = j / 2 + i * 0.2, sweep = 0.52, spin = 0.3, wide = 1, time = 0.36 }) end end) end
				Sfx.play(look.sound.rush, at, 1.2)
			end)
		end)
	end
	LOOK.StormEye = function(c)
		missed(c, function()
			local look = Palette.of("Air", c.model)
			local s = Storm.rise(look, c.foot.Position, 16, 24)
			Wind.reserve(if Quality.at(3) then 52 elseif Quality.at(2) then 36 else 24, 0.56)
			Tempo.after(0.4, function() s.pull(0.14) end)
			Tempo.after(0.56, s.burst)
			skirt(look, c.foot.Position, 12, 3, 60, 0.9)
			Scars.crack(c.foot, 8, 6, 360)
			Wind.haze(look, c.foot.Position, 10, 6)
		end)
	end

	---------------------------------------------------------------- A guard that holds
	for i, id in { "AirStrike1", "AirStrike2", "AirStrike3" } do
		STOPPED[id] = function(by, foe, at, dir, floor)
			split(Palette.of("Air", by), at + UP * (if i == 3 then -0.3 else 0.7), dir, floor, 3 + i, 0.6 + i * 0.12)
			Anim.freeze(foe, 0.05, 0.16)
			if felt(by, foe) then Fx.kick(0.2 + i * 0.05) end
		end
	end
	for id, big in { AirStrike4 = 1.1, Skystep = 1.1, Crescent = 1 } do
		STOPPED[id] = function(by, foe, at, dir, floor)
			local look = Palette.of("Air", by)
			Sfx.play(look.sound.crack, at, 1.3, 0.8)
			split(look, at, dir, floor, 8, big)
			Wind.gust(dir, 36, 0.6)
			if id ~= "Crescent" then Anim.act(by, "AirStopped", 0.01, at) end
			Anim.freeze(foe, 0.08, 0.25)
			if felt(by, foe) then Fx.kick(0.5) end
			Tempo.after(0.08, function()
				part(by, foe, dir, if id == "Crescent" then 0 else 1.2, 1.7, 0.6)
				skid(look, foe, floor, dir, 0.24)
			end)
		end
	end
	STOPPED.Downburst = function(by, foe, at, dir, floor)
		local look = Palette.of("Air", by)
		local p = Anim.where(foe)
		-- It breaks over the guard like rain on a roof.
		for j = 0, 1 do Wind.arc(look, CFrame.new(p + UP * 1.8) * LEFT, { r0 = 1, r1 = 5, from = j / 2, sweep = 0.5, spin = 0.5, wide = 0.9, time = 0.28, back = 2 }) end
		skirt(look, V(p.X, floor, p.Z), 8, 2.2, 44, 0.7)
		Scars.crack(ground(p, floor, dir), 4, 4, 360)
		Anim.freeze(foe, 0.1, 0.3)
		Anim.recoil(foe, 1)
		if felt(by, foe) then Fx.kick(0.7) end
		Tempo.after(0.1, function() part(by, foe, dir, 0, 1.4, 0.55) end)
	end
	STOPPED.AirStrike4Air = STOPPED.AirStrike4
	for _, id in { "AirStrike1", "AirStrike2", "AirStrike3", "Skystep", "Downburst", "Crescent", "Deflect", "Skybreaker", "StormEye" } do
		START[id .. "Air"], LAND[id .. "Air"], STOPPED[id .. "Air"] = START[id], LAND[id], STOPPED[id]
	end
	for id, fn in LAND do
		LAND[id] = function(by, at, dir, floor, victim, hold) fn(by, at, dir, bottom(at, floor), victim, hold) end
	end
	for id, fn in STOPPED do
		STOPPED[id] = function(by, foe, at, dir, floor) fn(by, foe, at, dir, bottom(at, floor)) end
	end
	return { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
end
