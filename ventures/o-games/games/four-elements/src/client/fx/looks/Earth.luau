--!strict
-- Earth's effects: what each move of this element draws. Only the Earth stream edits this file.
-- Everything a move shows takes its colours, textures and sounds from Palette.of("Earth", model).
--   LOOK[id](c)                                  at contact, also when it hits nobody. c: Epic.Ctx
--   AIR[id] = "IdAir"                            the airborne version's name in LOOK
--   START[id](model, root, dir, time)            the wind-up, for the startup the rules give
--   LAND[id](by, at, dir, floor, victim, hold)   the blow landing on a body (needs an act with that id)
--   STOPPED[id](by, foe, at, dir, floor)         the blow met by a guard
-- An entry here replaces the older one of the same id in Epic.luau.
-- The shapes (columns, teeth, waves of floor, falling pieces) are in Stone.luau beside this file.
local Players = game:GetService("Players")
local Fxs = script.Parent.Parent
local Anim = require(Fxs.Anim)
local Cine = require(Fxs.Cine)
local Director = require(Fxs.Director)
local Forms = require(Fxs.Forms)
local Fx = require(Fxs.Fx)
local Grand = require(Fxs.Grand)
local Palette = require(Fxs.Palette)
local Quality = require(Fxs.Quality)
local Scars = require(Fxs.Scars)
local Sfx = require(Fxs.Sfx)
local Sky = require(Fxs.Sky)
local Stone = require(script.Parent.Stone)
local Tempo = require(Fxs.Tempo)
local Wind = require(Fxs.Wind)
local V, rnd, UPWARD, UP = Vector3.new, math.random, Grand.UPWARD, Vector3.yAxis
local FLAT = Stone.FLAT

local function yours(m: Model?): boolean return m ~= nil and Players.LocalPlayer.Character == m end
local function of(m: Model): Palette.Look return Palette.of("Earth", m) end
local function facing(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + dir) end
local function underfoot(m: Model, floor: number): Vector3
	local p = Anim.where(m)
	return V(p.X, floor, p.Z)
end

local made: any = nil
return function(_: any)
	if made then return made end -- one set of entries, whoever asks
	local LOOK, AIR, START, LAND, STOPPED = {}, {}, {}, {}, {}
	-- What a guard that held looks like: the blow stops, stone bursts to both sides, both slide.
	local function stopped(act: string, back: number, away: number, chips: number)
		return function(by: Model, foe: Model, at: Vector3, dir: Vector3, floor: number)
			local look = of(by)
			Sfx.play(look.sound.crack, at, 1.2)
			Anim.act(by, act, 0.01, at)
			Anim.freeze(foe, 0.08, 0.25)
			for _, s in { -1, 1 } do Stone.shards(look, at, (facing(at, dir) * CFrame.Angles(0.3, -s * 1.2, 0)).LookVector, chips, 40, 0.35, 1.1, floor) end
			Wind.dust(look, facing(at, -dir), 7, 2, 24, 70, 0.6, 0.15)
			if yours(by) or yours(foe) then Fx.kick(0.5) end
			Tempo.after(0.08, function()
				Stone.both(by, foe, dir, back, away, Cine.active)
				for _, m in { by, foe } do Wind.dust(look, CFrame.new(underfoot(m, floor + 0.3)) * UPWARD, 4, 1.6, 12, 85, 0.5) end
			end)
		end
	end

	------------------------------------------------------------ Pillar
	-- The column of each fighter, from the moment it breaks the floor.
	type Raised = { col: Stone.Column, foot: CFrame, t: number, taken: boolean, foe: Model? }
	local raised: { [Model]: Raised } = setmetatable({}, { __mode = "k" }) :: any
	local answered: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- when a column last met a body or a guard
	local TALL, WIDE = 11, 4.4
	local function breakOut(look: Palette.Look, foot: CFrame)
		local at = foot.Position
		Stone.ring(at, 3.9, 7, 2.5, 0.6, rnd())
		Stone.puff(look, at, 14, 3.4, 34)
		Stone.shards(look, at + V(0, 1, 0), UP, 10, 48, 0.55, 1.2, at.Y)
		Scars.crack(foot, 8, 6, 360)
	end
	START.Pillar = function(model, root, dir, time)
		local look = of(model)
		local floor = root.Position.Y - 3
		local foot = V(root.Position.X, floor, root.Position.Z)
		Sfx.play(look.sound.inhale, root.Position)
		-- The fist goes in, and the floor cracks from it towards the enemy.
		Tempo.after(time * 0.3, function()
			Stone.puff(look, foot + dir * 1.8, 5, 1.6, 16)
			Scars.crack(facing(foot + dir * 1.8, dir), 7, 1, 8)
			Stone.loosen(look, foot + dir * 5, 4, 9, 2.6, time * 0.7)
			if yours(model) then Fx.kick(0.25) end
		end)
		if yours(model) then Director.coil(model, dir, time) end
	end
	LOOK.Pillar = function(c)
		if os.clock() - (answered[c.model] or -9) < 0.3 then return end -- the server's answer came first and drew it
		local look = of(c.model)
		local dir = c.cf.LookVector * FLAT
		local spot = (c.foot * CFrame.new(0, 0, -9)).Position
		local foe = Stone.near(spot, 5.6, c.model)
		if foe then spot = underfoot(foe, spot.Y) end
		local foot = facing(spot, dir)
		local r: Raised = { col = Stone.column(look, foot, WIDE, TALL), foot = foot, t = 0, taken = false, foe = foe }
		raised[c.model] = r
		breakOut(look, foot)
		-- Under somebody it waits, knee-high, for the blow to be confirmed; it never grows through them.
		Tempo.run(1.1, function(_, dt)
			if r.taken then return end
			r.t += dt
			if foe and r.t < 0.2 then r.col.set(0.9 * math.min(1, r.t / 0.05)); return end
			if foe then r.taken = true; r.col.stop(); return end -- no blow came: it goes back down
			r.col.set(TALL * 0.92 * Stone.out(math.min(1, r.t / 0.11)))
			if r.t > 0.42 then r.taken = true; r.col.shatter(dir * 4, 17); Stone.puff(look, spot, 10, 3.4, 26); Sfx.play("crumble", spot) end
		end)
	end
	LAND.Pillar = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		local spot = if victim then underfoot(victim, floor) else V(at.X, floor, at.Z)
		local r = raised[by]
		answered[by] = os.clock()
		local col: Stone.Column
		local foot = facing(spot, dir)
		if r and not r.taken and ((r.foot.Position - spot) * FLAT).Magnitude < 2.4 then
			col, foot, r.taken = r.col, r.foot, true
		else
			if r and not r.taken then r.taken = true; r.col.stop() end
			col = Stone.column(look, foot, WIDE, TALL)
			breakOut(look, foot)
		end
		raised[by] = nil
		Sfx.play(look.sound.crack, at, 0.85)
		Wind.star(look, V(spot.X, at.Y - 0.6, spot.Z), 8, hold)
		if yours(by) or (victim and yours(victim)) then
			Fx.kick(0.4)
			Sky.dim(0.14, hold + 0.1, 0.4)
			Tempo.after(hold, function() Fx.kick(1) end)
		end
		-- Its head stays under the body for as long as the body rises, then the whole thing comes apart.
		local t, broken, top = 0, false, 0
		Tempo.run(0.62, function(_, dt)
			if broken then return end
			t += dt
			local under = if victim then Anim.where(victim).Y - floor - 1.5 else TALL
			if t < hold then top = math.max(top, math.clamp(under - 0.2, 1.2, 3)); col.set(top); return end
			local want = math.min(TALL * 0.94, TALL * 0.94 * Stone.out(math.min(1, (t - hold) / 0.2)))
			top = math.max(top, if victim then math.min(want, math.max(top, under)) else want)
			col.set(top)
			if t > hold + 0.27 then
				broken = true
				col.shatter(dir * 3, 18)
				Sfx.play("crumble", spot)
				Wind.dust(look, CFrame.new(spot + V(0, top * 0.6, 0)) * UPWARD, 10, 3.4, 22, 120, 1, 0.2)
			end
		end)
		Tempo.after(hold, function()
			Stone.puff(look, spot, 12, 3.2, 40)
			Stone.shards(look, spot + V(0, 2, 0), UP, 10, 70, 0.4, 1, floor)
			Wind.streaks(look, CFrame.new(spot + V(0, 1, 0)) * UPWARD, 12, 3.4, 8, 70, 0.3)
			Stone.heave(foot, 6.5, 1.5, 0.34)
		end)
		if victim then
			Stone.lands(victim, "PillarThrown", floor, 0.34, 0.6, function(p)
				Stone.dent(look, p, dir, 4)
				if yours(by) or yours(victim) then Fx.kick(0.6) end
			end)
		end
	end
	STOPPED.Pillar = function(by, foe, at, dir, floor)
		local r = raised[by]
		answered[by] = os.clock()
		-- It breaks against the guard, knee-high, on the side it came from.
		local col
		if r and not r.taken then
			r.taken, col = true, r.col
		else
			local spot = underfoot(foe, floor) - dir * 2.4
			col = Stone.column(of(by), facing(spot, dir), WIDE * 0.8, TALL)
			breakOut(of(by), facing(spot, dir))
		end
		local t = 0
		Tempo.run(0.14, function(_, dt) t += dt; col.set(math.min(1.9, 0.9 + t * 30)) end, function() col.shatter(-dir * 8, 9) end)
		stopped("PillarStopped", 1.2, 0.8, 5)(by, foe, at, dir, floor)
	end

	------------------------------------------------------------ Stone Shot
	local held: { [Model]: Forms.Rock } = setmetatable({}, { __mode = "k" }) :: any
	START.StoneShot = function(model, root, dir, time)
		local look = of(model)
		local floor = root.Position.Y - 3
		Sfx.play(look.sound.inhale, root.Position, 1.15)
		-- The stamp, and the boulder jumps out of its own hole to the height of the fist.
		Tempo.after(time * 0.34, function()
			local foot = V(root.Position.X, floor, root.Position.Z)
			local hole = foot + dir * 3.2
			Sfx.play("thump", foot, 1.1)
			Stone.puff(look, foot, 6, 1.8, 20)
			Stone.ring(hole, 1.7, 5, 1.7, 0.8, rnd())
			Stone.shards(look, hole, UP, 6, 26, 0.5, 0.7, floor)
			if yours(model) then Fx.kick(0.3) end
			if held[model] then held[model].stop() end
			local rock = Forms.rock(3.6)
			held[model] = rock
			local turn = rnd() * 3
			Tempo.run(time * 0.66 + 0.25, function(k)
				if held[model] ~= rock then return end
				local q = math.min(1, k * (time * 0.66 + 0.25) / (time * 0.55))
				local p = V(root.Position.X, floor - 1.6 + 5 * Stone.out(q), root.Position.Z) + dir * 3.1
				rock.set(facing(p, dir) * CFrame.Angles(turn - 2.4 * q, 0.5, 0))
			end, function() rock.stop(); if held[model] == rock then held[model] = nil end end)
		end)
	end
	LOOK.StoneShot = function(c)
		local look = of(c.model)
		local dir = c.cf.LookVector * FLAT
		local floor = c.foot.Position.Y
		if held[c.model] then held[c.model].stop(); held[c.model] = nil end
		local fist = c.cf * CFrame.new(0, 0.6, -3)
		-- The punch: the boulder's skin comes off backwards, a ring of dust stays where the fist was.
		Stone.shards(look, fist.Position, dir * 0.3 + V(0, 0.4, 0), 9, 40, 0.9, 0.8, floor)
		for j = 0, 1 do Wind.arc(look, fist, { r0 = 1.4, r1 = 4.2, from = j / 2, sweep = 0.52, spin = 0.2, wide = 0.7, time = 0.22, back = -1.5 }) end
		Wind.dust(look, fist * CFrame.Angles(0, math.pi, 0), 8, 2.2, 26, 60, 0.6, 0.15)
		Scars.slab((c.foot * CFrame.new(-0.6, 0, 2.7)).Position, -dir, 2.6, 0.6) -- the back foot digs in
		Scars.crack(c.foot, 4, 3, 200)
		-- Behind the boulder the floor is ripped open along its way, as far as the first body.
		local far = 34
		for _, m in Anim.bodies() do
			local to = (Anim.where(m) - c.cf.Position) * FLAT
			local along = to:Dot(dir)
			if m ~= c.model and along > 0 and (to - dir * along).Magnitude < 3.5 then far = math.min(far, along - 2) end
		end
		if far > 7 then
			local groove = Scars.groove((c.foot * CFrame.new(0, 0, -4)).Position, 1.5)
			local last = 0
			Tempo.run(far / 110, function(k)
				local d = 4 + (far - 4) * k
				local at = (c.foot * CFrame.new(0, 0, -d)).Position
				groove(at)
				if d - last > 3.6 then
					last = d
					for _, s in { -1, 1 } do Wind.dust(look, facing(at + V(0, 0.4, 0), dir) * CFrame.Angles(0.35, -s * 1.1, 0), 2, 2.2, 26, 24, 0.7, 0.1) end
					Scars.slab(at + c.cf.RightVector * (if math.floor(d) % 2 == 0 then 1.5 else -1.5), c.cf.RightVector * (if math.floor(d) % 2 == 0 then 1 else -1), 1.6, 0.6)
				end
			end)
		end
	end
	LAND.StoneShot = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		Sfx.play(look.sound.crack, at)
		Wind.star(look, at, 6.5, hold)
		Tempo.after(hold, function()
			-- The boulder goes to pieces on the chest and most of it carries on.
			Stone.shards(look, at, dir + V(0, 0.25, 0), 14, 72, 0.45, 1.5, floor)
			Stone.shards(look, at, V(0, 1, 0) - dir * 0.4, 6, 34, 0.7, 1.1, floor)
			Wind.dust(look, facing(at, dir), 12, 3, 44, 40, 0.8, 0.15)
		end)
		if victim and (yours(by) or yours(victim)) then
			Fx.kick(0.35)
			Tempo.after(hold, function() Fx.kick(0.7) end)
		end
		if victim then Wind.tumble(look, victim, floor, dir, "StoneStruck", 0.42, 0.44, 0.7) end
	end
	STOPPED.StoneShot = stopped("StoneShotStopped", 0.6, 1.6, 7)

	made = { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
	return made
end
