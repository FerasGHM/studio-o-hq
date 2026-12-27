--!strict
-- The ultimates of water, earth and air. Same rules as Scenes.luau, where Fire's are.
local Aura = require(script.Parent.Aura)
local Cine = require(script.Parent.Cine)
local Epic = require(script.Parent.Epic)
local Forms = require(script.Parent.Forms)
local Fx = require(script.Parent.Fx)
local Grand = require(script.Parent.Grand)
local Palette = require(script.Parent.Palette)
local Paths = require(script.Parent.Paths)
local Scars = require(script.Parent.Scars)
local Sfx = require(script.Parent.Sfx)
local Sky = require(script.Parent.Sky)
local Storm = require(script.Parent.Storm)
local Tempo = require(script.Parent.Tempo)
local Quality = require(script.Parent.Quality)
local Wind = require(script.Parent.Wind)
type Set = Cine.Set
local V, UPWARD = Vector3.new, Grand.UPWARD
local out, mix, span, through, join = Paths.out, Paths.mix, Paths.span, Paths.through, Paths.join
local function facing(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + dir) end
local function rings(at: Vector3, el: string, n: number, size: number, step: number)
	for i = 0, n - 1 do Tempo.after(i * 0.07, function() Grand.shock(CFrame.new(at + V(0, 0.5 + i * step, 0)) * UPWARD, el, size * (1 - i * 0.16), 0.65, 0.1) end) end
end
local function splash(at: Vector3, r: number)
	Grand.shock(CFrame.new(at + V(0, 0.4, 0)) * UPWARD, "Water", r * 4, 0.6, 0.1)
	Grand.body(CFrame.new(at) * UPWARD, "Water", 12, r * 0.6, r * 5, 60, 0.8, -20)
	Grand.sparks(CFrame.new(at) * UPWARD, "Water", 26, r * 9, 60, 90, 1)
end
local DUST = Color3.fromRGB(160, 138, 112)
local function dust(at: Vector3, r: number) Grand.smoke(CFrame.new(at) * UPWARD, 12, r * 0.5, r * 3.4, 85, 1.3, DUST) end

---------------------------------------------------------------- WATER: Great Wave
-- One wave lifts them, a second takes them sideways, and the third is as tall as the cliffs.
Cine.add("GreatWave", {
	stand = 32, -- how far back the still camera of "reduced motion" stands
	length = 2.4, beats = { 0.7, 1.4, 2.1 },
	rise = { { 0, 0 }, { 0.5, 8 }, { 1.4, 12 }, { 2.1, 14 }, { 2.4, 8 } },
	lift = { { 0, 0 }, { 0.6, 0 }, { 0.95, 8 }, { 1.4, 7 }, { 1.75, 9 }, { 2.08, 1 }, { 2.4, 0 } },
	caster = { { 0, "WaterCall", 0.5, 0.5, 0.6, true }, { 1.0, "WaterPull", 0.4, 0.3, 0.4, true }, { 1.5, "WaterCall", 0.35, 0.3, 0.4, true }, { 1.86, "WaterPull", 0.24, 0.5, 0.4, true } },
	victim = { { 0, "Dread", 0.4, 0.4, 0.5, true }, { 0.68, "launch", 0.06, 0.4, 1, true }, { 1.4, "gut", 0.06, 0.3, 1, true }, { 1.7, "Limp", 0.1, 0.5, 1, true }, { 2.12, "lie", 0.06, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- the pool lifts its master
			return s.a + s.dir * (12 - 2 * k) + s.side * 6 + V(0, 1.2 + 2 * k, 0), s.from() + V(0, 1, 0), 6, -5
		end },
		{ t = 0.58, cam = function(k, s) -- low beside the first wave
			return s.b + s.side * (15 - 2 * k) + s.dir * 7 + V(0, 1.4 + k, 0), s.to() + V(0, 1, 0), 10, 5 - 6 * k
		end },
		{ t = 1.28, cam = function(k, s) -- the second one, from the front
			return s.to() + s.dir * 15 + s.side * (7 - 5 * k) + V(0, 2, 0), s.to() + V(0, 0.5, 0), 8, -6 * k
		end },
		{ t = 1.62, cam = function(k, s) -- tiny, in front of a wall of sea
			return s.b + s.dir * (21 + 4 * k) + s.side * 6 + V(0, 1.6, 0), s.b + V(0, 12, 0) - s.dir * 8, 16, 3
		end },
		{ t = 2.02, cam = function(k, s)
			return s.b + s.side * (28 + 8 * out(k)) + s.dir * 8 + V(0, 5 + 5 * k, 0), s.b + V(0, 7, 0) - s.dir * 4, 12, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			splash(s.a, 9)
			Forms.twist(s.a, "Water", 4.5, 11, 2.3)
			Forms.twist(s.a, "Water", 11, 3, 1.4, true)
			Sfx.play("WaterUlt", s.a, 1.1)
			Fx.kick(0.6)
		end },
		{ 0.4, function(s: Set) Forms.tide(facing(s.a + s.dir * 2, s.dir), 18, 9, s.gap + 6, 0.8) end },
		{ 0.7, function(s: Set) splash(s.b, 9); Grand.pillar(s.b, "Water", 2.6, 24, 0.7); Sfx.play("Geyser", s.b); Fx.kick(0.8) end },
		{ 1.02, function(s: Set) Forms.tide(facing(s.b + s.side * 20 + V(0, 2, 0), -s.side), 20, 14, 34, 0.85); Sfx.play("WaterHeavy", s.b, 0.9) end },
		{ 1.4, function(s: Set) Grand.shock(CFrame.new(s.to()) * CFrame.Angles(0.4, 0.8, 0), "Water", 34, 0.5, 0.1); splash(s.b, 11); Sfx.play("Undertow", s.b); Fx.kick(1) end },
		{ 1.5, function(s: Set)
			Forms.tide(facing(s.b - s.dir * 24, s.dir), 58, 34, 36, 1.15, 0.36)
			Tempo.after(0.1, function() Forms.tide(facing(s.b - s.dir * 30, s.dir), 70, 40, 36, 1.15, 0.36) end)
			Sfx.play("WaterUlt", s.b, 0.75)
		end },
		{ 2.1, function(s: Set)
			splash(s.b, 18)
			Grand.crater(s.b, "Water", 10, 1.8)
			Grand.pillar(s.b, "Water", 5, 46, 0.9)
			rings(s.b, "Water", 4, 90, 2)
			for i = 1, 6 do local a = i * math.pi / 3; Tempo.after(0.05 * i, function() splash(s.b + V(math.cos(a), 0, math.sin(a)) * 13, 8) end) end
			Sfx.play("EarthUlt", s.b, 1.1)
			Fx.kick(1.6)
		end },
	},
})

---------------------------------------------------------------- WATER: Leviathan
-- Something old lives under the floor. It comes when called.
Cine.add("Leviathan", {
	stand = 34, -- how far back the still camera of "reduced motion" stands
	length = 2.9, beats = { 0.8, 1.7, 2.6 },
	rise = { { 0, 0 }, { 2.9, 0 } },
	lift = { { 0, 0 }, { 0.76, 0 }, { 0.95, 5 }, { 1.4, 18 }, { 2.2, 21 }, { 2.35, 21 }, { 2.58, 0 }, { 2.9, 0 } },
	caster = { { 0, "WaterCall", 0.6, 0.4, 0.6, true }, { 0.7, "Leviathan", 0.2, 0.9, 0.5, true }, { 1.5, "FireAscend", 0.3, 0.5, 0.5, true }, { 2.2, "WaterPull", 0.4, 0.5, 0.4, true } },
	victim = { { 0, "Dread", 0.4, 0.6, 0.5, true }, { 0.78, "launch", 0.06, 0.5, 1, true }, { 1.4, "Limp", 0.1, 0.3, 1, true }, { 1.7, "gut", 0.06, 0.4, 1, true }, { 2.2, "Limp", 0.1, 0.6, 1, true }, { 2.58, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- something passes under the floor
			return s.b + s.dir * (10 - 2 * k) + s.side * 4 + V(0, 1.1, 0), mix(s.to(), s.b, 0.4 * k) + V(0, 0.5, 0), 4, -4
		end },
		{ t = 0.7, cam = function(k, s) -- it arrives
			return s.b + s.side * (19 + 4 * k) - s.dir * 8 + V(0, 1.6 + 3 * k, 0), s.b + V(0, 6 + 9 * out(k), 0), 14, 6 - 5 * k
		end },
		{ t = 1.25, cam = function(k, s) -- side on, its head beside its prey
			return s.b - s.dir * (22 - 3 * k) + s.side * 5 + V(0, 17 + 2 * k, 0), s.b + s.side * 4 + V(0, 20, 0), 6, -5 + 5 * k
		end },
		{ t = 1.95, cam = function(k, s) -- his hand comes down
			return s.from() + s.dir * (6.6 - k) + s.side * 2.4 + V(0, 0.2, 0), s.from() + V(0, 1.4, 0), -12, 6
		end },
		{ t = 2.24, cam = function(k, s) -- and it dives
			return s.b + s.side * (27 + 9 * out(k)) - s.dir * 6 + V(0, 3 + 4 * k, 0), s.b + V(0, 13 - 5 * k, 0), 14, 3 * (1 - k)
		end },
	},
	acts = {
		{ 0, function(s: Set)
			Forms.twist(s.b, "Water", 10, 2.4, 0.9, true)
			for i = 0, 5 do Tempo.after(i * 0.1, function() splash(mix(s.a, s.b, i / 5) + s.side * math.sin(i * 2) * 3, 3.6) end) end
			Sfx.play("WaterGather", s.b, 0.7)
		end },
		{ 0.62, function(s: Set)
			local c, side, dir = s.b, s.side, s.dir
			-- One creature for the whole film: up through them, round, a long look, crush, and down.
			local climb = through(join({ c - V(0, 14, 0), c + V(0, 2, 0) }, Paths.coil(c + V(0, 9, 0), c + V(0, 25, 0), dir, side, 1.15, 9, 11, 5, 2.2), { c + side * 13 + V(0, 24, 0) }))
			local stare = through({ c + side * 13 + V(0, 24, 0), c + side * 9.5 + V(0, 21.5, 0), c + side * 3 + V(0, 20, 0), c - side * 11 + V(0, 25, 0) })
			local dive = through({ c - side * 11 + V(0, 25, 0), c - side * 8 + V(0, 38, 0), c + V(0, 40, 0), c + V(0, 14, 0), c - V(0, 14, 0) })
			Grand.serpent("Water", function(k)
				local t = 0.62 + k * 2.05
				if t < 1.3 then return climb(out(span(t, 0.62, 1.3)) * 0.98) end
				if t < 1.62 then return stare(0.3 * span(t, 1.3, 1.62)) end
				if t < 1.86 then return stare(0.3 + 0.7 * span(t, 1.62, 1.86)) end
				return dive(span(t, 1.86, 2.67) ^ 1.25)
			end, 2.05, 2.7)
		end },
		{ 0.8, function(s: Set) splash(s.b, 14); Grand.crater(s.b, "Water", 9, 2); Grand.pillar(s.b, "Water", 4, 34, 0.8); Sfx.play("WaterUlt", s.b, 0.9); Fx.kick(1.2) end },
		{ 1.7, function(s: Set)
			for i = 0, 2 do Grand.shock(CFrame.new(s.to()) * CFrame.Angles(i, i * 2, 0), "Water", 36, 0.5, 0.1) end
			Grand.body(CFrame.new(s.to()), "Water", 14, 4, 40, 180, 0.6, -10)
			Sfx.play("Undertow", s.b, 0.8)
			Fx.kick(1)
		end },
		{ 2.6, function(s: Set)
			splash(s.b, 18)
			Grand.crater(s.b, "Water", 11, 1.9)
			Grand.pillar(s.b, "Water", 6, 62, 1)
			for i = 1, 6 do local a = i * math.pi / 3; Tempo.after(0.04 * i, function() Grand.pillar(s.b + V(math.cos(a), 0, math.sin(a)) * 12, "Water", 1.4, 18, 0.7) end) end
			rings(s.b, "Water", 4, 90, 2.4)
			Sfx.play("WaterUlt", s.b, 0.75); Sfx.play("EarthUlt", s.b, 1)
			Fx.kick(1.6)
		end },
	},
})

---------------------------------------------------------------- WATER: Abyss
-- A piece of the deep sea, with someone inside it.
Cine.add("Abyss", {
	length = 2.7, beats = { 0.6, 1.1, 1.6, 2.4 },
	rise = { { 0, 0 }, { 0.6, 6 }, { 1.9, 9 }, { 2.4, 9 }, { 2.7, 5 } },
	lift = { { 0, 0 }, { 0.3, 0 }, { 0.8, 10 }, { 2.1, 12 }, { 2.38, 12 }, { 2.55, 0 }, { 2.7, 0 } },
	caster = { { 0, "WaterCall", 0.4, 0.3, 0.5, true }, { 0.5, "Abyss", 0.5, 1.3, 0.5, true }, { 2.1, "WaterPull", 0.28, 0.5, 0.4, true } },
	victim = { { 0, "Dread", 0.3, 0.2, 0.5, true }, { 0.4, "launch", 0.2, 0.4, 1, true }, { 1.1, "gut", 0.08, 0.3, 1, true }, { 1.6, "Limp", 0.1, 0.9, 1, true }, { 2.52, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- water climbs their legs
			return s.b + s.dir * 11 + s.side * (6 - 3 * k) + V(0, 1.2 + 3 * k, 0), s.to() + V(0, 0.5, 0), 6, -5
		end },
		{ t = 0.58, cam = function(k, s) -- turning round the sphere
			local a = -0.8 + 1.7 * k
			return s.b + V(0, 9 + 2 * k, 0) + (s.side * math.cos(a) + s.dir * math.sin(a)) * 21, s.b + V(0, 11.5, 0), 6, 6 - 8 * k
		end },
		{ t = 1.5, cam = function(k, s) -- past his shoulder: he closes his hands
			return s.from() - s.dir * 7 + s.side * 4.5 + V(0, 2, 0), mix(s.from(), s.to(), 0.7), 4, -4
		end },
		{ t = 1.95, cam = function(k, s) -- the light goes out of it
			return s.b + s.dir * 13 + s.side * 7 + V(0, 8, 0), s.b + V(0, 12, 0), 2, 5 * k
		end },
		{ t = 2.34, cam = function(k, s)
			return s.b + s.side * (25 + 11 * out(k)) - s.dir * 4 + V(0, 4 + 5 * k, 0), s.b + V(0, 10 - 3 * k, 0), 14, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			Forms.twist(s.b, "Water", 6, 9, 0.8)
			splash(s.b, 7)
			Sfx.play("WaterGather", s.b, 0.8)
			local orb = Forms.orb()
			s.bag.orb = orb
			Tempo.run(2.4, function(k)
				if s.bag.orb ~= orb then return end
				local t = k * 2.4
				local d = 17 * out(span(t, 0.25, 0.75))
				-- Each pulse of pressure is a squeeze; the last one goes on for ever.
				for _, b in { 0.6, 1.1, 1.6 } do d -= 3.4 * math.max(0, 1 - math.abs(t - b - 0.06) / 0.14) end
				d *= 1 - 0.88 * span(t, 1.8, 2.36) ^ 2
				orb.set(mix(s.b + V(0, 3, 0), s.b + V(0, 12, 0), out(span(t, 0.25, 0.8))), d)
			end)
		end },
		{ 0.6, function(s: Set) Forms.twist(s.b, "Water", 13, 20, 1.6); rings(s.b, "Water", 2, 50, 2); Sfx.play("Geyser", s.b, 0.8); Fx.kick(0.7) end },
		{ 1.1, function(s: Set) for i = 0, 1 do Grand.shock(CFrame.new(s.to()) * CFrame.Angles(1 + i, i * 2, 0), "Water", 40, 0.5, 0.1) end; Sfx.play("WaterHeavy", s.b, 0.75); Fx.kick(0.8) end },
		{ 1.6, function(s: Set) for i = 0, 1 do Grand.shock(CFrame.new(s.to()) * CFrame.Angles(i * 1.4, i, 0), "Water", 46, 0.5, 0.1) end; Sfx.play("WaterHeavy", s.b, 0.6); Fx.kick(0.9) end },
		{ 1.85, function(s: Set) Epic.gather(s.victim:FindFirstChild("HumanoidRootPart") :: BasePart, "Water", 0.6, false); Sfx.play("dash", s.b, 0.45) end },
		{ 2.4, function(s: Set)
			if s.bag.orb then s.bag.orb.stop(); s.bag.orb = nil end
			local up = s.b + V(0, 12, 0)
			for i = 0, 2 do Grand.shock(CFrame.new(up) * CFrame.Angles(i, i * 2, 0), "Water", 60, 0.6, 0.05) end
			Grand.body(CFrame.new(up), "Water", 22, 5, 70, 180, 0.8, -20)
			Grand.pillar(s.b, "Water", 5, 70, 0.9)
			Tempo.after(0.12, function() splash(s.b, 17); Grand.crater(s.b, "Water", 10, 1.8); rings(s.b, "Water", 4, 86, 2) end)
			Sfx.play("WaterUlt", s.b, 0.8); Sfx.play("EarthUlt", s.b, 1.1)
			Fx.kick(1.6)
		end },
	},
	stop = function(s) if s.bag.orb then s.bag.orb.stop(); s.bag.orb = nil end end,
})

---------------------------------------------------------------- EARTH: Upheaval
-- The ground itself does the fighting: up, up again, and shut.
Cine.add("Upheaval", {
	stand = 50, -- how far back the still camera of "reduced motion" stands
	length = 2.4, beats = { 0.6, 1.3, 2.1 },
	rise = { { 0, 0 }, { 2.4, 0 } },
	lift = { { 0, 0 }, { 0.57, 0 }, { 0.7, 13 }, { 0.9, 15 }, { 1.27, 12.2 }, { 1.4, 23 }, { 1.65, 26 }, { 1.98, 23 }, { 2.12, 22 }, { 2.4, 10 } },
	caster = { { 0, "EarthHeave", 0.6, 0.4, 0.4, true }, { 0.95, "EarthHeave", 0.35, 0.3, 0.4, true }, { 1.62, "EarthSlam", 0.48, 0.5, 0.4, true } },
	victim = { { 0, "Dread", 0.4, 0.3, 0.5, true }, { 0.58, "launch", 0.05, 0.5, 1, true }, { 1.3, "gut", 0.05, 0.3, 1, true }, { 1.62, "Limp", 0.1, 0.6, 1, true }, { 2.1, "gut", 0.05, 0.3, 1, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- a low push past his fists
			return s.a - s.dir * 7 + s.side * (7 - 2 * k) + V(0, 0.9, 0), mix(s.from(), s.to(), 0.25 + 0.5 * k), 10, -5
		end },
		{ t = 0.52, cam = function(k, s) -- from the floor, straight up the tower
			return s.b + s.side * 11 - s.dir * 6 + V(0, 1, 0), s.to() + V(0, 1.5, 0), 14, 6 - 4 * k
		end },
		{ t = 1.18, cam = function(k, s) -- beside them at the top
			return s.b + s.side * 15 + s.dir * 6 + V(0, 14 + 9 * k, 0), s.to(), 8, -7 + 5 * k
		end },
		{ t = 1.6, cam = function(k, s) -- far: two cliffs lean in
			return s.b - s.dir * (37 - 3 * k) + s.side * 5 + V(0, 12, 0), s.b + V(0, 18, 0), 14, 2
		end },
	},
	acts = {
		{ 0, function(s: Set) Grand.cracks(s.a + V(0, 0.1, 0), "Earth", 12, 9, 1.8); Grand.debris(s.a, 16, 9, 22, 0.8, "Earth"); dust(s.a, 6); Sfx.play("EarthGather", s.a); Fx.kick(0.5) end },
		{ 0.3, function(s: Set) Forms.march(facing(s.a, s.dir), "Earth", math.max(2, math.floor(s.gap / 3.4)), 3, 3, 4, 0.9) end },
		{ 0.58, function(s: Set)
			Forms.tower(s.b, 5.5, 12, 1.5)
			Forms.ring(s.b, "Earth", 8, 6, 7, 0.7, 1.6)
			Grand.crater(s.b, "Earth", 8, 1.9); Grand.debris(s.b, 18, 5, 44); dust(s.b, 9)
			Sfx.play("Pillar", s.b, 0.9); Fx.kick(1.1)
		end },
		{ 1.28, function(s: Set)
			Forms.tower(s.b, 7, 22, 0.84)
			Grand.debris(s.to(), 14, 4, 30); dust(s.to(), 6)
			Grand.shock(CFrame.new(s.to()) * UPWARD, "Earth", 34, 0.5, 0.05)
			Sfx.play("EarthHeavy", s.b, 0.8); Fx.kick(1.1)
		end },
		{ 1.6, function(s: Set) -- two slabs of the arena, hinged at the floor
			local slabs = {}
			for _, w in { -1, 1 } do
				local rock = Forms.rock(19, true)
				table.insert(slabs, rock)
				Tempo.run(0.5, function(k)
					local up, shut = out(math.min(1, k * 2)), math.clamp((k - 0.5) / 0.5, 0, 1) ^ 3
					rock.set(CFrame.new(s.b + s.side * w * (27 - 19 * shut) + V(0, -10 + 32 * up, 0)) * CFrame.Angles(0, w, w * 0.4 * (1 - shut)), 1)
				end, function() Tempo.after(0.06, rock.burst) end)
			end
			s.bag.slabs = slabs
			for _, w in { -1, 1 } do Grand.crater(s.b + s.side * w * 24, "Earth", 8, 1.4); dust(s.b + s.side * w * 24, 8) end
			Sfx.play("EarthUlt", s.b, 0.9)
		end },
		{ 2.1, function(s: Set)
			local at = s.to()
			for i = 0, 1 do Grand.shock(facing(at, s.dir) * CFrame.Angles(0, i * 1.5, 0), "Earth", 74, 0.6, 0.05) end
			Grand.debris(at, 30, 7, 50); dust(at, 14); dust(s.b, 14)
			Grand.sparks(CFrame.new(at) * UPWARD, "Earth", 40, 90, 180, 40, 1)
			Sfx.play("EarthUlt", s.b, 0.7); Sfx.play("Quake", s.b, 0.8)
			Fx.kick(1.6)
		end },
	},
	stop = function(s) for _, r in s.bag.slabs or {} do r.burst() end end,
})

---------------------------------------------------------------- EARTH: Colossus
-- He stands up, and something behind him stands up too.
Cine.add("Colossus", {
	stand = 46, -- how far back the still camera of "reduced motion" stands
	length = 2.8, beats = { 0.8, 1.4, 2.4 },
	rise = { { 0, 0 }, { 2.8, 0 } },
	lift = { { 0, 0 }, { 0.78, 0 }, { 1.0, 5 }, { 1.38, 4 }, { 1.65, 10 }, { 2.1, 9 }, { 2.39, 0 }, { 2.8, 0 } },
	caster = { { 0, "EarthHeave", 0.5, 0.2, 0.4, true }, { 0.52, "EarthPunchL", 0.28, 0.2, 0.4, true }, { 1.08, "EarthPunchR", 0.32, 0.2, 0.4, true }, { 1.72, "EarthSlam", 0.68, 0.5, 0.4, true } },
	victim = { { 0, "Dread", 0.4, 0.5, 0.5, true }, { 0.8, "launch", 0.05, 0.4, 1, true }, { 1.4, "gut", 0.05, 0.3, 1, true }, { 1.75, "Limp", 0.1, 0.7, 1, true }, { 2.38, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- him small in front, it rising behind
			return s.a + s.dir * (9 + 3 * k) + s.side * 10 + V(0, 1.1, 0), s.a + V(0, 4 + 9 * out(k), 0) - s.dir * 6, 12 + 4 * k, -4
		end },
		{ t = 0.6, cam = function(k, s) -- a fist the size of a house
			return s.b + s.side * (17 - k) + s.dir * 6 + V(0, 2.4, 0), s.to() + V(0, 2, 0) - s.dir * 3, 12, 6 - 5 * k
		end },
		{ t = 1.18, cam = function(k, s)
			return s.b - s.side * (17 - k) + s.dir * 8 + V(0, 3.4 + 2 * k, 0), s.to() + V(0, 1.5, 0) - s.dir * 3, 12, -6 + 5 * k
		end },
		{ t = 1.72, cam = function(k, s) -- under both hands
			return s.b + s.dir * (15 + 3 * k) + s.side * 3 + V(0, 1.4, 0), s.b - s.dir * 6 + V(0, 17 - 3 * k, 0), 18, 5 * k
		end },
		{ t = 2.36, cam = function(k, s)
			return s.b + s.side * (26 + 10 * out(k)) + s.dir * 7 + V(0, 5 + 5 * k, 0), s.b - s.dir * 5 + V(0, 8, 0), 12, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local g = Forms.giant(2.6)
			s.bag.giant = g
			Grand.crater(s.a - s.dir * 6, "Earth", 12, 2.6); Grand.debris(s.a - s.dir * 6, 24, 12, 34, nil, "Earth"); dust(s.a - s.dir * 6, 14)
			Sfx.play("EarthUlt", s.a, 0.8); Fx.kick(1)
			local far = (s.gap + 7) / 2.6
			-- Fists, in the giant's own space: rest, one, two, both raised, both down.
			local function hand(t: number, w: number): Vector3
				local rest, hit = V(3.6 * w, 4, -2.6), V(0.4 * w, 1.9, -far)
				local mine = if w < 0 then 0.8 else 1.4
				local p = rest
				local back = V(4 * w, 6.4, 1.6)
				if t < mine - 0.3 then p = rest
				elseif t < mine - 0.1 then p = rest:Lerp(back, out(span(t, mine - 0.3, mine - 0.1)))
				elseif t < mine + 0.12 then p = back:Lerp(hit, span(t, mine - 0.1, mine) ^ 2)
				else p = hit:Lerp(rest, out(span(t, mine + 0.12, mine + 0.4))) end
				if t > 1.75 then
					local high = V(1.4 * w, 11.2, -1.4)
					p = p:Lerp(high, out(span(t, 1.75, 2.1)))
					p = p:Lerp(V(1.2 * w, 0.9, -far), span(t, 2.24, 2.4) ^ 2)
				end
				return p
			end
			Tempo.run(2.8, function(k)
				if s.bag.giant ~= g then return end
				local t = k * 2.8
				local lean = -0.2 * math.max(span(t, 0.7, 0.8) - span(t, 0.95, 1.15), span(t, 1.3, 1.4) - span(t, 1.55, 1.75)) + 0.14 * (span(t, 1.8, 2.1) - span(t, 2.24, 2.34)) - 0.45 * span(t, 2.24, 2.4)
				local twist = 0.3 * (span(t, 0.7, 0.8) - span(t, 0.95, 1.2)) * -1 + 0.3 * (span(t, 1.3, 1.4) - span(t, 1.55, 1.8))
				g.pose(facing(s.a - s.dir * 7, s.dir) * CFrame.Angles(lean, twist, 0), hand(t, -1), hand(t, 1), out(span(t, 0, 0.5)))
			end)
		end },
		{ 0.8, function(s: Set) Grand.blast(s.to(), "Earth", 9, s.b.Y); Grand.shock(facing(s.to(), s.dir), "Earth", 44, 0.5, 0.05); dust(s.b, 8); Sfx.play("EarthHeavy", s.b, 0.8); Fx.kick(1.2) end },
		{ 1.4, function(s: Set) Grand.blast(s.to(), "Earth", 10, s.b.Y); Grand.shock(facing(s.to(), s.dir), "Earth", 50, 0.5, 0.05); dust(s.b, 9); Sfx.play("EarthHeavy", s.b, 0.7); Fx.kick(1.3) end },
		{ 2.4, function(s: Set)
			Grand.crater(s.b, "Earth", 13, 1.9); Forms.ring(s.b, "Earth", 12, 11, 9, 0.8, 1.6); Forms.ring(s.b, "Earth", 14, 19, 12, 0.7, 1.4)
			Grand.debris(s.b, 32, 12, 52); dust(s.b, 17); rings(s.b, "Earth", 4, 95, 1.6)
			Sfx.play("EarthUlt", s.b, 0.65); Sfx.play("Quake", s.b, 0.7)
			Fx.kick(1.6)
		end },
	},
	stop = function(s) if s.bag.giant then s.bag.giant.burst(); s.bag.giant = nil end end,
})

---------------------------------------------------------------- EARTH: Mountainfall
-- One long breath, one mountain, one blow.
Cine.add("Mountainfall", {
	stand = 52, -- how far back the still camera of "reduced motion" stands
	length = 3, beats = { 2.4 },
	rise = { { 0, 0 }, { 3, 0 } },
	lift = { { 0, 0 }, { 0.9, 0 }, { 1.4, 3 }, { 2.2, 3.4 }, { 2.36, 0 }, { 3, 0 } },
	caster = { { 0, "Mountainfall", 1.1, 0.8, 0.5, true }, { 1.7, "EarthSlam", 0.6, 0.6, 0.5, true } },
	victim = { { 0, "Dread", 0.6, 1.6, 1, true }, { 2.38, "lie", 0.04, 0.5, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- hands under the edge of the world
			return s.a + s.dir * (8.5 - k) + s.side * 4 + V(0, 0.9, 0), s.from() + V(0, 0.4, 0), -4, -4
		end },
		{ t = 0.6, cam = function(k, s) -- behind the arena wall, something comes loose
			return s.a + s.dir * (18 + 5 * k) + s.side * 9 + V(0, 1.4, 0), s.a + V(0, 6 + 22 * out(k), 0) - s.dir * 9, 18, 4 - 6 * k
		end },
		{ t = 1.36, cam = function(k, s) -- the shadow reaches them
			return s.b - s.dir * 9 + s.side * (5 - 2 * k) + V(0, 1.3, 0), s.to() + V(0, 1 + 5 * k, 0), 8, -5
		end },
		{ t = 1.78, cam = function(k, s) -- under it
			return s.b + s.dir * 12 + s.side * 9 + V(0, 1.2, 0), s.b + V(0, 34 - 24 * k * k, 0), 20, 5
		end },
		{ t = 2.26, cam = function(k, s)
			return s.b + s.side * (36 + 9 * out(k)) - s.dir * 6 + V(0, 5 + 7 * out(k), 0), s.b + V(0, 11 - 2 * k, 0), 14, 0
		end },
	},
	acts = {
		{ 0, function(s: Set) Grand.cracks(s.a + V(0, 0.1, 0), "Earth", 14, 11, 2.4); Grand.debris(s.a, 20, 12, 26, 1.9, "Earth"); dust(s.a, 7); Sfx.play("EarthGather", s.a, 0.8); Fx.kick(0.5) end },
		{ 0.55, function(s: Set)
			local rock = Forms.rock(30, true, 11)
			s.bag.rock = rock
			local from, high, land = s.a - s.dir * 16 - V(0, 18, 0), s.a - s.dir * 6 + V(0, 42, 0), s.b + V(0, 9, 0)
			dust(from + V(0, 19, 0), 16); Grand.crater(s.a - s.dir * 14, "Earth", 12, 1.8)
			Sfx.play("Quake", s.a, 0.7); Fx.kick(1)
			local shed = 0
			Tempo.run(1.85, function(k, dt)
				if s.bag.rock ~= rock then return end
				local t = 0.55 + k * 1.85
				local p = mix(from, high, out(span(t, 0.55, 1.4)))
				p = mix(p, land + V(0, 40, 0), span(t, 1.36, 1.8))
				p = mix(p, land, span(t, 1.8, 2.4) ^ 2.6)
				rock.set(CFrame.new(p) * CFrame.Angles(0.12 * math.sin(t * 1.4), t * 0.35, 0.1))
				shed += dt
				if shed > 0.12 and t < 1.9 then shed = 0; Grand.debris(p - V(0, 12, 0), 3, 11, 4) end -- soil falls away from it
			end)
		end },
		{ 1.8, function(s: Set) Epic.pierce(CFrame.lookAt(s.b + V(0, 40, 0), s.b + s.dir * 0.1), "Earth", 5, 6, 60); Sfx.play("dash", s.b, 0.4) end },
		{ 2.4, function(s: Set)
			if s.bag.rock then s.bag.rock.burst(); s.bag.rock = nil end
			Grand.crater(s.b, "Earth", 16, 1.9)
			Forms.ring(s.b, "Earth", 14, 14, 12, 0.8, 1.6); Forms.ring(s.b, "Earth", 16, 24, 15, 0.7, 1.4)
			Grand.debris(s.b, 36, 14, 60); dust(s.b, 22); rings(s.b, "Earth", 4, 120, 2)
			for i = 1, 6 do local a = i * math.pi / 3; dust(s.b + V(math.cos(a), 0, math.sin(a)) * 15, 9) end
			Sfx.play("EarthUlt", s.b, 0.55); Sfx.play("Quake", s.b, 0.6)
			Fx.kick(1.6)
		end },
	},
	stop = function(s) if s.bag.rock then s.bag.rock.burst(); s.bag.rock = nil end end,
})

---------------------------------------------------------------- AIR: Tempest
-- One palm under the chin, held; then the fighter turns into the hub of a storm, carries
-- the enemy up through it and tears the whole thing down on top of them.
local function part(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end
local function smooth(k: number): number return k * k * (3 - 2 * k) end
local HIGH = 21
Cine.add("Tempest", {
	length = 2.5, beats = { 0.4, 0.8, 1.2, 1.6, 2.2 }, stand = 30,
	rise = { { 0, 0 }, { 2.5, 0 } }, lift = { { 0, 0 }, { 1.7, HIGH }, { 2.2, 0 }, { 2.5, 0 } },
	path = function(who, t, s)
		local reach = (s.b - s.a) * V(1, 0, 1)
		if who == "caster" then
			local touch = reach - s.dir * 1.9
			if t < 0.92 then return touch * part(t, 0.24, 0.4) ^ 2 end
			if t < 1.9 then return touch:Lerp(reach, smooth(part(t, 0.92, 1.06))) end
			local off = reach - s.dir * 5.5
			local k = part(t, 1.9, 2.18)
			if t < 2.28 then return reach:Lerp(off, smooth(k)) + V(0, 3.4 * math.sin(k * math.pi), 0) end
			return off * (1 - 0.5 * smooth(part(t, 2.28, 2.5)))
		end
		if t < 0.92 then return V(0, 0.35 * part(t, 0.4, 0.46) + 0.3 * part(t, 0.46, 0.92), 0) end
		if t < 1.95 then
			local k = part(t, 0.92, 1.72)
			local q = 2 * math.pi * 2.2 * k
			local wide = 5 * math.sin(math.min(1, k * 2.5) * math.pi / 2) * (1 - smooth(part(t, 1.5, 1.9)))
			return (s.dir * math.cos(q) + s.side * math.sin(q)) * wide + V(0, 1.5 + (HIGH - 1.5) * smooth(k) + part(t, 1.72, 1.95), 0)
		end
		return V(0, (HIGH + 1) * (1 - part(t, 1.95, 2.2) ^ 2.2), 0)
	end,
	caster = { { 0, 0.4, act = "TempestCast" } },
	victim = { { 0, 0.4, act = "TempestCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- at the heels of the rush
			return s.a - s.dir * (5 - 3 * k) + s.side * 4.5 + V(0, 1.3, 0), s.b + V(0, 3, 0), 10, 6
		end },
		{ t = 0.36, cam = function(k, s) -- the held blow, creeping in
			local mid = s.from():Lerp(s.to(), 0.55)
			return mid + s.side * (9.4 - 2.6 * k) - s.dir * (0.6 + 0.8 * k) + V(0, -2 + 0.3 * k, 0), mid + V(0, 0.8, 0), -4 - 4 * k, -7 + 3 * k
		end },
		{ t = 0.94, cam = function(k, s) -- it goes up like a tower
			return s.b + s.side * (12 + 9 * out(k)) - s.dir * 5 + V(0, 1.1 + 1.5 * k, 0), s.b + V(0, 3.4 + 8 * out(k), 0), 16, 6 - 4 * k
		end },
		{ t = 1.36, cam = function(k, s) -- round with the body in the wind
			local a = 0.5 + 1.5 * k
			return s.b + (s.side * math.cos(a) + s.dir * math.sin(a)) * (22 - 4 * k) + V(0, s.to().Y - s.b.Y - 5 + 4 * k, 0), s.to(), 4, 9 - 14 * k
		end },
		{ t = 1.95, cam = function(k, s) -- down with them
			return s.b + s.side * 8 - s.dir * 5 + V(0, math.max(3, s.to().Y - s.b.Y + 6), 0), s.to() - V(0, 5, 0), 14, -8
		end },
		{ t = 2.17, cam = function(k, s)
			return s.b + s.side * (11 + 8 * out(k)) - s.dir * 7 + V(0, 6.5 + 5 * k, 0), s.b - s.dir * 2 + V(0, 2.2, 0), 12 - 6 * k, 0 -- high enough to see the rings as rings
		end },
	},
	acts = {
		{ 0, function(s: Set)
			s.bag.look = Palette.of("Air", s.caster)
			Sky.veil(s.bag.look.ink[3], 0.06, 0.1, 2.2, 0.7)
			Wind.streaks(s.bag.look, CFrame.lookAt(s.a + V(0, 2.4, 0) - s.dir * 4, s.b + V(0, 2.4, 0)), 9, 2.6, 8, 80, 0.3, 2)
			Wind.dust(s.bag.look, CFrame.lookAt(s.a + V(0, 0.5, 0), s.a - s.dir + V(0, 0.9, 0)), 7, 2.6, 26, 40, 0.7)
		end },
		{ 0.4, function(s: Set)
			local look = s.bag.look
			local at = s.to() + V(0, 1.2, 0) - s.dir * 0.7
			Sfx.play(look.sound.crack, at); Sfx.play("slam", at, 0.8)
			Wind.star(look, at, 9, 0.16)
			for j = 0, 1 do Wind.arc(look, CFrame.new(at) * UPWARD, { r0 = 1, r1 = 5.5, from = j / 2, sweep = 0.5, spin = 0.3, wide = 0.5, time = 0.24 }) end
			Wind.dust(look, CFrame.new(s.b + V(0, 0.3, 0)) * UPWARD, 6, 2, 16, 85, 0.6)
			Scars.crack(CFrame.lookAt(s.b, s.b + s.dir), 4, 4, 360)
			Sfx.play(look.sound.inhale, at, 0.7) -- the world draws breath while the blow is held
			Fx.kick(0.5)
			-- Small whirlwinds rise behind the two while the blow is held, circle in and become the storm.
			local small = {}
			-- Only where there is power to draw them thick enough to read as whirlwinds.
			for i = 1, if Quality.at(3) then 2 else 0 do
				small[i] = Storm.rise(look, s.b - s.side * 12, 2.2, 10 + 4 * i, 0.35, nil, { rows = 7, stones = 1, thick = 0.6, long = 1.3 })
			end
			s.bag.small = small
			Tempo.run(0.52, function(k)
				for i, w in small do
					-- on the far side of the two from the lens, closing in at the end
					local a = (i - 1.5) * 1.5 + k * 0.45 * (if i % 2 == 0 then -1 else 1)
					local far = 13 - 3 * k - 5 * math.clamp((k - 0.72) / 0.28, 0, 1) ^ 2
					w.move(s.b + (-s.side * math.cos(a) + s.dir * math.sin(a)) * far)
				end
			end, function()
				for _, w in small do w.stop() end
				s.bag.small = nil
			end)
		end },
		{ 0.92, function(s: Set)
			local look = s.bag.look
			if s.bag.small then for _, w in s.bag.small do w.stop() end; s.bag.small = nil end
			s.bag.storm = Storm.rise(look, s.b, 13, 30, nil, 8, { thick = 1.25, mist = true, core = 0.62, wild = true })
			-- The carried body stays lit: inside the funnel it would be a dark shape against the sky.
			local lit = Grand.holder(CFrame.new(s.to()))
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = look.soft:Lerp(Color3.new(1, 1, 1), 0.6), 18, 0, false, lit
			Tempo.run(1.4, function(k)
				local on = s.to()
				lit.Position = on + (workspace.CurrentCamera.CFrame.Position - on).Unit * 4.5 + V(0, 2, 0)
				l.Brightness = 1.5 * math.min(1, k * 6) * math.min(1, (1 - k) * 8)
			end, function() lit:Destroy() end)
			Wind.gust(s.dir, 70, 1.4)
			for i = 1, 6 do Wind.dust(look, CFrame.lookAt(s.b + V(0, 0.6, 0), s.b + V(math.cos(i), 0.15, math.sin(i))), 3, 4, 60, 20, 0.9, 0.1) end
			for i = 1, 4 do local a = CFrame.new(s.b) * CFrame.Angles(0, i * 1.6, 0); Scars.slab((a * CFrame.new(0, 0, -4)).Position, a.LookVector, 2.8, 0.7) end
			Sfx.play("AirUlt", s.b); Sfx.play(look.sound.rush, s.b, 0.7); Fx.kick(1.2)
		end },
		{ 1.95, function(s: Set)
			-- it stays at full size until the slam
			Sfx.play("dash", s.b, 0.6)
		end },
		{ 2.2, function(s: Set)
			local look = s.bag.look
			Cine.white(0.5)
			if s.bag.storm then s.bag.storm.burst(); s.bag.storm = nil end
			Wind.star(look, s.b + V(0, 2, 0), 15, 0.12)
			Storm.wake(look, s.b, s.dir, 13, 1.25)
			Wind.gust(s.dir, 120, 1.8)
			Sfx.play("EarthUlt", s.b, 0.9); Sfx.play(look.sound.crack, s.b, 0.8); Sfx.play(look.sound.rush, s.b, 0.8); Fx.kick(1.7)
		end },
	},
	stop = function(s)
		if s.bag.storm then s.bag.storm.stop(); s.bag.storm = nil end
		if s.bag.small then for _, w in s.bag.small do w.stop() end; s.bag.small = nil end
	end,
	beat = function(s, n, of)
		if n ~= 3 and n ~= 4 then return end
		-- Struck by the wind itself on the way up.
		local look, at = s.bag.look or Palette.of("Air", s.caster), s.to()
		Wind.star(look, at, 6, 0.09)
		Wind.cuts(look, CFrame.lookAt(at, at + s.side) * CFrame.Angles(0, 0, n * 1.1), 3, 6, 0.9, 0.26, -2)
		Sfx.play(look.sound.crack, s.b, 0.9 + n * 0.08); Fx.kick(0.6)
	end,
})

---------------------------------------------------------------- AIR: Skybreaker
-- Kicked through the clouds, followed by lightning.
Cine.add("Skybreaker", {
	length = 2.8, beats = { 0.4, 1.3, 2.5 },
	rise = { { 0, 0 }, { 0.44, 1 }, { 1.1, 44 }, { 1.4, 52 }, { 2.05, 58 }, { 2.48, 2 }, { 2.8, 0 } },
	lift = { { 0, 0 }, { 0.38, 0 }, { 1.05, 46 }, { 1.3, 48 }, { 1.9, 51 }, { 2.1, 50 }, { 2.48, 0 }, { 2.8, 0 } },
	caster = { { 0, "AirKick", 0.38, 0.2, 0.3, true }, { 0.6, "AirSoar", 0.2, 0.4, 0.4, true }, { 1.06, "AirKick", 0.24, 0.2, 0.3, true }, { 1.5, "StormEye", 0.4, 0.2, 0.4, true }, { 2.0, "AirDive", 0.2, 0.7, 0.4, true } },
	victim = { { 0, "Dread", 0.2, 0.2, 0.4, true }, { 0.4, "launch", 0.05, 0.6, 1, true }, { 1.3, "gut", 0.05, 0.4, 1, true }, { 1.8, "Limp", 0.1, 0.6, 1, true }, { 2.47, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s)
			return mix(s.a, s.b, 0.6) + s.side * (9 - k) + V(0, 1.1, 0), s.to() + V(0, 0.5, 0), 4, -5
		end },
		{ t = 0.42, cam = function(k, s) -- the floor falls away
			return s.b + s.side * 7 - s.dir * 6 + V(0, 1.2, 0), s.to(), 16, 8 * k
		end },
		{ t = 0.82, cam = function(k, s) -- above the clouds
			return s.to() + s.side * (13 - 2 * k) + s.dir * 7 + V(0, 1 - 2 * k, 0), s.to() + V(0, 1.4, 0), 6, -6 + 4 * k
		end },
		{ t = 1.5, cam = function(k, s) -- he gathers the storm in one hand
			return s.from() + s.dir * (8 - k) + s.side * 3 - V(0, 2, 0), s.from() + V(0, 1.6, 0), 0, 5
		end },
		{ t = 2.0, cam = function(k, s) -- and comes down with it
			return s.b + s.side * (30 + 8 * out(k)) - s.dir * 7 + V(0, 4 + 5 * k, 0), s.b + V(0, 26 * (1 - math.min(1, k * 1.5)) + 8, 0), 16, 0
		end },
	},
	acts = {
		{ 0, function(s: Set) Grand.shock(CFrame.new(s.a + V(0, 0.4, 0)) * UPWARD, "Air", 30, 0.4, 0.05); Epic.pierce(facing(s.from(), s.dir), "Air", 5, 3, 12); Sfx.play("Skystep", s.a) end },
		{ 0.4, function(s: Set)
			Grand.blast(s.to(), "Air", 9, s.b.Y); Grand.pillar(s.b, "Air", 3, 60, 0.6); dust(s.b, 9); Grand.crater(s.b, "Earth", 7, 1.6)
			Epic.pierce(CFrame.lookAt(s.b + V(0, 4, 0), s.b + V(0, 50, 0) + s.dir * 0.1), "Air", 7, 6.5, 22)
			Sfx.play("AirHeavy", s.b, 0.8); Fx.kick(1.2)
		end },
		{ 0.7, function(s: Set) -- a floor of cloud under them
			for i = 1, 9 do
				local a = i * 2.4
				Grand.smoke(CFrame.new(s.b + V(math.cos(a), 0, math.sin(a)) * (4 + i * 2.6) + V(0, 40 + i % 3, 0)) * UPWARD, 4, 9, 3, 90, 1.5, Color3.fromRGB(214, 226, 236))
			end
		end },
		{ 1.3, function(s: Set) for i = 0, 1 do Grand.shock(CFrame.new(s.to()) * CFrame.Angles(i, i * 2, 0), "Air", 44, 0.5, 0.05) end; Epic.blade(facing(s.to(), s.side) * CFrame.Angles(0, 0, 1), "Air", 8, 3, 0.4, 6); Sfx.play("Crescent", s.b, 0.8); Fx.kick(1) end },
		{ 1.55, function(s: Set)
			-- Thin bolts feed the hand, one after another; never the whole sky at once.
			for i = 0, 3 do Tempo.after(i * 0.13, function()
				local a = i * 1.9
				Forms.bolt(s.from() + V(math.cos(a) * 22, 17, math.sin(a) * 22), s.from() + V(0, 2.6, 0), 0.22, 0.26, 1)
			end) end
			Epic.gather(s.caster:FindFirstChild("HumanoidRootPart") :: BasePart, "Air", 0.5, false)
			Sfx.play("AirGather", s.b, 1.2)
		end },
		{ 2.3, function(s: Set) Forms.bolt(s.b + V(0, 70, 0), s.b, 0.9, 0.55, 4); Epic.pierce(CFrame.lookAt(s.b + V(0, 44, 0), s.b + s.dir * 0.1), "Air", 6, 7, 26) end },
		{ 2.5, function(s: Set)
			Grand.pillar(s.b, "Air", 4.5, 74, 0.8); Grand.crater(s.b, "Air", 12, 1.9); Grand.debris(s.b, 28, 10, 54); dust(s.b, 17)
			rings(s.b, "Air", 4, 100, 2)
			for i = 1, 5 do local a = i * 1.257; Tempo.after(0.05 * i, function() Forms.bolt(s.b + V(0, 1, 0), s.b + V(math.cos(a), 0.1, math.sin(a)) * 20, 0.3, 0.35, 1) end) end
			Sfx.play("AirUlt", s.b, 0.75); Sfx.play("EarthUlt", s.b, 1); Fx.kick(1.6)
		end },
	},
})

---------------------------------------------------------------- AIR: Storm's Eye
-- Silence in the middle. He never leaves the spot; the sky does the work.
Cine.add("StormEye", {
	length = 2.9, beats = { 0.7, 1.2, 1.7, 2.6 },
	rise = { { 0, 0 }, { 0.6, 7 }, { 2, 11 }, { 2.6, 11 }, { 2.9, 5 } },
	lift = { { 0, 0 }, { 0.3, 0 }, { 0.75, 8 }, { 1.7, 11 }, { 2.3, 15 }, { 2.56, 0 }, { 2.9, 0 } },
	caster = { { 0, "AirSoar", 0.4, 0.2, 0.4, true }, { 0.45, "StormEye", 0.7, 1.1, 0.5, true }, { 2.2, "FireDoom", 0.38, 0.5, 0.4, true } },
	victim = { { 0, "Dread", 0.3, 0.2, 0.5, true }, { 0.4, "launch", 0.2, 0.3, 1, true }, { 1.2, "hurtR", 0.05, 0.2, 1, true }, { 1.7, "gut", 0.05, 0.3, 1, true }, { 2.05, "Limp", 0.1, 0.6, 1, true }, { 2.55, "lie", 0.05, 0.4, 0.3, true } },
	shots = {
		{ t = 0, cam = function(k, s) -- eyes shut, leaving the ground
			return s.a + s.dir * (10 - 2 * k) + s.side * 3 + V(0, 1.2 + 4 * k, 0), s.from() + V(0, 0.8, 0), 0, -4
		end },
		{ t = 0.56, cam = function(k, s) -- the whole storm
			return s.b + s.side * (34 - 3 * k) - s.dir * (s.gap * 0.5) + V(0, 6, 0), mix(s.a, s.b, 0.5) + V(0, 11, 0), 14, 3
		end },
		{ t = 1.08, cam = function(k, s)
			local a = -0.6 + 1.5 * k
			return s.to() + (s.side * math.cos(a) + s.dir * math.sin(a)) * 14 + V(0, -2, 0), s.to() + V(0, 0.5, 0), 8, 6 - 8 * k
		end },
		{ t = 1.86, cam = function(k, s) -- he opens his eyes
			return s.from() + s.dir * (6.4 - 0.9 * k) + s.side * 1.6 + V(0, 0.4, 0), s.from() + V(0, 1.5, 0), -14, 4
		end },
		{ t = 2.26, cam = function(k, s) -- everything falls in
			return s.b + s.side * (29 + 9 * out(k)) - s.dir * 7 + V(0, 4 + 5 * k, 0), s.b + V(0, 12 - 5 * k, 0), 15, 0
		end },
	},
	acts = {
		{ 0, function(s: Set) Forms.twist(s.a, "Air", 4, 10, 0.9); Grand.shock(CFrame.new(s.a + V(0, 0.4, 0)) * UPWARD, "Air", 40, 0.5, 0.05); Grand.debris(s.a, 16, 9, 20, 1.6); Sfx.play("AirGather", s.a, 0.8) end },
		{ 0.4, function(s: Set)
			local mid = mix(s.a, s.b, 0.5)
			Forms.twist(mid, "Air", 24, 26, 2.1, true); Forms.twist(mid, "Air", 30, 34, 2.1, true)
			Grand.debris(mid, 18, 20, 26, 1.7)
			Sfx.play("AirUlt", s.b, 0.85)
		end },
		{ 2.3, function(s: Set) for i = 0, 3 do Tempo.after(i * 0.06, function() Grand.shock(CFrame.new(s.b + V(0, 40 - i * 9, 0)) * UPWARD, "Air", 60 - i * 12, 0.4, 0.05) end) end; Sfx.play("dash", s.b, 0.45) end },
		{ 2.6, function(s: Set)
			Grand.pillar(s.b, "Air", 6, 70, 0.9); Grand.crater(s.b, "Earth", 12, 1.9); Grand.debris(s.b, 28, 11, 50); dust(s.b, 18)
			rings(s.b, "Air", 4, 105, 2)
			Sfx.play("AirUlt", s.b, 0.7); Sfx.play("EarthUlt", s.b, 1); Fx.kick(1.6)
		end },
	},
	beat = function(s, n, of)
		if n == of then return end
		local at = s.to()
		-- Blades of wind cross through them from three sides.
		for i = 0, 2 do
			local d = CFrame.fromAxisAngle(Vector3.yAxis, n * 1.3 + i * 2.1):VectorToWorldSpace(s.dir)
			Tempo.after(i * 0.05, function() Epic.blade(CFrame.lookAt(at - d * 11, at) * CFrame.Angles(0, 0, i * 0.9), "Air", 6, 2, 0.4, 20) end)
		end
		Grand.shock(CFrame.new(at) * CFrame.Angles(n, 1, 0), "Air", 28, 0.4, 0.1)
		Sfx.play("Crescent", s.b, 0.8 + n * 0.08); Fx.kick(0.7)
	end,
})
return nil
