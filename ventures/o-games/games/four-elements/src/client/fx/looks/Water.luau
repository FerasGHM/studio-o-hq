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
local Fx = script.Parent.Parent
local Anim = require(Fx.Anim)
local Aura = require(Fx.Aura)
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
local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function span(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end

---------------------------------------------------------------- What water is made of
-- A body of water along a moving path. `path(u, t)` gives a point (u 0 to 1), `wide(u, t)` its
-- thickness, `t` in seconds. `fade(t)`: 0 there, 1 gone. Bulges run along it, so it flows.
type Stream = { n: number, time: number, path: (number, number) -> Vector3, wide: (number, number) -> number, fade: ((number) -> number)?, flow: number?, thin: boolean?, long: number? }
-- Rim, body, foam that tumbles along it, and the light on its upper side.
type Layer = { ink: number, share: number, clear: number, front: number, high: boolean?, foam: boolean? }
local LAYERS: { Layer } = {
	{ ink = 4, share = 1, clear = 0.1, front = 0 },
	{ ink = 3, share = 0.76, clear = 0.05, front = 0.2 },
	{ ink = 2, share = 1.15, clear = 0.15, front = 0.4, foam = true },
	{ ink = 1, share = 0.12, clear = 0.05, front = 0.6, high = true },
}
local function stream(look: Look, o: Stream, done: (() -> ())?)
	local host = Grand.holder(CFrame.identity)
	local n = math.max(4, Quality.n(o.n))
	local at, up, set = {}, {}, {}
	for i = 0, n do at[i], up[i] = Grand.spot(host), Grand.spot(host) end
	for _, l in LAYERS do
		if o.thin and l.high then continue end
		local own = if l.high then up else at
		for i = 1, n do
			local b = Grand.ribbon(host, own[i - 1], own[i], if l.foam then "smoke" else "solid", if l.foam then { look.ink[2], look.ink[1] } else { look.ink[l.ink] }, 0, 0, l.clear, if l.foam then 2.5 else 0, o.long or 3, if l.foam then 2.2 else 1.25)
			b.Segments, b.ZOffset = 4, l.front
			b.LightEmission = if l.foam or l.high then 0.3 else 0
			table.insert(set, { b = b, i = i, share = l.share, clear = l.clear })
		end
	end
	local flow = o.flow or 26
	local p, w = {}, {}
	Tempo.run(o.time, function(k)
		local t = k * o.time
		for i = 0, n do
			local u = i / n
			p[i] = o.path(u, t)
			w[i] = o.wide(u, t) * (1 + 0.16 * math.sin(u * n * 1.9 - t * flow) + 0.08 * math.sin(u * n * 0.9 - t * flow * 0.7))
		end
		for i = 0, n do
			local go = (p[math.min(n, i + 1)] :: Vector3) - (p[math.max(0, i - 1)] :: Vector3)
			local x = if go.Magnitude > 0.01 then go.Unit else Vector3.xAxis
			local side = if math.abs(x.Y) > 0.95 then Vector3.xAxis else UP
			at[i].CFrame = CFrame.fromMatrix(p[i], x, (side - x * side:Dot(x)).Unit)
			up[i].CFrame = at[i].CFrame + V(0, w[i] * 0.2, 0)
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
-- What a splash looks like the moment it is thrown up: a ring of tongues that rises out of
-- `foot` (its up axis), leans outwards, and falls back. `lean`: how far the tips travel out.
local function crown(look: Look, foot: CFrame, r: number, high: number, time: number, lean: number?)
	local host = Grand.holder(foot)
	local n = math.max(6, Quality.n(math.floor(9 + r)))
	local set, first = {}, rnd() * 6
	for i = 1, n do
		local q = first + i / n * PI * 2 + (rnd() - 0.5) * 0.3
		local a, b = Grand.spot(host), Grand.spot(host)
		local dir = V(math.cos(q), 0, math.sin(q))
		local w = PI * 2 * r / n * (1.1 + rnd() * 0.5)
		local tall = high * (0.55 + rnd() * 0.6)
		-- Blue where it leaves the water, white where it breaks up.
		local body = Grand.ribbon(host, a, b, "solid", { look.ink[4], look.ink[3], look.ink[2] }, 0, 0, 0, 0, 1, 1.25)
		local foam = Grand.ribbon(host, a, b, "smoke", { look.ink[3], look.ink[1], look.ink[1] }, 0, 0, 0, 1.5, 3, 2.4)
		body.Segments, foam.Segments, body.LightEmission, foam.LightEmission, foam.ZOffset = 6, 6, 0, 0.3, 0.3
		local late = rnd() * 0.14
		table.insert(set, { x = body, a = a, b = b, dir = dir, w = w, tall = tall, late = late, clear = { 0.05, 0.15, 1 } })
		table.insert(set, { x = foam, a = a, b = b, dir = dir, w = w * 1.5, tall = tall, late = late, clear = { 0.6, 0.05, 0.35 } })
	end
	local far = lean or 0.9
	Tempo.run(time, function(k)
		for _, s in set do
			local q = math.clamp((k - s.late) / (1 - s.late), 0, 1)
			local h = s.tall * (if q < 0.4 then out(q / 0.4) else 1 - ((q - 0.4) / 0.6) ^ 2)
			local base = s.dir * r * (0.45 + 0.6 * out(k))
			local tip = s.dir * (r * (0.5 + far * 1.1 * k ^ 0.7))
			s.a.CFrame = CFrame.fromMatrix(base, (UP + s.dir * 0.1).Unit, s.dir:Cross(UP))
			s.b.CFrame = CFrame.fromMatrix(tip + V(0, math.max(0.05, h), 0), (UP * (0.6 - q) + s.dir * (0.3 + q)).Unit, s.dir:Cross(UP))
			s.x.CurveSize0, s.x.CurveSize1 = h * 0.45, h * 0.3
			s.x.Width0, s.x.Width1 = s.w * (1 - q * 0.4), s.w * (0.4 + 0.35 * q)
			local gone = span(k, 0.55, 1)
			local function c(x: number): number return x + (1 - x) * gone end
			s.x.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, c(s.clear[1])), NumberSequenceKeypoint.new(0.6, c(s.clear[2])), NumberSequenceKeypoint.new(1, c(s.clear[3])) })
		end
	end, function() host:Destroy() end)
	Tempo.after(time * 0.3, function() drops(look, foot * CFrame.new(0, high * 0.6, 0) * UPWARD, math.floor(6 + r * 3), 14 + high * 2, 75, 0.35 + r * 0.05, 0.8) end)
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
	for i = 1, Quality.n(7) do
		local q, d = first + i * 2.4, if i == 1 then 0 else r * (0.45 + rnd() * 0.45)
		local size = if i == 1 then r * 1.35 else r * (0.35 + rnd() * 0.6)
		-- one shade for the soaked ground, one for the water standing on it
		for j, tone in { c:Lerp(look.ink[5], 0.62), look.ink[4]:Lerp(look.ink[3], 0.5) } do
			if j == 2 and i > 4 then continue end
			local p = Grand.part(V(0.04, 0.1, 0.1), tone, if j == 2 then Enum.Material.Glass else Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			p.Transparency, p.Reflectance = if j == 2 then 0.35 else 0.25, if j == 2 then 0.25 else 0
			p.CFrame = CFrame.new(at.X + math.cos(q) * d, y + 0.02 + j * 0.02 + i * 0.002, at.Z + math.sin(q) * d) * CFrame.Angles(0, 0, PI / 2)
			p.Parent = host
			table.insert(parts, { p = p, size = size * (if j == 2 then 0.7 else 1), clear = p.Transparency })
		end
	end
	local gone = false
	local function sink()
		if gone then return end
		gone = true
		local i = table.find(pools, sink)
		if i then table.remove(pools, i) end
		Tempo.run(0.9, function(k) for _, s in parts do s.p.Size = V(0.04, s.size * (1 - k * 0.5), s.size * (1 - k * 0.5)); s.p.Transparency = s.clear + (1 - s.clear) * k end end, function() host:Destroy() end)
	end
	Tempo.run(0.3, function(k) if not gone then for _, s in parts do s.p.Size = V(0.04, s.size * out(k), s.size * out(k)) end end end)
	table.insert(pools, sink)
	if #pools > MOST then pools[1]() end
	task.delay(STAY + rnd() * 0.5, sink)
end
-- Where a hand is, and has just been.
local function hand(model: Model, side: string): Vector3
	local p = model:FindFirstChild(side .. "Hand") :: BasePart?
	return if p then p.Position else Anim.where(model)
end
-- Water that follows a hand and is left behind by it: `long` seconds of its path.
local function follow(look: Look, model: Model, side: string, time: number, long: number, wide: number, n: number?)
	local seen: { { at: Vector3, t: number } } = {}
	stream(look, { n = n or 7, time = time, thin = true,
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
	local n = Quality.n(9)
	for i = 1, n do
		local q = first + i / n * PI * 2 + (rnd() - 0.5) * 0.5
		local go = (V(math.cos(q), math.sin(q), 0) + V(0, 0.15, -0.25 - rnd() * 0.5)).Unit
		local a, b = Grand.spot(host), Grand.spot(host)
		local body = Grand.ribbon(host, a, b, "solid", { look.ink[4], look.ink[3], look.ink[2] }, 0, 0, { 0.3, 0.1, 0.4 }, 0, 1, 1.25)
		local foam = Grand.ribbon(host, a, b, "smoke", { look.ink[2], look.ink[1] }, 0, 0, { 0.3, 0, 0.2 }, 1.5, 2.5, 2.4)
		body.LightEmission, foam.LightEmission, foam.ZOffset = 0, 0.3, 0.2
		table.insert(set, { a = a, b = b, body = body, foam = foam, go = go, long = size * (0.5 + rnd() * 0.75), w = size * (0.1 + rnd() * 0.1) })
	end
	local time = 0.32
	Tempo.run(time, function(k)
		local fall = back:VectorToObjectSpace(V(0, -3.2 * k * k, 0))
		for _, s in set do
			local tail, head = s.go * s.long * out(math.max(0, k * 1.25 - 0.25)) * 0.95, s.go * s.long * out(math.min(1, k * 2.2)) + fall
			s.a.CFrame, s.b.CFrame = CFrame.fromMatrix(tail, s.go, s.go:Cross(V(0.13, 0.2, 1)).Unit), CFrame.fromMatrix(head, s.go, s.go:Cross(V(0.13, 0.2, 1)).Unit)
			local w = s.w * (1 - k) ^ 0.6
			if k > 0.8 then s.body.Enabled, s.foam.Enabled = false, false end
			s.body.Width0, s.body.Width1, s.foam.Width0, s.foam.Width1 = w * 0.3, w, w * 0.8, w * 2.2
		end
	end, function() host:Destroy() end)
	drops(look, back, math.floor(size * 4), size * 9, 62, 0.45, 0.7)
	mist(look, back, 4, size * 0.6, size * 4, 60, 0.6)
end
-- A crescent of water flung off a moving hand: from angle `a0` to `a1` (turns, 0 is straight
-- ahead, positive to the right) in the flat plane of `cf`. It leaves the hand and falls.
local function sweep(look: Look, cf: CFrame, r: number, a0: number, a1: number, wide: number, time: number)
	stream(look, { n = 8, time = time, flow = 30,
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
	for s = 0, 2 do
		local far0 = r * 0.42
		stream(look, { n = 8, time = time, flow = 55, long = 7,
			path = function(u, t)
				local q = u * 5 - t * 15 + s * PI * 2 / 3
				local far = far0 * (1 + 1.6 * (1 - u) ^ 3)
				return at + V(math.cos(q) * far, -0.6 + (rise(t) + 0.6) * u, math.sin(q) * far)
			end,
			wide = function(u, t) return r * (1 + 0.7 * (1 - u) ^ 3 + 0.12 * math.sin(t * 50 + s * 2 + u * 9)) * math.min(1, (t + 0.02) * 18) * (1 - gone(t) * 0.8) end,
			fade = function(t) return span(t, shut + 0.05, time) end })
	end
	-- The head: water that has nowhere left to go, falling over on every side.
	local host = Grand.holder(CFrame.new(at))
	local set = {}
	local n = Quality.n(9)
	for i = 1, n do
		local q = i / n * PI * 2 + rnd() * 0.4
		local go = V(math.cos(q), 0, math.sin(q))
		local a, b = Grand.spot(host), Grand.spot(host)
		local body = Grand.ribbon(host, a, b, "solid", { look.ink[3], look.ink[3], look.ink[2] }, 0, 0, { 0, 0.15, 1 }, 0, 1, 1.25)
		local foam = Grand.ribbon(host, a, b, "smoke", { look.ink[1], look.ink[1], look.ink[2] }, 0, 0, { 0, 0, 0.6 }, 3, 4, 2.4)
		body.LightEmission, foam.LightEmission, foam.ZOffset = 0, 0.3, 0.3
		table.insert(set, { a = a, b = b, body = body, foam = foam, go = go, far = r * (1.5 + rnd() * 1.3), drop = r * (1.2 + rnd() * 1.6), w = r * (0.55 + rnd() * 0.4) })
	end
	Tempo.run(time, function(k)
		local t = k * time
		local top, open = rise(t), math.min(1, t * 6) * (1 - 0.5 * gone(t))
		for _, s in set do
			s.a.CFrame = CFrame.fromMatrix(V(0, top - 0.3, 0) + s.go * r * 0.2, (UP + s.go * 0.4).Unit, s.go:Cross(UP))
			s.b.CFrame = CFrame.fromMatrix(V(0, math.max(0.2, top - s.drop * open), 0) + s.go * s.far * open, (s.go * 0.35 - UP).Unit, s.go:Cross(UP))
			s.body.CurveSize0, s.body.CurveSize1, s.foam.CurveSize0, s.foam.CurveSize1 = r * 1.3 * open, r * open, r * 1.3 * open, r * open
			local w = s.w * open
			s.body.Width0, s.body.Width1, s.foam.Width0, s.foam.Width1 = w, w * 0.6, w * 1.6, w * 1.5
			local f = gone(t)
			s.body.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, f), NumberSequenceKeypoint.new(0.5, 0.15 + 0.85 * f), NumberSequenceKeypoint.new(1, 1) })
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

return function(Epic: any)
	local LOOK, AIR, START, LAND, STOPPED = {}, {}, {}, {}, {}

	---------------------------------------------------------------- Tide Whip
	-- A rope of water swung overhead, cracked straight out, wound round the waist, and hauled in.
	-- The rules answer a moment after the throw, so the rope makes for the likeliest body at once
	-- and only winds round it when the blow is confirmed.
	type Rope = { foe: Model?, hit: number?, t: number, cut: number? }
	local ropes: { [Model]: Rope } = setmetatable({}, { __mode = "k" }) :: any
	local prey: { [Model]: Model? } = setmetatable({}, { __mode = "k" }) :: any
	local HAUL, SPLIT, FAR = 0.12, 0.5, 22 -- when the pull starts, when the rope falls apart, its length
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
		if before and Anim.acting(before) == "TideHooked" then rope.foe, rope.hit = before, 0 end -- the blow was told first
		ropes[by] = rope
		local from = hand(by, "Right")
		local last = from + dir * FAR
		local time = 0.85
		local function since(t: number): number return if rope.hit then t - rope.hit else -1 end
		stream(look, { n = 17, time = time, flow = 34,
			path = function(u, t)
				rope.t = t
				local h = hand(by, "Right")
				local reach = out(math.min(1, (t + 0.03) / 0.08))
				local q = since(t)
				if rope.foe and (q >= 0 or t < 0.2) then
					local waist = Anim.where(rope.foe) - V(0, 0.35, 0)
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
					return waist + V(math.cos(a) * 1.55, -0.4 + v * 1.1, math.sin(a) * 1.55)
				end
				local back = span(t, 0.2, 0.55)
				local wave = math.sin(u * 9 - t * 42) * u * (1 - u * 0.4)
				local tip = h:Lerp(V(from.X, floor + 1.6, from.Z) + dir * FAR, reach * (1 - back * back))
				return h:Lerp(tip, u) + side * wave * (0.5 + 2.2 * back) + UP * (math.sin(u * PI) * (1.2 * (1 - reach) + 2.6 * back) + wave * 0.35)
			end,
			wide = function(u, t)
				local q = since(t)
				local fat = if q >= 0 then (if u < 0.62 then 0.75 + 0.3 * u else 0.95 * (1 - span(u, 0.92, 1) * 0.7)) else 1.15 * (1 - u) ^ 0.5 + 0.25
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
		local time = 0.95
		Director.play(function(k)
			local t, a, b = k * time, Anim.where(by), Anim.where(foe)
			local gap = math.max(4, (b - a):Dot(dir))
			local mid = a + dir * gap * 0.52
			local w = span(t, HAUL, 0.5)
			return mid + side * (5.6 + gap * 0.42 - w) - dir * (2.4 - 1.4 * w) + UP * (-0.9 + 1.1 * w), mid + UP * (0.2 - 0.5 * w), 6 - 8 * w, -5 + 5 * w
		end, time, 5, 0.05, 0.35)
	end
	START.TideWhip = function(model, root, dir, time)
		local look = Palette.of("Water", model)
		Sfx.play(look.sound.inhale, root.Position, 1.3)
		local floor = root.Position.Y - 2.9
		local side = dir:Cross(UP)
		local first = hand(model, "Right")
		-- Drawn up from the floor behind, round the head, and out.
		stream(look, { n = 10, time = time,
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
	-- From the air it hooks upwards; the rope takes hold if the body it reached is hurt.
	AIR.TideWhip = "TideWhipAir"
	LOOK.TideWhipAir = function(c)
		local look = Palette.of("Water", c.model)
		whip(look, c.model, c.cf.LookVector, c.foot.Position.Y)
		drops(look, c.cf * CFrame.new(0.6, 0, -2), 10, 60, 16, 0.4, 0.5)
		local rope = ropes[c.model]
		Tempo.run(0.2, function()
			if not rope.foe or rope.hit then return end
			local name = Anim.doing(rope.foe)
			if name == "launch" or name == "gut" or name == "fly" or name == "hurtR" or name == "hurtL" then
				rope.hit = rope.t
				burst(look, Anim.where(rope.foe), c.cf.LookVector, 4.5)
			end
		end)
	end
	LAND.TideWhip = function(by, at, dir, floor, victim, hold)
		local look = Palette.of("Water", by)
		Sfx.play(look.sound.crack, at, 1.15)
		Wind.star(look, at, 6, hold)
		burst(look, at, dir, 4.5)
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
			Tempo.run(0.4, function(_, dt)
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
			Tempo.after(0.34, function()
				local p = Anim.where(victim)
				local foot = V(p.X, floor, p.Z)
				crown(look, CFrame.new(foot), 3.4, 2.6, 0.45, 1.3)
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
	local SPOUT = 14
	local capped: { [Model]: number } = setmetatable({}, { __mode = "k" }) :: any -- when a guard held one down
	local riders: { [Model]: Model? } = setmetatable({}, { __mode = "k" }) :: any
	START.Geyser = function(model, root, dir, time)
		local look = Palette.of("Water", model)
		Sfx.play(look.sound.inhale, root.Position, 0.8)
		local floor = root.Position.Y - 2.9
		local foot = V(root.Position.X, floor, root.Position.Z)
		-- The floor swells along its way.
		local steps = Quality.n(5)
		for i = 1, steps do
			Tempo.after(time * (0.35 + 0.55 * i / steps), function()
				local at = foot + dir * (2 + (SPOUT - 3) * i / steps)
				crown(look, CFrame.new(at), 0.9 + i * 0.12, 1.3 + i * 0.25, 0.3, 1.2)
				ripple(look, at, 3 + i * 0.4, 0.3, 0.3)
			end)
		end
		local at = foot + dir * SPOUT
		for i = 0, 2 do
			Tempo.after(time * (0.25 + i * 0.22), function()
				local cf = CFrame.new(at + V(0, 0.15, 0)) * UPWARD
				for j = 0, 1 do Wind.arc(look, cf, { r0 = 6.5 - i, r1 = 1, from = j / 2 + i * 0.2, sweep = 0.4, spin = 1.6, wide = 0.5, time = time * 0.5 }) end
			end)
		end
		Tempo.after(time * 0.5, function() puddle(look, at, 4.2) end)
		for _, s in { "Right", "Left" } do follow(look, model, s, time, 0.14, 0.7) end
		if yours(model) then Director.coil(model, dir, time * 0.8) end
	end
	LOOK.Geyser = function(c)
		local look = Palette.of("Water", c.model)
		local at = (c.foot * CFrame.new(0, 0, -SPOUT)).Position
		-- With somebody on it, the head of the jet stays under their back.
		local before = riders[c.model]
		if before and Anim.acting(before) ~= "GeyserTossed" then riders[c.model] = nil end -- one of an earlier jet
		local high = 0
		local function rise(t: number): number
			local free = 16 * out(math.min(1, (t + 0.03) / 0.22)) * (1 - 0.7 * span(t, 0.6, 0.95) ^ 2)
			local on = riders[c.model]
			if os.clock() - (capped[c.model] or -9) < 1.2 then free = 3.4 + 0.5 * math.sin(t * 40) elseif on then free = math.max(1, Anim.where(on).Y - at.Y - 1.1) elseif t < 0.16 then free = math.min(free, 3 + t * 20) end
			high += (free - high) * (if on then 0.5 else 0.6)
			return high
		end
		jet(look, at, 1.9, 0.95, rise)
		crown(look, CFrame.new(at), 4.4, 6.5, 0.62, 1.1)
		ripple(look, at, 15, 1.2, 0.5)
		Tempo.after(0.12, function() ripple(look, at, 11, 0.7, 0.5) end)
		mist(look, CFrame.new(at + V(0, 0.8, 0)) * UPWARD, 9, 4.5, 34, 85, 1.2)
		for i = 1, 5 do
			local a = CFrame.new(at) * CFrame.Angles(0, i / 5 * PI * 2 + rnd() * 0.4, 0)
			Scars.slab((a * CFrame.new(0, 0, -4.6)).Position, a.LookVector, 2.1, 0.45)
		end
		for _ = 1, Quality.n(4) do
			local q = rnd() * PI * 2
			Scars.chunk(at + V(math.cos(q), 0.6, math.sin(q)), V(math.cos(q) * 26, 40 + rnd() * 24, math.sin(q) * 26), 0.5 + rnd() * 0.7)
		end
		for _, s in { "Right", "Left" } do follow(look, c.model, s, 0.4, 0.13, 0.8) end
		-- What went up comes down as rain.
		Tempo.after(0.75, function()
			for _ = 1, 3 do drops(look, CFrame.new(at + V((rnd() - 0.5) * 9, 14, (rnd() - 0.5) * 9)) * CFrame.Angles(-PI / 2, 0, 0), 8, 14, 40, 0.4, 1) end
			puddle(look, at + V(rnd() * 3, 0, rnd() * 3), 5)
		end)
		local me = Players.LocalPlayer.Character
		if me and (me:GetPivot().Position - at).Magnitude < 40 then Shake.kick(0.7) end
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
				return foot + side * (13.5 - 2.5 * w) - dir * (4.5 - 1.5 * w) + UP * (1.4 + 1.6 * w), Vector3.new(foot.X, 0, foot.Z):Lerp(b * FLAT, 0.8) + UP * (floor + 3 + (b.Y - floor - 3) * 0.5), 10 - 8 * w, 5 - 5 * w
			end, 1.15, 5, 0.06, 0.4)
			Sky.dim(0.12, hold + 0.2, 0.5)
			Tempo.after(hold, function() Shake.kick(0.9) end)
		end
	end
	STOPPED.Geyser = function(by, foe, at, dir, floor)
		local look = Palette.of("Water", by)
		Sfx.play(look.sound.crack, at, 1.2)
		capped[by] = os.clock()
		Anim.freeze(foe, 0.08, 0.3)
		crown(look, CFrame.new(at.X, floor, at.Z), 3, 4.5, 0.45, 1.6)
		-- Held down by the guard: it lifts them a little and spills out sideways.
		Tempo.run(0.5, function(k) if not Cine.active() then Anim.offset(foe, V(0, 1.7 * math.sin(k * PI), 0)) end end, function() if not Cine.active() then Anim.offset(foe, Vector3.zero) end end)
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

	return { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
end
