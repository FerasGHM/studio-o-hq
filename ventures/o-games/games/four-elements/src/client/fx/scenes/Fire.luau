--!strict
-- Fire's ultimates as films (format: Cine.luau, examples: Scenes.luau). Only the Fire stream edits this file.
-- Cine.add with an id that already has a scene replaces it.
-- The fighters do the hitting; serpent, sun and wings are how big their fists have become. During a
-- blow nothing stands between the lens and the two bodies.
local Fx = script.Parent.Parent
local Fire = require(Fx.looks.FireKit)
local Cine = require(Fx.Cine)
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
		Fire.crown(look, at + s.side * 0.1, r * 1.1, 4, r * 0.8, r * 0.22, 0.42, 1.4)
		Fire.scorch(look, at, r * 1.05)
		Scars.crack(facing(at, s.dir), r * 1.7, 7, 360)
		for i = 1, 7 do local a = facing(at, s.dir) * CFrame.Angles(0, i * 0.9 + 0.2, 0); Scars.slab((a * CFrame.new(0, 0, -r * 0.72)).Position, a.LookVector, r * 0.42, 0.75) end
		Scars.rubble(at, Vector3.yAxis, 7, 58, 1.8)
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
			return s.b - s.dir * (5 - 1.5 * k) + s.side * (7.5 + k) + V(0, 0.9, 0), s.b - s.dir * 1.2 + V(0, 2.6, 0), 8, -4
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
			Fire.serpent(path, 1.05, 1.35)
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
			Fire.serpent(function(k)
				if k < 0.3 then return up(out(k / 0.3)) end
				if k < 0.46 then return mix(up(1), up(1) - s.dir * 1.6 + V(0, 1, 0), smooth((k - 0.3) / 0.16)) end
				return on(((k - 0.46) / 0.54) ^ 1.15)
			end, 0.86, 1.5)
		end },
		{ 1.1, function(s: Set)
			local look = s.bag.look
			Wind.star(look, s.to(), 7, 0.1)
			Sfx.play(look.sound.crack, s.b, 0.9); Sfx.play("slam", s.to(), 0.85)
			Fire.fan(look, facing(s.to() + s.dir * 2.6, s.dir), 3, 34, 8, 2.2, 0.3, 1)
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

---------------------------------------------------------------- Sunfall
-- He goes up and holds a sun over his head. The enemy has to catch it, and is pressed into the
-- floor under it until he comes down through the middle.
local SUN = 8.5
Cine.add("Sunfall", {
	length = 2.8, beats = { 1.9, 2.5 }, stand = 34,
	rise = { { 0, 0 }, { 1, 15 }, { 2.5, 0 } }, lift = { { 0, 0 }, { 2.8, 0 } },
	path = function(who, t, s)
		if who == "victim" then -- bounced off the floor by the last blow, and down again
			local k = span(t, 2.52, 2.8)
			return V(0, 3.2 * math.sin(k * math.pi), 0)
		end
		if t < 0.2 then return Vector3.zero end
		if t < 2.26 then return V(0, 15 * out(span(t, 0.2, 0.95)) + 1.6 * span(t, 1.62, 2.1), 0) - s.dir * 1.5 * smooth(span(t, 1.3, 1.6)) end
		local reach = (s.b - s.a) * FLAT - s.dir * 2.2
		local k = span(t, 2.26, 2.5)
		return (-s.dir * 1.5):Lerp(reach, k) + V(0, 16.6 * (1 - k ^ 1.8), 0)
	end,
	caster = { { 0, 0.2, act = "SunfallRise" }, { 1.24, 0.38, act = "SunfallThrow" } },
	victim = { { 0, 1.9, act = "SunfallCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- he leaves the floor
			return s.a + s.side * (8 - k) + s.dir * (1 + 2 * k) + V(0, 1, 0), s.from() + V(0, 0.6, 0), 4, -6 + 3 * k
		end },
		{ t = 0.6, cam = function(k, s) -- the one below, and what stands over him
			return s.b + s.dir * (12 + 1.5 * k) + s.side * (5.5 - 2 * k) + V(0, 1.1, 0), mix(s.a, s.b, 0.4) + V(0, 13 + 3 * k, 0), 22, 6 - 5 * k
		end },
		{ t = 1.28, cam = function(k, s) -- his face, before he lets it go
			return s.from() + s.dir * (6 - 0.8 * k) + s.side * 2.4 - V(0, 1.2, 0), s.from() + V(0, 1.4, 0), -10, 7
		end },
		{ t = 1.58, cam = function(k, s) -- past his shoulder, all the way down
			return s.from() - s.dir * (5 + k) + s.side * 15 + V(0, 2, 0), mix(s.from(), s.b, 0.35 + 0.4 * k) + V(0, 2, 0), 18, -8 + 4 * k
		end },
		{ t = 1.84, cam = function(k, s) -- under it with the one who holds it
			return s.b + s.side * (10.5 - 1.5 * k) + s.dir * (4 - 3 * k) + V(0, 1.5, 0), s.b + V(0, 4.6 - 1.4 * k, 0), 6, 5 - 4 * k
		end },
		{ t = 2.28, cam = function(k, s) -- and he comes after it
			return s.b + s.side * 19 - s.dir * 6 + V(0, 2.2, 0), s.b + V(0, 10 - 5 * k, 0), 14, -4
		end },
		{ t = 2.48, cam = function(k, s)
			return s.b + s.side * (12 + 12 * out(k)) - s.dir * 6 + V(0, 1.6 + 3.4 * k, 0), s.b - s.dir + V(0, 2.4 + 2 * k, 0), 12 - 4 * k, 3 * (1 - k)
		end },
	},
	acts = {
		{ 0, function(s: Set)
			s.bag.look = Palette.of("Fire", s.caster)
			Sfx.play("FireGather", s.a, 0.7)
			Fire.stream(s.bag.look, s.caster, "RightFoot", 0.6, 1.1, -Vector3.yAxis)
		end },
		{ 0.34, function(s: Set)
			local look = s.bag.look
			-- Made at half its size and shown at double: the flames on its skin keep the size it was
			-- made with, and at full size they hide the two fighters and fill the screen.
			local sun, of = Grand.sun("Fire", SUN * 0.5), SUN * 0.5
			s.bag.sun = sun
			Sky.veil(look.ink[4], 0.05, 0.5, 1.9, 0.6)
			-- What the sun gives them: both stay lit however dark the sky behind it gets.
			local lit = { Grand.holder(CFrame.new(s.from())), Grand.holder(CFrame.new(s.b)) }
			for _, host in lit do
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = look.ink[2]:Lerp(Color3.new(1, 1, 1), 0.4), 17, 0, false, host
			end
			Tempo.run(2.2, function(k)
				local t = 0.34 + k * 2.2
				if s.bag.sun ~= sun then return end
				-- over the shoulder nearer the lens: a light behind a body would only darken it
				for i, host in lit do
					local on = if i == 1 then s.from() else s.to()
					host.Position = on + (workspace.CurrentCamera.CFrame.Position - on).Unit * 4 + V(0, if i == 1 then 2.5 else 5, 0);
					(host:FindFirstChildOfClass("PointLight") :: PointLight).Brightness = 1.3 * span(t, 0.34, 0.7) * (1 - span(t, 2.4, 2.54))
				end
				local size = out(span(t, 0.34, 1.25)) * (1 - 0.42 * span(t, 1.66, 1.88)) * (1 - 0.55 * span(t, 2.3, 2.5))
				local r = SUN * size
				local over = s.from() + V(0, 3.4 + r, 0) - s.dir * 2.4 * smooth(span(t, 1.36, 1.56))
				-- resting on his hands, lower and lower
				local held = s.b + V(0, 5.4 + r - 3.8 * smooth(span(t, 2, 2.46)), 0)
				local jolt = if t > 1.9 then V(math.random() - 0.5, 0, math.random() - 0.5) * 0.4 else Vector3.zero
				sun.set(over:Lerp(held, span(t, 1.62, 1.9) ^ 1.7) + jolt, size * SUN / of)
			end, function() for _, host in lit do host:Destroy() end end)
			for i = 0, 5 do
				Tempo.after(i * 0.13, function()
					Wind.arc(look, CFrame.new(s.from() + V(0, 9, 0)) * CFrame.Angles(i * 0.9, i * 1.7, 0), { r0 = 17, r1 = 6, from = i / 6, sweep = 0.4, spin = 1.4, wide = 1.4, time = 0.4, dark = i % 2 == 1 }, function() return CFrame.new(s.from() + V(0, 9, 0)) * CFrame.Angles(i * 0.9, i * 1.7, 0) end)
				end)
			end
		end },
		{ 1.62, function(s: Set) Sfx.play("dash", s.b, 0.5); Sfx.play(s.bag.look.sound.rush, s.b, 0.6); Shake.kick(0.7) end },
		{ 1.9, function(s: Set)
			local look = s.bag.look
			Sfx.play(look.sound.crack, s.b, 0.6); Sfx.play("EarthUlt", s.b, 1.1)
			Grand.shock(CFrame.new(s.b + V(0, 0.5, 0)) * UPWARD, "Fire", 44, 0.45)
			Scars.crack(facing(s.b, s.dir), 9, 7, 360)
			Fire.scorch(look, s.b, 5)
			Wind.dust(look, CFrame.new(s.b + V(0, 0.4, 0)) * UPWARD, 12, 3, 44, 86, 0.9)
			Shake.kick(1.2)
			-- the floor goes down with him, a ring at a time
			for i = 1, 4 do
				Tempo.after(i * 0.12, function()
					local a = facing(s.b, s.dir) * CFrame.Angles(0, i * 2.4, 0)
					for _, x in { 0, math.pi } do local q = a * CFrame.Angles(0, x, 0); Scars.slab((q * CFrame.new(0, 0, -3.4 - i * 0.4)).Position, q.LookVector, 2.6, 0.8) end
					Wind.dust(look, CFrame.new(s.b + V(0, 0.3, 0)) * UPWARD, 4, 2, 30, 86, 0.6)
					Shake.kick(0.35)
				end)
			end
		end },
		{ 2.28, function(s: Set)
			Sfx.play("dash", s.b, 0.7)
			Fire.stream(s.bag.look, s.caster, "RightFoot", 0.2, 1.4, Vector3.yAxis)
			local at, look = s.from(), s.bag.look
			Wind.arc(look, CFrame.new(at) * UPWARD, { r0 = 1.5, r1 = 6, from = 0, sweep = 0.86, spin = 0.6, wide = 0.8, time = 0.26 })
		end },
		{ 2.5, function(s: Set)
			if s.bag.sun then s.bag.sun.stop(); s.bag.sun = nil end
			ruin(s, 9)
			Tempo.after(0.06, function() Fire.column(s.bag.look, s.b, 3, 20, 0.5) end)
		end },
	},
	stop = function(s) if s.bag.sun then s.bag.sun.stop(); s.bag.sun = nil end end,
})

---------------------------------------------------------------- Firebird
-- The wings are his and he is in them: out past the enemy, over and back, up through him from
-- below, a breath against the sky, and straight down.
-- { time, along the ground from the enemy, height of his chest }; the first two count from where he stands
local FLIGHT = { { 0, 0, 3 }, { 0.2, -2.5, 4.2 }, { 0.4, -1.4, 3.4 }, { 0.54, 11, 6 }, { 0.66, 14, 12 }, { 0.78, 9, 15.5 }, { 0.9, 1.6, 11 }, { 1.04, -11, 7.5 }, { 1.16, -14, 4 }, { 1.28, -8, 3 }, { 1.4, -1, 9 }, { 1.6, 0, 23 }, { 1.76, -2.5, 29 }, { 2.04, -3, 30 }, { 2.14, -1.5, 23 }, { 2.3, -2, 2.8 }, { 2.6, -2.2, 2.8 } }
local function flight(t: number, s: Set): Vector3
	local i = 1
	while FLIGHT[i + 2] and t > FLIGHT[i + 1][1] do i += 1 end
	local function at(n: number): Vector3
		local x = FLIGHT[math.clamp(n, 1, #FLIGHT)]
		local from = if x[1] < 0.3 then s.a else s.b
		return V(from.X, s.a.Y, from.Z) + s.dir * x[2] + V(0, x[3], 0)
	end
	local a, b = FLIGHT[i][1], FLIGHT[i + 1][1]
	local u = span(t, a, b)
	-- into the floor in a straight line, and no further
	if a >= 2.04 then return at(i):Lerp(at(i + 1), if a < 2.3 and a >= 2.14 then u ^ 1.2 else u) end
	return through({ at(i - 1), at(i), at(i + 1), at(i + 2) })((1 + u) / 3)
end
Cine.add("Firebird", {
	length = 2.6, beats = { 0.4, 0.9, 1.4, 2.3 }, stand = 36,
	rise = { { 0, 0 }, { 1.8, 28 }, { 2.3, 0 } }, lift = { { 0, 0 }, { 1.7, 20 }, { 2.3, 0 } },
	path = function(who, t, s)
		if who == "caster" then return flight(t, s) - s.a - V(0, 3 * (1 - span(t, 2.2, 2.32)) + 2.8 * span(t, 2.2, 2.32), 0) end
		if t < 0.4 then return Vector3.zero end
		if t < 0.9 then return V(0, 7.4 * out(span(t, 0.42, 0.88)), 0) + s.dir * 2.5 * math.sin(span(t, 0.4, 0.9) * math.pi) end
		if t < 1.4 then local k = span(t, 0.9, 1.4); return V(0, 7.4 + 3 * math.sin(k * math.pi) * (1 - k) , 0) - s.dir * 2 * math.sin(k * math.pi) end
		if t < 1.68 then return V(0, 7.4 + 13 * out(span(t, 1.4, 1.68)), 0) end
		if t < 2.14 then return V(0, 20.4 + 0.6 * math.sin(span(t, 1.68, 2.14) * math.pi), 0) end
		return V(0, 20.4 * (1 - span(t, 2.14, 2.3) ^ 1.2), 0)
	end,
	caster = { { 0, 0.4, act = "FirebirdFlight" } },
	victim = { { 0, 0.4, act = "FirebirdCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- it opens its wings and comes past the lens
			return s.b + s.side * (8.5 - k) - s.dir * (1 - 3 * k) + V(0, 1.2, 0), mix(s.from() + V(0, 0.6, 0), s.to(), k * 0.7), 12, -6 + 3 * k
		end },
		{ t = 0.5, cam = function(k, s) -- the whole ring it flies
			local a = -0.3 + 0.55 * k
			return s.b + (s.side * math.cos(a) + s.dir * math.sin(a)) * (24 - 5 * k) + V(0, 4.5 + 2 * k, 0), mix(s.b + V(0, 8.5, 0), s.to(), 0.4 + 0.3 * k), 10, 6 - 8 * k
		end },
		{ t = 1.36, cam = function(k, s) -- up with the two of them
			return s.to() + s.side * (10 + 3 * k) - s.dir * 4 - V(0, 4, 0), s.to() + V(0, 1, 0), 10, -5
		end },
		{ t = 1.7, cam = function(k, s) -- face to face, both wings open across the sky
			return s.b + s.dir * (9.5 - 2 * k) + s.side * 1.5 + V(0, 25.5, 0), s.from() + V(0, 0.6, 0), 14, 3 * k
		end },
		{ t = 2.05, cam = function(k, s)
			return s.b + s.side * 21 - s.dir * 5 + V(0, 2.2, 0), s.b + V(0, 14 - 9 * k, 0), 18, -4
		end },
		{ t = 2.28, cam = function(k, s)
			return s.b + s.side * (11 + 9 * out(k)) - s.dir * 5 + V(0, 1.5 + 4 * k, 0), s.b - s.dir + V(0, 2.2 + 1.2 * k, 0), 12 - 4 * k, 3 * (1 - k)
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local look = Palette.of("Fire", s.caster)
			s.bag.look = look
			Sky.veil(look.ink[4], 0.1, 0.1, 2.3, 0.7)
			Sfx.play("FireUlt", s.a, 1.25)
			Fire.bird(function(k) return flight(k * 2.28, s) end, 2.28, 0.85)
		end },
		{ 0.4, function(s: Set)
			local look = s.bag.look
			blow(s, s.dir, 0.05, 1.7, 5)
			Fire.scorch(look, s.b, 3.4)
			for i = -1, 1 do local a = facing(s.b, s.dir) * CFrame.Angles(0, i * 0.8, 0); Scars.slab((a * CFrame.new(0, 0, -3)).Position, a.LookVector, 2.6, 0.75) end
			Wind.dust(look, facing(s.b + V(0, 0.4, 0), s.dir + V(0, 0.4, 0)), 7, 2.4, 34, 40, 0.7)
		end },
		{ 0.9, function(s: Set) blow(s, (-s.dir - V(0, 0.4, 0)).Unit, 0.05, 1.6, 4) end },
		{ 1.4, function(s: Set) blow(s, (V(0, 1, 0) + s.dir * 0.2).Unit, 0.06, 2, 5) end },
		{ 1.74, function(s: Set) Sfx.play(s.bag.look.sound.inhale, s.from(), 0.7) end },
		{ 2.06, function(s: Set)
			Sfx.play("dash", s.b, 0.5); Sfx.play(s.bag.look.sound.rush, s.b, 0.7)
			Fire.stream(s.bag.look, s.caster, "RightFoot", 0.22, 1.4, Vector3.yAxis)
		end },
		{ 2.3, function(s: Set)
			ruin(s, 8)
			-- the wings go on without him, burnt into the floor
			local look = s.bag.look
			Tempo.after(0.06, function()
				for _, w in { -1, 1 } do
					local go = (s.side * w - s.dir * 0.25).Unit
					for i = 1, 4 do
						local at = s.b + go * (4 + i * 3.6) - s.dir * i * i * 0.22
						Tempo.after(i * 0.035, function()
							Fire.scorch(look, at, 2.6 - i * 0.35, 4.6, go)
							Fire.tongue(look, facing(at, (go * 0.8 + V(0, 1, 0)).Unit), 7 - i, 2.4 - i * 0.3, 0.4, 0.01)
						end)
					end
				end
			end)
		end },
	},
})
return Cine
