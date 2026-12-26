--!strict
-- Earth's ultimates as films (format: Cine.luau, examples: ScenesMore.luau). Only the Earth stream edits this file.
-- Cine.add with an id that already has a scene replaces it.
-- The bodies' acts are in acts/Earth.luau, the shapes in looks/Stone.luau.
local Fxs = script.Parent.Parent
local Anim = require(Fxs.Anim)
local Cine = require(Fxs.Cine)
local Fx = require(Fxs.Fx)
local Grand = require(Fxs.Grand)
local Palette = require(Fxs.Palette)
local Quality = require(Fxs.Quality)
local Scars = require(Fxs.Scars)
local Sfx = require(Fxs.Sfx)
local Sky = require(Fxs.Sky)
local Stone = require(Fxs.looks.Stone)
local Tempo = require(Fxs.Tempo)
local Wind = require(Fxs.Wind)
type Set = Cine.Set
local V, rnd, UPWARD, UP, FLAT = Vector3.new, math.random, Grand.UPWARD, Vector3.yAxis, Stone.FLAT
local part, smooth, out = Stone.part, Stone.smooth, Stone.out

local function facing(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + dir) end
local function look(s: Set): Palette.Look return Palette.of("Earth", s.caster) end
local function reach(s: Set): Vector3 return (s.b - s.a) * FLAT end
-- Where the attacker stands when there should be `d` studs between the two.
local function stand(s: Set, d: number): Vector3 return s.dir * (s.gap - d) end
local NONE = { { 0, 0 }, { 3, 0 } }

-- The floor blown open under something great, with rings of it running out.
local function burst(k: Palette.Look, at: Vector3, r: number, big: number)
	Stone.ring(at, r, 7, r * 0.42, 0.5, rnd())
	Scars.crack(CFrame.new(at), r * 2, 4, 360)
	Stone.puff(k, at, 16, 5, 60)
	Stone.shards(k, at + V(0, 1, 0), UP, 14, 64, 0.7, big, at.Y)
	for i = 1, 5 do Tempo.after(i * 0.035, function() Stone.heave(CFrame.new(at) * CFrame.Angles(0, i * 0.4, 0), r + i * 2.8, 2.2 - 0.28 * i, 0.32) end) end
end

---------------------------------------------------------------- Upheaval
-- The land does the fighting and he rides it: thrown up by the floor, met at the top by an elbow,
-- shut between two cliffs.
local TOP, SHUT, AWAY = 15, 23, 10
Cine.add("Upheaval", {
	length = 2.4, beats = { 0.6, 1.3, 2.1 }, stand = 46,
	rise = NONE, lift = { { 0, 0 }, { 2, 24 }, { 2.4, 10 } },
	path = function(who, t, s)
		local far = reach(s)
		if who == "caster" then
			local perch = far - s.dir * 6.5
			if t < 0.64 then return Vector3.zero end
			if t < 1.17 then
				local k = part(t, 0.64, 0.86)
				return perch * smooth(k) + V(0, 2.4 * math.sin(k * math.pi) + TOP * smooth(part(t, 0.78, 1.17)), 0)
			end
			local hit = far - s.dir * 2.3 + V(0, TOP + 1.4, 0)
			if t < 1.44 then return (perch + V(0, TOP, 0)):Lerp(hit, part(t, 1.18, 1.3) ^ 2) end
			return hit:Lerp(perch + V(0, TOP, 0), smooth(part(t, 1.44, 1.66)))
		end
		if t < 0.6 then return Vector3.zero end
		if t < 1.36 then return V(0, (TOP + 1.2) * out(part(t, 0.6, 1.06)) + 0.6 * part(t, 1.06, 1.36), 0) end
		local up = V(0, TOP + 1.8, 0):Lerp(s.dir * AWAY + V(0, SHUT, 0), out(part(t, 1.42, 1.8)))
		return up - (V(0, SHUT - 9, 0) + s.dir * 5) * part(t, 2.26, 2.46) ^ 2
	end,
	caster = { { 0, 0.6, act = "UpheavalCast" } },
	victim = { { 0, 0.6, act = "UpheavalCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- low in front of his fists, the enemy small behind them
			local close = math.max(0, 9 - s.gap) -- an enemy that near would stand in the lens
			return s.a + s.dir * (6.5 - k - close * 0.7) + s.side * (5.5 - k + close * 0.5) + V(0, 1 + 0.4 * k, 0), s.a + s.dir * 0.8 + V(0, 3.4 - 1.6 * k, 0), 4, -5
		end },
		{ t = 0.4, cam = function(k, s) -- the crack runs away from the lens to them
			return s.b - s.dir * (9 - 2 * k) + s.side * (7 + 2 * k) + V(0, 1.2, 0), s.to() + V(0, 1 + 1.5 * k, 0), 14, 6 - 4 * k
		end },
		{ t = 0.98, cam = function(k, s) -- both of them at the top
			local mid = s.from():Lerp(s.to(), 0.6)
			return mid + s.side * (12.5 - 3 * k) + s.dir * (3.5 - 2 * k) + V(0, -3 + 1.6 * k, 0), mid + V(0, 0.5, 0), 4 - 6 * k, -6 + 2 * k
		end },
		{ t = 1.56, cam = function(k, s) -- behind his open arms: what he is about to close
			local at = s.b - s.dir * 6.5 + V(0, TOP, 0)
			return at - s.dir * (13 - 2 * k) + s.side * (3 - 3 * k) + V(0, 5 - k, 0), s.b + s.dir * AWAY + V(0, SHUT - 3, 0), 12, 2
		end },
		{ t = 2.06, cam = function(k, s)
			return s.b - s.dir * (22 + 8 * out(k)) + s.side * (24 + 4 * out(k)) + V(0, 13, 0), s.b + s.dir * AWAY * 0.7 + V(0, 15 - 3 * k, 0), 10, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local k = look(s)
			s.bag.look = k
			Sky.veil(k.ink[4], 0.06, 0.1, 1.9, 0.6)
			Stone.loosen(k, s.a, 8, 12, 4, 0.3)
		end },
		{ 0.26, function(s: Set) -- the fists, and the crack that looks for the enemy
			local k = s.bag.look
			Sfx.play(k.sound.crack, s.a, 0.8); Sfx.play("slam", s.a, 0.8)
			Stone.ring(s.a + s.dir * 1.6, 3, 4, 2.4, 0.6, rnd())
			Stone.puff(k, s.a + s.dir * 1.6, 12, 3, 40)
			Stone.shards(k, s.a + s.dir * 1.6 + V(0, 0.6, 0), UP, 10, 50, 0.5, 1.2, s.a.Y)
			Fx.kick(0.7)
			local n = math.clamp(math.floor(s.gap / 3), 1, 6)
			for i = 1, n do
				Tempo.after(0.26 * i / n, function()
					local at = s.a + s.dir * s.gap * i / (n + 0.6)
					Stone.heave(facing(at - s.dir * 2, s.dir), 2, 1.3 + i * 0.2, 0.26, 80)
					Stone.shards(k, at, UP, 3, 34, 0.4, 0.9, s.a.Y)
				end)
			end
		end },
		{ 0.6, function(s: Set)
			local k = s.bag.look
			local foot = facing(s.b, s.dir)
			Wind.star(k, s.to() - V(0, 2, 0), 9, 0.1)
			Stone.ring(s.b, 4.6, 6, 3, 0.55, rnd())
			Scars.crack(foot, 9, 3, 360)
			Stone.puff(k, s.b, 14, 4, 46)
			Stone.shards(k, s.b + V(0, 1, 0), UP, 12, 66, 0.5, 1.4, s.b.Y)
			Wind.streaks(k, CFrame.new(s.b + V(0, 1, 0)) * UPWARD, 12, 3.6, 9, 80, 0.35)
			Sfx.play("Pillar", s.b, 0.85); Sfx.play(k.sound.crack, s.b, 0.8); Fx.kick(1.1)
			-- One column under them, broken as soon as it has thrown them ...
			local col, broken, t = Stone.column(k, foot, 5, 13), false, 0
			s.bag.first = col
			Tempo.run(0.5, function(_, dt)
				t += dt
				if broken then return end
				col.set(math.min(12, math.max(col.high(), Anim.where(s.victim).Y - s.b.Y - 2.8)))
				if t > 0.38 then broken = true; col.shatter(s.dir * 5, 22); Sfx.play("crumble", s.b) end
			end)
			-- ... and one that carries him up beside them.
			Tempo.after(0.16, function()
				local at = s.b - s.dir * 6.5
				local mine = Stone.column(k, facing(at, s.dir), 5.4, TOP + 1)
				s.bag.perch = mine
				Stone.ring(at, 4.6, 4, 2.4, 0.5, rnd())
				Stone.puff(k, at, 10, 3.4, 34)
				Sfx.play("Pillar", at, 1)
				Tempo.run(0.42, function() mine.set(math.clamp(Anim.where(s.caster).Y - s.b.Y - 3, mine.high(), TOP)) end, function() mine.set(TOP) end)
			end)
		end },
		{ 1.3, function(s: Set)
			local k = s.bag.look
			local at = s.to():Lerp(s.from(), 0.35) + V(0, 0.8, 0)
			Wind.star(k, at, 11, 0.13)
			for j = 0, 1 do Wind.arc(k, facing(at, s.dir), { r0 = 1.2, r1 = 6.5, from = j / 2, sweep = 0.5, spin = 0.3, wide = 0.6, time = 0.26 }) end
			Stone.shards(k, at, s.dir + UP * 0.7, 10, 60, 0.5, 0.9, s.b.Y)
			Wind.dust(k, facing(at, s.dir + UP * 0.6), 12, 2.6, 60, 30, 0.6, 0.15)
			Sfx.play(k.sound.crack, s.b); Sfx.play("slam", s.b, 0.9); Fx.kick(1.1)
		end },
		{ 1.52, function(s: Set) -- two pieces of the arena stand up and lean in
			local k = s.bag.look
			local mid = s.b + s.dir * AWAY
			local list = {}
			s.bag.cliffs = list
			-- A picture that stays where it is (reduced camera motion, or somebody watching these two) may have
			-- one of them right before the fight: that one is glass from beginning to end.
			local still = Quality.calm or not Cine.active()
			for _, w in { -1, 1 } do
				local cliff = Stone.cliff(k, s.b, 16, 32, 8)
				table.insert(list, cliff)
				local base = facing(mid, s.dir)
				local side = base:VectorToWorldSpace(V(w, 0, 0))
				Tempo.run(0.57, function(q)
					local t = q * 0.57
					local up, shut = out(math.min(1, t / 0.34)), part(t, 0.4, 0.57) ^ 2.4
					local open = 19 - 14.6 * shut
					cliff.set(base * CFrame.new(w * open, -33 * (1 - up), 0) * CFrame.Angles(0, 0, -w * 0.3 * up * (1 - shut)), if shut < 0.8 then s.to() else nil, still and side:Dot(((workspace.CurrentCamera.CFrame.Position - mid) * FLAT).Unit) > 0.2)
				end)
				local foot = mid + side * 19
				Stone.ring(foot, 7, 5, 4, 0.6, rnd()); Stone.puff(k, foot, 14, 5, 46)
				Stone.shards(k, foot + V(0, 1, 0), UP, 8, 60, 0.5, 2, s.b.Y)
			end
			Sfx.play("EarthUlt", s.b, 0.9); Sfx.play("Quake", s.b, 0.9); Fx.kick(0.8)
		end },
		{ 2.1, function(s: Set)
			local k = s.bag.look
			local at = s.to()
			Cine.white()
			Wind.star(k, at, 18, 0.12)
			for j = 0, 1 do Wind.arc(k, facing(at, s.side), { r0 = 3, r1 = 22, from = j / 2, sweep = 0.5, spin = 0.2, wide = 1.1, time = 0.34 }) end
			Wind.dust(k, facing(at, s.side) * CFrame.Angles(0, math.pi / 2, 0), 16, 6, 70, 80, 1, 0.15)
			Sfx.play("EarthUlt", s.b, 0.65); Sfx.play(k.sound.crack, s.b, 0.6); Sfx.play("slam", s.b, 0.6); Fx.kick(1.7)
			-- They stay shut for a moment, then fall apart to the two sides.
			Tempo.after(0.14, function()
				for i, c in s.bag.cliffs or {} do c.shatter(facing(s.b, s.dir):VectorToWorldSpace(V(if i == 1 then -20 else 20, 6, 0)), 12, s.b.Y) end
				s.bag.cliffs = nil
				Stone.shards(k, at, UP * 0.3, 16, 44, 1, 2.4, s.b.Y)
				Stone.puff(k, s.b + s.dir * AWAY, 14, 6, 50)
				if s.bag.perch then s.bag.perch.stop(); s.bag.perch = nil end
				Sfx.play("crumble", s.b, 0.7)
			end)
		end },
	},
	stop = function(s)
		for _, c in s.bag.cliffs or {} do c.stop() end
		if s.bag.first then s.bag.first.stop() end
		if s.bag.perch then s.bag.perch.stop() end
	end,
})

---------------------------------------------------------------- Colossus
-- He stands up, something behind him stands up too, and every blow is thrown twice: by him, and by it.
local SCALE, KNOCK = 2.5, 5
local ARM = Stone.FIST + 0.75 / SCALE -- from the middle of a fist to the middle of the body it strikes
-- The giant stands this far behind its prey, whatever the distance was.
local function lair(s: Set): Vector3 return s.b - s.dir * 15 end
local function prey(t: number): Vector3 -- x along the blow, y up
	if t < 0.8 then return Vector3.zero end
	if t < 1.4 then return V(KNOCK * out(part(t, 0.84, 1.12)), 1.3 * (part(t, 0.8, 0.84) - part(t, 1.0, 1.14)), 0) end
	if t < 2.26 then return V(KNOCK, 15 * out(part(t, 1.42, 1.95)) - 1.2 * part(t, 1.95, 2.26), 0) end
	return V(KNOCK, 13.8 * (1 - part(t, 2.26, 2.4) ^ 1.6), 0)
end
Cine.add("Colossus", {
	length = 2.8, beats = { 0.8, 1.4, 2.4 }, stand = 46,
	rise = NONE, lift = { { 0, 0 }, { 2, 15 }, { 2.4, 0 } },
	path = function(who, t, s)
		if who == "caster" then return stand(s, 8) * smooth(part(t, 0.28, 0.56)) end
		local p = prey(t)
		return s.dir * p.X + V(0, p.Y, 0)
	end,
	caster = { { 0, 0.8, act = "ColossusCast" } },
	victim = { { 0, 0.8, act = "ColossusCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- him in front, the thing growing behind him
			return lair(s) + s.dir * (24 + 3 * k) + s.side * (13 - k) + V(0, 1.6, 0), lair(s) + V(0, 4 + 7 * out(k), 0) + s.dir * 4, 12, -5
		end },
		{ t = 0.56, cam = function(k, s) -- two left fists
			return s.b + s.side * (17 - 2 * k) + s.dir * (12 - 2 * k) + V(0, 2.4, 0), s.b - s.dir * (3.5 - 2 * k) + V(0, 6.5 - 1.5 * k, 0), 14, 5 - 4 * k
		end },
		{ t = 1.14, cam = function(k, s) -- from under the rising one
			return s.b - s.side * (17 - 2 * k) + s.dir * 15 + V(0, 1.4, 0), s.to():Lerp(lair(s) + V(0, 10, 0), 0.25), 14, -7 + 5 * k
		end },
		{ t = 1.68, cam = function(k, s) -- under both hands, he small between its feet
			return s.b + s.dir * (18 + 2 * k) + s.side * (5 - k) + V(0, 1.6, 0), s.b - s.dir * 5 + V(0, 13 - 2 * k, 0), 18, 4 * k
		end },
		{ t = 2.3, cam = function(k, s)
			return s.b + s.side * (13 - k) + s.dir * (KNOCK + 13) + V(0, 8.5 - k, 0), s.b + s.dir * (KNOCK - 2) + V(0, 4.4 - 2 * k, 0), 14, 3
		end },
		{ t = 2.6, cam = function(k, s) -- what is left of them
			return s.b + s.side * (15 - 2 * k) + s.dir * (KNOCK + 7) + V(0, 9 - k, 0), s.b + s.dir * (KNOCK - 1) + V(0, 1.4, 0), 6, -3
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local k = look(s)
			s.bag.look = k
			Sky.veil(k.ink[4], 0.07, 0.1, 2.3, 0.6)
			local home = lair(s)
			local g = Stone.giant(k, home, SCALE)
			s.bag.giant = g
			burst(k, home, 7, 1.8)
			Sfx.play("EarthUlt", s.a, 0.8); Sfx.play("Quake", s.a, 0.8); Fx.kick(1)
			local place = facing(home, s.dir)
			-- Fists in the giant's own space, on the very path of the body they strike.
			local function hand(t: number, w: number): Vector3
				local rest = V(3.7 * w, 4 + 0.3 * math.sin(t * 5), -2.4)
				local p = prey(math.max(t, if w < 0 then 0.8 else 1.4))
				local body = V(0.3 * w, (3 + p.Y) / SCALE, -(15 + p.X) / SCALE + ARM)
				local under = V(0.2, (2.6 + p.Y) / SCALE - ARM, -(15 + p.X) / SCALE)
				local at = rest
				if w < 0 then
					local back = V(-4.6, 6.6, 2)
					at = rest:Lerp(back, smooth(part(t, 0.42, 0.68)))
					if t > 0.68 then at = back:Lerp(body, part(t, 0.7, 0.8) ^ 2) end
					if t > 0.98 then at = body:Lerp(rest, smooth(part(t, 0.98, 1.4))) end
				else
					local low = V(4.4, 0.9, 1.4)
					at = rest:Lerp(low, smooth(part(t, 1.0, 1.26)))
					if t > 1.26 then at = low:Lerp(under, part(t, 1.29, 1.4) ^ 2) end
					if t > 1.56 then at = under:Lerp(rest, smooth(part(t, 1.56, 1.8))) end
				end
				if t > 1.7 then
					at = at:Lerp(V(1.2 * w, 12.2, 0.6), smooth(part(t, 1.7, 2.1)))
					local last = prey(math.max(t, 2.26))
					at = at:Lerp(V(1.15 * w, (last.Y + 1.4) / SCALE + 1.1, -(12.8 + last.X) / SCALE), part(t, 2.18, 2.28) ^ 1.6)
				end
				return at
			end
			local shed = 0
			Tempo.run(2.8, function(q, dt)
				if s.bag.giant ~= g then return end
				local t = q * 2.8
				local one, two, three = part(t, 0.7, 0.8) - smooth(part(t, 0.98, 1.3)), part(t, 1.3, 1.4) - smooth(part(t, 1.58, 1.8)), part(t, 2.2, 2.4) ^ 2
				local bow = smooth(part(t, 1.75, 2.1)) * (1 - part(t, 2.18, 2.3))
				local wind = smooth(part(t, 0.42, 0.68)) * (1 - part(t, 0.68, 0.8))
				local cf = place * CFrame.new(0, -2.4 * two * (1 - part(t, 1.3, 1.4)), -3 * one - 2 * two - 4 * three)
				g.pose(cf * CFrame.Angles(-0.3 * one + 0.14 * two + 0.24 * bow - 0.62 * three, 0.45 * wind - 0.42 * one + 0.4 * two, 0), hand(t, -1), hand(t, 1), out(part(t, 0.02, 0.5)))
				shed += dt
				if shed > 0.16 and t < 0.9 then shed = 0; Stone.shards(k, home + V((rnd() - 0.5) * 12, 8 + rnd() * 10, (rnd() - 0.5) * 12), -UP, 2, 8, 0.5, 1.4, s.a.Y) end
			end)
		end },
		{ 0.8, function(s: Set)
			local k = s.bag.look
			local at = s.to() - s.dir * 1.4
			Wind.star(k, at, 13, 0.13)
			for j = 0, 1 do Wind.arc(k, facing(at, s.dir), { r0 = 3, r1 = 10, from = j / 2, sweep = 0.5, spin = 0.3, wide = 0.8, time = 0.28 }) end
			Wind.dust(k, facing(at, s.dir), 14, 4, 80, 35, 0.8, 0.15)
			Stone.shards(k, at, s.dir + UP * 0.4, 14, 74, 0.6, 1.8, s.b.Y)
			Stone.heave(facing(s.b, s.dir), 5, 2, 0.3, 150)
			Sfx.play("EarthHeavy", s.b, 0.8); Sfx.play(k.sound.crack, s.b, 0.8); Fx.kick(1.3)
			-- heels through the floor
			local groove = Scars.groove(s.b, 2.2)
			Tempo.run(0.3, function() local p = Anim.where(s.victim); groove(V(p.X, s.b.Y, p.Z)) end)
		end },
		{ 1.4, function(s: Set)
			local k = s.bag.look
			local at = s.to() - V(0, 1.4, 0)
			local foot = s.b + s.dir * KNOCK
			Wind.star(k, at, 13, 0.13)
			Wind.streaks(k, CFrame.new(at) * UPWARD, 14, 4.5, 12, 100, 0.35)
			Stone.ring(foot, 5.5, 5, 3.2, 0.6, rnd())
			Stone.puff(k, foot, 14, 4.4, 50)
			Stone.shards(k, foot + V(0, 1, 0), UP, 16, 84, 0.45, 1.7, s.b.Y)
			Sfx.play("EarthHeavy", s.b, 0.7); Sfx.play(k.sound.crack, s.b, 0.7); Fx.kick(1.4)
		end },
		{ 2.4, function(s: Set)
			local k = s.bag.look
			local foot = s.b + s.dir * KNOCK
			Cine.white()
			Wind.star(k, foot + V(0, 2, 0), 18, 0.12)
			burst(k, foot, 7.5, 2.6)
			Wind.dust(k, CFrame.new(foot + V(0, 1, 0)) * UPWARD, 14, 6, 60, 88, 1.2, 0.2)
			Sfx.play("EarthUlt", s.b, 0.65); Sfx.play("Quake", s.b, 0.7); Sfx.play("slam", s.b, 0.6); Fx.kick(1.7)
			Tempo.after(0.2, function()
				local g = s.bag.giant
				if not g then return end
				-- Its work is done: it goes back to being stones.
				g.crumble(-s.dir * 38, s.a.Y); s.bag.giant = nil
				Stone.puff(k, lair(s) + s.dir * 4 + V(0, 6, 0), 16, 7, 34)
				Sfx.play("crumble", s.a, 0.6)
			end)
		end },
	},
	stop = function(s) if s.bag.giant then s.bag.giant.stop(); s.bag.giant = nil end end,
})

---------------------------------------------------------------- Mountainfall
-- One man, one mountain, both hands under it.
local HILL = 22
local TIP = HILL * Stone.ROOT -- how far its lowest point hangs under its middle
local ROOM = 17
Cine.add("Mountainfall", {
	length = 3, beats = { 2.4 }, stand = 58,
	rise = NONE, lift = { { 0, 0 }, { 3, 0 } },
	path = function(who, t, s)
		-- Under it nothing moves; when it bursts, the floor gives them back.
		if who == "victim" then return V(0, 4.8 * math.sin(part(t, 2.64, 3) * math.pi), 0) end
		-- He needs room: back first, and all of it forward again with the throw.
		local back = -s.dir * math.max(0, ROOM - s.gap)
		return back * (smooth(part(t, 0.05, 0.4)) - 0.6 * smooth(part(t, 1.95, 2.3)) - 0.4 * smooth(part(t, 2.7, 3)))
	end,
	caster = { { 0, 2.4, act = "MountainfallCast" } },
	victim = { { 0, 2.4, act = "MountainfallCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- hands under the edge of the land
			local at = s.from() * FLAT + V(0, s.a.Y, 0)
			return at + s.dir * (7 - k) + s.side * (5 - k) + V(0, 1.1, 0), at + s.dir * 0.8 + V(0, 2.4, 0), 0, -5
		end },
		{ t = 0.62, cam = function(k, s) -- and the land comes
			local at = s.from() * FLAT + V(0, s.a.Y, 0)
			return at + s.dir * (11.5 + 1.5 * k) + s.side * (8 + 2 * k) + V(0, 1.2, 0), at - s.dir * 2 + V(0, 4 + 10 * smooth(k), 0), 20, 5 - 6 * k
		end },
		{ t = 1.36, cam = function(k, s) -- all of it on two hands
			local at = s.from() * FLAT + V(0, s.a.Y, 0)
			return at + s.dir * (9.5 - 1.5 * k) + s.side * (4.5 - k) + V(0, 1.2, 0), at + V(0, 6.5, 0), 14, -5
		end },
		{ t = 1.62, cam = function(k, s) -- and the enemy, who has to look up for it
			return s.b + s.dir * (3.4 + k) + s.side * (5.6 - k) + V(0, 1.6, 0), s.to():Lerp(s.from() + V(0, 11, 0), 0.4), 16, 4
		end },
		{ t = 1.88, cam = function(k, s) -- the throw, all of him under all of it
			local at = s.a + s.dir * math.min(0, s.gap - ROOM)
			return at + s.dir * 8 + s.side * (22 + 4 * k) + V(0, 2.4, 0), at + s.dir * (4 + 8 * k) + V(0, 11 - k, 0), 20, 3
		end },
		{ t = 2.3, cam = function(k, s)
			return s.b + s.side * (31 + 8 * out(k)) - s.dir * 9 + V(0, 4 + 6 * out(k), 0), s.b - s.dir * 2 + V(0, 9 - 3 * k, 0), 12, 0
		end },
		{ t = 2.74, cam = function(k, s)
			return s.b + s.side * (18 - 3 * k) + s.dir * 7 + V(0, 10 - 2 * k, 0), s.b + V(0, 1.6, 0), 4, -3
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local k = look(s)
			s.bag.look = k
			Sky.veil(k.ink[4], 0.07, 0.1, 2.4, 0.6)
			Stone.loosen(k, s.a, 11, 18, 5, 0.6)
			Scars.crack(facing(s.a, s.dir), 12, 4, 360)
			Sfx.play("EarthGather", s.a, 0.8); Fx.kick(0.4)
		end },
		{ 0.35, function(s: Set) -- it will not come; the floor breaks round his feet first
			local k = s.bag.look
			local at = s.from() * FLAT + V(0, s.a.Y, 0)
			Stone.ring(at, 4, 5, 2.6, 0.5, rnd()); Stone.puff(k, at, 10, 3, 30)
			Sfx.play(k.sound.crack, at, 0.7); Fx.kick(0.6)
		end },
		{ 0.6, function(s: Set)
			local k = s.bag.look
			local rock = Stone.hill(k, s.a, HILL)
			s.bag.rock = rock
			local home = s.a - s.dir * math.max(0, ROOM - s.gap)
			local hole = home - s.dir * 15
			local turn = rnd() * 6
			Stone.puff(k, hole, 18, 7, 60); Stone.ring(hole, 11, 7, 4.2, 0.6, rnd())
			Stone.shards(k, hole + V(0, 1, 0), UP, 12, 50, 0.6, 1.8, s.a.Y)
			Sfx.play("EarthUlt", home, 0.7); Sfx.play("Quake", home, 0.7); Fx.kick(1.1)
			local shed, late = 0, 0
			Tempo.run(1.8, function(q, dt)
				if s.bag.rock ~= rock then return end
				local t = 0.6 + q * 1.8
				-- Out of the ground behind him, over his head, tip down into his hands.
				local held = home + V(0, 6 + TIP, 0)
				local k1 = smooth(part(t, 0.6, 1.28))
				local p = (hole - V(0, 16, 0)):Lerp(held + V(0, 2.5, 0), k1) - s.dir * 5 * math.sin(k1 * math.pi)
				p -= V(0, 3.6, 0) * (smooth(part(t, 1.28, 1.42)) - 0.35 * smooth(part(t, 1.44, 1.7)) + 0.4 * smooth(part(t, 1.72, 1.88)))
				-- The throw is short and flat; the fall is the mountain's own.
				if t > 1.92 then
					local z = part(t, 1.92, 2.4)
					local to = s.b + V(0, 9, 0)
					p = p:Lerp(V(to.X, p.Y, to.Z), smooth(math.min(1, z * 1.15))) + V(0, 9 * math.sin(math.min(1, z * 1.6) * math.pi / 2) * (1 - z), 0)
					p = V(p.X, p.Y + (to.Y - p.Y) * part(z, 0.42, 1) ^ 2.2, p.Z)
				end
				rock.set(CFrame.new(p) * CFrame.Angles(0.05 * math.sin(t * 9) * (1 - part(t, 1.3, 1.9)), turn + t * 0.25, 0.04 * math.cos(t * 8)))
				shed += dt; late += dt
				if shed > 0.14 and t < 2 then shed = 0; Stone.shards(k, p + V((rnd() - 0.5) * 12, -8, (rnd() - 0.5) * 12), -UP, 2, 8, 0.6, 1.7, s.a.Y) end
				if t > 0.9 and t < 2.3 and rnd() < dt * 18 then -- loose earth runs off its edges
					local a = rnd() * math.pi * 2
					Wind.dust(k, CFrame.new(p + V(math.cos(a) * 6, -5, math.sin(a) * 6)) * UPWARD:Inverse(), 2, 2.2, 14, 14, 0.9, 0.25)
				end
				if late > 0.2 and t > 1.3 and t < 1.9 then late = 0; Fx.kick(0.2) end
			end)
		end },
		{ 1.36, function(s: Set) -- the weight arrives: his feet go into the floor
			local k = s.bag.look
			local at = s.from() * FLAT + V(0, s.a.Y, 0)
			Stone.ring(at, 3.8, 6, 1.6, 0.4, rnd()); Stone.puff(k, at, 14, 3, 44)
			Stone.heave(CFrame.new(at), 6, 1.4, 0.3)
			Sfx.play("slam", at, 0.7); Fx.kick(0.8)
		end },
		{ 2.02, function(s: Set)
			local k = s.bag.look
			local at = s.from() * FLAT + V(0, s.a.Y, 0)
			Stone.puff(k, at, 12, 3.4, 46); Stone.heave(facing(at, s.dir), 5, 1.4, 0.3, 160)
			Sfx.play("dash", at, 0.45); Sfx.play("EarthHeavy", at, 0.7); Fx.kick(0.8)
		end },
		{ 2.4, function(s: Set)
			local k = s.bag.look
			Cine.white()
			burst(k, s.b, 12, 3.2)
			for i = 1, 6 do local a = i * math.pi / 3; Stone.puff(k, s.b + V(math.cos(a), 0, math.sin(a)) * 12, 4, 6, 50) end
			Sfx.play("EarthUlt", s.b, 0.55); Sfx.play("Quake", s.b, 0.6); Sfx.play(k.sound.crack, s.b, 0.5); Sfx.play("slam", s.b, 0.5); Fx.kick(1.8)
			-- It stands where they stood for a moment, then it is only stones, and there they are.
			Tempo.after(0.24, function()
				if s.bag.rock then s.bag.rock.shatter(V(0, 4, 0), 42, s.b.Y); s.bag.rock = nil end
				for i = 1, 4 do
					local a = CFrame.new(s.b) * CFrame.Angles(0, i * math.pi / 2 + 0.6, 0)
					Stone.shards(k, (a * CFrame.new(0, 6 + i * 3, -7)).Position, a.LookVector + V(0, 0.5, 0), 5, 50, 0.5, 3, s.b.Y)
				end
				Stone.puff(k, s.b + V(0, 5, 0), 14, 7, 44)
				Sfx.play("crumble", s.b, 0.5); Fx.kick(0.6)
			end)
		end },
	},
	stop = function(s) if s.bag.rock then s.bag.rock.stop(); s.bag.rock = nil end end,
})
return Cine
