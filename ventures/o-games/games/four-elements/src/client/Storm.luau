--!strict
-- A tornado you cannot miss: a dark heart that reaches into a turning ceiling of cloud, bands
-- of paler air winding up round it, clouds that ride with the spin, and the ground it has torn
-- up circling outside. It can wander, be pulled tight, and collapse outwards.
-- Bodies are meant to be drawn in front of it: it is the backdrop they are read against.
local Palette = require(script.Parent.Palette)
local Quality = require(script.Parent.Quality)
local Forms = require(script.Parent.Forms)
local Grand = require(script.Parent.Grand)
local Scars = require(script.Parent.Scars)
local Sfx = require(script.Parent.Sfx)
local Tempo = require(script.Parent.Tempo)
local Wind = require(script.Parent.Wind)
local Storm = {}
local V = Vector3.new
local rnd = math.random
local UPWARD = CFrame.Angles(math.pi / 2, 0, 0)
local TAU = math.pi * 2
export type Storm = { pull: (number) -> (), move: (Vector3, number) -> (), burst: () -> (), stop: () -> () }

local function out(k: number): number return 1 - (1 - k) ^ 3 end
-- In a Brawl several can stand at once: only the first is drawn in full, the second in part, the rest plainly.
-- A small one (the cast that may catch nobody) is not counted, and is drawn as if one more stood already.
local standing = 0
local function level(low: number, mid: number, top: number): number
	return if standing <= 1 and Quality.at(3) then top elseif standing <= 2 and Quality.at(2) then mid else low
end
local function flat(c: Color3, d: Color3?): ColorSequence return ColorSequence.new(c, d or c) end

function Storm.rise(look: Palette.Look, foot: Vector3, r: number, high: number, small: boolean?): Storm
	standing += 1
	local host = Grand.holder(CFrame.new(foot))
	local night, mid, pale = look.night, look.night:Lerp(look.shade, 0.5), look.shade:Lerp(look.soft, 0.35)
	local live, t, tight, fall, dusty, struck = true, 0, 0, 0, 0, 0.12
	local pulling: number?, falling = nil :: number?, false
	local at, from, goal, went, trip = foot, foot, foot, 0, 1

	if small then standing += 1 end
	-- Narrow on the floor, wide where it opens into the cloud.
	local function wide(u: number): number return r * (0.3 + 0.62 * u + 0.75 * u ^ 5) * (1 - 0.66 * tight) * (1 + 2.2 * fall) end
	local function sway(u: number): Vector3 return V(math.sin(t * 3.1 + u * 3.4), 0, math.cos(t * 2.6 + u * 3)) * r * 0.2 * u * (1 - u * 0.5) * (1 - tight) end
	local open = 0
	local function tall(u: number): number return high * u * open * (1 - 0.8 * fall) end
	local function seen(clear: number): number return 1 - (1 - clear) * (1 - fall) end

	-- The heart: strips that always face the lens, from solid in the middle to torn at the edge.
	local KNOTS, SOFT = level(4, 5, 7), level(3, 4, 6)
	local knots = {}
	for i = 0, KNOTS do knots[i] = Grand.spot(host) end
	type Strip = { x: Beam, i: number, share: number, clear: number }
	local strips: { Strip } = {}
	local function strip(i: number, tex: string, c0: Color3, c1: Color3, share: number, clear: number, scroll: number, long: number)
		local x = Instance.new("Beam")
		x.Attachment0, x.Attachment1 = knots[i - 1], knots[i]
		x.Texture, x.TextureMode, x.TextureLength, x.TextureSpeed = tex, Enum.TextureMode.Wrap, long, scroll
		x.Color, x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments, x.Parent = flat(c0, c1), 0, 0, true, 1, host
		table.insert(strips, { x = x, i = i, share = share, clear = clear })
	end
	for i = 1, KNOTS do
		local w = wide(i / KNOTS)
		-- Every strip is torn at its sides; the paler ones are wider, so light seems to catch the rim.
		strip(i, look.tex.smoke, pale, pale, 3.3, 0.35, -1.4, w * 3.4)
		strip(i, look.tex.smoke, mid, mid, 2.7, 0, -0.9, w * 2.6)
		strip(i, look.tex.smoke, night, night, 2, 0, -0.6, w * 1.7)
		for k = 1, SOFT do strip(i, "", night, night, 2.1 * k / SOFT, 1 - 0.95 / (k + 0.6) ^ 0.75 * (0.6 + 0.4 * i / KNOTS), 0, 1) end
	end
	-- Pale bands that climb round it. The far half goes dark, so the turning is seen.
	local BANDS, STEPS = level(4, 6, 9), level(4, 5, 6)
	local bands = {}
	for i = 1, BANDS do
		local b = { q = i * 2.4, u = i / BANDS, spots = {}, beams = {}, fast = 0.34 + rnd() * 0.16, thick = 0.7 + rnd() ^ 2 * 2.2, spin = 7 + rnd() * 2, tone = if i % 3 == 0 then look.edge elseif i % 3 == 1 then look.soft else look.shade }
		for k = 0, STEPS do b.spots[k] = Grand.spot(host) end
		for k = 1, STEPS do
			local x = Instance.new("Beam")
			x.Attachment0, x.Attachment1 = b.spots[k - 1], b.spots[k]
			x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments, x.Parent = 0.1, 0, false, 14, host
			b.beams[k] = x
		end
		table.insert(bands, b)
	end
	-- Clouds that turn with it as one body, floor to ceiling.
	local rings = {}
	local RINGS, ROUND = level(3, 5, 7), level(3, 3, 4)
	for i = 1, RINGS do
		local u = (i - 0.4) / RINGS
		local p = Grand.holder(CFrame.new(foot))
		local size = wide(u) * 1.25
		for j = 1, ROUND do
			local q = j / ROUND * TAU
			local spot = Grand.spot(p, CFrame.new(math.cos(q) * wide(u) * 0.8, 0, math.sin(q) * wide(u) * 0.8))
			Grand.emitter(spot, { tex = "smoke", color = { if j == 1 then pale else mid, night }, size = { size * 0.6, size, size * 1.1 }, clear = { { 0, 1 }, { 0.12, 0.15 }, { 0.7, 0.3 }, { 1, 1 } }, life = { 0.45, 0.8 }, speed = { 2, 5 }, spread = 180, rate = 8, lock = true, turn = 60, glow = 0 }):Emit(3)
		end
		table.insert(rings, { p = p, u = u, spin = 9 - 4 * u, q = rnd() * 6 })
	end
	-- The ceiling it hangs from.
	local roof = Grand.holder(CFrame.new(foot + V(0, high, 0)))
	local CLOUDS = level(6, 10, 14)
	for i = 1, CLOUDS do
		local q, d = i * 2.4, r * (1 + 2.1 * (i / CLOUDS) ^ 0.7)
		Grand.emitter(Grand.spot(roof, CFrame.new(math.cos(q) * d, (rnd() - 0.3) * 4 + d * 0.06, math.sin(q) * d)), { tex = "smoke", color = { if i % 3 == 0 then pale else mid, night }, size = { r * 1.1, r * 1.7, r * 1.8 }, clear = { { 0, 1 }, { 0.12, 0.12 }, { 0.7, 0.2 }, { 1, 1 } }, life = { 0.9, 1.5 }, speed = { 0, 2 }, spread = 180, rate = 6, lock = true, turn = 25, glow = 0 }):Emit(4)
	end
	-- Rain and grit, slung round and leaning with it.
	local rain = {}
	for i = 1, level(2, 3, 5) do
		local spot = Grand.spot(host)
		Grand.emitter(spot, { tex = "dot", color = { look.edge, look.soft }, size = { 0.16, 0.2, 0.1 }, clear = { 0.2, 0.35, 1 }, life = { 0.25, 0.45 }, speed = { 70, 110 }, spread = 7, rate = 60, squash = 7, facing = "along", fall = V(0, -30, 0), glow = 0.2 })
		table.insert(rain, { spot = spot, q = i * 2.1, u = 0.12 + 0.6 * rnd() })
	end
	-- What it tore up: stones, earth and turf that still wears its grass.
	local c, m = Scars.ground(foot)
	local stones = {}
	for i = 1, level(10, 16, 26) do
		local s = 0.5 + rnd() ^ 2 * 1.7
		local turf = i % 3 == 0
		local p = Grand.part(if turf then V(s * 1.5, s * 0.25, s * 1.1) else V(s, s * 0.7, s * 0.9), if turf then c:Lerp(Color3.fromRGB(150, 170, 90), 0.2) else c:Lerp(Color3.fromRGB(132, 104, 76), 0.8), if turf then m else Enum.Material.Slate)
		p.Parent = host
		table.insert(stones, { p = p, u = 0.03 + rnd() ^ 2 * 0.8, q = rnd() * TAU, off = 1.15 + rnd() * 0.75, fast = 4 + rnd() * 3.5, turn = CFrame.Angles(rnd() * 6, rnd() * 6, 0) })
	end

	if small then standing -= 2 end
	local function stop()
		if not live then return end
		live = false
		if not small then standing -= 1 end
		host:Destroy(); roof:Destroy()
		for _, x in rings do x.p:Destroy() end
	end
	Tempo.run(6, function(_, dt)
		if not live then return end
		t += dt
		open = out(math.min(1, t / 0.32))
		if pulling then tight = math.min(1, tight + dt / pulling) end
		if falling then
			fall = math.min(1, fall + dt / 0.34)
			if fall >= 1 then stop(); return end
		end
		went = math.min(1, went + dt / trip)
		at = from:Lerp(goal, went * went * (3 - 2 * went))
		host.CFrame = CFrame.new(at)
		local eye = workspace.CurrentCamera.CFrame.Position
		local near = ((eye - at) * V(1, 0, 1)).Unit
		local function centre(u: number): Vector3 return V(0, tall(u), 0) + sway(u) end
		for i = 0, KNOTS do
			local u = i / KNOTS
			knots[i].CFrame = CFrame.fromMatrix(centre(u), Vector3.yAxis, -Vector3.xAxis)
		end
		for _, s in strips do
			s.x.Width0, s.x.Width1 = wide((s.i - 1) / KNOTS) * s.share * open, wide(s.i / KNOTS) * s.share * open
			s.x.Transparency = NumberSequence.new(seen(s.clear))
		end
		for _, b in bands do
			b.u = (b.u + b.fast * dt) % 1.15
			b.q -= b.spin * (1 + tight) * dt
			local long, was = 0.3, { thick = 0, tone = night, clear = 1 }
			for k = 0, STEPS do
				local u = math.clamp(b.u - long * (1 - k / STEPS), 0, 1)
				local q = b.q - k / STEPS * 3.4
				local rr = wide(u) * 1.18
				local side = V(math.cos(q), 0, math.sin(q))
				local u1 = math.clamp(u + long / STEPS * 0.1, 0, 1)
				local q1, r1 = q - 0.34 / STEPS, wide(u1) * 1.18
				local go = centre(u1) + V(math.cos(q1), 0, math.sin(q1)) * r1 - centre(u) - side * rr
				-- A ribbon's width runs along its attachments' up: wound flat on the funnel, so pieces meet.
				local along = go.Unit
				b.spots[k].CFrame = CFrame.fromMatrix(centre(u) + side * rr, along, (Vector3.yAxis - along * along.Y).Unit)
				-- Each piece begins with the width, colour and clearness the one before it ended with.
				local face = side:Dot(near)
				local thick = b.thick * (0.4 + u) * math.sin(k / STEPS * math.pi)
				local tone = b.tone:Lerp(night, math.clamp(0.35 - face, 0, 0.8))
				local clear = seen(math.clamp(0.42 - face * 0.4, 0.05, 1))
				if k > 0 then
					local x: Beam = b.beams[k]
					local bend = 4 / 3 * math.tan(3.4 / STEPS / 4) * rr
					x.CurveSize0, x.CurveSize1, x.Width0, x.Width1 = bend, bend, was.thick, thick
					x.Color, x.Transparency = ColorSequence.new(was.tone, tone), NumberSequence.new(was.clear, clear)
				end
				was = { thick = thick, tone = tone, clear = clear }
			end
		end
		for _, x in rings do
			x.q -= x.spin * dt
			x.p.CFrame = CFrame.new(at + centre(x.u)) * CFrame.Angles(0, x.q, 0)
		end
		roof.CFrame = CFrame.new(at + V(0, high * (0.55 + 0.45 * open) * (1 - 0.25 * fall), 0)) * CFrame.Angles(0, -t * 1.3, 0)
		for _, x in rain do
			x.q -= 8 * dt
			local rr = wide(x.u) * 1.3 + 3
			local side = V(math.cos(x.q), 0, math.sin(x.q))
			local here = centre(x.u) + side * rr
			x.spot.CFrame = CFrame.lookAt(here, here + V(math.sin(x.q), 0.1, -math.cos(x.q)))
		end
		for _, s in stones do
			s.q -= s.fast * dt
			s.u = math.min(0.95, s.u + dt * 0.05)
			local rr = wide(s.u) * s.off + 2.5
			local p = at + centre(s.u) + V(math.cos(s.q) * rr, 0.8, math.sin(s.q) * rr)
			s.p.CFrame = CFrame.new(p) * s.turn * CFrame.Angles(t * s.fast, 0, t * 3)
			s.p.LocalTransparencyModifier = if (eye - p).Magnitude < 14 or Grand.covers(p, s.p.Size.X) then 1 else 0
		end
		-- Light inside it, soft and never more than twice a second.
		struck -= dt
		if struck <= 0 and not falling then
			struck = 0.52 + rnd() * 0.2
			local u, q = 0.45 + rnd() * 0.4, rnd() * TAU
			local top = at + centre(u + 0.15) + (near + V(math.cos(q), 0, math.sin(q)) * 0.7) * wide(u) * 0.9
			Forms.bolt(top, at + centre(u - 0.35) + near * wide(u - 0.35) * 1.1, 0.22, 0.16, if Quality.at(2) then 2 else 0, look.soft, look.edge)
			Grand.light(top, look.soft, r * 2.4, 3, 0.18)
		end
		dusty -= dt
		if dusty <= 0 and not falling then
			dusty = 0.05
			local q = rnd() * TAU
			local d = V(math.cos(q), 0, math.sin(q))
			local here = at + d * wide(0) * 1.3 + V(0, 0.5, 0)
			Wind.dust(look, CFrame.lookAt(here, here + V(d.Z, 0.5, -d.X) + d * 0.5), 2, 4.5, 34, 26, 0.8, 0.05)
		end
	end, stop)
	return {
		pull = function(time: number) pulling = math.max(0.05, time) end,
		move = function(to: Vector3, time: number) from, goal, went, trip = at, to, 0, math.max(0.05, time) end,
		-- It lets go: the whole column drops and flies apart, and the stones go with it.
		burst = function()
			if not live or falling then return end
			falling = true
			for i = 1, Quality.n(8) do
				local u = rnd()
				Wind.arc(look, CFrame.new(at + V(0, 1 + high * u * 0.5, 0)) * UPWARD * CFrame.Angles((rnd() - 0.5) * 0.6, (rnd() - 0.5) * 0.6, 0), { r0 = 3 + 4 * u, r1 = 20 + 14 * u, from = rnd(), sweep = 0.18 + rnd() * 0.16, spin = -0.9, wide = 1.1 + rnd() * 1.4, time = 0.36 + rnd() * 0.2, dark = i % 3 == 0 })
			end
			for i, s in stones do
				local go = (s.p.Position - at) * V(1, 0, 1)
				if go.Magnitude > 0.1 and i <= 6 then Scars.chunk(s.p.Position, go.Unit * (30 + rnd() * 34) + V(0, 4 + rnd() * 16, 0), s.p.Size.X) end
				s.p:Destroy()
			end
			table.clear(stones)
		end,
		stop = stop,
	}
end
-- The blow that ends it, held for a moment: a hollow with its rim pushed up.
function Storm.crater(look: Palette.Look, foot: Vector3, dir: Vector3, r: number)
	local at = CFrame.lookAt(foot, foot + dir)
	Scars.pit(foot, r)
	Scars.crack(at, r * 2.4, 4, 360)
	local n = Quality.n(12)
	for i = 1, n do
		local a = at * CFrame.Angles(0, (i + rnd() * 0.5) / n * TAU, 0)
		Scars.slab((a * CFrame.new(0, 0, -r * (0.95 + rnd() * 0.25))).Position, a.LookVector, 2.4 + rnd() * 1.6, 0.75)
		Wind.dust(look, a * CFrame.new(0, 0.6, -r * 0.6) * CFrame.Angles(0.5, 0, 0), 1, 3, 40, 20, 0.6, 0.2)
	end
end
-- What it leaves: a wall of dust that runs outwards, grass pressed flat, and falling stones.
function Storm.wake(look: Palette.Look, foot: Vector3, dir: Vector3, r: number)
	local at = CFrame.lookAt(foot, foot + dir)
	local n = Quality.n(12)
	for i = 1, n do
		local a = at * CFrame.Angles(0, i / n * math.pi * 2, 0)
		Wind.dust(look, a * CFrame.new(0, 0.7, -2) * CFrame.Angles(0.12, 0, 0), 3, 6.5, 130, 12, 1.4, 0.02)
		if i % 3 == 0 then Scars.swept(a * CFrame.new(0, 0, -r * 0.6), r * 1.5, 6) end
	end
	for i = 0, 2 do
		for j = 0, 1 do
			Wind.arc(look, CFrame.new(foot + V(0, 0.8 + i * 1.2, 0)) * UPWARD, { r0 = 3, r1 = 54 - i * 10, from = j / 2 + i * 0.2, sweep = 0.52, spin = 0.25, wide = 1.6 - i * 0.35, time = 0.55, dark = i == 1 })
		end
	end
	-- A front of air across the whole floor: the grass lies down as it passes.
	for i = 1, 6 do Wind.flatten(at * CFrame.Angles(0, i / 6 * TAU, 0), 58, 30, 0.5) end
	-- For a second afterwards, what went up comes down.
	for i = 1, Quality.n(9) do
		Tempo.after(0.25 + rnd() * 0.85, function()
			local q, d = rnd() * TAU, 5 + math.sqrt(rnd()) * 24
			local p = foot + V(math.cos(q) * d, 0, math.sin(q) * d)
			Scars.chunk(p + V(0, 26, 0), V((rnd() - 0.5) * 8, -38, (rnd() - 0.5) * 8), 0.6 + rnd() ^ 2 * 1.6)
			Tempo.after(0.3, function() Wind.dust(look, CFrame.new(p + V(0, 0.4, 0)) * UPWARD, 2, 1.8, 10, 70, 0.5, 0.2); if i % 3 == 0 then Sfx.play("land", p, 0.8 + rnd() * 0.3) end end)
		end)
	end
	Wind.leaves(foot + V(0, 9, 0), 26, r * 1.6)
	Tempo.after(0.25, function() Wind.haze(look, foot, r * 1.4, 10) end)
end
return Storm
