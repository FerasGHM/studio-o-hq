--!strict
-- Air's films: Skybreaker and Eye of the Storm. Only the Air stream edits this file.
-- The format is at the top of Cine.luau; the blows must fall on `beats`.
local Fxs = script.Parent.Parent
local Aura = require(Fxs.Aura)
local Cine = require(Fxs.Cine)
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
type Set = Cine.Set
local V, rnd, UP, UPWARD = Vector3.new, math.random, Vector3.yAxis, Grand.UPWARD
local FLAT = V(1, 0, 1)
local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function smooth(k: number): number return k * k * (3 - 2 * k) end
local function part(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end
-- Looking straight up from a place, so that what flies along it rises.
local function facingUp(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + UP, -dir) end
local function ring(look: Palette.Look, at: CFrame, r0: number, r1: number, wide: number, time: number, back: number?, dark: boolean?)
	for j = 0, 1 do Wind.arc(look, at, { r0 = r0, r1 = r1, from = j / 2 + rnd() * 0.2, sweep = 0.53, spin = 0.35, wide = wide, time = time, back = back, dark = dark }) end
end

---------------------------------------------------------------- Skybreaker
-- One kick sends him through the sky, two heels stop him there, and he is ridden back down.
local TOP = 44
-- How high the victim is; the caster's feet are measured from it.
local function high(t: number): number
	if t < 0.53 then return 0 end
	if t < 1.12 then return TOP * out(part(t, 0.53, 1.12)) end
	if t < 1.3 then return TOP + 0.6 * part(t, 1.12, 1.3) end
	if t < 1.42 then return TOP + 0.6 - 3.4 * out(part(t, 1.3, 1.42)) end
	if t < 2.05 then return TOP - 2.8 + 2 * smooth(part(t, 1.42, 2.05)) end
	return (TOP - 0.8) * (1 - part(t, 2.05, 2.5) ^ 1.7)
end
Cine.add("Skybreaker", {
	length = 2.8, beats = { 0.4, 1.3, 2.5 },
	stills = { { t = 0, high = 3.4, far = 15 }, { t = 0.98, high = TOP + 5, far = 16.5 }, { t = 2.24, high = 4, far = 17 } },
	rise = { { 0, 0 }, { 0.75, 0 }, { 1.12, TOP + 8 }, { 2.05, TOP }, { 2.5, 0 }, { 2.8, 0 } }, lift = { { 0, 0 }, { 0.53, 0 }, { 1.12, TOP }, { 2.05, TOP }, { 2.5, 0 }, { 2.8, 0 } },
	path = function(who, t, s)
		if who == "victim" then return V(0, high(t), 0) end
		local reach = (s.b - s.a) * FLAT
		local touch = reach - s.dir * 1.6
		if t < 0.72 then return touch * part(t, 0.2, 0.39) ^ 2 end
		-- Past him on the way up, over the top, and onto his belly.
		if t < 1.14 then
			local k = part(t, 0.72, 1.14)
			return touch - s.dir * 2.2 * math.sin(k * math.pi) + V(0, (TOP + 11) * k ^ 0.75, 0)
		end
		local on = reach + V(0, high(t) + 3.5, 0)
		if t < 1.3 then return (touch + V(0, TOP + 11, 0)):Lerp(on, part(t, 1.14, 1.3) ^ 2) end
		if t < 2.46 then return on end
		if t < 2.64 then return reach + V(0, 1.4, 0) end
		local k = part(t, 2.64, 2.8)
		return reach + V(0, 1.4 * (1 - k) + 3 * math.sin(k * math.pi), 0) - s.dir * 5.5 * k
	end,
	caster = { { 0, 0.4, act = "SkybreakerCast" } },
	victim = { { 0, 0.4, act = "SkybreakerCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- over the enemy's shoulder: he is there, and then he is here
			return s.b + s.dir * (4.6 - 1.4 * k) + s.side * (4.2 + 1.8 * k) + V(0, 1.6, 0), s.a:Lerp(s.b, 0.75 * k) + V(0, 2.4, 0), 6 - 6 * k, 6
		end },
		{ t = 0.37, cam = function(k, s) -- one line from the floor to the sky
			local mid = s.b - s.dir * 0.8
			return mid + s.side * (8.6 - 1.6 * k) - s.dir * 1.5 + V(0, 0.8, 0), mid + V(0, 4.2 + 0.4 * k, 0), 2 - 4 * k, -8 + 3 * k
		end },
		{ t = 0.54, cam = function(k, s) -- up with him, the floor falling away
			return s.to() + s.side * (7 + 1.5 * k) - s.dir * 4 + V(0, 3.5 - 7 * k, 0), s.to() + V(0, 0.4, 0), 14, 9 * k
		end },
		{ t = 0.75, cam = function(k, s) -- under the heels of the one who follows, and gaining
			local at, up = s.from(), s.to()
			return at + s.side * (4.6 + 1.4 * k) - s.dir * 2.4 - V(0, 5.6 - 1.6 * k, 0), at:Lerp(up, 0.16 + 0.24 * k) + V(0, 0.8, 0), 16 - 6 * k, 9 - 12 * k
		end },
		{ t = 0.98, cam = function(k, s) -- on top of the world: he is already waiting
			local at = s.b + V(0, TOP + 3, 0)
			return at + s.side * (12.5 - 3.5 * smooth(k)) + s.dir * 4 + V(0, 1.5 - 2 * k, 0), at + V(0, 5.8 - 4 * k, 0), 6 - 6 * k, 6 - 10 * k
		end },
		{ t = 1.5, cam = function(k, s) -- under them, against the sky
			return s.to() + s.side * (6.4 - 0.8 * k) + s.dir * 4.4 - V(0, 3.8 - 0.6 * k, 0), s.to() + V(0, 3 + 0.5 * k, 0), 6 - 6 * k, -9 + 4 * k
		end },
		{ t = 2.06, cam = function(k, s) -- with them, the ground coming
			local y = s.to().Y - s.b.Y
			return s.b + s.side * (7 + 4 * k) - s.dir * (5 + 2 * k) + V(0, math.max(3.4, y + 6 - 3 * k), 0), s.to() - V(0, 1.5, 0), 20, -10 + 6 * k
		end },
		{ t = 2.47, cam = function(k, s)
			return s.b + s.side * (14 + 8 * out(k)) - s.dir * 8 + V(0, 3.4 + 3.2 * k, 0), s.b + V(0, 2.6, 0), 14 - 6 * k, 0
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local look = Palette.of("Air", s.caster)
			s.bag.look = look
			Sky.veil(look.ink[3], 0.06, 0.1, 2.5, 0.7)
		end },
		{ 0.2, function(s: Set)
			local look = s.bag.look
			-- The place he left breaks after he has gone.
			Aura.ghosts(s.caster, 8)
			local foot = CFrame.lookAt(s.a, s.a + s.dir)
			Scars.crack(foot, 5, 5, 300)
			for _, w in { -1, 1 } do Scars.slab((foot * CFrame.new(w * 1.3, 0, 1.4)).Position, -s.dir, 2.4, 0.7) end
			Wind.dust(look, foot * CFrame.new(0, 0.5, 0) * CFrame.Angles(0.35, math.pi, 0), 9, 2.8, 50, 40, 0.8, 0.1)
			Wind.streaks(look, CFrame.lookAt(s.a + V(0, 2.4, 0) - s.dir * 3, s.b + V(0, 2.4, 0)), 14, 2.4, 10, 110, 0.24, 2)
			ring(look, CFrame.lookAt(s.a + V(0, 2.6, 0) + s.dir * 2, s.b + V(0, 2.6, 0)), 0.8, 5, 0.9, 0.3, 2)
			Scars.swept(foot, math.max(8, s.gap), 5)
			Sfx.play("dash", s.a, 0.8)
		end },
		{ 0.4, function(s: Set)
			local look = s.bag.look
			local at = s.to() + V(0, 1, 0) - s.dir * 0.8
			Sfx.play(look.sound.crack, at, 0.9); Sfx.play("slam", at, 0.8)
			Wind.star(look, at, 11, 0.13)
			local stand = facingUp(at - UP * 4, s.dir)
			Wind.arc(look, CFrame.lookAt(s.b + V(0, 3.4, 0) - s.dir * 1.6, s.b + V(0, 3.4, 0)) * CFrame.Angles(0, math.pi / 2, 0), { r0 = 4, r1 = 5.4, from = -0.02, sweep = 0.46, spin = 0.2, wide = 1.1, time = 0.24 })
			Wind.streaks(look, stand, 8, 1, 7, 50, 0.16)
			Fx.kick(0.7)
		end },
		{ 0.53, function(s: Set)
			local look = s.bag.look
			local up = facingUp(s.b, s.dir)
			Wind.streaks(look, up, 26, 2.6, 18, 110, 0.4)
			-- He goes through the air like a shot: a ring stands wherever it tore.
			for i = 0, 4 do
				Tempo.after(0.03 + i * 0.05, function() ring(look, up * CFrame.new(0, 0, -(6 + i * 8)), 1.2, 7 + i * 1.6, 1.2 + i * 0.15, 0.42, 2, i % 2 == 1) end)
			end
			for i = 0, 1 do ring(look, CFrame.new(s.b + V(0, 0.3 + i * 0.3, 0)) * UPWARD, 2, 8 - i * 2, 0.9 - i * 0.3, 0.3, 0, i == 1) end
			for i = 1, Quality.n(12) do Wind.dust(look, CFrame.new(s.b + V(0, 0.5, 0)) * CFrame.Angles(0, i / 12 * 6.3, 0) * CFrame.Angles(0.12, 0, 0), 2, 3.2, 70, 14, 0.9, 0.1) end
			Scars.crack(CFrame.lookAt(s.b, s.b + s.dir), 7, 6, 360)
			Wind.gust(UP, 70, 1)
			Sfx.play(look.sound.rush, s.b, 1.1); Sfx.play("AirHeavy", s.b, 0.8); Fx.kick(1.1)
			-- The cloud they are about to come through.
			for i = 1, Quality.n(12) do
				local a, r = i * 2.4, 7 + i * 2.1
				Grand.smoke(CFrame.new(s.b + V(math.cos(a) * r, TOP - 5 + i % 3, math.sin(a) * r)) * UPWARD, 3, 9, 2.5, 90, 1.7, look.edge)
			end
		end },
		{ 0.75, function(s: Set) -- and he goes after him
			local look = s.bag.look
			local foot = CFrame.lookAt(s.b - s.dir * 1.6, s.b)
			Aura.ghosts(s.caster, 10)
			for i = 1, 5 do local a = foot * CFrame.Angles(0, i * 1.26, 0); Scars.slab((a * CFrame.new(0, 0, -2.6)).Position, a.LookVector, 2.4, 0.7) end
			for i = 1, Quality.n(5) do Scars.chunk(foot.Position + V(rnd() * 4 - 2, 1, rnd() * 4 - 2), V(rnd() * 30 - 15, 50 + rnd() * 30, rnd() * 30 - 15), 0.8 + rnd()) end
			Wind.dust(look, foot * CFrame.new(0, 0.4, 0) * UPWARD, 12, 3.4, 50, 80, 1, 0.1)
			Wind.streaks(look, facingUp(foot.Position, s.dir), 12, 1.6, 14, 150, 0.3)
			Sfx.play("dash", s.b, 1.1); Fx.kick(0.6)
		end },
		{ 1.3, function(s: Set)
			local look = s.bag.look
			local at = s.to()
			Sfx.play(look.sound.crack, s.b, 0.8); Sfx.play("slam", s.b, 0.7); Sfx.play("AirHeavy", s.b, 0.7)
			Wind.star(look, at + UP * 0.6, 14, 0.12)
			-- The clouds are blown out from under them.
			for i = 0, 2 do ring(look, CFrame.new(at - UP * (i * 1.4)) * UPWARD * CFrame.Angles(0.12 * i, 0.1, 0), 3, 30 - i * 8, 2.4 - i * 0.6, 0.6, 0, i == 1) end
			for i = 1, Quality.n(10) do
				local a = i / 10 * 6.3
				Grand.smoke(CFrame.lookAt(at - UP * 3, at - UP * 3 + V(math.cos(a), -0.05, math.sin(a))), 2, 6, 60, 14, 0.9, look.edge)
			end
			Wind.streaks(look, CFrame.lookAt(at, at - UP, s.dir), 12, 2, 10, 80, 0.24)
			Fx.kick(1.2)
		end },
		{ 1.52, function(s: Set)
			local look = s.bag.look
			Sfx.play(look.sound.inhale, s.b, 0.6); Sfx.play("AirGather", s.b, 1)
			-- Everything above him is drawn down into his hands.
			for i = 0, 6 do
				Tempo.after(i * 0.06, function()
					Wind.arc(look, CFrame.new(s.from() + UP * (9 - i * 0.7)) * UPWARD * CFrame.Angles((rnd() - 0.5) * 0.4, (rnd() - 0.5) * 0.4, 0), { r0 = 15 - i, r1 = 2.2, from = i * 0.37, sweep = 0.44, spin = 1.5, wide = 1.6 - i * 0.1, time = 0.34, dark = i % 2 == 0 }, nil)
				end)
			end
		end },
		{ 2.05, function(s: Set)
			local look = s.bag.look
			Sfx.play("dash", s.b, 0.5); Sfx.play(look.sound.rush, s.b, 0.7)
			Aura.ghosts(s.caster, 10)
			ring(look, CFrame.new(s.to() + UP * 2) * UPWARD, 1.5, 8, 1, 0.3)
			-- a spearhead of air round the two of them
			for i = 0, 3 do
				for j = 0, 1 do
					local h = 1.5 + i * 2.6
					Wind.arc(look, CFrame.new(s.to()) * UPWARD, { r0 = 2.2 + i * 0.9, r1 = 2.8 + i * 1.3, from = j / 2 + i * 0.2, sweep = 0.44, spin = 2.4, wide = 1.3, time = 0.46, dark = (i + j) % 2 == 0 }, function() return CFrame.new(s.to() + UP * h) * UPWARD end)
				end
			end
			for i = 0, 5 do Tempo.after(i * 0.06, function() Wind.streaks(look, CFrame.lookAt(s.to() - UP * 4, s.to(), s.dir), 6, 4, 14, 60, 0.2) end) end
		end },
		{ 2.5, function(s: Set)
			local look = s.bag.look
			Cine.white()
			Wind.star(look, s.b + V(0, 2, 0), 17, 0.12)
			Wind.reserve(12, 0.5)
			Storm.wake(look, s.b, s.dir, 13)
			for i = 0, 1 do ring(look, facingUp(s.b + UP * (2 + i * 7), s.dir), 2.5, 8 + i * 3, 1.6, 0.5, -8, i == 1) end
			Wind.streaks(look, facingUp(s.b, s.dir), 22, 6, 16, 90, 0.4)
			for i = 1, 7 do
				local a = CFrame.lookAt(s.b, s.b + s.dir) * CFrame.Angles(0, i / 7 * 6.28, 0)
				Scars.slab((a * CFrame.new(0, 0, -4.4)).Position, a.LookVector, 3, 0.8)
			end
			Wind.gust(s.dir, 120, 1.8)
			Sfx.play("EarthUlt", s.b, 0.9); Sfx.play(look.sound.crack, s.b, 0.7); Sfx.play("AirUlt", s.b, 0.8); Fx.kick(1.7)
		end },
	},
})

---------------------------------------------------------------- Eye of the Storm
-- He sits still in the middle of it. The storm brings the enemy round, breaks rocks on him
-- three times, and sets him down in front of one open hand.
local WALL, SEATED = 10.5, 4
-- Where the wind has him, round the caster: turn (radians from the way they face), distance, height.
local function swept(t: number, gap: number): (number, number, number)
	local turn = 4 * math.pi * smooth(part(t, 0.3, 2.22) ^ 0.9)
	local near = if t < 0.75 then gap + (WALL - gap) * smooth(part(t, 0.25, 0.75)) else WALL - (WALL - 3.1) * smooth(part(t, 1.82, 2.22))
	local up = 6 * smooth(part(t, 0.3, 0.75)) + 4 * smooth(part(t, 0.75, 1.3)) - 1.5 * part(t, 1.3, 1.8)
	up += (SEATED - 8.5) * smooth(part(t, 1.82, 2.22))
	return turn, near, up
end
Cine.add("StormEye", {
	length = 2.9, beats = { 0.7, 1.2, 1.7, 2.6 }, stand = 38,
	rise = { { 0, 1.4 }, { 0.6, SEATED }, { 2.6, SEATED }, { 2.9, 0 } }, lift = { { 0, 0 }, { 0.75, 6 }, { 1.3, 10 }, { 2.2, SEATED }, { 2.9, 0 } },
	path = function(who, t, s)
		if who == "caster" then
			if t < 2.6 then return V(0, 1.4 + (SEATED - 1.4) * smooth(part(t, 0, 0.6)), 0) end
			return V(0, SEATED * (1 - part(t, 2.7, 2.9) ^ 2), 0)
		end
		local reach = (s.b - s.a) * FLAT
		if t >= 2.6 then
			-- Blown out of the storm along the way he came, low and straight.
			local k = part(t, 2.6, 2.9)
			return s.dir * 3.1 - reach + (reach + s.dir * 7) * k ^ 0.8 - s.dir * 3.1 * k + V(0, SEATED * (1 - k * 0.7) , 0)
		end
		local turn, near, up = swept(t, math.max(3, s.gap))
		return (s.dir * math.cos(turn) + s.side * math.sin(turn)) * near - reach + V(0, up, 0)
	end,
	caster = { { 0, 0.7, act = "StormEyeCast" } },
	victim = { { 0, 0.7, act = "StormEyeCaught" } },
	shots = {
		{ t = 0, cam = function(k, s) -- his face, asleep
			return s.from() + s.dir * (7.4 - 1.6 * k) + s.side * (2.6 - 0.8 * k) + V(0, -0.6 + 0.4 * k, 0), s.from() + V(0, 0.7, 0), -8, -5 + 3 * k
		end },
		{ t = 0.46, cam = function(k, s) -- what is going on around him
			return s.a - s.dir * 1.5 - s.side * (11 + 3.5 * smooth(k)) + V(0, 2.4 + 2.6 * k, 0), s.a + V(0, 5.6 + 3 * smooth(k), 0), 15, 4 - 5 * k
		end },
		{ t = 1.02, cam = function(k, s) -- from the eye: behind his still back, the enemy goes by
			local to = (s.to() - s.a) * FLAT
			local way = if to.Magnitude > 0.1 then to.Unit else s.dir
			local across = way:Cross(UP)
			return s.a - way * 6.5 + across * 2.4 + V(0, SEATED + 4.6, 0), s.a:Lerp(s.to(), 0.6) + V(0, 1, 0), 4, 7 * math.sin(k * 5)
		end },
		{ t = 1.5, cam = function(k, s) -- and out at the wall with him: he is thrown past the lens, the other has not moved
			local to = (s.to() - s.a) * FLAT
			local way = if to.Magnitude > 0.1 then to.Unit else s.dir
			return s.to() + way * 5.4 - way:Cross(UP) * (2.6 + 0.8 * k) + V(0, 0.6, 0), s.to():Lerp(s.from(), 0.3) + V(0, 0.2, 0), 4, -6 + 8 * k
		end },
		{ t = 1.84, cam = function(k, s) -- brought in
			return s.a + s.dir * 1.6 + s.side * (15 - 6 * out(k)) + V(0, SEATED + 2.4, 0), s.a + s.dir * 1.6 + V(0, SEATED + 3, 0), 6 - 8 * k, 5 - 5 * k
		end },
		{ t = 2.24, cam = function(k, s) -- nothing moves but the lens
			local mid = s.a + s.dir * 1.7 + V(0, SEATED + 3.6, 0)
			return mid + s.side * (7.2 - 1.5 * k) - s.dir * 0.4 - V(0, 0.6, 0), mid, -10 - 6 * k, -3
		end },
		{ t = 2.585, cam = function(k, s)
			return s.a - s.dir * (8 + 5 * out(k)) + s.side * (7 + 4 * out(k)) + V(0, SEATED + 1 + 2.4 * k, 0), s.a + s.dir * (4 + 9 * out(k)) + V(0, SEATED + 0.6 - k, 0), 18 - 6 * k, 5 * (1 - k)
		end },
	},
	acts = {
		{ 0, function(s: Set)
			local look = Palette.of("Air", s.caster)
			s.bag.look = look
			Sky.veil(look.ink[3], 0.08, 0.2, 2.5, 0.6)
			Sfx.play(look.sound.inhale, s.a, 0.6)
			-- The grass bows to him before anything else moves.
			for i = 1, Quality.n(10) do
				local at = s.a + V(math.cos(i * 0.63), 0, math.sin(i * 0.63)) * 13 + V(0, 0.5, 0)
				Wind.dust(look, CFrame.lookAt(at, s.a + V(0, 1.4, 0)) * CFrame.Angles(0, 0.5, 0), 2, 2.6, 34, 14, 0.8, 0.2)
			end
			for i = 0, 2 do Tempo.after(i * 0.12, function() ring(look, CFrame.new(s.a + V(0, 0.8 + i, 0)) * UPWARD, 14, 4, 0.9, 0.4, 0, i == 1) end) end
		end },
		{ 0.34, function(s: Set)
			local look = s.bag.look
			s.bag.storm = Storm.rise(look, s.a, 21, 30, 0.78)
			Wind.reserve(if Quality.at(3) then 52 elseif Quality.at(2) then 36 else 24, 1.9)
			Wind.gust(s.side, 90, 2)
			for i = 1, 6 do local a = CFrame.new(s.a) * CFrame.Angles(0, i * 1.05, 0); Scars.slab((a * CFrame.new(0, 0, -9)).Position, a.RightVector, 3, 0.7) end
			Scars.crack(CFrame.lookAt(s.a, s.b), 10, 6, 360)
			Sfx.play("AirUlt", s.a, 0.85); Sfx.play(look.sound.rush, s.a, 0.6); Fx.kick(1)
			-- Three rocks are already on their way.
			for n, beat in { 0.7, 1.2, 1.7 } do
				local c, m = Scars.ground(s.a)
				local rock = Grand.part(V(3.4, 2.8, 3), c:Lerp(Color3.fromRGB(150, 118, 84), 0.5), m)
				rock.Transparency, rock.Parent = 1, Grand.holder(CFrame.new(s.a))
				local host = rock.Parent :: Part
				s.bag[n] = host
				local lead = 0.34
				Tempo.after(math.max(0, beat - lead - 0.34), function()
					local turn = CFrame.Angles(rnd() * 6, rnd() * 6, 0)
					local from: Vector3? = nil
					Tempo.run(lead, function(k)
						local to = s.to()
						if not from then
							local way = (to - s.a) * FLAT
							from = to + (if way.Magnitude > 0.1 then way.Unit else s.dir) * 9 - UP * 7
						end
						rock.Transparency = 0
						rock.CFrame = CFrame.new((from :: Vector3):Lerp(to, k * k)) * turn * CFrame.Angles(k * 9, k * 5, 0)
					end, function() host:Destroy() end)
				end)
			end
		end },
		{ 1.84, function(s: Set)
			if s.bag.storm then s.bag.storm.pull(1) end
			Sfx.play("dash", s.a, 0.45)
		end },
		{ 2.24, function(s: Set)
			-- Silence. What was flying stays where it is.
			local look = s.bag.look
			if s.bag.storm then s.bag.storm.stop(); s.bag.storm = nil end
			Sfx.play(look.sound.inhale, s.a, 1.6, 0.5)
			local mid = s.a + s.dir * 1.6 + V(0, SEATED + 3, 0)
			local hosts = {}
			for i = 1, Quality.n(12) do
				local c, m = Scars.ground(s.a)
				local size = 0.2 + rnd() ^ 2 * 0.7
				local p = Grand.part(V(size, size * 0.8, size), c:Lerp(Color3.fromRGB(170, 140, 104), 0.6), m)
				local q = rnd() * 6.3
				p.CFrame = CFrame.new(mid + V(math.cos(q) * (4 + rnd() * 6), rnd() * 6 - 3, math.sin(q) * (4 + rnd() * 6))) * CFrame.Angles(rnd() * 6, rnd() * 6, 0)
				p.Parent = Grand.holder(p.CFrame)
				table.insert(hosts, p.Parent)
			end
			s.bag.still = hosts
			Wind.leaves(mid + UP * 2, 14, 9)
		end },
		{ 2.6, function(s: Set)
			local look = s.bag.look
			local at = s.a + s.dir * 2.5 + V(0, SEATED + 3.2, 0)
			local cf = CFrame.lookAt(at, at + s.dir)
			for _, h in s.bag.still or {} do
				local p = h:FindFirstChildOfClass("Part") :: Part?
				if p then Scars.chunk(p.Position, (p.Position - at).Unit * 60 + s.dir * 40, p.Size.X) end
				h:Destroy()
			end
			s.bag.still = nil
			Cine.white()
			Wind.star(look, at, 15, 0.1)
			-- the palm's own blast, straight ahead
			for i = 0, 3 do Tempo.after(i * 0.03, function() ring(look, cf * CFrame.new(0, 0, -i * 5), 1, 7 + i * 2, 1.6, 0.36, -5, i % 2 == 1) end) end
			Wind.streaks(look, cf, 14, 4.5, 18, 140, 0.34)
			local foot = CFrame.lookAt(s.a, s.a + s.dir)
			Wind.lane(look, foot, 36, 9, 0.34)
			Scars.swept(foot, 38, 11)
			-- and the storm he had swallowed, every way at once
			Wind.reserve(12, 0.5)
			Storm.wake(look, s.a, s.dir, 12)
			for i = 1, Quality.n(7) do
				local u = rnd()
				Wind.arc(look, CFrame.new(s.a + V(0, 1 + 20 * u, 0)) * UPWARD * CFrame.Angles((rnd() - 0.5) * 0.6, (rnd() - 0.5) * 0.6, 0), { r0 = 3 + 3 * u, r1 = 16 + 14 * u, from = rnd(), sweep = 0.16 + rnd() * 0.16, spin = 0.9, wide = 1.2 + rnd() * 1.8, time = 0.34 + rnd() * 0.2, dark = i % 3 == 0 })
			end
			Wind.gust(s.dir, 140, 1.8)
			Sfx.play(look.sound.crack, s.a, 0.7); Sfx.play("AirUlt", s.a, 0.7); Sfx.play("EarthUlt", s.a, 1); Sfx.play(look.sound.rush, s.a, 0.7); Fx.kick(1.7)
		end },
	},
	stop = function(s)
		if s.bag.storm then s.bag.storm.stop(); s.bag.storm = nil end
		for n = 1, 3 do if s.bag[n] then s.bag[n]:Destroy() end end
		for _, h in s.bag.still or {} do h:Destroy() end
		s.bag.still = nil
	end,
	beat = function(s, n, of)
		if n == of then return end
		-- A rock as big as his chest breaks on him.
		local look, at = s.bag.look or Palette.of("Air", s.caster), s.to()
		local way = (at - s.a) * FLAT
		local along = (if way.Magnitude > 0.1 then way.Unit else s.dir):Cross(UP)
		Wind.star(look, at, 10, 0.1)
		for i = 1, Quality.n(5) do Scars.chunk(at, along * (20 + rnd() * 30) + V(rnd() * 40 - 20, 10 + rnd() * 24, rnd() * 40 - 20), 0.7 + rnd() * 1.1) end
		Wind.dust(look, CFrame.lookAt(at, at + along), 8, 3.4, 40, 60, 0.7, 0.05)
		Wind.cuts(look, CFrame.lookAt(at, at + along), 3, 6, 1, 0.28, -2)
		Sfx.play("wall", s.a, 1 + n * 0.08); Sfx.play(look.sound.crack, s.a, 0.9 + n * 0.08); Fx.kick(0.8)
	end,
})
return Cine
