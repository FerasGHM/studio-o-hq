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
local Fire = require(script.Parent.FireKit)
local Anim = require(Fx.Anim)
local Aura = require(Fx.Aura)
local Card = require(Fx.Card)
local Cine = require(Fx.Cine)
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
local Moves = require(game:GetService("ReplicatedStorage").Shared.rules.Moves)
local Players = game:GetService("Players")
type Look = Palette.Look
local V, rnd, UPWARD = Vector3.new, math.random, Grand.UPWARD

local function yours(m: Model?): boolean return m ~= nil and Players.LocalPlayer.Character == m end
local facing, level, limb, past, apart, column = Fire.facing, Fire.level, Fire.limb, Fire.past, Fire.apart, Fire.column

return function(Epic: any)
	local LOOK, AIR, START, LAND, STOPPED = {} :: any, {} :: any, {} :: any, {} :: any, {} :: any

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
			Grand.shock(CFrame.new(foot + V(0, 0.4, 0)) * UPWARD, "Fire", 8.5, 0.3)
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
			if victim then Wind.tumble(look, victim, floor, dir, "EmberCarried", 0.44, 0.5, 0.72) end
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
			-- behind him as the lens sees it, whoever is watching
			local off = (foot - workspace.CurrentCamera.CFrame.Position) * V(1, 0, 1)
			column(look, foot + (if off.Magnitude > 1 then off.Unit else dir) * 2.6, 1.6, 11, 0.36)
			Fire.scorch(look, foot + dir, 3)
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
				Fire.tongue(look, facing(limb(c.model, "RightFoot") + side * s * 0.6 - dir * 0.8, (side * s * 0.2 + V(0, 0.1, 0) - dir).Unit), 7, 1.9, 0.18, 0.9)
				if n % 2 == 1 then
					-- rings he has gone through hang behind him
					Wind.arc(look, facing(limb(c.model, "RightFoot") - dir * 2, dir), { r0 = 1.2, r1 = 3.4, from = n * 0.19, sweep = 0.8, spin = 0.6, wide = 0.5, time = 0.26, dark = n % 4 == 1 })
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
	---------------------------------------------------------------- Ultimates: the breath before, and a miss
	-- When it connects, the film in scenes/Fire.luau takes over from here.
	local function call(name: string, model: Model, root: BasePart, dir: Vector3, time: number, insert: number)
		local look = Palette.of("Fire", model)
		local near = Players.LocalPlayer.Character
		Sfx.play(look.sound.inhale, root.Position, 0.75)
		for i = 0, 2 do
			Tempo.after(i * time * 0.22, function() Wind.arc(look, CFrame.new(root.Position - V(0, 2.4 - i * 1.2, 0)) * UPWARD, { r0 = 8 - i, r1 = 1.4, from = i / 3, sweep = 0.42, spin = 1.8, wide = 0.6, time = time * 0.55, dark = i == 1 }) end)
		end
		if yours(model) or (near and #Anim.bodies() <= 2 and (near:GetPivot().Position - root.Position).Magnitude < 26) then -- a bystander in a bigger fight keeps their own camera
			Director.face(model, dir, time + 0.06, insert)
			Cine.open(time + 0.3)
			Card.show(name, look.ink[3], time)
			Sky.veil(look.ink[4], 0.1, 0.16, time + 0.4, 0.5)
		end
	end
	START.Inferno = function(model, root, dir, time)
		call("Inferno", model, root, dir, time, 0.46)
		local look = Palette.of("Fire", model)
		for _, name in { "RightHand", "LeftHand" } do Fire.stream(look, model, name, time, 0.6, Vector3.yAxis) end
	end
	LOOK.Inferno = function(c)
		local look = Palette.of("Fire", c.model)
		local dir = c.cf.LookVector
		Aura.surge(c.model, 1.4)
		Fire.crown(look, c.foot.Position + dir * 1.5, 2, 6, 6, 2, 0.4, 0.9)
		Scars.crack(c.foot * CFrame.new(0, 0, -1.5), 8, 5, 120)
		Shake.kick(if yours(c.model) then 0.9 else 0.3)
		-- the floor opens along the way he looks
		for i = 1, 4 do
			Tempo.after(0.06 + i * 0.05, function()
				if Cine.active(c.model) then return end -- the film draws its own
				local at = (c.foot * CFrame.new((i % 2 - 0.5) * 2, 0, -i * 5)).Position
				Fire.scorch(look, at, 2, 6, dir)
				Fire.crown(look, at, 1, 3, 5 + i, 2, 0.34, 0.5)
			end)
		end
	end

	START.Sunfall = function(model, root, dir, time)
		call("Sunfall", model, root, dir, time, 0.6)
		-- a first small sun between his palms
		local sun = Grand.sun("Fire", 0.32)
		Tempo.run(time, function(k)
			local at = (limb(model, "RightHand") + limb(model, "LeftHand")) / 2 + V(0, 0.2, 0)
			sun.set(at, if k < 0.75 then math.min(1, k * 2) else math.max(0, 1 - (k - 0.75) * 6))
		end, sun.stop)
	end
	LOOK.Sunfall = function(c)
		local look = Palette.of("Fire", c.model)
		Aura.surge(c.model, 1.6)
		Fire.crown(look, c.foot.Position, 2, 7, 6, 2, 0.4, 0.9)
		Fire.scorch(look, c.foot.Position, 3.4)
		Grand.shock(CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, "Fire", 30, 0.45)
		Scars.crack(c.foot, 7, 6, 360)
		Wind.dust(look, CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, 10, 3, 34, 84, 0.9)
		-- caught nobody: it falls all the same, where the rules let it land: on somebody who stands
		-- closer than its usual spot, or there. Teams are not known here, so a friend counts too.
		local def, foes = Moves.ById.Sunfall, {}
		for _, m in Anim.bodies() do
			local lying = Anim.doing(m)
			if m ~= c.model and m.Parent and lying ~= "lie" and lying ~= "ko" then
				local p = m:GetPivot().Position
				table.insert(foes, { x = p.X, z = p.Z })
			end
		end
		local from, dir = c.cf.Position, c.cf.LookVector
		local ahead = Moves.ahead(def, from.X, from.Z, dir.X, dir.Z, foes) or def.shape.range
		Tempo.after(0.16, function()
			if Cine.active(c.model) then return end
			local at = (c.foot * CFrame.new(0, 0, -ahead)).Position
			local sun = Grand.sun("Fire", 4)
			Tempo.run(0.34, function(k) sun.set(at + V(0, 34 * (1 - k * k) + 2, 0), math.min(1, k * 3)) end, function()
				sun.stop()
				column(look, at, 4, 16, 0.5)
				Fire.scorch(look, at, 7)
				Scars.crack(facing(at, c.cf.LookVector), 10, 6, 360)
				Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Fire", 44, 0.5)
				Sfx.play("EarthUlt", at, 1)
				if yours(c.model) then Shake.kick(1.2) end
			end)
		end)
	end
	START.Firebird = function(model, root, dir, time)
		call("Firebird", model, root, dir, time, 0.34)
		local look = Palette.of("Fire", model)
		for _, name in { "RightLowerArm", "LeftLowerArm" } do Fire.stream(look, model, name, time, 0.7, (V(0, 0.5, 0) - dir).Unit) end
	end
	LOOK.Firebird = function(c)
		local look = Palette.of("Fire", c.model)
		local dir = c.cf.LookVector
		Aura.ghosts(c.model, 6)
		Fire.fan(look, facing(c.foot.Position + V(0, 0.8, 0), (V(0, 0.5, 0) - dir).Unit), 4, 34, 6, 2, 0.3)
		Fire.scorch(look, c.foot.Position, 3)
		Scars.crack(c.foot, 6, 5, 360)
		-- the wings are his; without a catch they carry on alone and up
		local last = c.root.Position
		Fire.bird(function(k)
			if k < 0.45 then if c.root.Parent then last = c.root.Position end; return last end
			local u = (k - 0.45) / 0.55
			return last + dir * 34 * u + V(0, 34 * u * u, 0)
		end, 1, 0.8, function() return Cine.active(c.model) end)
	end

	---------------------------------------------------------------- In the air
	-- Calls `fn` with the place on the floor when `m` gets there, if it does within `most` seconds.
	local function touchdown(m: Model, floor: number, high: number, most: number, fn: (Vector3) -> ())
		local done = false
		Tempo.run(most, function()
			if done or not m.Parent or Cine.active(m) then return end
			local at = Anim.where(m)
			if at.Y - floor < high then done = true; fn(level(at, floor)) end
		end)
	end
	-- The floor under a body thrown straight down.
	local function spiked(look: Look, at: Vector3, dir: Vector3, r: number)
		Fire.crown(look, at, r * 0.6, 6, r * 1.5, r * 0.5, 0.34, 1)
		Grand.shock(CFrame.new(at + V(0, 0.4, 0)) * UPWARD, "Fire", r * 5, 0.36)
		Fire.scorch(look, at, r)
		Scars.crack(facing(at, dir), r * 2, 6, 360)
		for i = 1, 4 do local a = facing(at, dir) * CFrame.Angles(0, i * 1.57 + 0.5, 0); Scars.slab((a * CFrame.new(0, 0, -r * 1.1)).Position, a.LookVector, r * 0.5, 0.7) end
		Scars.rubble(at, Vector3.yAxis, 4, 40, 1.4)
		Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, 9, 2.6, 30, 82, 0.8)
		Sfx.play("EarthHeavy", at, 1, 0.9)
	end
	local function drop(by: Model, at: Vector3, dir: Vector3, floor: number, victim: Model?, hold: number, big: number)
		local look = Palette.of("Fire", by)
		Fire.through(look, at, (V(0, -1, 0) + dir * 0.6).Unit, hold, big, 4)
		local mine = yours(by) or (victim ~= nil and yours(victim))
		if mine then
			Shake.kick(0.5)
			Sky.dim(0.16, hold + 0.1, 0.35)
		end
		if not victim then return end
		Tempo.after(hold, function()
			Fire.stream(look, victim, "UpperTorso", 0.2, 1.2, Vector3.yAxis)
			touchdown(victim, floor, 2.6, 0.7, function(foot)
				spiked(look, foot, dir, 2 + big)
				if mine then Shake.kick(1.2) end
			end)
		end)
	end

	START.EmberRushAir = function(model, root, dir, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position, 1.3)
		Fire.stream(look, model, "RightFoot", time, 0.8, Vector3.yAxis)
	end
	LOOK.EmberRushAir = function(c)
		local look = Palette.of("Fire", c.model)
		Aura.ghosts(c.model, 5)
		Sfx.play(look.sound.rush, c.cf.Position, 1.1)
		-- the half circle the heel came down on, on the far side of the two of them for whoever watches
		local far = if (workspace.CurrentCamera.CFrame.Position - c.cf.Position):Dot(c.cf.RightVector) > 0 then -2.6 else 2.6
		local plane = c.cf * CFrame.new(far, 0.4, -0.4) * CFrame.Angles(0, -math.pi / 2, 0)
		Wind.arc(look, plane, { r0 = 3.6, r1 = 5, from = 0.28, sweep = 0.44, spin = 0.9, wide = 2.2, time = 0.3, dark = true })
		Wind.arc(look, plane * CFrame.new(0, 0, 0.1), { r0 = 3.5, r1 = 4.8, from = 0.28, sweep = 0.4, spin = 0.9, wide = 1, time = 0.28 })
		Fire.stream(look, c.model, "RightFoot", 0.26, 1.2, (V(0, 1, 0) - c.cf.LookVector * 0.6).Unit)
		touchdown(c.model, c.foot.Position.Y, 3.4, 0.6, function(foot)
			Scars.crack(facing(foot, c.cf.LookVector), 5, 4, 360)
			Wind.dust(look, CFrame.new(foot + V(0, 0.3, 0)) * UPWARD, 7, 2.2, 24, 82, 0.7)
			Sfx.play("thump", foot, 1)
		end)
	end
	LAND.EmberRushAir = function(by, at, dir, floor, victim, hold) drop(by, at, dir, floor, victim, hold, 1.5) end
	STOPPED.EmberRushAir = STOPPED.EmberRush

	START.FlareBurstAir = function(model, root, _, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position)
		local sun = Grand.sun("Fire", 0.9)
		Tempo.run(time, function(k) sun.set((limb(model, "RightHand") + limb(model, "LeftHand")) / 2, k ^ 0.6) end, sun.stop)
		for i = 0, 2 do
			Tempo.after(i * time * 0.22, function()
				Wind.arc(look, CFrame.new(root.Position) * CFrame.Angles(i * 1.3, i * 2, 0), { r0 = 7, r1 = 1.4, from = i / 3, sweep = 0.4, spin = 2.2, wide = 0.6, time = time * 0.5, dark = i == 1 }, function() return CFrame.new(limb(model, "UpperTorso")) * CFrame.Angles(i * 1.3, i * 2, 0) end)
			end)
		end
	end
	LOOK.FlareBurstAir = function(c)
		local look = Palette.of("Fire", c.model)
		local at = c.cf.Position
		Aura.surge(c.model, 0.8)
		Sfx.play(look.sound.rush, at, 0.8)
		-- a flower of fire, open away from the lens, so that he stands in front of it
		local back = facing(at, (at - workspace.CurrentCamera.CFrame.Position).Unit)
		local n = Quality.n(9)
		for i = 1, n do
			local a = back * CFrame.Angles(0, 0, i / n * math.pi * 2 + math.random() * 0.3) * CFrame.Angles(1.25, 0, 0)
			-- none towards the one who is hit: they stay in the clear
			if a.LookVector:Dot(c.cf.LookVector) < 0.2 then Fire.tongue(look, a * CFrame.new(0, 0, -2.6), 7 + math.random() * 3, 2.4, 0.34, 0.6, math.random() * 0.03) end
		end
		-- the ring of the burst, standing behind him like the flower
		Wind.arc(look, back * CFrame.new(0, 0, -2.5), { r0 = 2, r1 = 8, from = 0, sweep = 0.9, spin = 0.5, wide = 0.7, time = 0.26, dark = true })
		Grand.sparks(c.cf * UPWARD, "Fire", 24, 100, 180, 20, 0.7)
		Grand.light(at, look.ink[3], 44, 7, 0.5)
		if c.cf.Position.Y - c.foot.Position.Y < 9 then
			Fire.scorch(look, c.foot.Position, 4.5)
			Scars.crack(c.foot, 6, 5, 360)
			Wind.dust(look, CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, 9, 2.6, 38, 86, 0.8)
		end
	end
	LAND.FlareBurstAir = LAND.FlareBurst
	STOPPED.FlareBurstAir = STOPPED.FlareBurst

	LOOK.CinderKickAir = function(c)
		local look = Palette.of("Fire", c.model)
		Aura.surge(c.model, 0.6)
		Sfx.play(look.sound.rush, c.cf.Position, 1.3)
		for i = 0, 2 do
			Tempo.after(i * 0.13, function()
				local function at() return CFrame.new(Anim.where(c.model) - V(0, 0.6, 0)) * c.cf.Rotation * UPWARD * CFrame.Angles(0.2, 0, 0) end
				Wind.arc(look, at(), { r0 = 3.6, r1 = 5, from = i * 0.33, sweep = 0.7, spin = 2.4, wide = 1.7 - i * 0.2, time = 0.24, dark = i % 2 == 0 }, at)
				Wind.arc(look, at() * CFrame.new(0, 0, 0.15), { r0 = 3.4, r1 = 4.7, from = i * 0.33, sweep = 0.6, spin = 2.4, wide = 0.7, time = 0.22 }, at)
			end)
		end
		Fire.stream(look, c.model, "RightFoot", 0.4, 0.9, -c.cf.LookVector)
	end
	LAND.CinderKickAir = function(by, at, dir, _, _, hold) Fire.through(Palette.of("Fire", by), at, (dir + V(0, 0.3, 0)).Unit, hold, 0.9, 2) end
	STOPPED.CinderKickAir = function(by, foe, at, dir, floor)
		local look = Palette.of("Fire", by)
		Wind.star(look, at, 3.6, 0.06)
		Sfx.play(look.sound.crack, at, 1.3)
		Anim.freeze(foe, 0.05, 0.2)
		if yours(by) or yours(foe) then Shake.kick(0.3) end
		apart(by, foe, dir, floor, look, 0.8, 0.8)
	end

	START.CometDriveAir = function(model, root, _, time)
		local look = Palette.of("Fire", model)
		Sfx.play(look.sound.inhale, root.Position, 0.85)
		local sun = Grand.sun("Fire", 1.2)
		Tempo.run(time, function(k) sun.set((limb(model, "RightFoot") + limb(model, "LeftFoot")) / 2 - V(0, 0.5, 0), k ^ 0.7) end, sun.stop)
	end
	LOOK.CometDriveAir = function(c)
		local look = Palette.of("Fire", c.model)
		local floor = c.foot.Position.Y
		Aura.ghosts(c.model, 7)
		Aura.surge(c.model, 0.8)
		Sfx.play(look.sound.rush, c.cf.Position, 0.7)
		local sun = Grand.sun("Fire", 1.6)
		local down, owed = false, 0
		Tempo.run(0.42, function(_, dt)
			if down or not c.root.Parent then return end
			local feet = (limb(c.model, "RightFoot") + limb(c.model, "LeftFoot")) / 2
			sun.set(feet - V(0, 0.8, 0), 1)
			owed += dt
			if owed > 0.05 then
				owed = 0
				local back = -c.root.AssemblyLinearVelocity
				back = if back.Magnitude > 5 then back.Unit else Vector3.yAxis
				Fire.tongue(look, facing(Anim.where(c.model) + back * 1.5 + c.cf.RightVector * (math.random() - 0.5) * 2, back), 7, 2, 0.24, 0.4)
			end
		end, sun.stop)
		touchdown(c.model, floor, 3.6, 0.42, function(foot)
			down = true
			sun.stop()
			spiked(look, foot + c.cf.LookVector * 1.4, c.cf.LookVector, 4)
			column(look, foot + c.cf.LookVector * 2, 2.4, 10, 0.36)
			if yours(c.model) then Shake.kick(1.2) end
		end)
	end
	LAND.CometDriveAir = function(by, at, dir, floor, victim, hold) drop(by, at, dir, floor, victim, hold, 1.8) end

	return { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
end
