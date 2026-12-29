--!strict
-- Water's effects: what each move of this element draws. Only the Water stream edits this file.
-- Everything a move shows takes its colours, textures and sounds from Palette.of("Water", model).
--   LOOK[id](c)                                  at contact, also when it hits nobody. c: Epic.Ctx
--   AIR[id] = "IdAir"                            the airborne version's name in LOOK
--   START[id](model, root, dir, time)            the wind-up, for the startup the rules give
--   LAND[id](by, at, dir, floor, victim, hold)   the blow landing on a body (needs an act with that id)
--   STOPPED[id](by, foe, at, dir, floor)         the blow met by a guard
-- An entry here replaces the older one of the same id in Epic.luau.
--
-- Water has weight: it is drawn as thick bodies of water with a dark rim and a bright line of
-- light (stream), as crowns that rise and fall back (crown), and it stays on the floor (puddle).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Moves = require(ReplicatedStorage.Shared.rules.Moves)
local Fx = script.Parent.Parent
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
type Look = Palette.Look
local V, rnd, UPWARD, PI = Vector3.new, math.random, Grand.UPWARD, math.pi
local UP, FLAT = Vector3.yAxis, V(1, 0, 1)

local function yours(m: Model): boolean return Players.LocalPlayer.Character == m end
-- For a wind-up: how far ahead the move will come down if nobody moves. A wind-up is not told who is
-- an enemy, so every other body counts; the blow itself goes by what the rules say (c.ahead).
local function landing(id: string, model: Model, dir: Vector3): number
	local m = Moves.ById[id]
	local at, foes = model:GetPivot().Position, {}
	for _, o in Anim.bodies() do
		if o ~= model then local p = o:GetPivot().Position; table.insert(foes, { x = p.X, z = p.Z }) end
	end
	return Moves.ahead(m, at.X, at.Z, dir.X, dir.Z, foes) or m.shape.range
end
local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function span(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end

---------------------------------------------------------------- What water is made of
-- A body of water along a moving path. `path(u, t)` gives a point (u 0 to 1), `wide(u, t)` its
-- thickness, `t` in seconds. `fade(t)`: 0 there, 1 gone. Bulges run along it, so it flows.
-- `foam`: only the white water, for crests. `clear`: see-through by that much.
-- `front`: studs nearer to the lens than it really is, to lie over another shape.
type Stream = { n: number, time: number, path: (number, number) -> Vector3, wide: (number, number) -> number, fade: ((number) -> number)?, flow: number?, thin: boolean?, long: number?, foam: boolean?, clear: number?, front: number? }
-- Rim, body, and the foam that tumbles along it.
local LAYERS = { { ink = 4, share = 1, clear = 0.15, front = 0 }, { ink = 3, share = 0.8, clear = 0.05, front = 0.2 }, { ink = 2, share = 1.2, clear = 0.05, front = 0.4 } }
-- Pieces of a shape: all of them on a good machine, half on a weaker one.
local function few(n: number, least: number): number return if Quality.at(3) then n else math.max(least, math.ceil(n * 0.5)) end
local function stream(look: Look, o: Stream, done: (() -> ())?)
	local host = Grand.holder(CFrame.identity)
	local n = few(o.n, 3)
	local at, set = {}, {}
	for i = 0, n do at[i] = Grand.spot(host) end
	for j, l in LAYERS do
		if (o.foam and j < 3) or (j == 1 and (o.thin or not Quality.at(3))) then continue end
		for i = 1, n do
			local b = Grand.ribbon(host, at[i - 1], at[i], if j == 3 then "smoke" else "solid", if j == 3 then { look.ink[2], look.ink[1] } else { look.ink[l.ink] }, 0, 0, l.clear, if j == 3 then 2.5 else 0, o.long or 6, if j == 3 then 2.4 else 1.25)
			b.Segments, b.ZOffset, b.LightEmission = 8, l.front + (o.front or 0), if j == 3 then 0.3 else 0
			table.insert(set, { b = b, i = i, share = l.share, clear = o.clear or l.clear })
		end
	end
	local flow = o.flow or 26
	local p, w = {}, {}
	Tempo.run(o.time, function(k)
		local t = k * o.time
		for i = 0, n do
			local u = i / n
			p[i] = o.path(u, t)
			w[i] = o.wide(u, t) * (1 + 0.16 * math.sin(u * 13 - t * flow) + 0.08 * math.sin(u * 7 - t * flow * 0.7))
		end
		for i = 0, n do
			local go = (p[math.min(n, i + 1)] :: Vector3) - (p[math.max(0, i - 1)] :: Vector3)
			local x = if go.Magnitude > 0.01 then go.Unit else Vector3.xAxis
			local side = if math.abs(x.Y) > 0.95 then Vector3.xAxis else UP
			at[i].CFrame = CFrame.fromMatrix(p[i], x, (side - x * side:Dot(x)).Unit)
		end
		local gone = if o.fade then math.clamp(o.fade(t), 0, 1) else 0
		for _, s in set do
			local bend = ((p[s.i] :: Vector3) - (p[s.i - 1] :: Vector3)).Magnitude / 3
			s.b.CurveSize0, s.b.CurveSize1 = bend, bend
			s.b.Width0, s.b.Width1 = w[s.i - 1] * s.share, w[s.i] * s.share
			s.b.Transparency = NumberSequence.new(s.clear + (1 - s.clear) * gone)
		end
	end, function() host:Destroy(); if done then done() end end)
end
-- Heavy drops thrown along `cf`; they fall.
local function drops(look: Look, cf: CFrame, n: number, speed: number, spread: number, size: number, life: number)
	Grand.burst(cf, n, { tex = "glow", color = { look.ink[2], look.ink[3] }, size = { size, size * 0.8, size * 0.35 }, clear = { 0, 0, 0.35 }, life = { life * 0.6, life }, speed = { speed * 0.35, speed }, spread = spread, facing = "along", squash = 0.7, drag = 0.6, fall = V(0, -95, 0), glow = 0.25, bright = 1.4 })
	Grand.burst(cf, math.ceil(n / 3), { tex = "glow", color = { look.ink[1] }, size = { size * 0.5, size * 0.4, size * 0.15 }, clear = { 0, 0, 0.4 }, life = { life * 0.6, life }, speed = { speed * 0.5, speed * 1.2 }, spread = spread, facing = "along", squash = 1, drag = 0.5, fall = V(0, -95, 0), glow = 0.5, bright = 1.6 })
end
-- Spray that hangs in the air.
local function mist(look: Look, cf: CFrame, n: number, size: number, speed: number, spread: number, life: number, solid: number?)
	Grand.burst(cf, n, { tex = "smoke", color = { look.ink[1], look.ink[2] }, size = { size * 0.4, size, size * 1.4 }, clear = { solid or 0.45, 0.65, 1 }, life = { life * 0.6, life }, speed = { speed * 0.3, speed }, spread = spread, turn = 80, drag = 4, fall = V(0, -4, 0), glow = 0.1 })
end
-- A splash: white water thrown up out of `foot` (its up axis) that hangs, breaks into round
-- drops and falls back. Big ones have a few soft tongues in them for the shape.
local function crown(look: Look, foot: CFrame, r: number, high: number, time: number, lean: number?)
	local far = lean or 0.9
	local up = math.sqrt(2 * 60 * high) -- the speed that reaches `high`
	local ring = Quality.n(math.floor(5 + r * 1.6))
	local first = rnd() * 6
	for i = 1, ring do
		local q = first + i / ring * PI * 2
		local dir = V(math.cos(q), 0, math.sin(q))
		local go = foot * CFrame.new(dir * r * 0.55)
		local cf = CFrame.lookAt(go.Position, go.Position + foot:VectorToWorldSpace(UP + dir * far * (0.25 + 0.5 * r / (high + r))))
		local size = 0.5 + r * 0.24
		Grand.burst(cf, 2, { tex = "smoke", color = { look.ink[2], look.ink[1], look.ink[1] }, size = { size * 0.5, size, size * 1.15 }, clear = { 0.1, 0.15, 1 }, life = { time * 0.6, time }, speed = { up * 0.45, up * 0.85 }, spread = 12, turn = 90, drag = 0.6, fall = V(0, -60, 0), glow = 0.25, bright = 1.3 })
	end
	drops(look, foot * CFrame.new(0, 0.3, 0) * UPWARD, math.floor(5 + r * 3), up, 26 + 30 * far, 0.3 + r * 0.05, time * 1.6)
	if r < 3.3 or high < 3 then return end
	local host = Grand.holder(foot)
	local n = few(7, 4)
	local set = {}
	for i = 1, n do
		local q = first + i / n * PI * 2 + (rnd() - 0.5) * 0.5
		local a, b = Grand.spot(host), Grand.spot(host)
		local x = Grand.ribbon(host, a, b, "smoke", { look.ink[3], look.ink[2], look.ink[1] }, 0, 0, 0, 2, 4, 2.4)
		x.Segments, x.LightEmission = 6, 0.25
		table.insert(set, { x = x, a = a, b = b, dir = V(math.cos(q), 0, math.sin(q)), w = PI * 2 * r / n * (1.3 + rnd() * 0.5), tall = high * (0.6 + rnd() * 0.5), late = rnd() * 0.14 })
	end
	Tempo.run(time, function(k)
		for _, s in set do
			local q = math.clamp((k - s.late) / (1 - s.late), 0, 1)
			local h = s.tall * (if q < 0.4 then out(q / 0.4) else 1 - ((q - 0.4) / 0.6) ^ 2)
			s.a.CFrame = CFrame.fromMatrix(s.dir * r * (0.45 + 0.6 * out(k)), (UP + s.dir * 0.1).Unit, s.dir:Cross(UP))
			s.b.CFrame = CFrame.fromMatrix(s.dir * (r * (0.5 + far * 1.1 * k ^ 0.7)) + V(0, math.max(0.05, h), 0), (UP * (0.6 - q) + s.dir * (0.3 + q)).Unit, s.dir:Cross(UP))
			s.x.CurveSize0, s.x.CurveSize1 = h * 0.45, h * 0.3
			s.x.Width0, s.x.Width1 = s.w * (1 - q * 0.4), s.w * (0.7 + 0.4 * q)
			local gone = span(k, 0.35, 0.9)
			local function c(x: number): number return x + (1 - x) * gone end
			s.x.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, c(0.15)), NumberSequenceKeypoint.new(0.6, c(0.05)), NumberSequenceKeypoint.new(1, c(0.7)) })
		end
	end, function() host:Destroy() end)
end
-- A ring that runs out over the floor.
local function ripple(look: Look, at: Vector3, r: number, wide: number, time: number)
	local cf = CFrame.new(at + V(0, 0.15, 0)) * UPWARD
	for j = 0, 1 do Wind.arc(look, cf, { r0 = r * 0.2, r1 = r, from = j / 2, sweep = 0.52, spin = 0.05, wide = wide, time = time }) end
end
-- Water left standing: dark, shining, ragged at its edge; it sinks in after `STAY` seconds.
local STAY, MOST = 6.5, 7
local pools: { () -> () } = {}
local function puddle(look: Look, at: Vector3, r: number)
	local c, _, y = Scars.ground(at)
	local host = Grand.holder(CFrame.new(at.X, y, at.Z))
	local parts = {}
	local first = rnd() * 6
	-- Discs that run together. They are not see-through, so where they overlap nothing shows
	-- and what is left is one ragged outline.
	local wet, shine = c:Lerp(look.ink[5], 0.55), c:Lerp(look.ink[4]:Lerp(look.ink[3], 0.45), 0.72)
	for i = 0, 6 do
		local q = first + i * PI / 3 + (rnd() - 0.5) * 0.7
		local size = if i == 0 then r * 1.5 else r * (0.6 + rnd() * 0.65)
		local d = if i == 0 then 0 else r * 0.75 - size * 0.16
		for j, tone in { wet, shine } do
			if j == 2 and i > 3 then continue end
			local p = Grand.part(V(0.04, 0.1, 0.1), tone, Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			p.Reflectance = if j == 2 then 0.18 else 0
			p.CFrame = CFrame.new(at.X + math.cos(q) * d * (if j == 2 then 0.8 else 1), y + j * 0.025, at.Z + math.sin(q) * d * (if j == 2 then 0.8 else 1)) * CFrame.Angles(0, 0, PI / 2)
			p.Parent = host
			table.insert(parts, { p = p, size = size * (if j == 2 then 0.8 else 1) })
		end
	end
	local gone = false
	local function sink()
		if gone then return end
		gone = true
		local i = table.find(pools, sink)
		if i then table.remove(pools, i) end
		Tempo.run(0.9, function(k) for _, s in parts do s.p.Size = V(0.04 * (1 - k * 0.7), s.size * (1 - k * k) + 0.05, s.size * (1 - k * k) + 0.05) end end, function() host:Destroy() end)
	end
	Tempo.run(0.3, function(k) if not gone then for _, s in parts do s.p.Size = V(0.04, s.size * out(k), s.size * out(k)) end end end)
	table.insert(pools, sink)
	if #pools > MOST then pools[1]() end
	task.delay(STAY + rnd() * 0.5, sink)
end
-- The floor under a body, also when it is in the air.
local function under(root: BasePart): number
	for i = 0, 3 do
		local p = root.Position - V(0, i * 8, 0)
		local _, _, y = Scars.ground(p)
		if y ~= p.Y then return y end
	end
	return root.Position.Y - 2.9
end
-- Where a hand is, and has just been.
local function hand(model: Model, side: string): Vector3
	local p = model:FindFirstChild(side .. "Hand") :: BasePart?
	return if p then p.Position else Anim.where(model)
end
-- Water that follows a hand and is left behind by it: `long` seconds of its path.
local function follow(look: Look, model: Model, side: string, time: number, long: number, wide: number, n: number?)
	local seen: { { at: Vector3, t: number } } = {}
	stream(look, { n = n or 5, time = time, thin = true,
		path = function(u, t)
			if u == 0 then
				table.insert(seen, 1, { at = hand(model, side), t = t })
				if #seen > 40 then table.remove(seen) end
			end
			local want = t - u * long
			for i, s in seen do
				if s.t <= want then
					local b = seen[math.max(1, i - 1)]
					return s.at:Lerp(b.at, if b.t > s.t then (want - s.t) / (b.t - s.t) else 0) - V(0, u * u * 0.8, 0)
				end
			end
			return seen[#seen].at
		end,
		wide = function(u, t) return wide * (1 - u) ^ 0.7 * math.min(1, t * 14) * (0.35 + 0.65 * math.min(1, u * 5)) end,
		fade = function(t) return span(t, time - 0.12, time) end })
end
-- The splash of a blow against a body: it goes round the body and on, in tongues.
local function burst(look: Look, at: Vector3, dir: Vector3, size: number)
	local back = CFrame.lookAt(at, at + dir)
	local host = Grand.holder(back)
	local set, first = {}, rnd() * 6
	local n = few(8, 5)
	for i = 1, n do
		local q = first + i / n * PI * 2 + (rnd() - 0.5) * 0.5
		local go = (V(math.cos(q), math.sin(q), 0) + V(0, 0.15, -0.25 - rnd() * 0.5)).Unit
		local a, b = Grand.spot(host), Grand.spot(host)
		local foam = Grand.ribbon(host, a, b, "smoke", { look.ink[3], look.ink[1] }, 0, 0, { 0.3, 0, 0.1 }, 1.5, 2.5, 2.4)
		foam.LightEmission = 0.3
		table.insert(set, { a = a, b = b, foam = foam, go = go, long = size * (0.5 + rnd() * 0.75), w = size * (0.24 + rnd() * 0.2) })
	end
	local time = 0.32
	Tempo.run(time, function(k)
		local fall = back:VectorToObjectSpace(V(0, -3.2 * k * k, 0))
		for _, s in set do
			local tail, head = s.go * s.long * out(math.max(0, k * 1.25 - 0.25)) * 0.95, s.go * s.long * out(math.min(1, k * 2.2)) + fall
			s.a.CFrame, s.b.CFrame = CFrame.fromMatrix(tail, s.go, s.go:Cross(V(0.13, 0.2, 1)).Unit), CFrame.fromMatrix(head, s.go, s.go:Cross(V(0.13, 0.2, 1)).Unit)
			local w = s.w * (1 - k) ^ 0.6
			if k > 0.8 then s.foam.Enabled = false end
			s.foam.Width0, s.foam.Width1 = w * 0.5, w * 1.2
		end
	end, function() host:Destroy() end)
	drops(look, back, math.floor(size * 4), size * 9, 62, 0.45, 0.7)
	mist(look, back, 4, size * 0.6, size * 4, 60, 0.6)
end
-- A crescent of water flung off a moving hand: from angle `a0` to `a1` (turns, 0 is straight
-- ahead, positive to the right) in the flat plane of `cf`. It leaves the hand and falls.
local function sweep(look: Look, cf: CFrame, r: number, a0: number, a1: number, wide: number, time: number)
	stream(look, { n = 5, time = time, flow = 30,
		path = function(u, t)
			local head, tail = out(math.min(1, (t + 0.02) / 0.13)), out(span(t, 0.1, time * 1.1))
			local q = (a0 + (a1 - a0) * (head + (tail - head) * u)) * PI * 2
			local far = r * (0.85 + 0.5 * out(t / time)) * (1 - 0.18 * u)
			return (cf * CFrame.new(math.sin(q) * far, 0, -math.cos(q) * far)).Position - V(0, 14 * t * t * (0.4 + u), 0)
		end,
		wide = function(u, t) return wide * (1 - u) ^ 0.55 * (0.45 + 0.55 * math.min(1, u * 6)) * (1 - span(t, time * 0.5, time) * 0.8) end,
		fade = function(t) return span(t, time * 0.7, time) end })
	local q = a1 * PI * 2
	drops(look, cf * CFrame.new(math.sin(q) * r, 0, -math.cos(q) * r) * CFrame.Angles(0, -q - math.sign(a1 - a0) * PI / 2, 0), 7, 40, 22, 0.35, 0.55)
end
-- Water driven straight up through `at`: three thick ropes wound into one jet, whose head breaks
-- open like a fountain and rains back. `rise(t)`: height of the head.
local function jet(look: Look, at: Vector3, r: number, time: number, rise: (number) -> number)
	local shut = time * 0.68
	local function gone(t: number): number return span(t, shut, time) end
	stream(look, { n = 4, time = time, flow = 55, long = 7,
		path = function(u, t) return at + V(math.sin(u * 5 - t * 15) * 0.3 * r * u, -0.6 + (rise(t) + 0.6) * u, math.cos(u * 4 - t * 13) * 0.3 * r * u) end,
		wide = function(u, t) return r * 1.55 * (1 + 0.9 * (1 - u) ^ 3) * math.min(1, (t + 0.02) * 18) * (1 - gone(t) * 0.8) end,
		fade = function(t) return span(t, shut + 0.05, time) end })
	for s = 0, if Quality.at(3) then 1 else 0 do
		stream(look, { n = 6, time = time, flow = 45, long = 5, thin = true,
			path = function(u, t)
				local q = u * 6 - t * 16 + s * PI
				local far = r * (0.75 + 1.1 * (1 - u) ^ 3)
				return at + V(math.cos(q) * far, -0.4 + rise(t) * u * 0.95, math.sin(q) * far)
			end,
			wide = function(u, t) return r * 0.62 * (1 - 0.35 * u) * math.min(1, t * 14) * (1 - gone(t)) end,
			fade = function(t) return span(t, shut, time) end })
	end
	-- The head: water that has nowhere left to go, falling over on every side.
	local host = Grand.holder(CFrame.new(at))
	local set = {}
	local n = few(8, 5)
	for i = 1, n do
		local q = i / n * PI * 2 + rnd() * 0.4
		local go = V(math.cos(q), 0, math.sin(q))
		local a, b = Grand.spot(host), Grand.spot(host)
		local foam = Grand.ribbon(host, a, b, "smoke", { look.ink[2], look.ink[1], look.ink[2] }, 0, 0, { 0, 0, 0.6 }, 3, 4, 2.4)
		foam.LightEmission, foam.ZOffset = 0.3, 0.3
		table.insert(set, { a = a, b = b, foam = foam, go = go, far = r * (1.5 + rnd() * 1.3), drop = r * (1.2 + rnd() * 1.6), w = r * (0.75 + rnd() * 0.4) })
	end
	Tempo.run(time, function(k)
		local t = k * time
		local top, open = rise(t), math.min(1, t * 6) * (1 - 0.5 * gone(t))
		for _, s in set do
			s.a.CFrame = CFrame.fromMatrix(V(0, top - 0.3, 0) + s.go * r * 0.2, (UP + s.go * 0.4).Unit, s.go:Cross(UP))
			s.b.CFrame = CFrame.fromMatrix(V(0, math.max(0.2, top - s.drop * open), 0) + s.go * s.far * open, (s.go * 0.35 - UP).Unit, s.go:Cross(UP))
			s.foam.CurveSize0, s.foam.CurveSize1 = r * 1.3 * open, r * open
			local w = s.w * open
			s.foam.Width0, s.foam.Width1 = w * 1.6, w * 1.5
			local f = gone(t)
			s.foam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, f), NumberSequenceKeypoint.new(0.6, f), NumberSequenceKeypoint.new(1, 0.6 + 0.4 * f) })
		end
	end, function() host:Destroy() end)
	local steps = Quality.n(6)
	for i = 0, steps - 1 do
		Tempo.after(0.05 + shut * i / steps, function()
			local top = at + V(0, rise(0.05 + shut * i / steps), 0)
			drops(look, CFrame.new(top) * UPWARD, 7, 26, 75, 0.55, 1.1)
			mist(look, CFrame.new(top) * UPWARD, 2, r * 1.5, 14, 80, 0.8)
		end)
	end
end

-- A wall of water that moves along `foot` and curls over. `high(t)`, `go(t)` (studs forward) and
-- `curl(t)` (0 upright, 1 breaking) say how it lives; foam runs along its crest.
-- The face is upright strips that all follow one curve and have one colouring, so they read as one body;
-- the lip lies along their tops and hides where each one ends. (Foam drawn over the face shows the strips
-- again: each is sorted against it on its own.)
type Wave = { wide: number, time: number, high: (number) -> number, go: (number) -> number, curl: (number) -> number, n: number?, fade: number?, open: number? } -- open: when it turns to glass, so that what it hits is seen
local function wave(look: Look, foot: CFrame, o: Wave)
	local host = Grand.holder(CFrame.identity)
	local n = few(o.n or 11, 6)
	local set = {}
	for i = 1, n do
		local a, b = Grand.spot(host), Grand.spot(host)
		local body = Grand.ribbon(host, a, b, "solid", { look.ink[4], look.ink[4]:Lerp(look.ink[3], 0.5), look.ink[3], look.ink[3]:Lerp(look.ink[2], 0.5) }, 0, 0, 0, 0, 1, 1.25)
		body.Segments, body.LightEmission = 9, 0
		table.insert(set, { a = a, b = b, body = body, x = (i - 0.5) / n * 2 - 1 })
	end
	local fade = o.fade or 0.25
	local along = foot.LookVector
	-- One strip at `x` (-1 to 1): its foot, its top, the way it leaves and arrives, and its height.
	local function at(x: number, t: number): (Vector3, Vector3, Vector3, Vector3, number)
		local h = math.max(0.05, o.high(t) * (1 - 0.45 * math.abs(x) ^ 2.2) * (1 + 0.05 * math.sin(t * 9 + x * 4)))
		local c = o.curl(t)
		-- the middle runs ahead of the ends
		local z = -(o.go(t) - x * x * o.wide * 0.16)
		local base = (foot * CFrame.new(x * o.wide / 2, 0, z)).Position
		return base - V(0, 0.4, 0), base + UP * h * (1 - 0.42 * c * c) + along * h * (0.1 + 0.85 * c), (UP - along * 0.35).Unit, (UP * (0.8 - 1.7 * c) + along * (0.3 + c)).Unit, h
	end
	-- A point on the face, `v` of the way up it.
	local function face(x: number, v: number, t: number): Vector3
		local p0, p3, up, over, h = at(x, t)
		local p1, p2, w = p0 + up * h * 0.62, p3 - over * h * (0.3 + 0.25 * o.curl(t)), 1 - v
		return p0 * w ^ 3 + p1 * 3 * w * w * v + p2 * 3 * w * v * v + p3 * v ^ 3
	end
	local function gone(t: number): number return span(t, o.time - fade, o.time) end
	local function glass(t: number): number return if o.open then 1 - (1 - gone(t)) * (1 - 0.8 * span(t, o.open - 0.03, o.open + 0.03)) else gone(t) end
	Tempo.run(o.time, function(k)
		local t = k * o.time
		local g, c = glass(t), o.curl(t)
		for _, s in set do
			local base, tip, up, over, h = at(s.x, t)
			s.a.CFrame = CFrame.fromMatrix(base, up, foot.RightVector)
			s.b.CFrame = CFrame.fromMatrix(tip, over, foot.RightVector)
			s.body.CurveSize0, s.body.CurveSize1 = h * 0.62, h * (0.3 + 0.25 * c)
			local w = o.wide / n * 1.35
			s.body.Width0, s.body.Width1 = w, w
			s.body.Transparency = NumberSequence.new(g)
		end
	end, function() host:Destroy() end)
	-- the lip, and the white crest with what the wind takes off it
	local m = math.max(5, math.ceil(o.wide / 7))
	stream(look, { n = m, time = o.time, flow = 8, thin = true, long = 7, front = 0.6,
		path = function(u, t) return face(u * 2 - 1, 0.95, t) end,
		wide = function(u, t) return o.high(t) * 0.2 * math.sin(math.clamp(u, 0.03, 0.97) * PI) ^ 0.35 end, fade = glass })
	stream(look, { n = 7, time = o.time, flow = 24, foam = true, long = 5, front = 1.2,
		path = function(u, t) return face(u * 2 - 1, 1, t) + UP * o.high(t) * 0.05 end,
		wide = function(u, t) return math.min(3.4, o.high(t) * 0.26) * math.sin(math.clamp(u, 0.04, 0.96) * PI) ^ 0.4 end,
		fade = gone })
	local steps = Quality.n(math.ceil(o.time * 14))
	for i = 1, steps do
		Tempo.after(o.time * (i - 0.5) / steps, function()
			local t = o.time * (i - 0.5) / steps
			local h = o.high(t)
			if h < 1.2 then return end
			local base, tip = at(rnd() * 1.6 - 0.8, t)
			drops(look, CFrame.lookAt(tip, tip + along + UP * 0.5), 4, 8 + h * 2, 45, 0.35 + h * 0.025, 0.8)
			mist(look, CFrame.lookAt(base + UP * 0.8, base + UP + foot.LookVector), 1, 1.5 + h * 0.3, 10, 60, 0.8)
		end)
	end
end
-- Water going down a hole that is not there: rings of it, each nearer and faster than the last.
local function whirl(look: Look, at: Vector3, r: number, time: number)
	for s = 0, 2 do
		stream(look, { n = 5, time = time, flow = 30, thin = s > 0, long = 4,
			path = function(u, t)
				local k = t / time
				local far = r * (1 - 0.75 * k) * (1 - 0.62 * u)
				local q = s * PI * 2 / 3 + u * 4.4 + (t * 7 + k * k * 9)
				return at + V(math.cos(q) * far, 0.3 + 0.7 * (far / r) * (1 - k), math.sin(q) * far)
			end,
			wide = function(u, t) return r * 0.2 * math.sin(math.clamp(u, 0.05, 0.97) * PI) ^ 0.7 * math.min(1, t * 9) * (1 - 0.6 * t / time) end,
			fade = function(t) return span(t, time * 0.75, time) end })
	end
end

return function(Epic: any)
	local LOOK, AIR, START, LAND, STOPPED = {}, {}, {}, {}, {}

	---------------------------------------------------------------- Tide Whip
	-- A rope of water swung overhead, cracked straight out, wound round the waist, and hauled in.
	-- The rules answer a moment after the throw, so the rope makes for the likeliest body at once
	-- and only winds round it when the blow is confirmed.
	type Rope = { foe: Model?, hit: number?, t: number, cut: number? }
	local ropes: { [Model]: Rope } = setmetatable({}, { __mode = "k" }) :: any
	local prey: { [Model]: Model? } = setmetatable({}, { __mode = "k" }) :: any
	local HAUL, SPLIT, FAR = 0.12, 0.6, 22 -- when the pull starts, when the rope falls apart, its length
	local function ahead(by: Model, dir: Vector3): Model?
		local from, best, who = Anim.where(by), FAR + 3, nil
		for _, m in Anim.bodies() do
			local to = (Anim.where(m) - from) * FLAT
			local far = to:Dot(dir)
			if m ~= by and far > 0 and far < best and (to - dir * far).Magnitude < 3.2 then best, who = far, m end
		end
		return who
	end
	local function whip(look: Look, by: Model, dir: Vector3, floor: number)
		local side = dir:Cross(UP)
		local rope: Rope = { foe = ahead(by, dir), hit = nil, t = 0 }
		local before = prey[by]
		if before and (Anim.acting(before) == "TideHooked" or Anim.acting(before) == "TideHookedAir") then rope.foe, rope.hit = before, 0 end -- the blow was told first
		ropes[by] = rope
		local from = hand(by, "Right")
		local last = from + dir * FAR
		local time = 0.95
		local function since(t: number): number return if rope.hit then t - rope.hit else -1 end
		stream(look, { n = 13, time = time, flow = 34,
			path = function(u, t)
				rope.t = t
				local h = hand(by, "Right")
				local reach = out(math.min(1, (t + 0.03) / 0.08))
				local q = since(t)
				if rope.foe and (q >= 0 or t < 0.2) then
					local waist = Anim.where(rope.foe) - V(0, 1.15, 0)
					last = waist
					local line = if q < 0 then 1 else 0.62
					if u <= line then
						local v = u / line
						local slack = 0.25 + 2.4 * (1 - reach) + 2.2 * span(q, 0.2, SPLIT)
						local to = waist + (h - waist).Unit * 1.4
						return h:Lerp(to, v * reach) + (side * math.sin(v * 7 - t * 40) * 0.35 + UP * (math.sin(v * 6 - t * 30) * 0.3 - math.sin(v * PI) * 0.6)) * slack * v
					end
					local v = (u - line) / (1 - line)
					local away = (h - waist) * FLAT
					local a = math.atan2(away.Z, away.X) + v * 1.7 * PI * 2 * math.min(1, q / 0.06)
					return waist + V(math.cos(a) * 1.5, -0.35 + v * 0.8, math.sin(a) * 1.5)
				end
				local back = span(t, 0.2, 0.55)
				local wave = math.sin(u * 9 - t * 42) * u * (1 - u * 0.4)
				local tip = h:Lerp(V(from.X, floor + 1.6, from.Z) + dir * FAR, reach * (1 - back * back))
				return h:Lerp(tip, u) + side * wave * (0.5 + 2.2 * back) + UP * (math.sin(u * PI) * (1.2 * (1 - reach) + 2.6 * back) + wave * 0.35)
			end,
			wide = function(u, t)
				local q = since(t)
				local fat = if q >= 0 then (if u < 0.62 then 0.85 + 0.3 * u else 0.8 * (1 - span(u, 0.92, 1) * 0.7)) else 1.15 * (1 - u) ^ 0.5 + 0.25
				return fat * (1 - 0.45 * (if q >= 0 then span(q, SPLIT - 0.12, SPLIT + 0.12) else span(t, 0.45, 0.6)))
			end,
			fade = function(t) return if rope.cut then span(t, rope.cut, rope.cut + 0.14) elseif since(t) >= 0 then span(since(t), SPLIT, SPLIT + 0.12) else span(t, 0.48, 0.62) end })
		-- The crack at the end of an empty throw.
		Tempo.after(0.2, function()
			if rope.hit or ropes[by] ~= rope then return end
			local tip = V(from.X, floor, from.Z) + dir * FAR
			crown(look, CFrame.new(tip), 1.8, 4, 0.5)
			ripple(look, tip, 6, 0.5, 0.4)
			mist(look, CFrame.new(tip + V(0, 0.8, 0)) * UPWARD, 4, 2.6, 16, 70, 0.8)
			puddle(look, tip, 2.6)
			Sfx.play("WaterSwing", tip, 1.2)
		end)
	end
	-- Beside the rope, low, drawing back as the body is reeled in.
	local function reel(by: Model, foe: Model, dir: Vector3)
		local side = dir:Cross(UP)
		local time = 1.05
		Director.play(function(k)
			local t, a, b = k * time, Anim.where(by), Anim.where(foe)
			local gap = math.max(4, (b - a):Dot(dir))
			local mid = a + dir * gap * 0.52
			local w = span(t, HAUL, 0.62)
			return mid + side * (5.6 + gap * 0.42 - w) - dir * (2.4 - 1.4 * w) + UP * (-0.9 + 1.1 * w), mid + UP * (0.2 - 0.5 * w), 6 - 8 * w, -5 + 5 * w
		end, time, 5, 0.05, 0.35)
	end
	START.TideWhip = function(model, root, dir, time)
		local look = Palette.of("Water", model)
		Sfx.play(look.sound.inhale, root.Position, 1.3)
		local floor = under(root)
		local side = dir:Cross(UP)
		local first = hand(model, "Right")
		-- Drawn up from the floor behind, round the head, and out.
		stream(look, { n = 6, time = time,
			path = function(u, t)
				local k = t / time
				local h = hand(model, "Right")
				local tail = V(root.Position.X, floor + 0.4 + 5.6 * k, root.Position.Z) - dir * (4.5 - 2 * k - 3 * span(k, 0.75, 1)) + side * (3 - 4 * k)
				return h:Lerp(tail, u) + UP * math.sin(u * PI) * 2.4 * k - dir * math.sin(u * PI) * 1.6 + side * math.sin(u * PI * 2 + k * 5) * 0.8
			end,
			wide = function(u, t) return (0.4 + 0.8 * t / time) * (1 - u) ^ 0.45 end })
		ripple(look, V(first.X, floor, first.Z) - dir * 2, 5, 0.4, time * 1.3)
		drops(look, CFrame.new(V(root.Position.X, floor + 0.3, root.Position.Z) - dir * 3.5) * UPWARD, 6, 26, 30, 0.4, 0.5)
		if yours(model) then Director.coil(model, dir, time) end
	end
	LOOK.TideWhip = function(c)
		local look = Palette.of("Water", c.model)
		local dir = c.cf.LookVector
		whip(look, c.model, dir, c.foot.Position.Y)
		drops(look, c.cf * CFrame.new(0.6, 1, -2), 10, 60, 16, 0.4, 0.5)
		Scars.slab((c.foot * CFrame.new(0.5, 0, 2.6)).Position, -dir, 2, 0.45)
		puddle(look, (c.foot * CFrame.new(0, 0, 0.6)).Position, 1.8)
	end
	AIR.TideWhip = "TideWhipAir"
	LOOK.TideWhipAir = function(c)
		local look = Palette.of("Water", c.model)
		whip(look, c.model, c.cf.LookVector, c.foot.Position.Y)
		drops(look, c.cf * CFrame.new(0.6, 0, -2), 10, 60, 16, 0.4, 0.5)
	end
	LAND.TideWhip = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Water", by)
		at -= V(0, 1.7, 0) -- where the rope bites
		Sfx.play(look.sound.crack, at, 1.15)
		Wind.star(look, at, 4.2, hold)
		burst(look, at, dir, 3.4)
		if not victim then return end
		local rope = ropes[by]
		prey[by] = victim
		if rope then rope.foe, rope.hit = victim, rope.t end
		Tempo.after(SPLIT, function()
			local h, to = hand(by, "Right"), Anim.where(victim)
			for i = 1, 3 do drops(look, CFrame.new(h:Lerp(to, i / 3.4)) * CFrame.Angles(-PI / 2, 0, 0), 5, 9, 80, 0.5, 0.7) end
		end)
		Tempo.after(HAUL, function()
			Sfx.play(look.sound.rush, at, 1.2)
			-- Heels plough two wet lines as it comes.
			local groove = Scars.groove(V(at.X, floor, at.Z), 1.5)
			local next_, wet = 0, 0
			Tempo.run(0.5, function(_, dt)
				local p = Anim.where(victim)
				local foot = V(p.X, floor, p.Z)
				groove(foot)
				next_ -= dt
				if next_ <= 0 then
					next_ = 0.04
					for _, s in { -1, 1 } do drops(look, CFrame.lookAt(foot + V(0, 0.4, 0), foot + V(0, 1, 0) + dir) * CFrame.Angles(0, s * 0.7, 0), 3, 26, 24, 0.4, 0.5) end
					Wind.dust(look, CFrame.lookAt(foot + V(0, 0.4, 0), foot + V(0, 0.8, 0) + dir), 1, 1.8, 12, 40, 0.7, 0.2)
				end
			end)
			Tempo.after(0.44, function()
				local p = Anim.where(victim)
				local foot = V(p.X, floor, p.Z)
				crown(look, CFrame.new(foot), 3.6, 4, 0.5, 1.4)
				ripple(look, foot, 9, 0.8, 0.45)
				mist(look, CFrame.new(foot + V(0, 0.6, 0)) * UPWARD, 7, 3.2, 22, 80, 1)
				puddle(look, foot, 3.6)
				Scars.crack(CFrame.lookAt(foot, foot - dir), 3.6, 4, 330)
				Sfx.play("thump", p, 0.9)
				if yours(by) or yours(victim) then Shake.kick(0.6) end
			end)
		end)
		if yours(by) or yours(victim) then
			reel(by, victim, dir)
			Shake.kick(0.5)
			Sky.dim(0.12, hold + 0.1, 0.4)
		end
	end
	-- Hooked off the ground and swung over: comes down on the back.
	LAND.TideWhipAir = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Water", by)
		at -= V(0, 1.7, 0)
		Sfx.play(look.sound.crack, at, 1.15)
		Wind.star(look, at, 4.2, hold)
		burst(look, at, dir, 3.4)
		if not victim then return end
		local rope = ropes[by]
		prey[by] = victim
		if rope then rope.foe, rope.hit = victim, rope.t end
		Tempo.after(HAUL, function() Sfx.play(look.sound.rush, at, 1.2) end)
		local down = false
		Tempo.run(1.2, function()
			local name, t = Anim.acting(victim)
			local p = Anim.where(victim)
			if down or name ~= "TideHookedAir" or t < 0.4 or p.Y - floor > 2.2 then return end
			down = true
			local foot = V(p.X, floor, p.Z)
			crown(look, CFrame.new(foot), 3.6, 4, 0.5, 1.4)
			ripple(look, foot, 9, 0.8, 0.45)
			puddle(look, foot, 3.6)
			Scars.crack(CFrame.lookAt(foot, foot - dir), 3.6, 4, 330)
			Sfx.play("thump", p, 0.9)
			if yours(by) or yours(victim) then Shake.kick(0.6) end
		end)
		if yours(by) or yours(victim) then
			reel(by, victim, dir)
			Shake.kick(0.5)
		end
	end
	STOPPED.TideWhip = function(by, foe, at, dir, floor)
		local look = Palette.of("Water", by)
		Sfx.play(look.sound.crack, at, 1.3)
		Anim.act(by, "TideWhipStopped", 0.01, at)
		Anim.freeze(foe, 0.08, 0.25)
		local rope = ropes[by]
		if rope then rope.cut = rope.t end
		ropes[by] = nil
		-- It breaks on the arms and goes by on both sides.
		local cf = CFrame.lookAt(at, at + dir)
		burst(look, at, dir, 5)
		for _, s in { -1, 1 } do
			stream(look, { n = 6, time = 0.34, thin = true,
				path = function(u, t) return (cf * CFrame.new(s * (0.4 + 3.4 * u * out(t / 0.34)), 1.2 * u - 26 * (t * u) ^ 2, 0.4 - u * 9 * out(t / 0.34))).Position end,
				wide = function(u, t) return 0.9 * (1 - u) ^ 0.5 * (1 - span(t, 0.15, 0.34)) end })
			drops(look, cf * CFrame.new(s, 0, 0) * CFrame.Angles(0, -s * 0.6, 0), 7, 42, 18, 0.4, 0.6)
		end
		puddle(look, V(at.X, floor, at.Z) + dir, 2.4)
		if yours(by) or yours(foe) then Shake.kick(0.45) end
	end

	---------------------------------------------------------------- Geyser
	-- Pressed down through both palms, it runs under the floor and bursts out beneath the enemy.
	local capped: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- when a guard held one down
	local riders: { [Model]: Model? } = setmetatable({}, { __mode = "k" }) :: any
	START.Geyser = function(model, root, dir, time)
		local look = Palette.of("Water", model)
		Sfx.play(look.sound.inhale, root.Position, 0.8)
		local floor = under(root)
		local foot = V(root.Position.X, floor, root.Position.Z)
		-- The floor swells along its way.
		local steps = Quality.n(5)
		for i = 1, steps do
			Tempo.after(time * (0.35 + 0.55 * i / steps), function()
				local far = landing("Geyser", model, dir)
				local at = foot + dir * math.min(far, 2 + (far - 3) * i / steps)
				crown(look, CFrame.new(at), 0.8 + i * 0.1, 1.1 + i * 0.2, 0.3, 1.2)
				ripple(look, at, 3 + i * 0.3, 0.3, 0.3)
			end)
		end
		for i = 0, 2 do
			Tempo.after(time * (0.25 + i * 0.22), function()
				local cf = CFrame.new(foot + dir * landing("Geyser", model, dir) + V(0, 0.15, 0)) * UPWARD
				for j = 0, 1 do Wind.arc(look, cf, { r0 = 5.5 - i, r1 = 1, from = j / 2 + i * 0.2, sweep = 0.4, spin = 1.6, wide = 0.5, time = time * 0.5 }) end
			end)
		end
		Tempo.after(time * 0.7, function() puddle(look, foot + dir * landing("Geyser", model, dir), 3.6) end)
		for _, s in { "Right", "Left" } do follow(look, model, s, time, 0.14, 0.7) end
		if yours(model) then Director.coil(model, dir, time * 0.8) end
	end
	LOOK.Geyser = function(c)
		local look = Palette.of("Water", c.model)
		local at = (c.foot * CFrame.new(0, 0, -(c.ahead or Moves.ById.Geyser.shape.range))).Position
		-- With somebody on it, the head of the jet stays under their back.
		local before = riders[c.model]
		if before and Anim.acting(before) ~= "GeyserTossed" then riders[c.model] = nil end -- one of an earlier jet
		local high = 0
		local function rise(t: number): number
			local free = 13 * out(math.min(1, (t + 0.03) / 0.22)) * (1 - 0.7 * span(t, 0.6, 0.95) ^ 2)
			local on = riders[c.model]
			if os.clock() - (capped[c.model] or -9) < 1.2 then free = 3.4 + 0.5 * math.sin(t * 40) elseif on then free = math.max(1, Anim.where(on).Y - at.Y - 1.1) elseif t < 0.16 then free = math.min(free, 3 + t * 20) end
			high += (free - high) * (if on then 0.5 else 0.6)
			return high
		end
		jet(look, at, 1.55, 0.95, rise)
		crown(look, CFrame.new(at), 3.5, 5, 0.6, 1.1)
		ripple(look, at, 12, 1, 0.5)
		Tempo.after(0.12, function() ripple(look, at, 9, 0.6, 0.5) end)
		mist(look, CFrame.new(at + V(0, 0.8, 0)) * UPWARD, 7, 3.8, 30, 85, 1.2)
		for i = 1, 4 do
			local a = CFrame.new(at) * CFrame.Angles(0, i / 4 * PI * 2 + rnd() * 0.4, 0)
			Scars.slab((a * CFrame.new(0, 0, -3.8)).Position, a.LookVector, 1.7, 0.4)
		end
		for _ = 1, Quality.n(4) do
			local q = rnd() * PI * 2
			Scars.chunk(at + V(math.cos(q), 0.6, math.sin(q)), V(math.cos(q) * 26, 40 + rnd() * 24, math.sin(q) * 26), 0.5 + rnd() * 0.7)
		end
		-- What went up comes down as rain.
		Tempo.after(0.75, function()
			for _ = 1, 3 do drops(look, CFrame.new(at + V((rnd() - 0.5) * 9, 14, (rnd() - 0.5) * 9)) * CFrame.Angles(-PI / 2, 0, 0), 8, 14, 40, 0.4, 1) end
			puddle(look, at + V(rnd() * 3, 0, rnd() * 3), 5)
		end)
		local me = Players.LocalPlayer.Character
		if me and (me:GetPivot().Position - at).Magnitude < 40 then Shake.kick(0.5) end
	end
	LAND.Geyser = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Water", by)
		Sfx.play(look.sound.crack, at, 0.9)
		Wind.star(look, at - V(0, 1.6, 0), 6, hold)
		if not victim then return end
		riders[by] = victim
		local splashed = false
		Tempo.run(1.1, function()
			local name, t = Anim.acting(victim)
			if name ~= "GeyserTossed" or splashed or t < 0.72 then return end
			splashed = true
			local p = Anim.where(victim)
			local foot = V(p.X, floor, p.Z)
			crown(look, CFrame.new(foot), 3.4, 3.4, 0.5, 1.3)
			ripple(look, foot, 10, 0.8, 0.45)
			mist(look, CFrame.new(foot + V(0, 0.5, 0)) * UPWARD, 6, 3.4, 24, 85, 1)
			Scars.crack(CFrame.lookAt(foot, foot + dir), 4, 5, 330)
			Scars.rubble(foot, dir, 2, 20, 1)
			Sfx.play("thump", p, 0.9)
			if yours(by) or yours(victim) then Shake.kick(0.6) end
		end)
		if yours(by) or yours(victim) then
			-- From the floor, looking up the jet as it carries the body off, then down with it.
			local side = dir:Cross(UP)
			local foot = V(at.X, floor, at.Z)
			Director.play(function(k)
				local t, b = k * 1.15, Anim.where(victim)
				local w = span(t, 0.45, 0.95)
				return foot + side * (12.5 - 1.5 * w) - dir * (9 - 3 * w) + UP * (1.4 + 1.6 * w), (foot * FLAT - dir * (4 - 3 * w)) + UP * (floor + 3 + (b.Y - floor - 3) * 0.5), 10 - 8 * w, 5 - 5 * w
			end, 1.15, 5, 0.06, 0.4)
			Sky.dim(0.12, hold + 0.2, 0.5)
			Tempo.after(hold, function() Shake.kick(0.7) end)
		end
	end
	STOPPED.Geyser = function(by, foe, at, dir, floor)
		local look = Palette.of("Water", by)
		Sfx.play(look.sound.crack, at, 1.2)
		capped[by] = os.clock()
		Anim.freeze(foe, 0.08, 0.3)
		crown(look, CFrame.new(at.X, floor, at.Z), 3, 4.5, 0.45, 1.6)
		-- Held down by the guard: it lifts them a little and spills out sideways.
		Tempo.run(0.5, function(k) if not Cine.active(foe) then Anim.offset(foe, V(0, 1.7 * math.sin(k * PI), 0)) end end, function() if not Cine.active(foe) then Anim.offset(foe, Vector3.zero) end end)
		if yours(by) or yours(foe) then Shake.kick(0.5) end
	end

	---------------------------------------------------------------- The four strikes
	-- One circle that never stops: across, back, a wave from the hips, and the haul.
	local function strike(id: string, size: number, draw: (Look, any) -> ())
		LOOK[id] = function(c) draw(Palette.of("Water", c.model), c) end
		LAND[id] = function(by, at, dir, floor, victim, hold)
			local look = Palette.of("Water", by)
			Wind.star(look, at, size * 0.9, hold)
			burst(look, at, dir, size)
			if id == "WaterStrike4" and victim then
				Tempo.after(0.36, function()
					local p = Anim.where(victim)
					local foot = V(p.X, floor, p.Z)
					crown(look, CFrame.new(foot), 2.6, 2.4, 0.42, 1.3)
					ripple(look, foot, 7, 0.6, 0.4)
					puddle(look, foot, 2.8)
				end)
			end
		end
	end
	strike("WaterStrike1", 3.2, function(look, c) sweep(look, c.cf * CFrame.new(0, 0.7, 0) * CFrame.Angles(0, 0, 0.22), 3.6, 0.32, -0.2, 1.3, 0.36) end)
	strike("WaterStrike2", 3.2, function(look, c) sweep(look, c.cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, -0.25), 3.8, -0.34, 0.22, 1.3, 0.36) end)
	strike("WaterStrike3", 4, function(look, c)
		-- low to high: the wave leaves both palms
		for _, s in { -1, 1 } do sweep(look, c.cf * CFrame.new(s * 0.7, 0.4, 0) * CFrame.Angles(0, 0, PI / 2 + s * 0.18), 3.8, -0.3, 0.12, 1.2, 0.38) end
		crown(look, c.foot * CFrame.new(0, 0, -3.4) * CFrame.Angles(-0.5, 0, 0), 1.8, 2.6, 0.36, 1.2)
	end)
	strike("WaterStrike4", 4.4, function(look, c)
		sweep(look, c.cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, 0.1), 5.6, 0.16, -0.42, 1.7, 0.46)
		sweep(look, c.cf * CFrame.new(0, -0.6, 0) * CFrame.Angles(0, 0, -0.16), 4.8, 0.2, -0.38, 1.1, 0.42)
		drops(look, c.cf * CFrame.new(0, 0, -6) * CFrame.Angles(0.3, PI, 0), 9, 40, 25, 0.4, 0.6)
	end)

	---------------------------------------------------------------- Slipstream
	-- Not a dash but a slide: the water carries the body, and closes behind it.
	START.Slipstream = function(model, root, dir, time)
		local look = Palette.of("Water", model)
		local foot = V(root.Position.X, under(root), root.Position.Z)
		ripple(look, foot, 6, 0.6, 0.35)
		crown(look, CFrame.new(foot - dir), 1.8, 2.2, 0.35, 1.5)
	end
	LOOK.Slipstream = function(c)
		local look = Palette.of("Water", c.model)
		local dir, side = c.cf.LookVector, c.cf.RightVector
		local drop = c.root.Position.Y - c.foot.Position.Y
		local start = c.foot.Position
		local time, long = 0.62, 0.3
		Aura.ghosts(c.model, 5)
		local seen: { { at: Vector3, t: number } } = { { at = start, t = -0.02 } }
		local function was(want: number): Vector3
			for i = #seen, 1, -1 do
				if seen[i].t <= want then
					local b = seen[i + 1]
					return if b then seen[i].at:Lerp(b.at, (want - seen[i].t) / (b.t - seen[i].t)) else seen[i].at
				end
			end
			return seen[1].at
		end
		Tempo.run(time, function(k)
			if c.root.Parent then local p = Anim.where(c.model); table.insert(seen, { at = V(p.X, math.max(start.Y, p.Y - 3.2), p.Z), t = k * time }) end
		end)
		-- the current underfoot, and a wing of water on either side of it
		for s = -1, 1 do
			stream(look, { n = 5, time = time, flow = 46, long = 5, thin = s ~= 0,
				path = function(u, t)
					local p = was(t - u * long)
					local far = math.min(1, u * 1.6)
					return p + side * s * (0.7 + 2.6 * far) + UP * (0.45 + (if s == 0 then 0.5 * math.sin(u * 9 - t * 26) * u else 1.7 * math.sin(far * PI) * (1 - 0.5 * u)))
				end,
				wide = function(u, t) return (if s == 0 then 2.6 else 1.3) * (1 - u) ^ 0.5 * (1 - span(t, 0.36, time)) * math.min(1, 0.3 + t * 12) end,
				fade = function(t) return span(t, 0.42, time) end })
		end
		local steps = 5
		for i = 0, steps do
			Tempo.after(i * 0.05, function()
				local at = seen[#seen].at
				crown(look, CFrame.lookAt(at, at + dir) * CFrame.Angles(0.35, 0, 0), 1.5, 2 + (i % 2), 0.32, 1.7)
				if i % 2 == 1 then puddle(look, at, 2.1) end
			end)
		end
		-- Stops, and the water does not.
		Tempo.after(0.29, function()
			local at = seen[#seen].at + dir * 1.6
			wave(look, CFrame.lookAt(at, at + dir), { wide = 7, time = 0.5, n = 5, fade = 0.2,
				high = function(t) return 3.6 * math.sin(math.min(1, (t + 0.05) / 0.45) * PI) end,
				go = function(t) return 6.5 * out(t / 0.5) end, curl = function(t) return span(t, 0.08, 0.36) end })
			ripple(look, at, 7, 0.6, 0.4)
			Sfx.play("WaterSwing", at, 0.9)
		end)
	end
	LAND.Slipstream = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Water", by)
		Wind.star(look, at - V(0, 1.8, 0), 4.5, hold)
		burst(look, at - V(0, 1.6, 0), dir, 4)
		if not victim then return end
		Tempo.after(0.36, function()
			local p = Anim.where(victim)
			local foot = V(p.X, floor, p.Z)
			crown(look, CFrame.new(foot), 3, 2.6, 0.45, 1.4)
			ripple(look, foot, 8, 0.7, 0.4)
			puddle(look, foot, 3.2)
			Sfx.play("thump", p, 0.95)
			if yours(by) or yours(victim) then Shake.kick(0.5) end
		end)
		if yours(by) or yours(victim) then Shake.kick(0.4) end
	end

	---------------------------------------------------------------- Undertow
	-- The sea comes from behind, goes over both of them, and takes the enemy's feet back with it.
	START.Undertow = function(model, root, dir, time)
		local look = Palette.of("Water", model)
		Sfx.play(look.sound.inhale, root.Position, 0.7)
		local foot = V(root.Position.X, under(root), root.Position.Z)
		local whole = time + 0.42
		wave(look, CFrame.lookAt(foot, foot + dir), { wide = 15, time = whole, n = 11, fade = 0.16,
			-- With the calm camera the view stays behind the caller, where the wall stands in front of everybody.
			open = if yours(model) and Quality.calm then 0 else time + 0.02,
			high = function(t) return if t < time then 1 + 8.5 * out(t / time) else 9.5 * (1 - 0.8 * span(t, time + 0.03, whole) ^ 1.5) end,
			go = function(t) return -5.5 + 2.5 * span(t, 0, time) + 11.5 * span(t, time - 0.05, whole) ^ 0.8 end,
			curl = function(t) return 0.12 + 0.88 * span(t, time - 0.1, time + 0.14) ^ 1.4 end })
		for i = 0, 1 do
			Tempo.after(i * time * 0.4, function()
				local cf = CFrame.new(foot - dir * 3 + V(0, 0.15, 0)) * UPWARD
				for j = 0, 1 do Wind.arc(look, cf, { r0 = 11 - i * 2, r1 = 3, from = j / 2, sweep = 0.42, spin = 0.8, wide = 0.6, time = time * 0.7 }) end
			end)
		end
		if yours(model) then
			-- Low in front, looking back at the wall standing up behind them.
			local side = dir:Cross(UP)
			Director.play(function(k)
				local at = Anim.where(model)
				return at + dir * (6 - k) - side * (6.5 - k) + UP * (-1.8 + 0.3 * k), at - dir * 3 + UP * (1.2 + 1.6 * k), 10, -5 + 2 * k
			end, time * 0.72, 4, 0.06, 0.16)
		end
	end
	LOOK.Undertow = function(c)
		local look = Palette.of("Water", c.model)
		local at = (c.foot * CFrame.new(0, 0, -7.5)).Position
		Tempo.after(0.06, function()
			crown(look, CFrame.new(at), 5.5, 5, 0.55, 1.3)
			ripple(look, at, 15, 1.1, 0.5)
			mist(look, CFrame.new(at + V(0, 0.8, 0)) * UPWARD, 9, 4.4, 34, 85, 1.1)
			for i = 1, 4 do
				local a = c.foot * CFrame.new(0, 0, -7.5) * CFrame.Angles(0, i * PI / 2 + 0.7, 0)
				Scars.slab((a * CFrame.new(0, 0, -4.8)).Position, a.LookVector, 2.2, 0.45)
			end
			Scars.crack(c.foot * CFrame.new(0, 0, -3), 8, 4, 70)
			local me = Players.LocalPlayer.Character
			if me and (me:GetPivot().Position - at).Magnitude < 40 then Shake.kick(1) end
		end)
		-- and back out
		Tempo.after(0.24, function()
			whirl(look, at, 7, 0.95)
			puddle(look, at, 5)
			Sfx.play("WaterSwing", at, 0.6)
		end)
	end
	LAND.Undertow = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Water", by)
		Sfx.play(look.sound.crack, at, 0.85)
		Wind.star(look, at + V(0, 1.2, 0), 7, hold)
		burst(look, at + V(0, 0.8, 0), -UP, 5)
		if victim and (yours(by) or yours(victim)) then
			local side = dir:Cross(UP)
			Director.play(function(k)
				local t = k * 1.2
				local a, b = Anim.where(by), Anim.where(victim)
				local w = span(t, 0.12, 0.7)
				return (a:Lerp(b, 0.72)) * FLAT + UP * (floor + 1.5 + 5 * w) + side * (10.5 - 1.5 * w) - dir * (3 + w), (a:Lerp(b, 0.7)) * FLAT + UP * (floor + 2.2 - 1.2 * w), 6 - 6 * w, -6 + 6 * w
			end, 1.2, 5, 0.05, 0.4)
			Sky.dim(0.14, hold + 0.2, 0.5)
		end
	end

	---------------------------------------------------------------- Tide Shell
	-- A drop big enough to stand in. A blow sinks into it, and comes out again on all sides.
	local shells: { [Model]: () -> () } = setmetatable({}, { __mode = "k" }) :: any
	LOOK.TideShell = function(c)
		local look = Palette.of("Water", c.model)
		if shells[c.model] then shells[c.model]() end
		local popped = false
		local host = Grand.holder(CFrame.identity)
		local skin = {}
		for i = 1, 2 do
			local p = Grand.part(Vector3.one, look.ink[if i == 1 then 2 else 1], if i == 1 then Enum.Material.Glass else Enum.Material.ForceField, Enum.PartType.Ball)
			p.Transparency, p.Reflectance, p.Parent = 1, if i == 1 then 0.12 else 0, host
			table.insert(skin, p)
		end
		local time, r = 0.92, 3.9
		local function mid(): Vector3 return Anim.where(c.model) - V(0, 0.5, 0) end
		local function size(t: number): number return r * (if t < 0.12 then out(t / 0.12) * 1.08 else 1 + 0.03 * math.sin(t * 19)) end
		local function off(t: number): number return if popped then 1 else span(t, 0.78, time) end
		Tempo.run(time, function(k)
			local t = k * time
			local d = size(t) * 2
			for i, p in skin do
				p.Size = V(d, d * (0.98 + 0.03 * math.sin(t * 17)), d) * (if i == 1 then 1 else 1.03)
				p.CFrame = CFrame.new(mid())
				p.Transparency = 1 - (if i == 1 then 0.05 else 0.2) * (1 - off(t))
			end
		end, function() host:Destroy(); shells[c.model] = nil end)
		-- three currents that hold it together, each on its own tilt
		for s = 0, 2 do
			local turn = CFrame.Angles(0.5 + s * 0.35, s * 2.1, 0.3 - s * 0.5)
			stream(look, { n = 6, time = time, flow = 34, long = 4, thin = s == 2,
				path = function(u, t)
					local q = u * 4.6 - t * (10 + s * 1.5) + s * 2
					return mid() + turn:VectorToWorldSpace(V(math.cos(q), 0.22 * math.sin(q * 2), math.sin(q))) * size(t) * 1.03
				end,
				wide = function(u, t) return 0.95 * math.sin(math.clamp(u, 0.04, 0.97) * PI) ^ 0.6 * math.min(1, t * 10) end, fade = off })
		end
		ripple(look, c.foot.Position, 6, 0.6, 0.4)
		crown(look, c.foot, 3, 1.8, 0.4, 1.1)
		shells[c.model] = function() popped = true end
		Tempo.after(0.8, function()
			if popped then return end
			drops(look, CFrame.new(mid() + V(0, 2, 0)) * UPWARD, 12, 14, 90, 0.45, 0.8)
			puddle(look, c.foot.Position, 2.8)
		end)
	end
	LOOK.TideShellAnswer = function(c)
		local look = Palette.of("Water", c.model)
		if shells[c.model] then shells[c.model]() end
		local mid = Anim.where(c.model)
		local dir = c.cf.LookVector
		-- where the blow went in
		Wind.star(look, mid + dir * 3, 5, 0.07)
		Sfx.play("WaterHeavy", mid, 1.2)
		Tempo.after(0.07, function()
			crown(look, c.foot * CFrame.new(0, 0, 1.5), 3.2, 4, 0.5, 1.4)
			ripple(look, c.foot.Position - dir * 1.5, 11, 0.6, 0.4)
			for i = 0, 5 do drops(look, c.cf * CFrame.Angles(0.25, i * PI / 3, 0), 5, 46, 22, 0.5, 0.7) end
			mist(look, c.foot * CFrame.new(0, 1, 0) * UPWARD, 6, 3.6, 28, 85, 0.9)
			puddle(look, c.foot.Position, 4)
			for _, m in Anim.bodies() do
				local to = (Anim.where(m) - mid) * FLAT
				if m ~= c.model and to.Magnitude < 9 and to.Magnitude > 0.1 and to.Unit:Dot(dir) > 0.4 then
					-- Thrown off balance, with the water running off them.
					Anim.act(m, "ShellThrown", 0.03, mid)
					burst(look, Anim.where(m) - to.Unit, to.Unit, 3.6)
					for _, s in { "Right", "Left" } do follow(look, m, s, 0.55, 0.16, 0.9) end
					for i = 1, 4 do Tempo.after(i * 0.08, function() drops(look, CFrame.new(Anim.where(m)) * CFrame.Angles(PI / 2, 0, 0), 4, 14, 70, 0.35, 0.5) end) end
				end
			end
			if yours(c.model) then Shake.kick(0.6) end
		end)
	end

	---------------------------------------------------------------- The ultimates
	-- Their films are in scenes/Water.luau. Here: the wind-up, and what is seen when they catch nobody.
	-- `move(time, look, foot, dir)` draws the water that answers the call.
	local function call(id: string, name: string, pitch: number, move: (Look, Model, Vector3, Vector3, number) -> ())
		START[id] = function(model, root, dir, time)
			local look = Palette.of("Water", model)
			local me = Players.LocalPlayer.Character
			local foot = V(root.Position.X, under(root), root.Position.Z)
			Sfx.play(look.sound.inhale, root.Position, pitch)
			move(look, model, foot, dir, time)
			-- In a fight of two the other one looks too; with more, nobody else's camera is taken.
			if yours(model) or (me and #Anim.bodies() <= 2 and (me:GetPivot().Position - root.Position).Magnitude < 26) then
				Director.face(model, dir, time + 0.06, math.min(0.42, time * 0.7))
				Cine.open(time + 0.3)
				Card.show(name, look.ink[3], time)
				Sky.veil(look.ink[4], 0.1, 0.16, time + 0.4, 0.5)
			end
		end
	end
	-- The sea draws back before it comes: water runs over the floor to whoever calls it.
	call("GreatWave", "Great Wave", 0.6, function(look, _, foot, dir, time)
		local side = dir:Cross(UP)
		for i = 0, 2 do
			local w = (i - 1) * 4.5
			stream(look, { n = 4, time = time * 1.1, thin = true, flow = 40, long = 5,
				path = function(u, t)
					local k = span(t, i * 0.05, time)
					return foot + dir * (20 * (1 - k) * (1 - k) * u - 1 - 7 * k * (1 - u)) + side * w * (0.35 + 0.65 * u) + UP * (0.25 + 0.15 * math.sin(u * 9 + t * 20))
				end,
				wide = function(u, t) return 1.7 * math.sin(math.clamp(u, 0.08, 0.96) * PI) ^ 0.6 * math.min(1, t * 9) end,
				fade = function(t) return span(t, time * 0.85, time * 1.1) end })
		end
		wave(look, CFrame.lookAt(foot, foot + dir), { wide = 24, time = time + 0.12, n = 9, fade = 0.12,
			high = function(t) return 0.4 + 1.2 * span(t, 0.1, time) ^ 2 end, go = function(_) return -7 end, curl = function(t) return 0.1 + 0.15 * t / time end })
		ripple(look, foot, 11, 0.8, time)
	end)
	-- One hand on the floor; the rings under it answer, and something passes below.
	call("Leviathan", "Leviathan", 0.45, function(look, model, foot, dir, time)
		Tempo.after(time * 0.7, function()
			local h = hand(model, "Right")
			local at = V(h.X, foot.Y, h.Z)
			crown(look, CFrame.new(at), 2.2, 2.6, 0.5, 1.2)
			puddle(look, at, 4)
			for i = 0, 2 do Tempo.after(i * 0.09, function() ripple(look, at, 8 + i * 5, 0.9, 0.55) end) end
			Scars.crack(CFrame.lookAt(at, at + dir), 7, 4, 80)
			Sfx.play("thump", at, 0.7)
		end)
	end)
	-- The floor under them starts to turn.
	call("Abyss", "Abyss", 0.5, function(look, _, foot, _, time)
		whirl(look, foot, 9, time * 1.15)
		ripple(look, foot, 14, 1, time)
		mist(look, CFrame.new(foot + V(0, 0.5, 0)) * UPWARD, 6, 3, 14, 85, 1)
	end)
	LOOK.GreatWave = function(c)
		local look = Palette.of("Water", c.model)
		local foot = c.foot
		wave(look, foot, { wide = 24, time = 1.15, n = 11, fade = 0.2,
			high = function(t) return 7 + 5 * out(span(t, 0, 0.3)) - 9 * span(t, 0.8, 1.15) end,
			go = function(t) return -7 + 47 * out(span(t, 0, 1.05)) ^ 0.8 end,
			curl = function(t) return 0.3 + 0.7 * span(t, 0.6, 1) end })
		for i = 1, 5 do
			Tempo.after(0.06 + i * 0.1, function()
				local at = (foot * CFrame.new((i % 2 * 2 - 1) * 4, 0, -i * 7)).Position
				crown(look, CFrame.new(at), 3, 3.5, 0.5, 1.2)
				if i % 2 == 0 then puddle(look, at, 4) end
			end)
		end
		Tempo.after(0.85, function()
			local at = (foot * CFrame.new(0, 0, -38)).Position
			crown(look, CFrame.new(at), 7, 7, 0.7, 1.2)
			ripple(look, at, 18, 1.4, 0.6)
			Sfx.play(look.sound.rush, at, 0.7)
		end)
	end
	LOOK.Leviathan = function(c)
		local look = Palette.of("Water", c.model)
		local at = (c.foot * CFrame.new(0, 0, -(c.ahead or Moves.ById.Leviathan.shape.range))).Position
		crown(look, CFrame.new(at), 7, 9, 0.8, 1)
		ripple(look, at, 20, 1.4, 0.6)
		puddle(look, at, 6)
		for i = 1, 4 do local a = CFrame.new(at) * CFrame.Angles(0, i * 1.6, 0); Scars.slab((a * CFrame.new(0, 0, -5)).Position, a.LookVector, 2.8, 0.7) end
		local side = c.cf.RightVector
		Grand.serpent("Water", function(k)
			local q = k * PI
			return at + side * (-9 * math.cos(q)) + UP * (-24 + 46 * math.sin(q)) + c.cf.LookVector * 3 * math.sin(q * 2)
		end, 1.05, 3.2)
		Tempo.after(0.86, function() crown(look, CFrame.new(at + side * 8), 6, 7, 0.6, 1.1); Sfx.play(look.sound.rush, at, 0.8) end)
	end
	LOOK.Abyss = function(c)
		local look = Palette.of("Water", c.model)
		local at = c.foot.Position
		whirl(look, at, 16, 0.75)
		ripple(look, at, 20, 1.4, 0.5)
		Tempo.after(0.45, function()
			jet(look, at, 2.6, 0.7, function(t) return 20 * out(math.min(1, t * 4)) - 16 * span(t, 0.4, 0.7) ^ 2 end)
			crown(look, CFrame.new(at), 7, 7, 0.7, 1.2)
			puddle(look, at, 6)
			Sfx.play(look.sound.rush, at, 0.7)
		end)
	end
	-- These are for an ultimate that catches nobody. Whether it did is told a moment after contact, so they
	-- wait for that: otherwise the wave of a miss stands in the first pictures of the film.
	for _, id in { "GreatWave", "Leviathan", "Abyss" } do
		local miss = LOOK[id]
		LOOK[id] = function(c)
			Tempo.after(0.1, function() if not Cine.active(c.model) then miss(c) end end)
		end
	end
	-- The first rope of water of a session cost one slow picture: the device meets these strips, textures and
	-- torn-up floor for the first time. So it meets them once beforehand, too small and clear to be seen.
	Tempo.after(1, function()
		local eye = workspace.CurrentCamera.CFrame * CFrame.new(0, 0, -30)
		local look = Palette.of("Water")
		stream(look, { n = 3, time = 0.3, clear = 0.98, path = function(u, _) return eye * V(u * 0.2, 0, 0) end, wide = function(_, _) return 0.05 end })
		Grand.burst(eye, 1, { tex = "glow", color = { look.ink[2] }, size = { 0.02, 0.02 }, clear = { 0.98, 0.98 }, life = { 0.2, 0.3 }, speed = { 0, 0 }, spread = 0 })
		for _, made in { Enum.Material.Sand, Enum.Material.Slate, Enum.Material.Grass } do
			local p = Grand.part(Vector3.one * 0.05, look.ink[4], made)
			p.CFrame, p.Transparency, p.Parent = eye, 0.98, workspace
			Tempo.clean(p, 0.3)
		end
	end)
	-- What the films in scenes/Water.luau are drawn with.
	Epic.water = { stream = stream, drops = drops, mist = mist, crown = crown, ripple = ripple, puddle = puddle, hand = hand, burst = burst, jet = jet, wave = wave, whirl = whirl }

	-- A body hit high up has no floor within reach of the blow: look further down, so that puddles
	-- and cracks lie on the ground and not in the air.
	for id, land in table.clone(LAND) do
		LAND[id] = function(by, at, dir, floor, victim, hold)
			local root = (victim or by):FindFirstChild("HumanoidRootPart") :: BasePart?
			land(by, at, dir, if root then math.min(floor, under(root)) else floor, victim, hold)
		end
	end
	-- Used in the air, the rest look as they do on the ground.
	for _, id in { "TideWhip", "Geyser", "Slipstream", "Undertow", "TideShell", "WaterStrike1", "WaterStrike2", "WaterStrike3", "WaterStrike4" } do
		for _, list in { START, LAND, STOPPED } :: { any } do list[id .. "Air"] = list[id .. "Air"] or list[id] end
	end
	return { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
end
