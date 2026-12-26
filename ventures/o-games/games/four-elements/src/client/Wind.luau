--!strict
-- Wind cannot be seen, only what it does: thin arcs where the air is cut, a ring where it
-- breaks, dust and stones dragged along, the picture bending, grass laid flat.
local Grand = require(script.Parent.Grand)
local Quality = require(script.Parent.Quality)
local Scars = require(script.Parent.Scars)
local Tempo = require(script.Parent.Tempo)
local Wind = {}
local V, rnd, UPWARD = Vector3.new, math.random, Grand.UPWARD
local WHITE, PALE, SHADE = Color3.new(1, 1, 1), Color3.fromRGB(206, 224, 228), Color3.fromRGB(120, 142, 152)
Wind.WHITE, Wind.PALE, Wind.SHADE = WHITE, PALE, SHADE

local function line(host: Instance, a: Attachment, b: Attachment, c0: Color3, c1: Color3, glow: number): Beam
	local x = Instance.new("Beam")
	x.Attachment0, x.Attachment1 = a, b
	x.Color, x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments = ColorSequence.new(c0, c1), glow, 0, true, 14
	x.Parent = host
	return x
end
-- Part of a circle in the XY plane of `cf`, thick in the middle and sharp at both ends.
-- `sweep` in turns; `spin` turns per second; radius goes r0 to r1.
export type Arc = { r0: number, r1: number, from: number, sweep: number, spin: number, wide: number, time: number, back: number?, color: Color3?, clear: number?, tail: Color3? }
function Wind.arc(cf: CFrame, o: Arc, follow: (() -> CFrame)?)
	local host = Grand.holder(cf)
	local a, m, b = Grand.spot(host), Grand.spot(host), Grand.spot(host)
	local tone = o.color or WHITE
	local one, two = line(host, a, m, o.tail or PALE, tone, 0.35), line(host, m, b, tone, o.tail or PALE, 0.35)
	local half = o.sweep * math.pi
	local function on(q: number, r: number): CFrame
		return CFrame.fromMatrix(V(math.cos(q) * r, math.sin(q) * r, 0), V(-math.sin(q), math.cos(q), 0), Vector3.zAxis)
	end
	Tempo.run(o.time, function(k)
		if follow then host.CFrame = follow() end
		local fast = 1 - (1 - k) ^ 3
		local r = o.r0 + (o.r1 - o.r0) * fast
		local q = (o.from + o.spin * o.time * fast) * math.pi * 2
		-- Opens from its tail, then the tail catches up with the head.
		local open, shut = math.min(1, k * 4), math.max(0, (k - 0.45) / 0.55) ^ 2
		local tail, head = q - half + half * 1.7 * shut, q - half + half * 2 * open
		if head - tail < 0.05 then head = tail + 0.05 end
		local mid = (tail + head) / 2
		local back = (o.back or 0) * fast
		a.CFrame, m.CFrame, b.CFrame = on(tail, r) + V(0, 0, back), on(mid, r) + V(0, 0, back), on(head, r) + V(0, 0, back)
		local bend = 4 / 3 * math.tan((head - tail) / 2 / 4) * r
		one.CurveSize0, one.CurveSize1, two.CurveSize0, two.CurveSize1 = bend, bend, bend, bend
		local w = o.wide * (1 - shut) * math.min(1, k * 6)
		one.Width0, one.Width1, two.Width0, two.Width1 = 0, w, w, 0
		local c = NumberSequence.new((o.clear or 0) + (1 - (o.clear or 0)) * shut * 0.6)
		one.Transparency, two.Transparency = c, c
	end, function() host:Destroy() end)
end
-- A bundle of arcs round the direction of `cf`, each its own size, tilt and speed.
function Wind.cuts(cf: CFrame, n: number, r: number, wide: number, time: number, back: number?)
	for i = 1, Quality.n(n) do
		local tilt = CFrame.Angles((rnd() - 0.5) * 0.7, (rnd() - 0.5) * 0.7, 0)
		local way = if i % 2 == 0 then 1 else -1
		Tempo.after((i - 1) * 0.018, function()
			Wind.arc(cf * tilt * CFrame.new(0, 0, (rnd() - 0.5) * r * 0.5), { r0 = r * (0.35 + rnd() * 0.3), r1 = r * (0.9 + rnd() * 0.7), from = i / n + rnd() * 0.1, sweep = 0.22 + rnd() * 0.2, spin = way * (0.6 + rnd() * 0.8), wide = wide * (0.5 + rnd()), time = time * (0.75 + rnd() * 0.5), back = back or 0, color = if i % 3 == 0 then PALE else WHITE, tail = if i % 3 == 0 then SHADE else PALE })
		end)
	end
end
-- Straight streaks that shoot along `cf` in a tube of radius `r`.
function Wind.streaks(cf: CFrame, n: number, r: number, long: number, speed: number, time: number)
	for _ = 1, Quality.n(n) do
		local q, d = rnd() * math.pi * 2, r * (0.3 + rnd() * 0.7)
		local host = Grand.holder(cf * CFrame.new(math.cos(q) * d, math.sin(q) * d, 0))
		local a, b = Grand.spot(host), Grand.spot(host)
		local x = line(host, a, b, WHITE, PALE, 0.3)
		x.Segments = 1
		local w, far, l = 0.08 + rnd() * 0.2, speed * time * (0.6 + rnd() * 0.6), long * (0.5 + rnd() * 0.8)
		Tempo.run(time * (0.7 + rnd() * 0.5), function(k)
			local f = 1 - (1 - k) ^ 2
			b.Position, a.Position = V(0, 0, -far * f), V(0, 0, -math.max(0, far * f - l * (1 - k * 0.7)))
			x.Width0, x.Width1 = 0, w * (1 - k)
		end, function() host:Destroy() end)
	end
end
-- The hard white star of a clean hit: jagged spikes, all there for two frames, then gone.
function Wind.star(at: Vector3, size: number, hold: number)
	local eye = workspace.CurrentCamera.CFrame
	local host = Grand.holder(CFrame.lookAt(at, eye.Position))
	local n = if Quality.at(2) then 13 else 9
	local rays = {}
	local first = rnd() * 6
	for i = 1, n do
		local q = first + i / n * math.pi * 2 + (rnd() - 0.5) * 0.25
		local long = size * (if i % 3 == 0 then 1 else 0.38 + rnd() * 0.3)
		local a, b = Grand.spot(host), Grand.spot(host)
		local dir = V(math.cos(q), math.sin(q), 0)
		local x = line(host, a, b, WHITE, WHITE, 0.6)
		x.Segments, x.Brightness = 1, 1.6
		table.insert(rays, { x = x, b = b, dir = dir, long = long, w = size * (0.13 + rnd() * 0.08) })
	end
	local seen, t = 0, 0
	Tempo.run(hold, function(_, dt)
		seen += 1
		t += dt
		-- Full for two drawn frames, then thin quickly to needles for the rest of the hold.
		local k = if seen <= 2 then 1 else math.max(0, 1 - t / hold)
		for _, r in rays do
			r.b.Position = r.dir * r.long * (0.55 + 0.45 * k)
			r.x.Width0, r.x.Width1 = r.w * k * (if seen <= 2 then 1 else 0.55), 0
		end
	end, function() host:Destroy() end)
end
-- The air itself squeezed into a lens: whatever is behind it bends. Sharp screens only.
function Wind.bend(cf: CFrame, r0: number, r1: number, far: number, time: number)
	if not Quality.at(2.5) then return end
	local p = Grand.part(Vector3.one, Color3.new(1, 1, 1), Enum.Material.Glass, Enum.PartType.Ball)
	p.Transparency, p.Reflectance, p.CFrame, p.Parent = 0.985, 0, cf, Grand.holder(cf)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType, mesh.Parent = Enum.MeshType.Sphere, p
	Tempo.run(time, function(k)
		local f = 1 - (1 - k) ^ 3
		local r = r0 + (r1 - r0) * f
		p.CFrame = cf * CFrame.new(0, 0, -far * f)
		mesh.Scale = V(r * 2, r * 2, r * 0.7)
	end, function() local h = p.Parent; p:Destroy(); if h then h:Destroy() end end)
end
-- Dust picked up from this floor and pushed along `cf`.
function Wind.dust(cf: CFrame, n: number, size: number, speed: number, spread: number, life: number)
	local c = Scars.ground(cf.Position)
	local light = c:Lerp(Color3.fromRGB(214, 200, 176), 0.62)
	Grand.burst(cf, n, { tex = "smoke", color = { light, c:Lerp(light, 0.5) }, size = { size * 0.4, size, size * 1.5 }, clear = { 0.25, 0.5, 1 }, life = { life * 0.6, life }, speed = { speed * 0.3, speed }, spread = spread, turn = 120, drag = 4, glow = 0 } :: any)
end
-- Dust and torn floor that follow a body thrown along the ground.
function Wind.drag(model: Model, floor: number, time: number, tear: number)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	local last, t = root.Position, 0
	Tempo.run(time, function(k, dt)
		if not root.Parent then return end
		t += dt
		local at = root.Position
		local go = (at - last) * V(1, 0, 1)
		if go.Magnitude < tear then return end
		local dir, foot = go.Unit, V(at.X, floor, at.Z)
		last = at
		local cf = CFrame.lookAt(foot, foot + dir)
		Wind.dust(CFrame.lookAt(foot + V(0, 0.4, 0), foot - dir + V(0, 1.1, 0)), 5, 2.6 * (1.2 - k), 16, 50, 0.8)
		local side = if rnd() < 0.5 then 1 else -1
		Scars.slab((cf * CFrame.new(side * (1.2 + rnd() * 0.5), 0, 0)).Position, (cf * CFrame.Angles(0, -side * 1.1, 0)).LookVector, 1.7 * (1.25 - k * 0.6), 0.55)
		if rnd() < 0.6 then Scars.rubble(foot, -dir, 1, 20, 0.8) end
	end)
end
-- A gust the whole arena feels: grass, cloth and loose particles lean with it.
local calm = workspace.GlobalWind
local gust = 0
function Wind.gust(dir: Vector3, force: number, time: number)
	gust += 1
	local mine = gust
	Tempo.run(time, function(k)
		if gust == mine then workspace.GlobalWind = calm:Lerp(dir * force, (1 - k) ^ 1.5) end
	end, function() if gust == mine then workspace.GlobalWind = calm end end)
end

---------------------------------------------------------------- Gust Palm
-- The palm goes out: a cone of air leaves the hand and takes the ground with it.
function Wind.palm(cf: CFrame, foot: CFrame, dir: Vector3)
	local hand = CFrame.lookAt(cf.Position, cf.Position + dir) * CFrame.new(0, -0.4, -3.4)
	local floor = foot * CFrame.new(0, 0, -3)
	Wind.cuts(hand, 5, 3.4, 0.5, 0.26, 4)
	Wind.streaks(hand * CFrame.new(0, 0, 3), 9, 2.4, 9, 60, 0.26)
	Wind.dust(floor * CFrame.Angles(0.12, 0, 0), 12, 2.6, 58, 34, 0.7)
	-- the back foot digs in
	Scars.slab((foot * CFrame.new(0.4, 0, 2.6)).Position, -dir, 2, 0.6)
	Wind.dust(foot * CFrame.new(0, 0.3, 2.4) * CFrame.Angles(0.5, math.pi, 0), 6, 1.8, 22, 40, 0.6)
end
-- And it lands: everything stops on the star, then the air goes off like a cannon.
function Wind.palmHit(at: Vector3, dir: Vector3, floor: number, victim: Model?, hold: number)
	local cf = CFrame.lookAt(at, at + dir)
	local foot = CFrame.lookAt(V(at.X, floor, at.Z), V(at.X, floor, at.Z) + dir)
	Wind.star(at, 9, hold)
	Wind.arc(cf, { r0 = 2.4, r1 = 2.9, from = rnd(), sweep = 0.8, spin = 1.2, wide = 0.35, time = hold + 0.05 })
	Tempo.after(hold, function()
		Wind.bend(cf, 2, 11, 12, 0.3)
		for i = 0, 2 do -- rings the air breaks through, one behind the other
			Tempo.after(i * 0.035, function()
				local r = 9 - i * 1.8
				local ring = cf * CFrame.new(0, 0, -i * 5)
				local q = rnd()
				Wind.arc(ring, { r0 = 1.5, r1 = r, from = q, sweep = 0.52, spin = 0.5, wide = 0.95 - i * 0.2, time = 0.34, back = -3 })
				Wind.arc(ring, { r0 = 1.5, r1 = r * 1.08, from = q + 0.5, sweep = 0.46, spin = 0.5, wide = 0.7 - i * 0.15, time = 0.38, back = -3, color = PALE, tail = SHADE })
			end)
		end
		Wind.cuts(cf * CFrame.new(0, 0, -5), 7, 4.2, 0.55, 0.36, -8)
		Wind.streaks(cf, 14, 3.4, 16, 120, 0.3)
		Wind.dust(foot * CFrame.new(0, 0.6, 0) * CFrame.Angles(0.16, 0, 0), 20, 4, 84, 30, 1)
		Wind.gust(dir, 70, 1.4)
		Scars.swept(foot, 17, 6)
		Scars.crack(foot, 10, 3, 46)
		for i = 1, 4 do
			local side = if i % 2 == 0 then 1 else -1
			Scars.slab((foot * CFrame.new(side * (1.8 + i * 0.5), 0, -1 - i * 1.6)).Position, (foot * CFrame.Angles(0, -side * 0.9, 0)).LookVector, 2.4 - i * 0.2, 0.7)
		end
		Scars.rubble(foot.Position, dir, 9, 46, 1.3)
		if victim then Wind.drag(victim, floor, 0.75, 2.6) end
	end)
end
return Wind
