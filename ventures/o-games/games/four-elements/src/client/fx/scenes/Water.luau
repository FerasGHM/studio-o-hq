--!strict
-- Water's ultimates as films (format: Cine.luau, examples: Scenes.luau). Only the Water stream edits this file.
-- Cine.add with an id that already has a scene replaces it.
local Fx = script.Parent.Parent
local Anim = require(Fx.Anim)
local Cine = require(Fx.Cine)
local Epic = require(Fx.Epic)
local Forms = require(Fx.Forms)
local Shake = require(Fx.Fx)
local Grand = require(Fx.Grand)
local Palette = require(Fx.Palette)
local Paths = require(Fx.Paths)
local Quality = require(Fx.Quality)
local Scars = require(Fx.Scars)
local Sfx = require(Fx.Sfx)
local Sky = require(Fx.Sky)
local Tempo = require(Fx.Tempo)
local Wind = require(Fx.Wind)
type Set = Cine.Set
local V, UP, UPWARD, FLAT, PI = Vector3.new, Vector3.yAxis, Grand.UPWARD, Vector3.new(1, 0, 1), math.pi
local out, span = Paths.out, Paths.span
local water = (Epic :: any).water -- streams, waves and splashes: looks/Water.luau
local function smooth(k: number): number return k * k * (3 - 2 * k) end
local function look(s: Set): Palette.Look
	s.bag.look = s.bag.look or Palette.of("Water", s.caster)
	return s.bag.look
end
-- The floor breaks and stands up round `at`.
local function broken(at: Vector3, r: number, n: number, big: number)
	for i = 1, n do
		local a = CFrame.new(at) * CFrame.Angles(0, (i + 0.3) / n * PI * 2, 0)
		Scars.slab((a * CFrame.new(0, 0, -r)).Position, a.LookVector, big, 0.6)
	end
end
-- The last blow of each film: white picture, water thrown wide, a floor left wet and broken.
local function crash(s: Set, at: Vector3, r: number)
	local k = look(s)
	Cine.white()
	Wind.star(k, at + V(0, 2, 0), r * 1.3, 0.12)
	water.crown(k, CFrame.new(at), r, r * 1.1, 0.85, 1.1)
	water.ripple(k, at, r * 3.2, 2, 0.6)
	Tempo.after(0.08, function() water.ripple(k, at, r * 2.4, 1.2, 0.6) end)
	water.mist(k, CFrame.new(at + V(0, 1, 0)) * UPWARD, 16, r * 0.7, r * 5, 85, 1.3)
	water.puddle(k, at, r * 0.75)
	for i = 1, 3 do water.puddle(k, at + V(math.cos(i * 2.2), 0, math.sin(i * 2.2)) * r * 1.1, r * 0.3) end
	broken(at, r * 0.75, 6, 3)
	Scars.crack(CFrame.lookAt(at, at + s.dir), r * 1.3, 6, 360)
	Wind.gust(s.dir, 90, 1.4)
	Sfx.play("EarthUlt", at, 1); Sfx.play("WaterUlt", at, 0.8); Sfx.play(k.sound.crack, at, 0.75)
	Shake.kick(1.7)
end

---------------------------------------------------------------- Great Wave
-- The caster stands up on the sea and rides it. It takes the enemy off the ground and rolls
-- them, the rider comes down off the crest with both fists, and then the real wave arrives.
local OFF, STAND = 7, 8 -- where the first wave starts behind the caster; how far from the enemy the caster ends
local function crest(t: number, gap: number): (number, number, number) -- how far, how high, how bent
	local far = -OFF + (gap + OFF - 2) * span(t, 0.16, 0.7) ^ 1.5 + 2.5 * out(span(t, 0.7, 1.35))
	return far, 1.4 + 10.1 * smooth(span(t, 0.05, 0.42)) - 9 * smooth(span(t, 0.95, 1.5)), 0.22 + 0.3 * span(t, 0.2, 0.7) + 0.4 * span(t, 0.9, 1.4)
end
-- Where the rider stands: on the bend of the crest.
local function ride(t: number, s: Set): Vector3
	local far, high, bent = crest(t, s.gap)
	return s.dir * (far + high * (0.05 + 0.6 * bent)) + UP * high * (1.02 - 0.3 * bent * bent)
end
Cine.add("GreatWave", {
	length = 2.4, beats = { 0.7, 1.4, 2.1 }, stand = 42,
	rise = { { 0, 0 }, { 2.4, 0 } }, lift = { { 0, 0 }, { 1.4, 9 }, { 1.7, 0 }, { 2.4, 0 } },
	path = function(who, t, s)
		local reach = (s.b - s.a) * FLAT
		local prey = s.dir * (2.6 * out(span(t, 0.7, 0.8)) + 2.6 * smooth(span(t, 0.8, 1.3))) + UP * (7.6 * out(span(t, 0.7, 1)) - 0.8 * span(t, 1, 1.36))
		if who == "victim" then
			if t < 1.52 then return prey end
			local k = span(t, 1.52, 1.64)
			return prey * (1 - k * k) * UP + prey * FLAT * (1 - 0.35 * k - 0.65 * smooth(span(t, 2.12, 2.4)))
		end
		if t < 0.36 then return ride(t, s) * smooth(span(t, 0.1, 0.36)) end
		if t < 1.04 then return ride(t, s) end
		local over = reach + prey - s.dir * 1.6 + UP * 2.3 -- the blow, on top of them
		if t < 1.38 then
			local k = span(t, 1.04, 1.38)
			return ride(1.04, s):Lerp(over, smooth(k)) + UP * 4.5 * math.sin(k * PI)
		end
		if t < 1.54 then return over end
		local k = span(t, 1.54, 1.74)
		return (reach + s.dir * 3.6 + UP * 9.1):Lerp(reach - s.dir * STAND, smooth(k)) * (FLAT + UP * (1 - k * k)) + UP * 2.4 * math.sin(k * PI)
	end,
	caster = { { 0, 0.7, act = "WaveRider" } },
	victim = { { 0, 0.7, act = "WaveCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- it stands up behind its master
			return s.a + s.dir * (13 - 2 * k) + s.side * 5 + V(0, 1.3 + k, 0), s.from() + V(0, 2.4, 0), 10, -5
		end },
		{ t = 0.33, cam = function(k, s) -- running beside the rider
			local at = s.from()
			return V(at.X, s.a.Y, at.Z) + s.side * (9 - 2 * k) + s.dir * (17 - 4 * k) + V(0, 2.4 + 2 * k, 0), at - UP * 2.5, 10, 7 - 4 * k
		end },
		{ t = 0.68, cam = function(k, s) -- in front of the roll, with the one it caught
			return s.b + s.side * (9 - k) + s.dir * (15 + 2 * k) + V(0, 1.6 + 1.6 * k, 0), s.to() + V(0, 2.6, 0), 8, -7 + 5 * k
		end },
		{ t = 1.1, cam = function(k, s) -- off the crest and down; held
			local mid = s.to() + UP * (2.4 - 1.6 * k)
			return mid + s.side * (12.5 - 3 * k) + s.dir * (3 - 2 * k) - UP * (3.4 - k), mid - s.dir * 0.6, 4 - 6 * k, 8 - 5 * k
		end },
		{ t = 1.56, cam = function(k, s) -- tiny, in front of a wall of sea
			return s.b + s.dir * (15 + 2 * k) + s.side * 7 + V(0, 1.3, 0), s.b - s.dir * 9 + V(0, 8.5 + 3 * k, 0), 18, 3
		end },
		{ t = 2.05, cam = function(k, s)
			return s.b + s.side * (25 + 9 * out(k)) + s.dir * 7 + V(0, 4 + 4 * k, 0), s.b + V(0, 5, 0) - s.dir * 3, 12, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local k = look(s)
			Sky.veil(k.ink[4], 0.1, 0.1, 2.1, 0.7)
			water.wave(k, CFrame.lookAt(s.a, s.a + s.dir), { wide = 22, time = 1.6, n = 13, fade = 0.3,
				high = function(t) local _, h = crest(t, s.gap); return h end,
				go = function(t) return (crest(t, s.gap)) end,
				curl = function(t) local _, _, c = crest(t, s.gap); return c end })
			water.ripple(k, s.a, 16, 1.2, 0.6)
			Sfx.play("WaterUlt", s.a, 1.05); Sfx.play(k.sound.rush, s.a, 0.7)
			Shake.kick(0.6)
			-- a cut of white water behind the rider's heels
			Tempo.after(0.3, function()
				water.stream(k, { n = 5, time = 0.8, foam = true, long = 4,
					path = function(u, _) return s.from() - UP * 2.7 - s.dir * u * 6 + s.side * math.sin(u * 5) * 0.8 - UP * u * 1.2 end,
					wide = function(u, _) return 0.8 + 2 * u end,
					fade = function(t) return span(t, 0.6, 0.8) end })
			end)
		end },
		{ 0.7, function(s: Set)
			local k = look(s)
			Wind.star(k, s.to(), 9, 0.1)
			water.burst(k, s.to(), s.dir + UP * 0.6, 6)
			water.crown(k, CFrame.new(s.b), 5, 6, 0.6, 1.2)
			water.puddle(k, s.b, 5)
			Sfx.play(k.sound.crack, s.b, 0.9); Sfx.play("Undertow", s.b, 0.9)
			Shake.kick(1)
		end },
		{ 1.06, function(s: Set)
			local k = look(s)
			-- The rider brings a rope of the crest down with them.
			water.stream(k, { n = 7, time = 0.62, flow = 40,
				path = function(u, t)
					local h = water.hand(s.caster, "Right")
					return h:Lerp(s.b - s.dir * (3 - 2 * t) + UP * (9 - 9 * span(t, 0.3, 0.62)), u) + UP * math.sin(u * PI) * 5 * (1 - span(t, 0.2, 0.34))
				end,
				wide = function(u, _) return 2.3 * (1 - u) ^ 0.5 end,
				fade = function(t) return span(t, 0.48, 0.62) end })
			Sfx.play("dash", s.b, 0.7)
		end },
		{ 1.4, function(s: Set)
			local k = look(s)
			local at = s.to() + UP * 0.6
			Wind.star(k, at, 11, 0.13)
			water.burst(k, at, -UP + s.dir * 0.3, 7)
			Grand.shock(CFrame.new(at) * UPWARD, "Water", 22, 0.35, 0.2)
			Sfx.play(k.sound.crack, at); Sfx.play("slam", at, 0.8)
			Shake.kick(1.1)
		end },
		{ 1.5, function(s: Set) -- the real one
			local k = look(s)
			local foot = CFrame.lookAt(s.b - s.dir * 21, s.b)
			-- Narrower for an onlooker, who has their own fight to see beside it, and for the calm camera,
			-- which stands still where the wide one would fill half the picture.
			water.wave(k, foot, { wide = if Tempo.quiet() or Quality.calm then 30 else 56, time = 0.76, n = 22, fade = 0.14, open = 0.6,
				high = function(t) return 3 + 27 * smooth(span(t, 0, 0.42)) + 3 * span(t, 0.42, 0.52) - 25 * span(t, 0.56, 0.72) ^ 1.6 end,
				go = function(t) return 4 * span(t, 0, 0.5) + 9 * span(t, 0.5, 0.64) end,
				curl = function(t) return 0.12 + 0.3 * span(t, 0.2, 0.5) + 0.58 * span(t, 0.5, 0.62) ^ 1.5 end })
			for i = -1, 1 do water.mist(k, foot * CFrame.new(i * 14, 1.5, -3), 5, 7, 16, 70, 1) end
			Sfx.play("WaterUlt", s.b, 0.65)
			Shake.kick(0.5)
		end },
		{ 1.62, function(s: Set)
			local k = look(s)
			local at = V(s.to().X, s.b.Y, s.to().Z)
			water.crown(k, CFrame.new(at), 4, 4.5, 0.55, 1.2)
			water.ripple(k, at, 11, 1, 0.45)
			Scars.crack(CFrame.lookAt(at, at + s.dir), 6, 5, 360)
			Sfx.play("thump", at, 0.7)
			Shake.kick(0.8)
		end },
		{ 2.1, function(s: Set) crash(s, s.b, 12) end },
	},
})

---------------------------------------------------------------- Leviathan
-- Something old lives under the floor. It takes them in its jaws, shows them the sky, and goes
-- home with them.
local JAW = 3.6 -- its size
local HOLDS = JAW * 3 -- from the middle of its head to what it holds between its teeth
-- Where its head is, from the enemy's floor.
local TOP = 19 -- how high it carries its head
local function beast(t: number, s: Set): Vector3
	local c, side, dir = s.b, s.side, s.dir
	if t < 1.42 then
		-- up through the floor, and once round
		local k = span(t, 0.6, 1.42)
		local h = -24 + (TOP + 24) * (1 - (1 - k) ^ 1.6)
		local q = -0.5 + 5.2 * k
		local r = 10 * smooth(span(h, 2, 16))
		return c + (dir * -math.cos(q) + side * math.sin(q)) * r + UP * h
	end
	-- It never turns back on itself: slower round while the jaws are shown, then whipped round
	-- with a plunge and a jerk upwards, and wound in to the top of its climb.
	if t < 2.26 then
		local q, r, h = 4.7, 10, TOP
		if t < 1.64 then
			local k = span(t, 1.42, 1.64)
			q, h = 4.7 + 0.45 * k, TOP + k
		elseif t < 1.98 then
			local k = span(t, 1.64, 1.98)
			q, r, h = 5.15 + 3.4 * k, 10 - 4 * k, TOP + 1 - 6 * math.sin(k * PI * 2)
		else
			local k = span(t, 1.98, 2.26)
			q, r, h = 8.55 + 1.8 * k, 6 * (1 - k), TOP + 1 + 14 * math.sin(k * PI / 2)
		end
		return c + (dir * -math.cos(q) + side * math.sin(q)) * r + UP * h
	end
	-- What it holds touches the floor on the blow.
	return c + UP * (TOP + 15 - (TOP + 15 - HOLDS) * span(t, 2.26, 2.6) ^ 1.7 - 34 * span(t, 2.6, 2.84))
end
local function bite(t: number, s: Set): (Vector3, Vector3)
	local p = beast(t, s)
	local go = p - beast(t - 0.04, s)
	local way = if go.Magnitude > 0.05 then go.Unit else UP
	-- between the jaws, not in the snout
	return p + way * HOLDS - (UP - way * way.Y) * JAW * 0.4, way
end
Cine.add("Leviathan", {
	length = 2.9, beats = { 0.8, 1.7, 2.6 }, stand = 38,
	rise = { { 0, 0 }, { 2.9, 0 } }, lift = { { 0, 0 }, { 1.7, 25 }, { 2.6, 0 }, { 2.9, 0 } },
	path = function(who, t, s)
		-- Too near, the caster is pushed clear by the water it comes up through.
		if who == "caster" then return s.dir * -math.max(0, 10 - s.gap) * out(span(t, 0.8, 1.05)) end
		if t < 0.76 or t >= 2.6 then return Vector3.zero end
		local at = bite(t, s) - s.b - UP * 2.6
		return V(at.X, math.max(0, at.Y), at.Z) * math.min(1, span(t, 0.76, 0.84) + 0.2)
	end,
	caster = { { 0, 0.8, act = "DeepCall" } },
	victim = { { 0, 0.8, act = "Swallowed" } },
	shots = {
		{ t = 0, cam = function(k, s) -- something passes under the floor
			return s.b + s.dir * (9 - 2 * k) + s.side * (5 - k) + V(0, 1.4, 0), s.to():Lerp(s.b, 0.35 + 0.3 * k), 6, -5
		end },
		{ t = 0.68, cam = function(k, s) -- it stands up over the lens like a tower
			return s.b + s.side * (15 + 2 * k) - s.dir * (8 - 3 * k) + V(0, 1.1, 0), s.b + V(0, 4 + 13 * smooth(k), 0), 18, 8 - 5 * k
		end },
		{ t = 1.2, cam = function(k, s) -- the jaws, shut on them
			local at, way = bite(1.2 + 0.44 * k, s)
			local across = way:Cross(UP)
			across = if across.Magnitude > 0.1 then across.Unit else s.side
			if across:Dot(s.side) < 0 then across = -across end
			return at + way * (5.5 - k) + across * (9 - 2 * k) - UP * (1.5 - k), at - way * 2.5, 4, -7 + 6 * k
		end },
		{ t = 1.64, cam = function(k, s) -- shaken like a rag
			return s.b + s.side * 21 + s.dir * 5 + UP * (TOP - 4 + 3 * k), s.to():Lerp(s.b + UP * (TOP + 1), 0.5), 6, 8 - 14 * k
		end },
		{ t = 1.93, cam = function(k, s) -- over the caller's shoulder: the arms come down, and so does it
			local gap = math.max(s.gap, 10)
			return s.b - s.dir * (gap + 6.5 - k) + s.side * 3.6 + V(0, 2 - 0.4 * k, 0), s.b + UP * (19 - 12 * k ^ 1.6), 24, 4 * (1 - k)
		end },
		{ t = 2.58, cam = function(k, s)
			return s.b + s.side * (23 + 9 * out(k)) - s.dir * 7 + V(0, 3 + 3 * k, 0), s.b + V(0, 7 - 2 * k, 0), 14, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local k = look(s)
			Sky.veil(k.ink[4], 0.14, 0.1, 2.6, 0.7)
			Sfx.play("WaterGather", s.b, 0.55)
			-- A back under the floor: it runs to them and goes round.
			water.stream(k, { n = 7, time = 0.78, thin = true, flow = 20, long = 5,
				path = function(u, t)
					local q = 1.25 * smooth(span(t, 0, 0.72)) - u * 0.32
					local line = math.clamp(q, 0, 0.75) / 0.75
					local base = s.a:Lerp(s.b, line) + s.side * math.sin(q * 8) * 2.4 * (1 - line * 0.5)
					if q > 0.75 then local a = (q - 0.75) * 14; base = s.b + s.side * math.sin(a) * 3 + s.dir * (1 - math.cos(a)) * 1.5 end
					return base + UP * 0.35
				end,
				wide = function(u, _) return 2.6 * math.sin(math.clamp(u, 0.08, 0.95) * PI) ^ 0.7 end,
				fade = function(t) return span(t, 0.68, 0.78) end })
			for i = 0, 4 do
				Tempo.after(i * 0.12, function()
					local at = s.a:Lerp(s.b, math.min(1, i / 3.4)) + s.side * math.sin(i * 2) * 1.6
					water.ripple(k, at, 5 + i, 0.6, 0.5)
					water.drops(k, CFrame.new(at) * UPWARD, 6, 26, 40, 0.4, 0.6)
				end)
			end
			Tempo.after(0.36, function() broken(s.b, 4.4, 5, 1.7); Sfx.play("thump", s.b, 0.5); Shake.kick(0.5) end)
		end },
		{ 0.6, function(s: Set)
			local stop = 2.84
			Grand.serpent("Water", function(k) return beast(0.6 + k * (stop - 0.6), s) end, stop - 0.6, JAW)
		end },
		{ 0.8, function(s: Set)
			local k = look(s)
			Wind.star(k, s.b + UP * 2, 12, 0.1)
			water.crown(k, CFrame.new(s.b), 10, 11, 0.85, 1)
			water.ripple(k, s.b, 22, 1.6, 0.6)
			water.mist(k, CFrame.new(s.b + UP) * UPWARD, 12, 5, 40, 85, 1.2)
			water.puddle(k, s.b, 7)
			broken(s.b, 8, 7, 3.6)
			Sfx.play("WaterUlt", s.b, 0.85); Sfx.play(k.sound.crack, s.b, 0.8)
			Shake.kick(1.4)
		end },
		{ 1.7, function(s: Set)
			local k = look(s)
			Wind.star(k, s.to(), 11, 0.12)
			water.burst(k, s.to(), s.dir, 7)
			Grand.shock(CFrame.lookAt(s.to(), s.to() + s.dir), "Water", 26, 0.4, 0.2)
			Sfx.play(k.sound.crack, s.to(), 0.8); Sfx.play("Undertow", s.b, 0.7)
			Shake.kick(1.1)
			Tempo.after(0.17, function() water.burst(k, s.to(), -s.dir, 6); Sfx.play("WaterHeavy", s.b, 0.8); Shake.kick(0.7) end)
		end },
		{ 2.28, function(s: Set) Sfx.play("dash", s.b, 0.45); Wind.gust(-UP, 60, 0.4) end },
		{ 2.6, function(s: Set)
			crash(s, s.b, 13)
			if Quality.at(3) then water.jet(look(s), s.b, 3, 0.75, function(t) return 11 * out(math.min(1, t * 4)) - 9 * span(t, 0.4, 0.75) ^ 2 end) end
		end },
	},
})

---------------------------------------------------------------- Abyss
-- A piece of the deep sea with someone inside it, and a hunter who swims better than they do.
local DEEP, LOOP = 10, 4.6 -- how high the ball hangs, how wide the hunter turns
local function prey(t: number, s: Set): Vector3
	local q = 2 * PI * 1.6 * smooth(span(t, 0, 0.7))
	local r = 2.6 * math.sin(span(t, 0.05, 0.7) * PI)
	local p = (s.dir * math.sin(q) + s.side * (1 - math.cos(q))) * r + UP * DEEP * smooth(span(t, 0.36, 0.86))
	p += UP * 0.5 * math.sin(t * 5) * span(t, 0.9, 1)
	-- carried along by each pass, and drifting back
	p += s.dir * 3.4 * out(span(t, 1.12, 1.24)) * (1 - smooth(span(t, 1.24, 1.56)))
	p += (s.dir * 3 + UP * 2) * out(span(t, 1.62, 1.74)) * (1 - smooth(span(t, 1.8, 2.1)))
	-- and out through the top
	return p + UP * (6 * out(span(t, 2.42, 2.55)) - 9 * span(t, 2.5, 2.7) ^ 2)
end
Cine.add("Abyss", {
	length = 2.7, beats = { 0.6, 1.1, 1.6, 2.4 }, stand = 30,
	rise = { { 0, 0 }, { 2.7, 0 } }, lift = { { 0, 0 }, { 0.8, 11 }, { 2.4, 13 }, { 2.7, 6 } },
	path = function(who, t, s)
		if who == "victim" then return prey(t, s) end
		local reach = (s.b - s.a) * FLAT
		local mid = reach + UP * DEEP
		if t < 0.42 then return Vector3.zero end
		if t < 0.98 then
			-- a leap, bending over into the ball
			local k = span(t, 0.42, 0.98)
			local into = mid - s.dir * LOOP * 0.95
			return (into * FLAT) * k ^ 1.4 + UP * (into.Y + 1.5 * math.sin(k * PI)) * out(k)
		end
		if t < 1.1 then return mid - s.dir * LOOP * 0.95 * (1 - span(t, 0.98, 1.1)) end
		if t < 1.84 then
			-- over the top and through again, then over and out
			local q = if t < 1.6 then 2 * PI * span(t, 1.1, 1.6) else 2 * PI + 1.5 * PI * span(t, 1.6, 1.84)
			return mid + s.dir * LOOP * math.sin(q) + UP * LOOP * (1 - math.cos(q))
		end
		local land = reach - s.dir * 4
		if t < 2.34 then
			local k = span(t, 1.84, 1.98)
			return (mid - s.dir * LOOP + UP * LOOP):Lerp(land, k)
		end
		-- up through it from below
		local top = reach + prey(2.4, s) - s.dir * 1.1 - UP * 3
		if t < 2.4 then return land:Lerp(top, span(t, 2.34, 2.4)) end
		return top + UP * (4.4 * out(span(t, 2.4, 2.55)) - 4 * span(t, 2.5, 2.7) ^ 2)
	end,
	caster = { { 0, 0.6, act = "DeepHunter" } },
	victim = { { 0, 0.6, act = "Drowned" } },
	shots = {
		{ t = 0, cam = function(k, s) -- the floor turns under them
			return s.b + s.dir * (9 + 4 * k) + s.side * (9 + 4 * k) + V(0, 6 - 4 * k, 0), s.b + UP * (1.6 + 4 * k ^ 2), 8, -8 + 5 * k
		end },
		{ t = 0.52, cam = function(k, s) -- up beside it as it fills, and the leap comes in
			return s.b + s.side * (17 - 4 * k) - s.dir * (5 - 3 * k) + UP * (4 + 6 * k), s.b + UP * (6 + 6.4 * smooth(math.min(1, k * 1.6))), 8, 5 - 3 * k
		end },
		{ t = 1.0, cam = function(k, s) -- at the glass: through, over, and through
			local a = 0.4 - 0.8 * k
			return s.b + (s.side * math.cos(a) + s.dir * math.sin(a)) * (13 - 0.8 * k) + UP * (10.5 + 2 * k), s.to():Lerp(s.b + UP * (DEEP + 4), 0.55), 4, -5 + 10 * k
		end },
		{ t = 1.76, cam = function(k, s) -- behind the shoulder: the ball above, the fists shut
			return s.b - s.dir * (10 - k) + s.side * 4 + V(0, 1.1, 0), s.b - s.dir * 0.5 + UP * (9 - 1.4 * k), 16, -4
		end },
		{ t = 2.16, cam = function(k, s) -- no light left in it
			return s.to() + s.dir * (7 - 2 * k) + s.side * (5.5 - 1.5 * k) - UP * 2.4, s.to(), 2 - 5 * k, 5
		end },
		{ t = 2.36, cam = function(k, s)
			return s.b + s.side * (16 + 9 * out(k)) - s.dir * 5 + V(0, 5 + 3 * k, 0), s.b + UP * (13 - 2 * k), 12, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local k = look(s)
			Sky.veil(k.ink[4], 0.14, 0.1, 2.3, 0.7)
			water.whirl(k, s.b, 9, 0.72)
			water.ripple(k, s.b, 13, 1, 0.6)
			Sfx.play("WaterGather", s.b, 0.7)
			local orb = Forms.orb()
			s.bag.orb = orb
			local host = Grand.holder(CFrame.identity)
			s.bag.deep = host
			local dark, shafts = {}, {}
			-- (an onlooker gets one, no bigger than the ball: the great one would darken the fights behind it)
			local alone = Tempo.quiet()
			for i = 1, if alone then 1 else 2 do
				local p = Grand.part(Vector3.one, k.ink[4]:Lerp(Color3.new(), 0.72), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				p.Transparency, p.CastShadow, p.Parent = 1, false, host
				dark[i] = p
			end
			for i = 1, if Quality.at(3) then 3 else 0 do
				local a, b = Grand.spot(host), Grand.spot(host)
				local beam = Grand.ribbon(host, a, b, "solid", { k.ink[1], k.ink[2] }, 0, 0, 1, 0, 1, 1.6)
				beam.LightEmission, beam.Segments, beam.FaceCamera = 0.8, 1, true
				shafts[i] = { a = a, b = b, beam = beam }
			end
			-- Bodies in it are dark shapes with a bright edge, each in its own element's colour. The hunter is
			-- also the lighter of the two, so they are told apart without colour.
			local own, others = Anim.elementOf(s.caster), Anim.elementOf(s.victim)
			for _, m in { s.caster, s.victim } do
				local hunts = m == s.caster
				local edge = if hunts then Palette.of(own, m).ink[1] elseif own == others then Color3.fromRGB(255, 96, 80) else Palette.of(others, m).ink[3]
				local rim = Instance.new("Highlight")
				rim.Adornee, rim.DepthMode = m, Enum.HighlightDepthMode.Occluded
				rim.FillColor, rim.OutlineColor = if hunts then k.ink[3] else k.ink[4]:Lerp(Color3.new(), 0.7), edge
				rim.FillTransparency, rim.OutlineTransparency, rim.Parent = 1, 1, host
				Tempo.run(2.38, function(q)
					local t = q * 2.38
					local on = span(t, if m == s.caster then 0.8 else 0.5, if m == s.caster then 0.95 else 0.75) * (1 - (if m == s.caster then span(t, 1.84, 1.92) else span(t, 2.3, 2.38)))
					rim.FillTransparency, rim.OutlineTransparency = 1 - 0.35 * on, 1 - 0.9 * on
				end)
			end
			Tempo.run(2.42, function(q)
				if s.bag.orb ~= orb then return end
				local t = q * 2.42
				local d = 17 * out(span(t, 0.3, 0.75))
				for _, b in { 1.1, 1.6 } do d += 2.2 * math.max(0, 1 - math.abs(t - b - 0.06) / 0.1) end
				d *= 1 - 0.7 * smooth(span(t, 2.08, 2.2)) - 0.08 * span(t, 2.2, 2.38)
				local mid = s.b + UP * 2.6 + UP * DEEP * smooth(span(t, 0.36, 0.86))
				orb.set(mid, d)
				-- The dark of deep water, always behind the bodies as the lens sees them.
				local away = (mid - workspace.CurrentCamera.CFrame.Position).Unit
				for i, p in dark do
					local wide = d * (if alone then 0.92 else 0.8 + 0.45 * i)
					p.Size, p.CFrame = V(wide, wide, wide), CFrame.new(mid + away * (wide / 2 + d * 0.16))
					p.Transparency = 1 - 0.5 * span(t, 0.7, 0.95) * (1 - span(t, 2.26, 2.34))
				end
				for i, x in shafts do
					local from = mid + V(math.cos(i * 2.1) * 0.35, 0.93, math.sin(i * 2.1) * 0.35) * d / 2
					x.a.Position, x.b.Position = from, from + V(math.sin(t * 1.5 + i) * 0.12 - 0.1, -0.72, math.cos(i) * 0.1) * d
					x.beam.Width0, x.beam.Width1 = d * 0.05, d * 0.2
					local c = 1 - 0.42 * span(t, 0.6, 0.9) * (1 - span(t, 2.05, 2.2))
					x.beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, c), NumberSequenceKeypoint.new(1, 1) })
				end
			end, function() host:Destroy() end)
			-- Two currents wound round it, that tighten with it.
			for i = 0, if Quality.at(3) then 1 else 0 do
				water.stream(k, { n = 6, time = 2.38, thin = true, flow = 30, long = 5,
					path = function(u, t)
						local r = 8.6 * out(span(t, 0.3, 0.75)) * (1 - 0.72 * smooth(span(t, 2.08, 2.2)))
						local q = u * 4.6 + t * (5 + i) + i * PI
						local tilt = CFrame.Angles(0.5 - i * 1.1, i, 0.35)
						return s.b + UP * 2.6 + UP * DEEP * smooth(span(t, 0.36, 0.86)) + tilt:VectorToWorldSpace(V(math.cos(q) * r, 0, math.sin(q) * r))
					end,
					wide = function(u, t) return 0.85 * math.sin(math.clamp(u, 0.04, 0.96) * PI) ^ 0.7 * out(span(t, 0.3, 0.7)) end })
			end
		end },
		{ 0.6, function(s: Set)
			local k = look(s)
			water.stream(k, { n = 3, time = 0.6, flow = 50, -- the stalk it was drawn up by
				path = function(u, t) return s.b + V(math.sin(u * 5 - t * 15) * 0.7 * u, (8 * out(math.min(1, t * 5)) - 7 * span(t, 0.35, 0.6)) * u - 0.3, math.cos(u * 4 - t * 13) * 0.7 * u) end,
				wide = function(u, _) return 2.4 * (1 + 1.2 * (1 - u) ^ 3) end,
				fade = function(t) return span(t, 0.42, 0.6) end })
			water.crown(k, CFrame.new(s.b), 5, 5, 0.6, 1.2)
			water.puddle(k, s.b, 6)
			Sfx.play("Geyser", s.b, 0.7)
			Shake.kick(0.8)
			-- The hunter's wake, to the end of the last turn.
			local seen: { { at: Vector3, t: number } } = {}
			water.stream(k, { n = 6, time = 1.32, flow = 40, long = 5,
				path = function(u, t)
					if u == 0 then table.insert(seen, 1, { at = s.from(), t = t }); if #seen > 60 then table.remove(seen) end end
					for _, x in seen do if x.t <= t - u * 0.2 then return x.at end end
					return seen[#seen].at
				end,
				wide = function(u, t) return 2.2 * (1 - u) ^ 0.6 * math.min(1, t * 6) * (0.4 + 0.6 * math.min(1, u * 5)) end,
				fade = function(t) return span(t, 1.2, 1.32) end })
			Tempo.after(0.28, function() water.crown(k, CFrame.lookAt(s.from(), s.from() - s.dir) * UPWARD, 2.6, 2.6, 0.45); Sfx.play("WaterHeavy", s.b, 1.1) end)
		end },
		{ 1.84, function(s: Set)
			local k = look(s)
			Tempo.after(0.13, function()
				local at = s.b - s.dir * 4
				water.crown(k, CFrame.new(at), 3, 2.6, 0.45, 1.3)
				water.ripple(k, at, 9, 0.7, 0.4)
				Scars.crack(CFrame.lookAt(at, at + s.dir), 4, 5, 360)
				Sfx.play("thump", at, 0.8)
				Shake.kick(0.5)
			end)
		end },
		{ 2.12, function(s: Set) Sfx.play(look(s).sound.inhale, s.b, 0.5); Sfx.play("dash", s.b, 0.45); Sky.dim(0.18, 0.2, 0.4) end },
		{ 2.4, function(s: Set)
			local k = look(s)
			if s.bag.orb then s.bag.orb.stop(); s.bag.orb = nil; s.bag.deep:Destroy() end
			local at = s.to()
			Cine.white()
			Wind.star(k, at, 16, 0.12)
			water.burst(k, at, UP, 11)
			water.jet(k, s.b, 2.6, 0.7, function(t) return 8.5 * out(math.min(1, t * 6)) - 7 * span(t, 0.36, 0.7) ^ 2 end)
			water.crown(k, CFrame.new(at), 5, 6, 0.6, 1.5)
			for i = 0, 1 do Grand.shock(CFrame.new(at) * CFrame.Angles(1.3 + i * 0.5, i * 2, 0), "Water", 46, 0.5, 0.15) end
			water.drops(k, CFrame.new(at) * UPWARD, 34, 60, 150, 0.7, 1.4)
			water.ripple(k, s.b, 30, 1.8, 0.6)
			water.crown(k, CFrame.new(s.b), 8, 6, 0.7, 1.3)
			water.puddle(k, s.b, 8)
			broken(s.b, 6, 6, 2.8)
			Sfx.play("EarthUlt", s.b, 1.1); Sfx.play("WaterUlt", s.b, 0.8); Sfx.play(k.sound.crack, at, 0.8)
			Shake.kick(1.7)
		end },
	},
	stop = function(s) if s.bag.orb then s.bag.orb.stop(); s.bag.orb = nil; s.bag.deep:Destroy() end end,
	beat = function(s, n)
		if n == 4 then return end
		-- Shut in by the sea, then run through by the hunter, twice: seen on the body each time.
		local k, at = look(s), s.to()
		local way = if n == 1 then UP else s.dir
		Wind.star(k, at, if n == 1 then 7 else 9, 0.12)
		water.burst(k, at, way, if n == 1 then 4.5 else 6)
		if n > 1 then Grand.shock(CFrame.lookAt(at, at + way), "Water", 13, 0.3, 0.35) end
		-- the air is knocked out of them, and rises
		Grand.burst(CFrame.lookAt(at, at + way), 26, { tex = "glow", color = { k.ink[1], k.ink[2] }, size = { 0.3, 0.75, 0.3 }, clear = { 0, 0.1, 1 }, life = { 0.4, 0.9 }, speed = { 6, 30 }, spread = 50, drag = 5, fall = V(0, 26, 0), glow = 0.6, bright = 1.6 })
		Sfx.play(k.sound.crack, at, 0.85 + n * 0.06); Sfx.play("WaterHeavy", at, 0.9)
		Shake.kick(0.9)
	end,
})
return Cine
