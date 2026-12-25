--!strict
-- The ultimates, as films. Times are in the scene's own seconds; Cine stretches them to
-- fit the server's beats. `a` is the floor under the caster, `b` under the victim.
local Aura = require(script.Parent.Aura)
local Cine = require(script.Parent.Cine)
local Epic = require(script.Parent.Epic)
local Fx = require(script.Parent.Fx)
local Grand = require(script.Parent.Grand)
local Sfx = require(script.Parent.Sfx)
local Tempo = require(script.Parent.Tempo)
type Set = Cine.Set
local V = Vector3.new
local UPWARD = Grand.UPWARD
local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function mix(a: Vector3, b: Vector3, k: number): Vector3 return a:Lerp(b, k) end
-- A smooth path through points.
local function through(p: { Vector3 }): (number) -> Vector3
	return function(k)
		local n = #p - 1
		local i = math.clamp(math.floor(k * n) + 1, 1, n)
		local t = k * n - (i - 1)
		local a, b, c, d = p[math.max(1, i - 1)], p[i], p[i + 1], p[math.min(#p, i + 2)]
		return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
	end
end

-- Points that wind round a centre line from `a` to `b`.
local function coil(a: Vector3, b: Vector3, s: Set, turns: number, r0: number, r1: number, n: number, phase: number?): { Vector3 }
	local p = {}
	for i = 0, n do
		local k = i / n
		local w, r = (phase or 0) + k * turns * math.pi * 2, r0 + (r1 - r0) * k
		table.insert(p, mix(a, b, k) + s.dir * (math.cos(w) * r) + s.side * (math.sin(w) * r))
	end
	return p
end
local function join(...: { Vector3 }): { Vector3 }
	local all = {}
	for _, list in { ... } do for _, x in list do table.insert(all, x) end end
	return all
end
local function root(m: Model): BasePart return m:FindFirstChild("HumanoidRootPart") :: BasePart end

---------------------------------------------------------------- FIRE: Inferno
-- He calls two serpents out of the ground. One takes the enemy by the throat, the other
-- carries them up, they cross through them in the air, and come down together.
Cine.add("Inferno", {
	length = 2.4, beats = { 0.6, 1.1, 1.6, 2.2 },
	rise = { { 0, 0 }, { 0.5, 1.5 }, { 1.2, 8 }, { 1.9, 9 }, { 2.4, 7 } },
	lift = { { 0, 0 }, { 0.58, 0 }, { 0.75, 3 }, { 1.05, 2.6 }, { 1.35, 13 }, { 1.95, 14 }, { 2.19, 0 }, { 2.4, 0 } },
	caster = { { 0, "FireCall", 0.3, 0.4, 0.6, true }, { 1.0, "FireAscend", 0.35, 0.4, 0.5, true }, { 1.86, "FireDoom", 0.3, 0.4, 0.5, true } },
	victim = { { 0, "Dread", 0.35, 0.4, 0.5, true }, { 0.6, "gut", 0.06, 0.3, 1, true }, { 1.1, "launch", 0.06, 0.4, 1, true }, { 1.6, "Limp", 0.08, 0.6, 1, true }, { 2.16, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- low behind him: the ground opens and it leaves over his shoulder
			return s.a - s.dir * (9 - 2 * k) + s.side * (6.5 - 1.5 * k) + V(0, 1.4 + k, 0), mix(s.from() + V(0, 2.5, 0), s.to(), 0.3 + 0.5 * k), 14, -5
		end },
		{ t = 0.62, cam = function(k, s) -- at the victim's feet
			return s.b + s.side * (11 - 1.5 * k) - s.dir * (5 - 6 * k) + V(0, 1, 0), s.to() + V(0, 1.5 + 2 * k, 0), 8, 6 - 9 * k
		end },
		{ t = 1.22, cam = function(k, s) -- a circle round them in the air
			local a = -0.5 + 1.5 * k
			return s.to() + (s.side * math.cos(a) + s.dir * math.sin(a)) * 15 + V(0, -5 + 2 * k, 0), s.to() + V(0, 1, 0), 10, 5
		end },
		{ t = 1.78, cam = function(k, s) -- his face as he closes his hand
			return s.from() + s.dir * (6 - 0.8 * k) + s.side * 2 + V(0, 0.2, 0), s.from() + V(0, 1.7, 0), -16, 7
		end },
		{ t = 1.98, cam = function(k, s) -- far and low for the fall
			return s.b + s.side * (24 + 9 * out(k)) - s.dir * (3 + 5 * k) + V(0, 2.5 + 4 * out(k), 0), s.b - s.dir * (s.gap * 0.3) + V(0, 10 - 2 * k, 0), 12, 3 * (1 - k)
		end },
	},
	acts = {
		{ 0, function(s: Set)
			Sfx.play("FireUlt", s.a, 1.1)
			Grand.blast(s.a + V(0, 1, 0), s.el, 7, s.a.Y)
			Grand.pillar(s.a, s.el, 2, 26, 0.6)
			Fx.kick(0.8)
			local up = coil(s.a + V(0, -7, 0), s.a + V(0, 10, 0), s, 1.1, 5, 4.4, 6)
			Grand.serpent(s.el, through(join(up, { mix(s.a, s.b, 0.45) + V(0, 9, 0), s.b + V(0, 2.6, 0), s.b + s.dir * 7 + V(0, -5, 0) })), 0.68, 1.5)
		end },
		{ 0.6, function(s: Set)
			Grand.blast(s.b + V(0, 3, 0), s.el, 7, s.b.Y)
			Epic.burn(s.b, s.el, 7, 3)
			Sfx.play("FlareBurst", s.b)
			local up = coil(s.b + V(0, -8, 0), s.b + V(0, 15, 0), s, 1.4, 5.5, 3.6, 7, 2)
			Grand.serpent(s.el, through(join(up, { s.b + s.dir * 6 + V(0, 23, 0), s.b + s.dir * 15 + V(0, 25, 0) })), 0.92, 1.7)
		end },
		{ 1.1, function(s: Set)
			Grand.blast(s.to(), s.el, 7)
			Grand.pillar(s.b, s.el, 2.8, 40, 0.6)
			Sfx.play("EmberRush", s.b, 0.85)
			Fx.kick(0.8)
			for _, w in { -1, 1 } do
				local o, h = s.b + V(0, 14, 0), s.side * (w * 24)
				Grand.serpent(s.el, through({ o + h - V(0, 9, 0), o + h * 0.6 - V(0, 3, 0) + s.dir * 6 * w, o, o - h * 0.6 + V(0, 5, 0) - s.dir * 6 * w, o - h * 0.7 + V(0, 14, 0), o - h * 0.2 + V(0, 20, 0) }), 0.95, 1.5)
			end
		end },
		{ 1.6, function(s: Set)
			Grand.blast(s.to(), s.el, 10)
			for i = 0, 2 do Grand.shock(CFrame.new(s.to()) * CFrame.Angles(i, i * 2, 0), s.el, 34, 0.45, 0.1) end
			Sfx.play("FirebombEnd", s.b)
			Fx.kick(0.9)
		end },
		{ 1.84, function(s: Set)
			for _, w in { 0, math.pi } do Grand.serpent(s.el, through(join(coil(s.b + V(0, 42, 0), s.b + V(0, 8, 0), s, 1, 9, 3.5, 6, w), { s.b + V(0, -6, 0) })), 0.42, 2) end
			Sfx.play("dash", s.b, 0.5)
		end },
		{ 2.2, function(s: Set)
			local at = s.b
			Grand.blast(at + V(0, 3, 0), s.el, 14, at.Y)
			Grand.pillar(at, s.el, 5.5, 75, 0.95)
			Grand.crater(at, s.el, 9, 1.8)
			for i = 1, 6 do local a = i * math.pi / 3; Tempo.after(0.06 + i % 2 * 0.06, function() Grand.pillar(at + V(math.cos(a), 0, math.sin(a)) * 12, s.el, 1.6, 20, 0.6) end) end
			Epic.burn(at, s.el, 13, 3.5)
			Sfx.play("FireUlt", at, 0.8)
			Sfx.play("EarthUlt", at, 1)
			Fx.kick(1.6)
		end },
	},
})

---------------------------------------------------------------- FIRE: Sunfall
-- He rises, the day goes dark round him, and he brings the sun down by hand.
Cine.add("Sunfall", {
	length = 2.8, beats = { 1.9, 2.5 },
	rise = { { 0, 0 }, { 0.2, 0 }, { 1.0, 14 }, { 2.4, 15 }, { 2.8, 12 } },
	lift = { { 0, 0 }, { 1.0, 0 }, { 1.5, 2.2 }, { 1.88, 2.2 }, { 2.05, 0 }, { 2.8, 0 } },
	caster = { { 0, "FireAscend", 0.7, 0.8, 1, true }, { 1.5, "FireDoom", 0.36, 0.6, 1, true } },
	victim = { { 0, "Dread", 0.5, 0.9, 1, true }, { 1.88, "gut", 0.08, 0.5, 1, true }, { 2.46, "lie", 0.06, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- he leaves the ground
			return s.a + s.dir * (10 - 1.5 * k) + s.side * (4 - 2 * k) + V(0, 1, 0), s.from() + V(0, 1 + 2 * k, 0), 4, -5 + 3 * k
		end },
		{ t = 0.62, cam = function(k, s) -- the figure under the sun
			return s.a + s.dir * (17 + 3 * k) - s.side * (8 - 5 * k) + V(0, 1.2, 0), s.a + V(0, 19 + 3 * k, 0), 18, 5 - 5 * k
		end },
		{ t = 1.34, cam = function(k, s) -- his face
			return s.from() + s.dir * (6 - 0.8 * k) + s.side * 2 + V(0, 0.2, 0), s.from() + V(0, 1.7, 0), -16, 7
		end },
		{ t = 1.6, cam = function(k, s) -- under it
			return s.b + s.dir * 11 + s.side * 6 + V(0, 1.2, 0), mix(s.a + V(0, 24, 0), s.b + V(0, 6, 0), math.min(1, k * 1.5)), 20, -6
		end },
		{ t = 2.08, cam = function(k, s) -- it grinds into the floor, then goes
			local go = out(math.clamp((k - 0.5) * 2, 0, 1))
			return s.b + s.side * (24 + 14 * go) - s.dir * (3 + 6 * k) + V(0, 3 + 6 * go, 0), s.b - s.dir * (s.gap * 0.3) + V(0, 8, 0), 12, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			Grand.shock(CFrame.new(s.a + V(0, 0.4, 0)) * UPWARD, s.el, 40, 0.5)
			Grand.cracks(s.a + V(0, 0.1, 0), s.el, 12, 10, 2.4)
			Grand.debris(s.a, 16, 9, 26, 2, s.el)
			Grand.pillar(s.a, s.el, 1.6, 30, 0.9)
			Sfx.play("FireGather", s.a, 0.7)
		end },
		{ 0.4, function(s: Set)
			local sun = Grand.sun(s.el, 9)
			s.bag.sun = sun
			local high = s.a + V(0, 31, 0)
			Tempo.run(2.1, function(k, _)
				local t = 0.4 + k * 2.1
				if s.bag.sun ~= sun then return end
				local fall = math.clamp((t - 1.62) / 0.28, 0, 1)
				local sinkIn = math.clamp((t - 1.9) / 0.6, 0, 1)
				local size = out(math.clamp((t - 0.4) / 0.9, 0, 1)) * (1 - 0.35 * sinkIn)
				sun.set(mix(high, s.b + V(0, 7, 0), fall * fall) - V(0, 7 * sinkIn, 0) + V(math.random() - 0.5, 0, math.random() - 0.5) * sinkIn * 0.9, size)
			end)
			for i = 0, 4 do Tempo.after(i * 0.14, function() Grand.shock(CFrame.new(high) * CFrame.Angles(i * 0.9, i * 1.7, 0), s.el, 48 - i * 5, 0.5, 0.2) end) end
		end },
		{ 1.62, function(s: Set) Epic.pierce(CFrame.lookAt(s.a + V(0, 28, 0), s.b), s.el, 5, 5, 34); Sfx.play("dash", s.b, 0.5) end },
		{ 1.9, function(s: Set)
			Grand.shock(CFrame.new(s.b + V(0, 0.5, 0)) * UPWARD, s.el, 60, 0.6)
			Grand.crater(s.b, s.el, 10, 2)
			Grand.debris(s.b, 16, 8, 34, nil, s.el)
			for i = 0, 5 do Tempo.after(i * 0.1, function() Grand.sparks(CFrame.new(s.b + V(0, 2, 0)) * UPWARD, s.el, 16, 80, 80, 50, 0.8); Grand.body(CFrame.new(s.b + V(0, 1, 0)) * CFrame.Angles(0, i, 0), s.el, 5, 5, 50, 180, 0.5) end) end
			Sfx.play("EarthUlt", s.b)
			Fx.kick(1.2)
		end },
		{ 2.5, function(s: Set)
			if s.bag.sun then s.bag.sun.stop(); s.bag.sun = nil end
			local at = s.b
			Grand.blast(at + V(0, 3, 0), s.el, 18, at.Y)
			Grand.pillar(at, s.el, 8, 95, 1.1)
			for i = 0, 3 do Tempo.after(i * 0.07, function() Grand.shock(CFrame.new(at + V(0, 0.5 + i * 2.5, 0)) * UPWARD, s.el, 95 - i * 16, 0.75, 0.1) end) end
			for i = 1, 8 do local a = i * math.pi / 4; Tempo.after(0.06 + i % 3 * 0.05, function() Grand.pillar(at + V(math.cos(a), 0, math.sin(a)) * 16, s.el, 1.8, 22, 0.7) end) end
			Epic.burn(at, s.el, 16, 3.5)
			Sfx.play("FireUlt", at, 0.75)
			Sfx.play("FirebombEnd", at, 0.7)
			Fx.kick(1.6)
		end },
	},
	stop = function(s) if s.bag.sun then s.bag.sun.stop(); s.bag.sun = nil end end,
})

---------------------------------------------------------------- FIRE: Firebird
-- He burns away into a great bird. Three passes, a climb, and one dive.
Cine.add("Firebird", {
	length = 2.6, beats = { 0.4, 0.9, 1.4, 2.3 },
	rise = { { 0, 0 }, { 2.3, 0 }, { 2.6, 0 } },
	lift = { { 0, 0 }, { 0.38, 0 }, { 0.6, 6 }, { 0.88, 7 }, { 1.1, 11 }, { 1.4, 12 }, { 1.7, 17 }, { 2.1, 17 }, { 2.29, 0 }, { 2.6, 0 } },
	caster = { { 0, "FireWing", 0.2, 1.6, 0.6, true }, { 2.3, "land", 0.06, 0.4, 0.3, true } },
	victim = { { 0, "Dread", 0.2, 0.2, 1, true }, { 0.4, "launch", 0.06, 0.3, 1, true }, { 0.9, "gut", 0.06, 0.3, 1, true }, { 1.4, "Limp", 0.08, 0.8, 1, true }, { 2.26, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- it opens its wings and comes past the lens
			return s.b + s.side * (9 - 2 * k) + s.dir * 4 + V(0, 1.3, 0), mix(s.a + V(0, 4, 0), s.to() + V(0, 2, 0), k), 12, -6
		end },
		{ t = 0.48, cam = function(k, s) -- turning with the passes
			local a = -0.9 + 2.0 * k
			return s.to() + (s.side * math.cos(a) + s.dir * math.sin(a)) * 19 + V(0, -5 - 2 * k, 0), s.to() + V(0, 1.5, 0), 12, 6 - 6 * k
		end },
		{ t = 1.5, cam = function(k, s) -- straight up after it
			return s.b + s.side * 9 - s.dir * 7 + V(0, 1.2, 0), s.b + V(0, 14 + 22 * out(k), 0), 18, 8 * k
		end },
		{ t = 2.0, cam = function(k, s)
			return s.b + s.side * (26 + 8 * out(k)) - s.dir * 5 + V(0, 2.5 + 4 * k, 0), s.b + V(0, 13 - 5 * k, 0), 14, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			Grand.blast(s.a + V(0, 2, 0), s.el, 8, s.a.Y)
			Sfx.play("FireUlt", s.a, 1.25)
			Aura.fade(s.caster, 2.2)
			local c = s.b
			-- One path for the whole flight, timed so it passes through them on each beat.
			local keys = {
				{ 0, s.a + V(0, 3, 0) }, { 0.2, s.a + V(0, 5, 0) - s.dir * 3 }, { 0.4, c + V(0, 3, 0) }, { 0.54, c + s.dir * 15 + V(0, 7, 0) }, { 0.72, c + s.dir * 13 + s.side * 15 + V(0, 10, 0) },
				{ 0.9, c + V(0, 7, 0) }, { 1.04, c - s.dir * 13 - s.side * 13 + V(0, 9, 0) }, { 1.22, c - s.dir * 15 + s.side * 6 + V(0, 5, 0) }, { 1.4, c + V(0, 12, 0) },
				{ 1.62, c + s.dir * 7 + V(0, 28, 0) }, { 1.86, c + V(0, 46, 0) }, { 2.06, c - s.dir * 1 + V(0, 43, 0) }, { 2.3, c + V(0, 2, 0) },
			}
			Grand.bird(s.el, function(k)
				local t = k * 2.3
				local i = 1
				while keys[i + 2] and t > (keys[i + 1][1] :: number) do i += 1 end
				local a, b, d, e = keys[math.max(1, i - 1)], keys[i], keys[i + 1], keys[math.min(#keys, i + 2)]
				local u = math.clamp((t - (b[1] :: number)) / ((d[1] :: number) - (b[1] :: number)), 0, 1)
				return through({ a[2] :: any, b[2] :: any, d[2] :: any, e[2] :: any })((1 + u) / 3)
			end, 2.3, 1.7)
		end },
		{ 0.4, function(s: Set) Grand.blast(s.to(), s.el, 7, s.b.Y); Epic.burn(s.b, s.el, 7, 2.6); Sfx.play("FlareBurst", s.b, 1.1); Fx.kick(0.8) end },
		{ 0.9, function(s: Set) Grand.blast(s.to(), s.el, 7); Sfx.play("EmberRush", s.b, 1); Fx.kick(0.7) end },
		{ 1.4, function(s: Set) Grand.blast(s.to(), s.el, 9); Grand.pillar(s.b, s.el, 2.4, 44, 0.7); Sfx.play("FlareBurst", s.b, 0.85); Fx.kick(0.9) end },
		{ 2.05, function(s: Set) Epic.pierce(CFrame.lookAt(s.b + V(0, 42, 0), s.b + s.dir * 0.1), s.el, 5, 7, 26); Sfx.play("dash", s.b, 0.5) end },
		{ 2.3, function(s: Set)
			local at = s.b
			Grand.blast(at + V(0, 3, 0), s.el, 15, at.Y)
			Grand.crater(at, s.el, 9, 1.8)
			Grand.pillar(at, s.el, 4.5, 60, 0.9)
			-- The wings go on without it, burnt into the floor.
			for _, w in { -1, 1 } do Epic.march(CFrame.lookAt(at, at + s.side * w), s.el, 4, 5, 5, 1.6, 22) end
			Epic.burn(at, s.el, 14, 3.5)
			Sfx.play("FireUlt", at, 0.85)
			Fx.kick(1.6)
		end },
	},
	stop = function(s) Aura.fade(s.caster, 0) end,
})

---------------------------------------------------------------- Any ultimate without a film of its own yet
Cine.add("Any", {
	length = 2.5, beats = { 2.2 },
	rise = { { 0, 0 }, { 0.8, 6 }, { 2, 7 }, { 2.5, 2 } }, lift = { { 0, 0 }, { 0.8, 5 }, { 1.9, 7 }, { 2.18, 0 }, { 2.5, 0 } },
	caster = { { 0, "FireAscend", 0.5, 0.8, 1, true }, { 1.7, "FireDoom", 0.4, 0.4, 0.6, true } },
	victim = { { 0, "Dread", 0.3, 0.3, 1, true }, { 0.5, "launch", 0.08, 0.6, 1, true }, { 1.2, "Limp", 0.1, 0.8, 1, true }, { 2.16, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) return s.a + s.dir * 11 + s.side * (5 - 3 * k) + V(0, 1.2, 0), s.from() + V(0, 1.5, 0), 6, -4 end },
		{ t = 0.7, cam = function(k, s) local a = -0.6 + 1.4 * k; return s.to() + (s.side * math.cos(a) + s.dir * math.sin(a)) * 16 + V(0, -3, 0), s.to() + V(0, 1, 0), 10, 4 end },
		{ t = 1.85, cam = function(k, s) return s.b + s.side * (22 + 10 * out(k)) + V(0, 3 + 4 * k, 0), s.b + V(0, 7, 0), 12, 0 end },
	},
	acts = {
		{ 0, function(s: Set) Epic.gather(root(s.caster), s.el, 0.8, true); Sfx.play(s.el .. "Gather", s.a) end },
		{ 2.2, function(s: Set) Grand.blast(s.b + V(0, 3, 0), s.el, 14, s.b.Y); Grand.pillar(s.b, s.el, 5, 60, 0.9); Sfx.play(s.el .. "Ult", s.b); Fx.kick(1.5) end },
	},
	beat = function(s, n, of) if n < of then Grand.blast(s.to(), s.el, 6); Sfx.play(s.el .. "Heavy", s.b); Fx.kick(0.6) end end,
})
return nil
