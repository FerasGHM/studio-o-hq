--!strict
-- Wind cannot be seen, only what it does: thin arcs where the air is cut, a ring where it
-- breaks, dust and stones dragged along, the picture bending, grass laid flat.
local Anim = require(script.Parent.Anim)
local Grand = require(script.Parent.Grand)
local Palette = require(script.Parent.Palette)
local Quality = require(script.Parent.Quality)
local Scars = require(script.Parent.Scars)
local Sfx = require(script.Parent.Sfx)
local Tempo = require(script.Parent.Tempo)
type Look = Palette.Look
local Wind = {}
local V, rnd, UPWARD = Vector3.new, math.random, Grand.UPWARD

local function line(host: Instance, a: Attachment, b: Attachment, c0: Color3, c1: Color3, glow: number): Beam
	local x = Instance.new("Beam")
	x.Attachment0, x.Attachment1 = a, b
	x.Color, x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments = ColorSequence.new(c0, c1), glow, 0, true, 28
	x.Parent = host
	return x
end
-- Part of a circle in the XY plane of `cf`, thick in the middle and sharp at both ends.
-- `sweep` in turns; `spin` turns per second; radius goes r0 to r1.
export type Arc = { r0: number, r1: number, from: number, sweep: number, spin: number, wide: number, time: number, back: number?, dark: boolean?, clear: number? }
function Wind.arc(k0: Look, cf: CFrame, o: Arc, follow: (() -> CFrame)?)
	local host = Grand.holder(cf)
	local a, m, b = Grand.spot(host), Grand.spot(host), Grand.spot(host)
	local tone, tail0 = if o.dark then k0.soft else k0.edge, if o.dark then k0.shade else k0.soft
	local one, two = line(host, a, m, tail0, tone, 0.2), line(host, m, b, tone, tail0, 0.2)
	-- Turned to the camera by hand: left to itself each half picks its own angle and they do not meet.
	one.FaceCamera, two.FaceCamera = false, false
	local half = o.sweep * math.pi
	local eye, last = Vector3.zero, Vector3.zAxis
	local function on(q: number, r: number): CFrame
		local at, along = V(math.cos(q) * r, math.sin(q) * r, 0), V(-math.sin(q), math.cos(q), 0)
		local up = (eye - at):Cross(along)
		up = if up.Magnitude > 0.05 then up.Unit else last
		if up:Dot(last) < 0 then up = -up end
		last = up
		return CFrame.fromMatrix(at, along, up)
	end
	Tempo.run(o.time, function(k)
		if follow then host.CFrame = follow() end
		eye = host.CFrame:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position)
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
function Wind.cuts(look: Look, cf: CFrame, n: number, r: number, wide: number, time: number, back: number?)
	for i = 1, Quality.n(n) do
		local tilt = CFrame.Angles((rnd() - 0.5) * 0.7, (rnd() - 0.5) * 0.7, 0)
		local way = if i % 2 == 0 then 1 else -1
		Tempo.after((i - 1) * 0.018, function()
			Wind.arc(look, cf * tilt * CFrame.new(0, 0, (rnd() - 0.5) * r * 0.5), { r0 = r * (0.35 + rnd() * 0.3), r1 = r * (0.9 + rnd() * 0.7), from = i / n + rnd() * 0.1, sweep = 0.22 + rnd() * 0.2, spin = way * (0.6 + rnd() * 0.8), wide = wide * (0.5 + rnd()), time = time * (0.75 + rnd() * 0.5), back = back or 0, dark = i % 3 == 0 })
		end)
	end
end
-- Straight streaks that race along `cf` through a tube of radius `r`, `low` keeps the ground
-- side of it. Each is a needle: thin at the tail, thick just behind its head.
function Wind.streaks(look: Look, cf: CFrame, n: number, r: number, long: number, speed: number, time: number, low: number?)
	for i = 1, Quality.n(n) do
		local q, d = rnd() * math.pi * 2, r * (0.35 + rnd() * 0.65)
		local y = math.sin(q) * d
		if low and y < -low then y = -low + rnd() * 0.5 end
		local host = Grand.holder(cf * CFrame.new(math.cos(q) * d, y, rnd() * 4))
		local a, m, b = Grand.spot(host), Grand.spot(host), Grand.spot(host)
		local one, two = line(host, a, m, look.soft, look.edge, 0.3), line(host, m, b, look.edge, look.edge, 0.3)
		one.Segments, two.Segments = 1, 1
		local w, l, wait = 0.1 + rnd() ^ 2 * 0.42, long * (0.5 + rnd() * 0.8), rnd() * 0.08
		local life = time * (0.75 + rnd() * 0.5)
		one.Enabled, two.Enabled = false, false
		Tempo.after(wait, function()
			one.Enabled, two.Enabled = true, true
			Tempo.run(life, function(k)
				local head = speed * life * k
				local tail = math.max(0, head - l * (1 - k * 0.6))
				a.Position, m.Position, b.Position = V(0, 0, -tail), V(0, 0, -(tail + (head - tail) * 0.8)), V(0, 0, -head)
				local x = w * math.min(1, (1 - k) * 2.5)
				one.Width0, one.Width1, two.Width0, two.Width1 = 0, x, x, 0
			end, function() host:Destroy() end)
		end)
	end
end
-- The hard white star of a clean hit: jagged spikes, all there for two frames, then gone.
function Wind.star(look: Look, at: Vector3, size: number, hold: number)
	local eye = workspace.CurrentCamera.CFrame
	-- Behind the bodies as the lens sees them, so the pose of the blow stands against it.
	at += (at - eye.Position).Unit * 2.6
	local host = Grand.holder(CFrame.lookAt(at, eye.Position))
	local n = if Quality.at(2) then 13 else 9
	local rays = {}
	local first = rnd() * 6
	for i = 1, n do
		local q = first + i / n * math.pi * 2 + (rnd() - 0.5) * 0.25
		local long = size * (if i % 3 == 0 then 1 else 0.38 + rnd() * 0.3)
		local a, b = Grand.spot(host), Grand.spot(host)
		local dir = V(math.cos(q), math.sin(q), 0)
		local x = line(host, a, b, look.spark, look.spark, 0.6)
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
-- Dust picked up from this floor and pushed along `cf`.
function Wind.dust(look: Look, cf: CFrame, n: number, size: number, speed: number, spread: number, life: number, solid: number?)
	local c = Scars.ground(cf.Position)
	local light = c:Lerp(Color3.fromRGB(226, 208, 178), 0.72)
	Grand.burst(cf, n, { tex = "smoke", color = { light, c:Lerp(light, 0.6) }, size = { size * 0.4, size, size * 1.5 }, clear = { solid or 0.25, 0.5, 1 }, life = { life * 0.6, life }, speed = { speed * 0.3, speed }, spread = spread, turn = 120, drag = 4, glow = 0 })
end
-- Blades of grass and leaves that take their time coming down.
function Wind.leaves(at: Vector3, n: number, wide: number)
	local c = Scars.ground(at)
	for i = 1, Quality.n(math.ceil(n / 4)) do
		local p = at + V((rnd() - 0.5) * wide, (rnd() - 0.5) * 3, (rnd() - 0.5) * wide)
		Grand.burst(CFrame.new(p), 3, { tex = "dot", color = { c:Lerp(Color3.fromRGB(180, 200, 90), 0.4), c }, size = { 0.26, 0.24, 0.2 }, clear = { 0, 0, 0.8 }, life = { 1.4, 2.4 }, speed = { 2, 7 }, spread = 180, turn = 260, drag = 1.5, fall = V(0, -5, 0), squash = 0.8, glow = 0 })
	end
end
-- Dust that hangs where the wind went by, and settles.
function Wind.haze(look: Look, foot: Vector3, wide: number, n: number)
	for i = 1, Quality.n(n) do
		Wind.dust(look, CFrame.new(foot + V((rnd() - 0.5) * wide * 2, 0.6, (rnd() - 0.5) * wide * 2)) * UPWARD, 1, 4.5, 3, 80, 2, 0.6)
	end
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
-- A pressure front that runs `far` along the floor and lays everything flat behind it.
function Wind.lane(look: Look, foot: CFrame, far: number, wide: number, time: number)
	local steps = Quality.n(9)
	for i = 0, steps - 1 do
		local k = i / math.max(1, steps - 1)
		Tempo.after(time * k, function()
			local at = foot * CFrame.new(0, 0.5, -far * k)
			local w = wide * (0.7 + k * 0.6)
			-- Thrown forward and out to both sides, like a bow wave.
			for _, s in { -1, 1 } do Wind.dust(look, at * CFrame.new(s * w * 0.3, 0, 0) * CFrame.Angles(0.1, -s * 0.5, 0), 3, 2.4 + k, 46, 14, 0.75, 0.1) end
		end)
	end
	-- One ring held up by its own speed, flying the length of the lane.
	for i = 0, 2 do
		Tempo.after(i * 0.05, function()
			local host = foot * CFrame.new(0, 2.6, 0)
			local t0 = time * 1.15
			local gone = 0
			Tempo.run(t0, function(k) gone = k end)
			for j = 0, 1 do
				Wind.arc(look, host, { r0 = 1.6, r1 = 3.4 - i * 0.7, from = j / 2 + i * 0.17, sweep = 0.4, spin = 1.6, wide = 0.42 - i * 0.1, time = t0, dark = j == 1 }, function() return host * CFrame.new(0, 0, -far * 0.9 * gone) end)
			end
		end)
	end
end
-- Fires standing in the lane are laid flat by it, nearest first, then stand up again.
function Wind.flatten(foot: CFrame, far: number, wide: number, time: number)
	local dir = foot.LookVector
	for _, a in workspace.Terrain:GetChildren() do
		if not a:IsA("Attachment") then continue end
		local p = foot:PointToObjectSpace(a.WorldPosition)
		if p.Z > 2 or -p.Z > far or math.abs(p.X) > wide * (0.7 + 0.5 * -p.Z / far) then continue end
		for _, e in a:GetChildren() do
			if not e:IsA("ParticleEmitter") then continue end
			local was = (e:GetAttribute("Up") or e.Acceleration) :: Vector3
			e:SetAttribute("Up", was)
			local turn = ((e:GetAttribute("Bent") or 0) :: number) + 1
			e:SetAttribute("Bent", turn)
			Tempo.after(math.max(0, -p.Z) / far * time * 0.5, function()
				Tempo.run(time * 1.6, function(k)
					if e.Parent and e:GetAttribute("Bent") == turn then e.Acceleration = was:Lerp(dir * 95 - V(0, 9, 0), 1 - math.max(0, k - 0.6) / 0.4) end
				end, function() if e.Parent and e:GetAttribute("Bent") == turn then e.Acceleration = was end end)
			end)
		end
	end
end
-- What a thrown body does to the ground it passes: a trail while it flies, a hole where it
-- bounces, a groove where it slides. Follows the body as it is drawn.
function Wind.tumble(look: Look, model: Model, floor: number, dir: Vector3, act: string, bounce: number, slide: number, stop: number)
	local hit, groove, last = false, nil :: ((Vector3) -> ())?, 0
	Tempo.run(stop + 0.3, function(_, dt)
		local name, t = Anim.acting(model)
		if name ~= act then return end
		local at = Anim.where(model)
		local foot = V(at.X, floor, at.Z)
		last -= dt
		if t < bounce and last <= 0 then
			last = 0.035
			Wind.dust(look, CFrame.lookAt(at, at - dir), 2, 1.7, 9, 40, 0.7, 0.15)
		elseif t >= bounce and not hit then
			hit = true
			Scars.crack(CFrame.lookAt(foot, foot + dir), 4.5, 4, 330)
			for i = 1, 3 do
				local a = CFrame.lookAt(foot, foot + dir) * CFrame.Angles(0, i * 2.1 + rnd() * 0.5, 0)
				Scars.slab((a * CFrame.new(0, 0, -2.1)).Position, a.LookVector, 2.5, 0.6)
			end
			Wind.dust(look, CFrame.new(foot + V(0, 0.3, 0)) * UPWARD, 12, 3, 26, 75, 0.9, 0.1)
			Scars.rubble(foot, dir, 2, 26, 1.5)
			Sfx.play("thump", at, 0.9)
		elseif t >= slide and t < stop then
			groove = groove or Scars.groove(foot, 1.7)
			if groove then groove(foot) end
			if last <= 0 then
				last = 0.04
				for _, s in { -1, 1 } do Wind.dust(look, CFrame.lookAt(foot + V(0, 0.4, 0), foot + dir + V(0, 0.5, 0)) * CFrame.Angles(0, s * 0.9, 0), 2, 1.8, 16, 20, 0.7, 0.15) end
			end
		end
	end)
end

---------------------------------------------------------------- Gust Palm
-- The breath in: air and dust are pulled to the hand that will strike.
function Wind.palmIn(look: Look, root: BasePart, dir: Vector3, time: number)
	Sfx.play(look.sound.inhale, root.Position)
	local foot = root.Position - V(0, 2.9, 0)
	for i = 0, 1 do
		Tempo.after(i * time * 0.3, function()
			Wind.arc(look, CFrame.new(foot + V(0, 0.5 + i * 1.4, 0)) * UPWARD, { r0 = 6 - i, r1 = 1.5, from = i / 2, sweep = 0.45, spin = 2.6, wide = 0.4, time = time * 0.8 })
		end)
	end
	Wind.dust(look, CFrame.lookAt(foot + dir * 5 + V(0, 0.4, 0), foot + V(0, 0.8, 0)), 5, 1.6, 26, 30, 0.4)
end
-- The palm goes out.
function Wind.palm(look: Look, cf: CFrame, foot: CFrame, dir: Vector3)
	-- Air runs forward past the shoulders and off the back leg.
	Wind.streaks(look, cf * CFrame.new(0, 0, 5), 7, 2.6, 7, 60, 0.26)
	Scars.slab((foot * CFrame.new(0.4, 0, 2.8)).Position, -dir, 2.4, 0.6) -- the back foot digs in
	Wind.dust(look, foot * CFrame.new(0, 0.3, 2.4) * CFrame.Angles(0.4, math.pi, 0), 5, 1.8, 22, 40, 0.6)
end
-- And it lands: everything stops on the star, then the air goes off like a cannon.
function Wind.palmHit(look: Look, at: Vector3, dir: Vector3, floor: number, victim: Model?, hold: number)
	local cf = CFrame.lookAt(at, at + dir)
	local foot = CFrame.lookAt(V(at.X, floor, at.Z), V(at.X, floor, at.Z) + dir)
	Sfx.play(look.sound.crack, at)
	Wind.star(look, at, 8, hold)
	Tempo.after(hold, function()
		local far, time = 36, 0.34
		-- the pressure ring at the palm
		for j = 0, 1 do
			Wind.arc(look, cf, { r0 = 0.8, r1 = 5, from = j / 2, sweep = 0.54, spin = 0.3, wide = 0.85, time = 0.2, back = -2 })
			Wind.arc(look, cf * CFrame.new(0, 0, -1.5), { r0 = 0.6, r1 = 3.4, from = j / 2 + 0.25, sweep = 0.5, spin = -0.4, wide = 0.6, time = 0.26, back = -5, dark = true })
		end
		Wind.lane(look, foot, far, 7, time)
		Wind.streaks(look, cf, 26, 4.4, 15, far / time, time, 2.4)
		Wind.dust(look, foot * CFrame.new(0, 0.6, 0) * CFrame.Angles(0.1, 0, 0), 14, 3.6, 90, 18, 0.9)
		-- It keeps coming for a while, thinning from the palm outwards.
		for i = 1, 4 do
			Tempo.after(i * 0.085, function()
				Wind.streaks(look, cf * CFrame.new(0, 0, -6 * i), 13 - i * 2, 4.4, 14, far / time, time * 0.9, 2.4)
				Wind.dust(look, foot * CFrame.new((rnd() - 0.5) * 3, 0.6, -7 * i) * CFrame.Angles(0.08, 0, 0), 5, 3.4, 70, 16, 0.9, 0.15)
			end)
		end
		Wind.flatten(foot, far, 8, 0.45)
		Tempo.after(0.5, function()
			for i = 1, 3 do Wind.haze(look, (foot * CFrame.new(0, 0, -9 * i)).Position, 4, 3); Wind.leaves((foot * CFrame.new(0, 5, -8 * i)).Position, 8, 9) end
		end)
		Wind.gust(dir, 90, 1.6)
		Scars.swept(foot, far, 8)
		Scars.crack(foot * CFrame.new(0, 0, -1), 9, 2, 26)
		for i = 1, 4 do
			local side = if i % 2 == 0 then 1 else -1
			Scars.slab((foot * CFrame.new(side * (2.4 + i * 0.35), 0, -2 - i * 2.4)).Position, (foot * CFrame.Angles(0, -side * 1.1, 0)).LookVector, 3 - i * 0.2, 0.6)
		end
		-- Loose stones fly well past where the body lands.
		for i = 1, Quality.n(6) do Scars.chunk((foot * CFrame.new((rnd() - 0.5) * 5, 0.6, -2 - rnd() * 3)).Position, dir * (50 + rnd() * 45) + V((rnd() - 0.5) * 16, 14 + rnd() * 20, (rnd() - 0.5) * 16), 0.7 + rnd() * 1.1) end
		local s = Sfx.play(look.sound.rush, at)
		if s then Tempo.run(0.7, function(k) if s.Parent then s.WorldPosition = at + dir * far * 1.3 * k end end) end
		if victim then Wind.tumble(look, victim, floor, dir, "GustFold", 0.56, 0.76, 1.1) end
	end)
end
-- Stopped by a guard: the wind splits and goes by on both sides.
function Wind.palmStopped(look: Look, at: Vector3, dir: Vector3, floor: number)
	local cf = CFrame.lookAt(at, at + dir)
	Sfx.play(look.sound.crack, at, 1.25)
	for j = 0, 1 do Wind.arc(look, cf, { r0 = 0.6, r1 = 3.4, from = j / 2 + 0.25, sweep = 0.4, spin = 0.2, wide = 0.7, time = 0.24, back = -2.5 }) end
	for _, s in { -1, 1 } do
		local side = cf * CFrame.new(s * 1.6, 0, -0.5) * CFrame.Angles(0, -s * 0.62, 0)
		Wind.streaks(look, side, 8, 1.7, 7, 70, 0.24, 2.2)
		Wind.dust(look, CFrame.new(side.X, floor + 0.5, side.Z) * side.Rotation, 5, 2.4, 44, 18, 0.7, 0.15)
	end
	Wind.gust(dir, 40, 0.7)
end
return Wind
