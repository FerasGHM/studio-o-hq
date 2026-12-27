--!strict
-- A whirlwind you can see: stacked crescents of moving air, light and dark in turn, with the
-- ground it has torn up riding round in it. It can be pulled tight and then burst.
local Palette = require(script.Parent.Palette)
local Quality = require(script.Parent.Quality)
local Grand = require(script.Parent.Grand)
local Scars = require(script.Parent.Scars)
local Tempo = require(script.Parent.Tempo)
local Wind = require(script.Parent.Wind)
local Storm = {}
local V = Vector3.new
local rnd = math.random
local UPWARD = CFrame.Angles(math.pi / 2, 0, 0)
export type Storm = { pull: (number) -> (), burst: () -> (), stop: () -> (), move: (Vector3) -> () }
export type More = { rows: number?, stones: number?, thick: number?, mist: boolean?, long: number?, core: number?, wild: boolean? }

local function out(k: number): number return 1 - (1 - k) ^ 3 end

-- `eye`: how wide the foot is against the top (0.2 is a funnel; near 1 leaves room to stand inside).
-- `crown`: so many slow, wide crescents turn above it like a cloud the storm has drawn down.
-- `more`: fewer or more rows and stones, thicker crescents, and `mist`: wind you can see between them, so it reads as one solid funnel.
function Storm.rise(look: Palette.Look, foot: Vector3, r: number, high: number, eye: number?, crown: number?, more: More?): Storm
	local host = Grand.holder(CFrame.new(foot))
	local o: More = more or {}
	local rows = if o.rows then (if Quality.at(3) then o.rows elseif Quality.at(2) then math.ceil(o.rows / 2) else 1) elseif Quality.at(3) then 13 elseif Quality.at(2) then 9 else 6
	local dark = look.shade:Lerp(Color3.fromRGB(24, 40, 58), 0.6)
	local TONE = { { look.edge, look.soft }, { look.soft, look.shade }, { dark, look.shade }, { look.edge, dark } }
	local arcs = {}
	local function ribbon(tone: { Color3 }, u: number, big: number, q: number, spin: number, long: number, thick: number, top: boolean)
		local a, m, b = Grand.spot(host), Grand.spot(host), Grand.spot(host)
		local pair = {}
		for n = 1, 2 do
			local x = Instance.new("Beam")
			x.Attachment0, x.Attachment1 = if n == 1 then a else m, if n == 1 then m else b
			x.Color = if n == 1 then ColorSequence.new(tone[2], tone[1]) else ColorSequence.new(tone[1], tone[2])
			x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments, x.Parent = 0.1, 0, not top, 14, host
			pair[n] = x
		end
		table.insert(arcs, { a = a, m = m, b = b, one = pair[1], two = pair[2], u = u, big = big, q = q, spin = spin, long = long, thick = thick, top = top })
	end
	for i = 1, rows do
		local u = (i - 0.5) / rows
		for j = 0, 1 do
			ribbon(TONE[(i + j * 2) % 4 + 1], u + (rnd() - 0.5) * 0.4 / rows, 0.86 + rnd() * 0.3, i * 1.9 + j * math.pi + rnd() * 0.5, 15 - 6 * u + rnd() * 2, (1.6 + rnd() * 0.6) * (o.long or 1), high / rows * (0.9 + rnd() * 1.1) * (o.thick or 1), false)
		end
	end
	-- The cloud above: flat, wide and slow, dark underneath, so the column looks like it hangs from the sky.
	local caps = if crown then (if Quality.at(3) then crown elseif Quality.at(2) then math.floor(crown * 0.4) else 0) else 0
	for i = 1, caps do
		local k = (i - 1) / math.max(1, caps - 1)
		ribbon(if i % 2 == 0 then { dark, look.shade } else { look.soft, dark }, 1 + 0.05 * (i % 3), 1.35 + 0.95 * k, i * 2.4, (5.5 - 2.5 * k) * (if i % 2 == 0 then 1 else 0.8), 1.25 + rnd() * 0.3, r * (0.5 + 0.35 * k), true)
	end
	-- `core`: a dark heart from a fifth of its height up to that share of it. Bands are see-through however
	-- many there are; the heart is what makes it one solid thing, and a body carried round it stands out against it.
	local hearts: { { p: Part, u: number } } = {}
	if o.core and Quality.at(2) then
		local n = 8
		for i = 1, n do
			local p = Grand.part(V(1, 1, 1), dark:Lerp(look.shade, 0.45 + 0.15 * (i % 2)), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder)
			p.Transparency, p.Parent = 1, host
			hearts[i] = { p = p, u = 0.2 + (i - 0.5) / n * (o.core - 0.2) }
		end
	end
	local c, m = Scars.ground(foot)
	local stones = {}
	for i = 1, Quality.n(o.stones or 9) do
		local s = 0.8 + rnd() * 1.5
		local p = Grand.part(V(s, s * 0.7, s * 0.9), c:Lerp(Color3.fromRGB(150, 118, 84), if i % 3 == 0 then 0.1 else 0.85), if i % 3 == 0 then m else Enum.Material.Sand)
		p.Parent = host
		table.insert(stones, { p = p, u = rnd(), q = rnd() * 6.3, fast = 5 + rnd() * 5, turn = CFrame.Angles(rnd() * 6, rnd() * 6, 0) })
	end
	local live, t, tight, dusty = true, 0, 0, 0
	local pulling: number? = nil
	local foot0 = eye or 0.2
	-- Wide at the top, and never quite round or straight.
	local function wide(u: number): number return r * (foot0 + (1 - foot0) * u ^ 1.25) * (1 - 0.72 * tight) end
	local function sway(u: number): Vector3 return V(math.sin(t * 5 + u * 4), 0, math.cos(t * 4.3 + u * 4)) * r * 0.13 * u * (1 - tight) end
	local function stop()
		if not live then return end
		live = false
		host:Destroy()
	end
	Tempo.run(6, function(_, dt)
		if not live then return end
		t += dt
		if pulling then tight = math.min(1, tight + dt / pulling) end
		local open = out(math.min(1, t / 0.4))
		local lens = workspace.CurrentCamera.CFrame.Position
		-- With room to stand inside, the ribbons are thin for a lens in there: the bodies matter.
		local slim = if eye then 0.32 + 0.68 * math.clamp((((lens - foot) * V(1, 0, 1)).Magnitude / r - 0.75) / 0.5, 0, if Quality.calm then 0.15 else 1) else 1 -- a still lens stands outside all the time
		for _, s in arcs do
			-- The floor of it opens first and the top follows.
			local up = if s.top then out(math.clamp((t - 0.12) / 0.45, 0, 1)) else math.clamp(open * 1.6 - s.u * 0.6, 0, 1)
			local rr = wide(s.u) * s.big * (0.3 + 0.7 * up)
			s.q += s.spin * (1 + tight * 0.8) * dt
			local shift = sway(s.u) + V(0, high * s.u * open + 0.5, 0)
			local function on(q: number): CFrame
				return CFrame.fromMatrix(V(math.cos(q) * rr, 0, math.sin(q) * rr) + shift, V(-math.sin(q), 0, math.cos(q)), Vector3.yAxis)
			end
			s.a.CFrame, s.m.CFrame, s.b.CFrame = on(s.q - s.long), on(s.q), on(s.q + s.long)
			local bend = 4 / 3 * math.tan(s.long / 4) * rr
			s.one.CurveSize0, s.one.CurveSize1, s.two.CurveSize0, s.two.CurveSize1 = bend, bend, bend, bend
			local w = s.thick * up * (if s.top then 1 else slim)
			s.one.Width0, s.one.Width1, s.two.Width0, s.two.Width1 = 0, w, w, 0
			-- The near side is thin, so the bodies inside stay in sight.
			local side = V(math.cos(s.q), 0, math.sin(s.q))
			local toward = side:Dot(((lens - foot) * V(1, 0, 1)).Unit)
			local clear = if s.top then 0.3 + 0.35 * math.clamp(toward, 0, 1) else 0.04 + (if o.mist then 0.88 else 0.6) * math.clamp(toward * (if o.mist then 1.7 else 1.4) + (if o.mist then 0.25 else 0.1), 0, 1) -- a dense funnel opens wider towards the lens
			if Grand.covers(s.m.WorldPosition, 6) then clear = 0.92 end
			if o.mist and clear < 0.9 then
				-- a long band can cross a body with its ends as well
				for _, part in { -0.75, -0.4, 0.4, 0.75 } do
					if Grand.covers(foot + on(s.q + s.long * part).Position, 6) then clear = 0.95; break end
				end
			end
			local k = NumberSequence.new(clear + (1 - clear) * (1 - up))
			s.one.Transparency, s.two.Transparency = k, k
		end
		for i, h in hearts do
			local tall = high * ((o.core :: number) - 0.2) / #hearts * open
			local wideAt = wide(h.u) * (0.22 + 0.3 * h.u) * (0.3 + 0.7 * open)
			h.p.Size = V(tall * 1.08, wideAt * 2, wideAt * 2)
			h.p.CFrame = CFrame.new(foot + sway(h.u) * 0.6 + V(0, high * h.u * open + 0.5, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			h.p.Transparency = 1 - 0.6 * open * (1 - tight)
			h.p.LocalTransparencyModifier = if ((lens - h.p.Position) * V(1, 0, 1)).Magnitude < wideAt + 5 then 1 else 0
		end
		for _, s in stones do
			s.u = (s.u + dt * 0.35) % 1
			s.q += s.fast * dt
			local rr = wide(s.u) * 1.12 + 1
			s.p.CFrame = CFrame.new(foot + V(math.cos(s.q) * rr, high * s.u * open * 0.9 + 0.6, math.sin(s.q) * rr) + sway(s.u)) * s.turn * CFrame.Angles(t * s.fast, 0, t * 3)
			s.p.LocalTransparencyModifier = math.clamp((11 - (s.p.Position - lens).Magnitude) / 3, 0, 1) -- none flies past the lens
		end
		dusty -= dt
		if dusty <= 0 then
			dusty = 0.05
			local q = rnd() * 6.3
			local d = V(math.cos(q), 0, math.sin(q))
			if o.mist and Quality.at(2) then
				-- on the far side only: the near side stays clear for the bodies inside
				local far = ((foot - lens) * V(1, 0, 1)).Unit
				local w = (far + V(-far.Z, 0, far.X) * (rnd() - 0.5) * 2.4).Unit
				local u = 0.15 + rnd() * 0.8
				local on = foot + w * wide(u) * 0.95 + V(0, high * u * open, 0)
				Wind.dust(look, CFrame.lookAt(on, on + V(-w.Z, 0.15, w.X)), 2, 5 + 4 * u, 46, 18, 0.5, 0.3)
			end
			Wind.dust(look, CFrame.lookAt(foot + d * r * 0.45 + V(0, 0.5, 0), foot + d * r * 0.45 + V(-d.Z, 0.75, d.X) + V(0, 0, 0)), 2, 3, 30, 24, 0.7, 0.15)
		end
	end, stop)
	return {
		pull = function(time: number) pulling = math.max(0.05, time) end,
		move = function(to: Vector3) if live then foot = to; host.CFrame = CFrame.new(to) end end,
		-- It lets go: every crescent flies apart and the stones go with it. All of it is gone after 0.3 s,
		-- when the scene ends: the lens on its way home would fly through what is left.
		burst = function()
			if not live then return end
			local lens = (workspace.CurrentCamera.CFrame.Position - foot) * V(1, 0, 1)
			local much = if o.wild then 1.5 else 1
			for i = 1, Quality.n(if o.wild then 16 else 12) do
				local u, q = rnd(), rnd()
				local plane = CFrame.new(foot + V(0, 1 + high * u * 0.8, 0)) * UPWARD * CFrame.Angles((rnd() - 0.5) * 0.7, (rnd() - 0.5) * 0.7, 0)
				-- None flies at the lens: it would cross the whole picture, right over the blow.
				local mid = (q + 0.1) * math.pi * 2
				if plane:VectorToWorldSpace(V(math.cos(mid), math.sin(mid), 0)):Dot(lens) > 0 then q += 0.5 end
				Wind.arc(look, plane, { r0 = (2 + 4 * u) * much, r1 = (13 + 13 * u) * much, from = q, sweep = 0.16 + rnd() * 0.16, spin = 0.9, wide = (1.2 + rnd() * 1.6) * much, time = (0.2 + rnd() * 0.1) * (if o.wild then 1.4 else 1), dark = i % 3 == 0 })
			end
			for i, s in stones do
				local go = (s.p.Position - foot) * V(1, 0, 1)
				if go.Magnitude > 0.1 and i <= 7 then Scars.chunk(s.p.Position, go.Unit * (34 + rnd() * 30) + V(0, 6 + rnd() * 16, 0), s.p.Size.X) end
			end
			stop()
		end,
		stop = stop,
	}
end
-- What it leaves: a wave of dust, a ring of torn earth and grass pressed flat outwards.
-- `big` (1 or more): a second, wider ring of torn floor, longer cracks and more thrown earth.
function Storm.wake(look: Palette.Look, foot: Vector3, dir: Vector3, r: number, big: number?)
	local at = CFrame.lookAt(foot, foot + dir)
	local n = Quality.n(12)
	for i = 1, n do
		local a = at * CFrame.Angles(0, i / n * math.pi * 2, 0)
		Wind.dust(look, a * CFrame.new(0, 0.7, -2) * CFrame.Angles(0.12, 0, 0), if big then 2 else 3, 5, 95, 12, if big then 0.8 else 1.3, 0.05) -- thin over the one who lies there
		if i % 2 == 0 then Scars.swept(a * CFrame.new(0, 0, -r * 0.6), r * 1.5, 6) end
	end
	-- The rings are open where the lens stands, or they would run right through the picture.
	local to = UPWARD:VectorToObjectSpace(workspace.CurrentCamera.CFrame.Position - foot)
	local open = math.atan2(to.Y, to.X) / (math.pi * 2)
	for i = 0, 2 do
		for j = 0, 1 do
			Wind.arc(look, CFrame.new(foot + V(0, 0.8 + i * 1.2, 0)) * UPWARD, { r0 = 3, r1 = (36 - i * 7) * (if big then 1.45 else 1), from = open + 0.21 + j / 2, sweep = 0.36, spin = 0.25, wide = (1.1 - i * 0.25) * (if big then 1.6 else 1), time = if big then 0.6 else 0.3, dark = i == 1 })
		end
	end
	Scars.crack(at, r * 1.5 * (big or 1), if big then 9 else 7, 360)
	if big then
		for i = 1, Quality.n(10) do
			local a = at * CFrame.Angles(0, (i + 0.5) / 10 * math.pi * 2 + rnd() * 0.3, 0)
			Scars.slab((a * CFrame.new(0, 0, -r * (1.05 + rnd() * 0.3) * big)).Position, a.LookVector, 3 + rnd() * 1.6, 0.75)
		end
		for i = 1, Quality.n(5) do
			local a = at * CFrame.Angles(0, rnd() * 6.3, 0)
			Scars.chunk((a * CFrame.new(0, 1, -5)).Position, a.LookVector * (30 + rnd() * 30) + V(0, 38 + rnd() * 26, 0), 1.4 + rnd() * 1.4)
		end
		-- a second wave follows the first
		Tempo.after(0.16, function()
			for j = 0, 1 do
				Wind.arc(look, CFrame.new(foot + V(0, 1.4, 0)) * UPWARD, { r0 = 5, r1 = 50, from = open + 0.21 + j / 2, sweep = 0.38, spin = -0.2, wide = 3.2, time = 0.6, dark = true })
			end
		end)
	end
	for i = 1, 8 do
		local a = at * CFrame.Angles(0, i / 8 * math.pi * 2 + rnd() * 0.4, 0)
		Scars.slab((a * CFrame.new(0, 0, -r * (0.55 + rnd() * 0.25))).Position, a.LookVector, 2.2 + rnd() * 1.1, 0.6)
	end
	for i = 1, Quality.n(4) do
		local a = at * CFrame.Angles(0, rnd() * 6.3, 0)
		Scars.chunk((a * CFrame.new(0, 1, -3)).Position, a.LookVector * (26 + rnd() * 30) + V(0, 30 + rnd() * 24, 0), 1 + rnd() * 1.2)
	end
	Wind.leaves(foot + V(0, 9, 0), 26, r * 1.6)
	Tempo.after(0.25, function() Wind.haze(look, foot, r * 1.4, 10) end)
end
return Storm
