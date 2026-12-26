--!strict
-- Fire's ultimates as films (format: Cine.luau, examples: Scenes.luau). Only the Fire stream edits this file.
-- Cine.add with an id that already has a scene replaces it.
-- The fighters do the hitting; serpent, sun and wings are how big their fists have become. During a
-- blow nothing stands between the lens and the two bodies.
local Fx = script.Parent.Parent
local Fire = require(Fx.looks.FireKit)
local Cine = require(Fx.Cine)
local Epic = require(Fx.Epic)
local Shake = require(Fx.Fx)
local Grand = require(Fx.Grand)
local Palette = require(Fx.Palette)
local Paths = require(Fx.Paths)
local Scars = require(Fx.Scars)
local Sfx = require(Fx.Sfx)
local Sky = require(Fx.Sky)
local Tempo = require(Fx.Tempo)
local Wind = require(Fx.Wind)
type Set = Cine.Set
local V, UPWARD = Vector3.new, Grand.UPWARD
local FLAT = V(1, 0, 1)
local out, mix, span, through = Paths.out, Paths.mix, Paths.span, Paths.through
local facing = Fire.facing
local function smooth(k: number): number return k * k * (3 - 2 * k) end

-- One of the film's blows: held for `hold`, then fire out of the back.
local function blow(s: Set, dir: Vector3, hold: number, big: number, n: number)
	Fire.through(s.bag.look, s.to():Lerp(s.from(), 0.25), dir, hold, big, n)
	Sfx.play("slam", s.to(), 1)
	Shake.kick(0.3)
	Tempo.after(hold, function() Shake.kick(0.5 * big) end)
end
-- The end of every one of them: the floor breaks under the victim and stays broken.
local function ruin(s: Set, r: number)
	local look, at = s.bag.look, s.b
	Cine.white()
	Wind.star(look, at + V(0, 1.6, 0), r * 1.2, 0.12)
	Tempo.after(0.06, function()
		for i = 0, 1 do Grand.shock(CFrame.new(at + V(0, 0.5 + i * 1.6, 0)) * UPWARD, "Fire", r * (5 - i * 1.6), 0.5, 0.15) end
		Fire.crown(look, at, r * 0.55, 8, r * 1.5, r * 0.34, 0.5, 0.8)
		Fire.crown(look, at + s.side * 0.1, r * 1.1, 5, r * 0.8, r * 0.22, 0.42, 1.4)
		Fire.scorch(look, at, r * 1.05)
		Scars.crack(facing(at, s.dir), r * 1.7, 7, 360)
		for i = 1, 7 do local a = facing(at, s.dir) * CFrame.Angles(0, i * 0.9 + 0.2, 0); Scars.slab((a * CFrame.new(0, 0, -r * 0.72)).Position, a.LookVector, r * 0.42, 0.75) end
		Scars.rubble(at, Vector3.yAxis, 7, 58, 1.8)
		for i = 1, 5 do local a = i * 1.257; Epic.burn(at + V(math.cos(a), 0, math.sin(a)) * r * 0.9, "Fire", 3, 3) end
		Grand.smoke(CFrame.new(at + V(0, 1, 0)) * UPWARD, 9, 4.5, 26, 70, 1.6)
		Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, 14, 3.4, 40, 84, 1)
	end)
	Sfx.play("FireUlt", at, 0.8); Sfx.play("EarthUlt", at, 1)
	Shake.kick(1.6)
end

---------------------------------------------------------------- Inferno
-- Both fists into the floor. What was under it takes the enemy up, a second one strikes across,
-- and then he goes up after them himself and brings them down with his own hands.
Cine.add("Inferno", {
	length = 2.4, beats = { 0.6, 1.1, 1.6, 2.2 }, stand = 25,
	rise = { { 0, 0 }, { 1.6, 13 }, { 2.2, 0 } }, lift = { { 0, 0 }, { 1.6, 14 }, { 2.2, 0 } },
	path = function(who, t, s)
		local reach = (s.b - s.a) * FLAT
		if who == "caster" then
			local up = reach - s.dir * 3 + V(0, 13.2, 0)
			if t < 1.32 then return Vector3.zero end
			if t < 1.58 then local k = span(t, 1.32, 1.58); return Vector3.zero:Lerp(up * FLAT, k) + V(0, 13.2 * out(k), 0) end
			if t < 2 then return up + V(0, 0.8 * span(t, 1.58, 2), 0) + s.dir * 1.2 * smooth(span(t, 1.9, 2)) end
			return (reach - s.dir * 2.2) + V(0, 14 * (1 - span(t, 2, 2.2) ^ 2), 0)
		end
		if t < 0.6 then return Vector3.zero end
		if t < 1.1 then return V(0, 9.5 * out(span(t, 0.6, 1.06)), 0) end
		if t < 1.6 then
			local k = span(t, 1.1, 1.58)
			return s.dir * (4.5 * math.sin(k * math.pi)) + V(0, 9.5 + 4 * out(k), 0)
		end
		if t < 2 then return V(0, 13.5 + 0.8 * span(t, 1.6, 2), 0) end
		return V(0, 14.3 * (1 - span(t, 2, 2.2) ^ 2), 0)
	end,
	caster = { { 0, 0.6, act = "InfernoCast" } },
	victim = { { 0, 0.6, act = "InfernoCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- fists in the floor, eyes over them
			return s.a + s.dir * (6.5 - 1.2 * k) + s.side * (3.4 - 0.6 * k) + V(0, 1, 0), s.from() + V(0, 0.1, 0) + s.dir * 0.6, -8, 6 - 3 * k
		end },
		{ t = 0.34, cam = function(k, s) -- along the crack to their feet
			return s.b - s.dir * (7 - 1.5 * k) + s.side * (4 + k) + V(0, 0.9, 0), s.b + V(0, 2.6, 0), 8, -4
		end },
		{ t = 0.6, cam = function(k, s) -- up with them
			return s.b + s.side * (10.5 + 3 * out(k)) - s.dir * (5 - 2 * k) + V(0, 1 + 3 * k, 0), s.to() - V(0, 1, 0), 10, 5 - 3 * k
		end },
		{ t = 1.04, cam = function(k, s) -- the second one, from the far side
			local a = -0.2 + 0.5 * k
			return s.b + (s.side * math.cos(a) - s.dir * math.sin(a)) * (15 - 3 * k) + V(0, 7 + 2 * k, 0), s.to():Lerp(s.b + V(0, 10, 0), 0.3), 6, -8 + 6 * k
		end },
		{ t = 1.54, cam = function(k, s) -- fist and body, held against the sky
			local mid = s.from():Lerp(s.to(), 0.55)
			return mid + s.side * (9 - 2.2 * k) - s.dir * (1.4 + k) + V(0, -1.6, 0), mid + V(0, 0.4, 0), -4 - 4 * k, -7 + 4 * k
		end },
		{ t = 1.97, cam = function(k, s) -- down with them
			return s.b + s.side * 9 - s.dir * 5 + V(0, math.max(2.4, s.to().Y - s.b.Y + 3), 0), s.to() - V(0, 3, 0), 14, 8
		end },
		{ t = 2.17, cam = function(k, s)
			return s.b + s.side * (9 + 7 * out(k)) - s.dir * 5 + V(0, 1.4 + 2.4 * k, 0), s.b - s.dir * 1 + V(0, 2 + 1.4 * k, 0), 12 - 6 * k, 3 * (1 - k)
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local look = Palette.of("Fire", s.caster)
			s.bag.look = look
			Sky.veil(look.ink[4], 0.1, 0.1, 2.2, 0.7)
			Sfx.play(look.sound.crack, s.a, 0.7)
			Shake.kick(0.6)
			-- light runs along the floor to the enemy's feet
			local n, last = 0, s.a + s.dir * 1.5
			Tempo.run(0.48, function(k)
				local here = mix(s.a + s.dir * 1.5, s.b, k)
				if (here - last).Magnitude > math.max(1.6, s.gap / 7) then
					n += 1
					Fire.scorch(look, (here + last) / 2, 1.1, (here - last).Magnitude + 1.6, s.dir)
					Fire.tongue(look, facing(here + s.side * (if n % 2 == 0 then 0.7 else -0.7), (s.dir * 0.7 + V(0, 1, 0)).Unit), 2.4, 1.1, 0.3, 0.01)
					Scars.slab(here + s.side * (if n % 2 == 0 then 1.4 else -1.4), s.side * (if n % 2 == 0 then 1 else -1), 1.5, 0.6)
					last = here
				end
			end)
		end },
		{ 0.4, function(s: Set) -- the first one starts deep, so that its head meets them on the beat
			local foot = s.b
			local far = foot - s.side * 1.8
			local path = through({ far - V(0, 18, 0), far - V(0, 9, 0), far - V(0, 1.4, 0), far + V(0, 4.6, 0), far + V(0, 9, 0) + s.dir * 4, far + s.dir * 11 + V(0, 11, 0), far + s.dir * 15, far + s.dir * 14 - V(0, 16, 0) })
			Grand.serpent("Fire", path, 1.05, 1.35)
			Shake.kick(0.5)
		end },
		{ 0.6, function(s: Set)
			local look = s.bag.look
			Wind.star(look, s.to() - V(0, 1.4, 0), 6, 0.08)
			Sfx.play(look.sound.crack, s.b); Sfx.play("slam", s.b, 0.8); Sfx.play("FireUlt", s.b, 1.15)
			Fire.crown(look, s.b, 2.4, 7, 5.5, 2, 0.4, 1)
			Fire.scorch(look, s.b, 4)
			for i = 1, 5 do local a = facing(s.b, s.dir) * CFrame.Angles(0, i * 1.257, 0); Scars.slab((a * CFrame.new(0, 0, -3.6)).Position, a.LookVector, 2.6, 0.85) end
			Scars.rubble(s.b, Vector3.yAxis, 5, 46, 1.6)
			Wind.dust(look, CFrame.new(s.b + V(0, 0.4, 0)) * UPWARD, 9, 2.8, 30, 84, 0.8)
			Shake.kick(1.1)
			-- the second comes up behind him, looks over his shoulder, and strikes past him
			local back = s.a - s.dir * 9 - s.side * 3
			local up = through({ back - V(0, 13, 0), back - s.dir * 2 + V(0, 3, 0), back - s.dir + V(0, 13, 0), back + s.dir * 4 + V(0, 14, 0) })
			local on = through({ back + s.dir * 4 + V(0, 14, 0), s.b - s.side * 1.6 + V(0, 11, 0), s.b + s.dir * 13 - s.side * 5 + V(0, 13, 0), s.b + s.dir * 22 - s.side * 9 + V(0, 3, 0), s.b + s.dir * 23 - s.side * 9 - V(0, 14, 0) })
			Grand.serpent("Fire", function(k)
				if k < 0.3 then return up(out(k / 0.3)) end
				if k < 0.46 then return mix(up(1), up(1) - s.dir * 1.6 + V(0, 1, 0), smooth((k - 0.3) / 0.16)) end
				return on(((k - 0.46) / 0.54) ^ 1.15)
			end, 0.86, 1.5)
		end },
		{ 1.1, function(s: Set)
			local look = s.bag.look
			Wind.star(look, s.to(), 7, 0.1)
			Sfx.play(look.sound.crack, s.b, 0.9); Sfx.play("slam", s.to(), 0.85)
			Fire.fan(look, facing(s.to() + s.dir * 2.6, s.dir), 4, 34, 8, 2.2, 0.3, 1)
			Grand.sparks(facing(s.to(), s.dir), "Fire", 22, 100, 34, 30, 0.7)
			Shake.kick(1)
		end },
		{ 1.34, function(s: Set) -- off the ground after them
			local look = s.bag.look
			Fire.crown(look, s.a, 1.6, 5, 5, 1.8, 0.34, 0.8)
			Scars.crack(facing(s.a, s.dir), 5, 5, 360)
			Wind.dust(look, CFrame.new(s.a + V(0, 0.4, 0)) * UPWARD, 7, 2.2, 26, 82, 0.7)
			Fire.stream(look, s.caster, "RightFoot", 0.24, 1.2, -Vector3.yAxis)
			Sfx.play("dash", s.a, 0.8)
		end },
		{ 1.6, function(s: Set) blow(s, (s.dir + V(0, 0.2, 0)).Unit, 0.26, 2, 6) end },
		{ 1.98, function(s: Set)
			local look = s.bag.look
			Sfx.play("dash", s.b, 0.5)
			Fire.stream(look, s.victim, "UpperTorso", 0.2, 1.3, Vector3.yAxis)
			for i = 0, 1 do Tempo.after(i * 0.07, function() Wind.arc(look, CFrame.new(s.to()) * UPWARD, { r0 = 1.5, r1 = 6, from = i * 0.4, sweep = 0.86, spin = 0.6, wide = 0.8, time = 0.3, dark = i == 1 }) end) end
		end },
		{ 2.2, function(s: Set) ruin(s, 7) end },
	},
})
return Cine
