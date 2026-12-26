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
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Fxs = script.Parent.Parent
local Anim = require(Fxs.Anim)
local Card = require(Fxs.Card)
local Cine = require(Fxs.Cine)
local Director = require(Fxs.Director)
local Forms = require(Fxs.Forms)
local Fx = require(Fxs.Fx)
local Grand = require(Fxs.Grand)
local Moves = require(ReplicatedStorage.Shared.rules.Moves)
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
-- The floor under somebody, also when they are in the air.
local function under(root: BasePart): number
	for i = 0, 5 do -- Scars.ground looks eight studs down, and gives the height back when it finds nothing
		local from = root.Position - V(0, i * 8, 0)
		local _, _, y = Scars.ground(from)
		if y ~= from.Y then return math.min(y, root.Position.Y - 2.6) end
	end
	return root.Position.Y - 3
end
local function underfoot(m: Model, floor: number): Vector3
	local p = Anim.where(m)
	return V(p.X, floor, p.Z)
end

-- How far ahead of the striker a move comes down: on an enemy who stands closer than its usual spot, as in
-- the rules. Asked when the blow lands. c.foes are the enemies' bodies; without them, everybody else.
local function ahead(id: string, c: any): number
	local m, foes = Moves.ById[id], {}
	for _, body in Anim.bodies() do
		if body ~= c.model and (not c.foes or table.find(c.foes, body)) then
			local p = Anim.where(body)
			table.insert(foes, { x = p.X, z = p.Z })
		end
	end
	local at, dir = c.cf.Position, c.cf.LookVector
	return Moves.ahead(m, at.X, at.Z, dir.X, dir.Z, foes) or m.shape.range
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
	-- As tall as it has to be for a body in the air, and never up through the one who raises it.
	local function tall(foe: Model?, floor: number): number return if foe then math.clamp(Anim.where(foe).Y - floor + 6, TALL, 17) else TALL end
	local function clear(spot: Vector3, by: Model, dir: Vector3): Vector3
		return spot + dir * math.clamp(4.4 - ((spot - Anim.where(by)) * FLAT):Dot(dir), 0, 1.4)
	end
	local function breakOut(look: Palette.Look, foot: CFrame)
		local at = foot.Position
		Stone.ring(at, 4.6, 5, 2.7, 0.42, rnd())
		Stone.puff(look, at, 14, 3.4, 34)
		Stone.shards(look, at + V(0, 1, 0), UP, 10, 48, 0.55, 1.2, at.Y)
		Scars.crack(foot, 8, 3, 360)
	end
	START.Pillar = function(model, root, dir, time)
		local look = of(model)
		local floor = under(root)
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
		local spot = (c.foot * CFrame.new(0, 0, -ahead("Pillar", c))).Position
		local foe = Stone.near(spot, 5.6, c.model, c.foes)
		if foe then spot = clear(underfoot(foe, spot.Y), c.model, dir) end
		local foot = facing(spot, dir)
		local r: Raised = { col = Stone.column(look, foot, WIDE, tall(foe, spot.Y)), foot = foot, t = 0, taken = false, foe = foe }
		raised[c.model] = r
		breakOut(look, foot)
		-- Under somebody it waits, knee-high, for the blow to be confirmed; it never grows through them.
		Tempo.run(1.1, function(_, dt)
			if r.taken then return end
			r.t += dt
			if foe and r.t < 0.2 then r.col.set(0.9 * math.min(1, r.t / 0.05)); return end
			if foe then r.taken = true; r.col.stop(); return end -- no blow came: it goes back down
			r.col.set(TALL * 0.92 * Stone.out(math.min(1, r.t / 0.11)))
			if r.t > 0.42 then r.taken = true; r.col.shatter(dir * 4, 25); Stone.puff(look, spot, 10, 3.4, 26); Sfx.play("crumble", spot) end
		end)
	end
	LAND.Pillar = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		local spot = if victim then clear(underfoot(victim, floor), by, dir) else V(at.X, floor, at.Z)
		local r = raised[by]
		answered[by] = os.clock()
		local col: Stone.Column
		local foot = facing(spot, dir)
		if r and not r.taken and ((r.foot.Position - spot) * FLAT).Magnitude < 2.4 then
			col, foot, r.taken = r.col, r.foot, true
		else
			if r and not r.taken then r.taken = true; r.col.stop() end
			col = Stone.column(look, foot, WIDE, tall(victim, floor))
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
			local most = tall(victim, floor) * 0.94
			local want = math.min(most, most * Stone.out(math.min(1, (t - hold) / 0.2)))
			top = math.max(top, if victim then math.min(want, math.max(top, under)) else want)
			col.set(top)
			if t > hold + 0.27 then
				broken = true
				col.shatter(dir * 4, 27)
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
				Stone.puff(look, p, 12, 2.6, 30); Sfx.play("thump", p, 0.8)
				Stone.shards(look, p + V(0, 0.4, 0), UP, 4, 26, 0.9, 0.8, floor)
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
		Tempo.run(0.14, function(_, dt) t += dt; col.set(math.min(1.9, 0.9 + t * 30)) end, function() col.shatter(-dir * 8, 14) end)
		stopped("PillarStopped", 1.2, 0.8, 5)(by, foe, at, dir, floor)
	end

	------------------------------------------------------------ Stone Shot
	local held: { [Model]: Forms.Rock } = setmetatable({}, { __mode = "k" }) :: any
	START.StoneShot = function(model, root, dir, time)
		local look = of(model)
		local floor = under(root)
		Sfx.play(look.sound.inhale, root.Position, 1.15)
		-- The stamp, and the boulder jumps out of its own hole to the height of the fist.
		Tempo.after(time * 0.34, function()
			local foot = V(root.Position.X, floor, root.Position.Z)
			local hole = foot + dir * 3.2
			Sfx.play("thump", foot, 1.1)
			Stone.puff(look, foot, 6, 1.8, 20)
			Stone.ring(hole, 1.8, 4, 1.9, 0.8, rnd())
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
		Scars.crack(c.foot, 4, 2, 200)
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
				if d - last > 4.4 then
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
		-- The boulder stays in their arms, carries them a few studs and goes to pieces.
		local rock = Forms.rock(3.2)
		local turn = rnd() * 3
		Tempo.run(hold + 0.17, function(k)
			local on = if victim then Anim.where(victim) else at
			rock.set(facing(on - dir * 1.5 + V(0, -0.2, 0), dir) * CFrame.Angles(turn - k * 1.6, 0.6, 0), 1)
		end, function()
			rock.stop()
			local on = (if victim then Anim.where(victim) else at) - dir * 1.4
			Sfx.play("crumble", on, 1.2)
			Stone.shards(look, on, dir + V(0, 0.45, 0), 12, 62, 0.55, 1.5, floor)
			Stone.shards(look, on, UP - dir * 0.4, 5, 32, 0.7, 1.1, floor)
			Wind.dust(look, facing(on, dir), 12, 3, 40, 50, 0.8, 0.15)
			if yours(by) or yours(victim) then Fx.kick(0.7) end
		end)
		if yours(by) or yours(victim) then Fx.kick(0.4) end
		if victim then Wind.tumble(look, victim, floor, dir, "StoneStruck", 0.52, 0.56, 0.76) end
	end
	STOPPED.StoneShot = stopped("StoneShotStopped", 0.6, 1.6, 7)

	------------------------------------------------------------ Quake
	START.Quake = function(model, root, dir, time)
		local look = of(model)
		local foot = V(root.Position.X, under(root), root.Position.Z)
		Sfx.play(look.sound.inhale, foot, 0.9)
		Stone.loosen(look, foot, 11, 18, 4.5, time)
		Tempo.after(time * 0.28, function() -- off the floor
			Stone.puff(look, foot, 8, 2.4, 26)
			Scars.crack(facing(foot, dir), 3.5, 2, 360)
			Sfx.play("dash", foot, 0.7)
		end)
	end
	-- The drum: a pit under the fists and rings of floor that run out to `reach`.
	local function drum(look: Palette.Look, foot: CFrame, reach: number, pit: number)
		local at = foot.Position
		Stone.ring(at, pit, 7, pit * 0.72, 0.6, rnd())
		Scars.crack(foot, reach * 0.8, 4, 360)
		Stone.puff(look, at, 16, 4, 60)
		Stone.shards(look, at + V(0, 0.8, 0), UP, 16, 56, 0.6, 1.5, at.Y)
		local n = math.floor((reach - pit) / 2.8)
		for i = 1, n do
			local r = pit + 1.4 + (i - 1) * 2.8
			Tempo.after(i * 0.035, function()
				Stone.heave(foot * CFrame.Angles(0, i * 0.4, 0), r, 1.6 - 0.7 * i / n, 0.3)
				if i % 2 == 0 then
					for j = 1, Quality.n(8) do
						local a = foot * CFrame.Angles(0, j / 8 * math.pi * 2 + i, 0)
						Wind.dust(look, a * CFrame.new(0, 0.4, -r) * CFrame.Angles(0.5, 0, 0), 1, 3, 26, 30, 0.8, 0.2)
					end
				end
			end)
		end
	end
	LOOK.Quake = function(c)
		drum(of(c.model), c.foot, 15, 4)
		if yours(c.model) then Fx.kick(0.9) end
	end
	-- From the air it is one fist, and all of it goes into one hole.
	AIR.Quake = "QuakeAir"
	LOOK.QuakeAir = function(c)
		local look = of(c.model)
		local foot = c.foot * CFrame.new(0, 0, -1)
		Wind.streaks(look, CFrame.new(foot.Position + V(0, 13, 0)) * UPWARD:Inverse(), 12, 2.4, 7, 60, 0.2)
		drum(look, foot, 15, 5.4)
		Stone.teeth(look, foot, { { -4.6, 2.4, 4.6, 1.9, -0.7, 0.4, 0.03 }, { 4.8, 2, 4.2, 1.8, 0.75, 0.4, 0.05 }, { -3.4, -4.2, 3.8, 1.7, -0.5, -0.6, 0.06 }, { 3.6, -4, 4.4, 1.8, 0.5, -0.6, 0.04 } }, 0.9)
		if yours(c.model) then Fx.kick(1.1) end
	end
	LAND.Quake = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		local spot = if victim then underfoot(victim, floor) else V(at.X, floor, at.Z)
		Sfx.play(look.sound.crack, at, 0.8)
		Wind.star(look, V(at.X, floor + 1, at.Z), 5.5, hold)
		-- One tile under them jumps higher than all the others.
		local foot = facing(spot, dir)
		local color, made = Scars.ground(spot)
		local tile = Stone.block(look, V(5, 2.4, 4.6))
		tile.Color, tile.Material = color, made
		Tempo.run(0.5, function(k)
			local h = if k < 0.3 then 1.6 * Stone.out(k / 0.3) else 1.6 * (1 - ((k - 0.3) / 0.7) ^ 2)
			tile.CFrame = foot * CFrame.new(0, h - 1.4, 0) * CFrame.Angles(0.42 * math.min(1, k * 4), 0, 0)
		end, function() tile:Destroy() end)
		Tempo.after(hold, function()
			Stone.puff(look, spot, 8, 2.6, 24)
			Stone.shards(look, spot + V(0, 0.5, 0), UP + dir * 0.4, 7, 44, 0.5, 1.1, floor)
		end)
		if victim then
			if yours(by) or yours(victim) then Tempo.after(hold, function() Fx.kick(0.8) end) end
			Stone.lands(victim, "QuakeTossed", floor, 0.36, 0.5, function(p) Stone.dent(look, p, dir, 3) end)
			Tempo.after(hold + 0.62, function() Stone.puff(look, underfoot(victim, floor), 6, 2, 14) end)
		end
	end
	STOPPED.Quake = stopped("QuakeStopped", 0.4, 2, 5)

	------------------------------------------------------------ Fault Line
	START.FaultLine = function(model, root, dir, time)
		local look = of(model)
		local foot = V(root.Position.X, under(root), root.Position.Z)
		Sfx.play(look.sound.inhale, foot, 0.85)
		Stone.loosen(look, foot + dir * 6, 3, 8, 2, time)
		-- The floor already knows where it will open.
		Tempo.after(time * 0.4, function() Scars.crack(facing(foot + dir * 2, dir), 16, 1, 3) end)
		if yours(model) then Director.coil(model, dir, time) end
	end
	LOOK.FaultLine = function(c)
		local look = of(c.model)
		local floor = c.foot.Position.Y
		local n, gap, time = 9, 3.2, 0.2
		Stone.puff(look, (c.foot * CFrame.new(0, 0, -2)).Position, 9, 2.6, 30)
		Stone.ring((c.foot * CFrame.new(0, 0, -1.4)).Position, 2.6, 3, 2.2, 0.55, rnd())
		-- Dark all the way down, with a little heat left in it.
		local pit = Grand.part(V(1, 0.08, 1), look.ink[5]:Lerp(Color3.new(), 0.6), Enum.Material.Ground)
		local glow = Grand.part(V(0.3, 0.1, 1), look.ink[2], Enum.Material.Neon)
		local host = Grand.holder(c.foot)
		pit.Parent, glow.Parent = host, host
		local long = 2 + n * gap
		Tempo.run(1.5, function(k)
			local open = math.min(1, k * 1.5 / time)
			local shut = Stone.smooth(Stone.part(k, 0.72, 1))
			pit.Size, glow.Size = V(2.2 * (1 - shut) + 0.02, 0.08, long * open + 0.1), V(0.5 * (1 - k) + 0.01, 0.1, long * open + 0.1)
			pit.CFrame = c.foot * CFrame.new(0, 0.03, -1.5 - long * open / 2)
			glow.CFrame, glow.Transparency = pit.CFrame + V(0, 0.03, 0), math.clamp(k * 1.6, 0, 1)
		end, function() host:Destroy() end)
		if yours(c.model) then Fx.kick(0.6) end
		for i = 1, n do
			Tempo.after(time * i / n, function()
				local line = c.foot * CFrame.new(0, 0, -1 - i * gap)
				local at = line.Position
				local big = 0.8 + 0.5 * i / n
				-- Both lips of the crack stand up and lean away from it.
				local lip = if i % 2 == 0 then 1 else -1
				-- (not beside a body: the slab would hide them when they come down)
				if not Stone.near(at, 4.6, c.model) then Scars.slab((line * CFrame.new(lip * (2.1 + rnd() * 0.3), 0, rnd() - 0.5)).Position, line.RightVector * lip, 3.6 * big, 0.75) end
				Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, 2, 3 * big, 30, 26, 0.8, 0.15)
				Stone.shards(look, at, UP, 2, 34 + i * 3, 0.35, 1, floor)
				-- Teeth in the gap, but never through somebody: the blow on a body draws its own.
				if i % 2 == 0 and not Stone.near(at, 4, c.model) then
					local s = if i % 4 == 0 then 1 else -1
					Stone.teeth(look, line, { { s * 0.5, 0, 5 * big, 1.9, s * 0.25, 0.3 }, { -s * 1.1, 1.2, 3.2 * big, 1.4, -s * 0.5, 0.3, 0.03 } }, 0.7)
				end
			end)
		end
	end
	LAND.FaultLine = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		local spot = if victim then underfoot(victim, floor) else V(at.X, floor, at.Z)
		Sfx.play(look.sound.crack, at, 0.9)
		Wind.star(look, at - V(0, 0.8, 0), 6.5, hold)
		local side = dir:Cross(UP)
		-- One tooth takes them under the ribs from the side and stays under them no longer than the hold.
		Stone.teeth(look, facing(spot - side * 2.2 - dir * 0.4, dir), { { 0, 0, 5.4, 2.4, 0.55, 0.1 }, { -1.5, 0.9, 3.4, 1.7, -0.2, 0.3, 0.02 }, { -0.8, -1.4, 2.8, 1.5, -0.1, -0.5, 0.03 } }, 0.8)
		if victim and (yours(by) or yours(victim)) then
			Fx.kick(0.4)
			Sky.dim(0.12, hold + 0.08, 0.3)
			Tempo.after(hold, function() Fx.kick(0.9) end)
		end
		Tempo.after(hold, function()
			Stone.shards(look, spot + V(0, 1, 0), UP * 1.4 + side * 0.5, 9, 60, 0.45, 1.2, floor)
			Stone.puff(look, spot, 8, 2.8, 26)
		end)
		if victim then Stone.lands(victim, "FaultThrown", floor, 0.38, 0.58, function(p) Stone.dent(look, p, dir, 3) end) end
	end
	STOPPED.FaultLine = stopped("FaultLineStopped", 0.4, 1.8, 6)

	------------------------------------------------------------ Bulwark
	-- The wall itself belongs to the arena; this is the floor giving birth to it.
	START.Bulwark = function(model, root, dir, time)
		local look = of(model)
		local foot = V(root.Position.X, under(root), root.Position.Z)
		Sfx.play(look.sound.inhale, foot, 1.2)
		Stone.puff(look, foot + dir * 2, 4, 1.8, 14)
		Scars.crack(facing(foot + dir * 2, dir), 4, 2, 60)
	end
	LOOK.Bulwark = function(c)
		local look = of(c.model)
		local foot = c.foot * CFrame.new(0, 0, -7)
		local floor = c.foot.Position.Y
		for i = -3, 3 do
			local at = (foot * CFrame.new(i * 1.9, 0, 0)).Position
			Tempo.after(math.abs(i) * 0.02, function()
				Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, 2, 3, 26, 50, 0.8, 0.15)
				if i % 2 ~= 0 then Stone.shards(look, at + V(0, 2, 0), UP - c.cf.LookVector * 0.2, 3, 38, 0.4, 0.9, floor) end
			end)
		end
		-- Splinters stand up along both faces and at the ends, like the frame of a gate.
		Stone.teeth(look, foot, {
			{ -6.4, 0.6, 2.8, 1.7, -0.6, 0.3 }, { 6.4, 0.6, 3.1, 1.7, 0.6, 0.3, 0.01 }, { -3.6, 2.2, 3.6, 1.7, -0.2, 0.7, 0.03 }, { 4.2, 2.2, 3.4, 1.7, 0.25, 0.7, 0.03 },
			{ -2, -2, 1.9, 1.2, -0.1, -0.7, 0.04 }, { 2.6, -2, 2.1, 1.2, 0.1, -0.7, 0.04 },
		}, 1.6)
		Stone.heave(c.foot, 4.4, 1, 0.26, 70)
		if yours(c.model) then Fx.kick(0.6) end
	end
	LAND.Bulwark = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		Sfx.play(look.sound.crack, at, 1.05)
		Wind.star(look, at + V(0, 0.6, 0), 5, hold)
		Tempo.after(hold, function()
			Stone.shards(look, at, dir + UP * 0.8, 8, 46, 0.45, 1, floor)
			Wind.dust(look, facing(at, dir + UP * 0.3), 6, 2.6, 30, 40, 0.7, 0.15)
		end)
		if victim then
			if yours(by) or yours(victim) then Tempo.after(hold, function() Fx.kick(0.6) end) end
			Wind.tumble(look, victim, floor, dir, "BulwarkBumped", 0.44, 0.46, 0.7)
		end
	end
	STOPPED.Bulwark = stopped("BulwarkStopped", 0.2, 1.8, 5)

	------------------------------------------------------------ Strikes
	-- The floor answers every one of them, a little louder each time.
	LOOK.EarthStrike1 = function(c)
		local look = of(c.model)
		local at = c.foot * CFrame.new(0, 0, -2.6)
		Stone.heave(at, 1.9, 0.7, 0.24)
		Wind.dust(look, CFrame.new(at.Position + V(0, 0.4, 0)) * UPWARD, 4, 1.8, 18, 80, 0.5, 0.15)
		Wind.arc(look, c.cf * CFrame.new(0.4, 0.9, -1.2) * CFrame.Angles(0, math.pi / 2, 0), { r0 = 2.4, r1 = 2.9, from = 0.1, sweep = 0.34, spin = -1.4, wide = 0.55, time = 0.18 })
	end
	LOOK.EarthStrike2 = function(c)
		local look = of(c.model)
		Wind.arc(look, c.cf * CFrame.new(0, 0.5, -0.8) * UPWARD, { r0 = 2.4, r1 = 3, from = 0.75, sweep = 0.36, spin = 1.5, wide = 0.55, time = 0.18 })
		Wind.dust(look, c.foot * CFrame.new(0, 0.4, 1.6) * CFrame.Angles(0.35, math.pi, 0), 4, 1.7, 20, 40, 0.5, 0.15)
		Stone.shards(look, (c.foot * CFrame.new(0, 0.4, 1.4)).Position, UP - c.cf.LookVector, 3, 20, 0.4, 0.6, c.foot.Position.Y)
	end
	LOOK.EarthStrike3 = function(c)
		local look = of(c.model)
		Stone.heave(c.foot, 3, 1, 0.24, 130)
		Tempo.after(0.04, function() Stone.heave(c.foot, 5, 1.3, 0.26, 90) end)
		Stone.puff(look, (c.foot * CFrame.new(0, 0, -1.6)).Position, 5, 2, 24)
		Scars.slab((c.foot * CFrame.new(-0.4, 0, 2.6)).Position, -c.cf.LookVector, 2.2, 0.55)
	end
	LOOK.EarthStrike4 = function(c)
		local look = of(c.model)
		local foot = c.foot * CFrame.new(0, 0, -3.4)
		Stone.teeth(look, foot, { { -2.5, 0.6, 5, 2, -0.42, 0.25, 0.01 }, { 2.5, 0.6, 5.6, 2.1, 0.42, 0.25 }, { 0, 2.9, 4.4, 1.9, 0, 0.6, 0.03 } }, 0.7)
		Stone.ring(foot.Position, 2.8, 5, 2, 0.6, rnd())
		Stone.puff(look, foot.Position, 8, 2.6, 28)
		Stone.shards(look, foot.Position + V(0, 0.6, 0), UP, 8, 46, 0.35, 1, foot.Position.Y)
		if yours(c.model) then Fx.kick(0.4) end
	end
	-- In the air there is no floor to answer: only stone dust off the fist, and the last blow points down.
	for i = 1, 3 do
		AIR["EarthStrike" .. i] = "EarthStrikeAir" .. i
		LOOK["EarthStrikeAir" .. i] = function(c)
			local look = of(c.model)
			Wind.arc(look, c.cf * CFrame.new(0, 0.5, -1) * CFrame.Angles(0, if i == 2 then 0 else math.pi / 2, 0) * (if i == 2 then UPWARD else CFrame.identity), { r0 = 2.2, r1 = 3, from = 0.1, sweep = 0.36, spin = -1.5, wide = 0.55, time = 0.18 })
			Wind.dust(look, c.cf * CFrame.new(0, 0.3, -2), 4, 1.7, 22, 50, 0.45, 0.2)
			Stone.shards(look, (c.cf * CFrame.new(0, 0.3, -2)).Position, c.cf.LookVector, 3, 26, 0.6, 0.55, c.foot.Position.Y)
		end
	end
	AIR.EarthStrike4 = "EarthStrikeAir4"
	LOOK.EarthStrikeAir4 = function(c)
		local look = of(c.model)
		Wind.streaks(look, c.cf * CFrame.new(0, 2, -1.6) * CFrame.Angles(-1.2, 0, 0), 9, 1.8, 6, 60, 0.2)
		Stone.shards(look, (c.cf * CFrame.new(0, -0.4, -2)).Position, c.cf.LookVector * 0.5 - UP, 7, 44, 0.45, 0.9, c.foot.Position.Y)
		Wind.dust(look, c.cf * CFrame.new(0, 0, -2) * CFrame.Angles(-1.1, 0, 0), 6, 2.2, 34, 40, 0.5, 0.15)
	end
	local function strike(size: number, chips: number, kick: number, pitch: number)
		return function(by: Model, at: Vector3, dir: Vector3, floor: number, victim: Model?, hold: number)
			local look = of(by)
			Sfx.play("thump", at, pitch)
			Wind.star(look, at, size, hold)
			Tempo.after(hold, function()
				Stone.shards(look, at, dir + UP * 0.5, chips, 34, 0.6, 0.6, floor)
				if victim then Wind.dust(look, facing(underfoot(victim, floor) + V(0, 0.4, 0), dir), 3, 1.7, 18, 60, 0.5, 0.15) end
			end)
			if yours(by) or yours(victim) then Fx.kick(kick) end
		end
	end
	LAND.EarthStrike1 = strike(4.2, 3, 0.15, 1.15)
	LAND.EarthStrike2 = strike(4.4, 3, 0.18, 1.05)
	LAND.EarthStrike3 = strike(5.4, 6, 0.35, 0.92)
	LAND.EarthStrike4 = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		strike(7, 9, 0.4, 0.8)(by, at, dir, floor, victim, hold)
		Sfx.play(look.sound.crack, at, 0.95)
		Tempo.after(hold, function()
			Wind.streaks(look, CFrame.new(at) * UPWARD, 7, 1.6, 5, 50, 0.22)
			if yours(by) or yours(victim) then Fx.kick(0.6) end
		end)
		if victim then Stone.lands(victim, "EarthUprooted", floor, 0.3, 0.52, function(p) Stone.dent(look, p, dir, 2) end) end
	end

	-- The airborne versions carry their act's own name.
	LAND.EarthStrike1Air, LAND.EarthStrike2Air, LAND.EarthStrike3Air = LAND.EarthStrike1, LAND.EarthStrike2, LAND.EarthStrike3
	LAND.EarthStrike4Air = function(by, at, dir, floor, victim, hold)
		local look = of(by)
		strike(8, 8, 0.4, 0.75)(by, at, dir, floor, victim, hold)
		Sfx.play(look.sound.crack, at, 0.85)
		if not victim then return end
		-- The floor they hit, whenever it comes: a ring of it stands up round the body.
		local came = false
		Tempo.run(0.9, function(k)
			if came or k * 0.9 < hold or Anim.where(victim).Y > floor + 3.4 then return end
			came = true
			local spot = underfoot(victim, floor)
			Stone.ring(spot, 3.6, 5, 2, 0.6, rnd())
			Scars.crack(facing(spot, dir), 6, 3, 360)
			Stone.puff(look, spot, 12, 3, 40)
			Stone.shards(look, spot + V(0, 0.5, 0), UP, 8, 48, 0.6, 1.2, floor)
			Sfx.play("slam", spot, 0.9)
			if yours(by) or yours(victim) then Fx.kick(1) end
		end)
	end
	for _, id in { "Pillar", "StoneShot", "Quake", "FaultLine", "Bulwark" } do
		START[id .. "Air"], LAND[id .. "Air"], STOPPED[id .. "Air"] = START[id], LAND[id], STOPPED[id]
	end

	------------------------------------------------------------ Ultimates
	-- The films are in scenes/Earth.luau. Here: the breath before them, and the blow when nobody was there.
	for id, name in { Upheaval = "Upheaval", Colossus = "Colossus", Mountainfall = "Mountainfall" } do
		START[id] = function(model, root, dir, time)
			local look = of(model)
			local foot = V(root.Position.X, under(root), root.Position.Z)
			local near = Players.LocalPlayer.Character
			-- In a duel the close-up is for both; in a larger fight only for the one who does it.
			local mine = yours(model) or (#Anim.bodies() <= 2 and near and (near:GetPivot().Position - root.Position).Magnitude < 26)
			Sfx.play(look.sound.inhale, root.Position, 0.7)
			Stone.loosen(look, foot, 9, 16, 5, time)
			Tempo.after(time * 0.26, function()
				Scars.crack(facing(foot, dir), 8, 3, 360)
				Stone.puff(look, foot, 8, 2.4, 22)
				Sfx.play("thump", foot, 0.8)
				if yours(model) then Fx.kick(0.4) end
			end)
			if mine then
				Director.face(model, dir, time + 0.06, math.min(0.42, time * 0.55))
				Cine.open(time + 0.3)
				Card.show(name, look.ink[3], time)
				Sky.veil(look.ink[4], 0.06, 0.16, time + 0.4, 0.5)
			end
		end
	end
	-- On an onlooker's screen a hit does not sweep these away as it does for the two in the scene, so
	-- each waits a moment for the scene of the one who struck, and gives way to it whenever it begins.
	local function nobody(c: any, fn: () -> ())
		Tempo.after(0.08, function() if not Cine.active(c.model) then fn() end end)
	end
	LOOK.Upheaval = function(c)
		local look = of(c.model)
		nobody(c, function()
			drum(look, c.foot, 20, 5)
			for i = 1, 2 do
				Tempo.after(i * 0.07, function()
					if Cine.active(c.model) then return end
					local list = {}
					for j = 1, 4 do
						local a = j / 4 * math.pi * 2 + i * 0.8
						table.insert(list, { math.sin(a) * i * 7, math.cos(a) * i * 7, 5 + i * 2, 2 + i * 0.5, math.sin(a) * 0.5, math.cos(a) * 0.5, rnd() * 0.04 })
					end
					Stone.teeth(look, c.foot, list, 0.8)
				end)
			end
			Sfx.play("slam", c.foot.Position, 0.7)
			if yours(c.model) then Fx.kick(1.2) end
		end)
	end
	LOOK.Colossus = function(c)
		local look = of(c.model)
		-- It stands beside him, not between him and his own camera.
		local side = c.foot * CFrame.new(10, 0, 0)
		local place = facing(side.Position, (c.foot * CFrame.new(0, 0, -13)).Position - side.Position)
		local at = c.foot * CFrame.new(0, 0, -13)
		nobody(c, function()
			local g = Stone.giant(look, place.Position, 1.7)
			local struck, gone = false, false
			Tempo.run(1, function(k)
				if gone then return end
				if Cine.active(c.model) then gone = true; g.stop(); return end
				local up, hit = Stone.out(math.min(1, k * 6)), Stone.part(k, 0.13, 0.22) ^ 2
				g.pose(place * CFrame.Angles(0.12 * up - 0.5 * hit, 0, 0), V(-1.4, 11 - 10 * hit, -1 - 8 * hit), V(1.4, 11 - 10 * hit, -1 - 8 * hit), up)
				if hit >= 1 and not struck then
					struck = true
					drum(look, at, 11, 5)
					Sfx.play("slam", at.Position, 0.65)
					if yours(c.model) then Fx.kick(1.2) end
				end
			end, function()
				if gone then return end
				g.crumble(c.cf.LookVector * 8, c.foot.Position.Y)
				Stone.puff(look, place.Position + V(0, 4, 0), 12, 5, 24)
				Sfx.play("crumble", place.Position)
			end)
		end)
	end
	LOOK.Mountainfall = function(c)
		local look = of(c.model)
		local at = c.foot * CFrame.new(0, 0, -ahead("Mountainfall", c))
		nobody(c, function()
			local rock = Stone.hill(look, at.Position, 13)
			local gone = false
			Tempo.run(0.22, function(k)
				if gone then return end
				if Cine.active(c.model) then gone = true; rock.stop(); return end
				rock.set(at * CFrame.new(0, 48 - 42 * k * k, 0) * CFrame.Angles(k * 0.2, k, 0))
			end, function()
				if gone then return end
				rock.shatter(V(0, 8, 0), 44, at.Position.Y)
				drum(look, at, 14, 6)
				Stone.shards(look, at.Position + V(0, 4, 0), UP, 10, 60, 0.9, 2, at.Position.Y)
				Sfx.play("slam", at.Position, 0.6)
				if yours(c.model) then Fx.kick(1.3) end
			end)
		end)
	end

	made = { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
	return made
end
