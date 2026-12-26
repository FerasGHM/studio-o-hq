--!strict
-- Fire's shape language, shared by its skills (Fire.luau) and its films (scenes/Fire.luau).
-- Only the Fire stream edits this file.
local Fx = script.Parent.Parent
local Anim = require(Fx.Anim)
local Grand = require(Fx.Grand)
local Palette = require(Fx.Palette)
local Quality = require(Fx.Quality)
local Scars = require(Fx.Scars)
local Sfx = require(Fx.Sfx)
local Tempo = require(Fx.Tempo)
local Wind = require(Fx.Wind)
type Look = Palette.Look
local V, rnd, UPWARD = Vector3.new, math.random, Grand.UPWARD
local FLAT = V(1, 0, 1)
local Fire = {}

local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function facing(at: Vector3, dir: Vector3): CFrame return CFrame.lookAt(at, at + dir) end
local function level(at: Vector3, floor: number): Vector3 return V(at.X, floor, at.Z) end
local function limb(m: Model, name: string): Vector3
	local p = m:FindFirstChild(name) :: BasePart?
	return if p then p.Position else Anim.where(m)
end

-- One tongue of flame along the look of `cf`: broad at the root, waving, with a long point that
-- curls up. It shoots out, lets go of its root and burns off from the back. `curl`: how far the
-- tip rises. Drawn a little behind the bodies as the lens sees them, so they stay readable.
function Fire.tongue(look: Look, cf: CFrame, long: number, wide: number, time: number, curl: number?, wait: number?)
	local eye = workspace.CurrentCamera.CFrame.Position
	local shy = cf.Position - eye
	if shy.Magnitude > 4 then cf += shy.Unit * 1.4 end
	local up = cf:VectorToObjectSpace(Vector3.yAxis) * (curl or long * 0.22)
	-- outer flame and white-hot heart: { width, colour at the root, colour at the tip, reach, pieces }.
	-- Four beams in all, two on slower devices: a whole move has to stay within 120, or 60 there.
	local PIECES = if Quality.at(3) then 3 else 2
	local layers = { { 1, look.ink[3], look.ink[4], 1, PIECES }, { 0.5, look.ink[1], look.ink[2], 0.6, 1 } }
	if not Quality.at(3) then table.remove(layers, 2) end
	Tempo.after(wait or 0, function()
		local host = Grand.holder(cf)
		local sets = {}
		for n, l in layers do
			local set = { spots = {}, beams = {}, wide = wide * l[1], reach = l[4], pieces = l[5] }
			for i = 1, l[5] + 1 do set.spots[i] = Grand.spot(host) end
			for i = 1, l[5] do
				local x = Instance.new("Beam")
				x.Attachment0, x.Attachment1 = set.spots[i], set.spots[i + 1]
				x.Color = ColorSequence.new(l[2]:Lerp(l[3], (i - 1) / l[5]), l[2]:Lerp(l[3], i / l[5]))
				x.Transparency = NumberSequence.new(if n == 1 then 0.06 else 0)
				x.LightEmission, x.LightInfluence, x.FaceCamera, x.Segments, x.ZOffset = 0.35, 0, true, 6, n * 0.12
				x.Parent = host
				set.beams[i] = x
			end
			table.insert(sets, set)
		end
		local way, side = rnd() * 6.3, if rnd() < 0.5 then -1 else 1
		local sway = math.min(wide * 0.55, long * 0.13)
		local function place(q: number, k: number): Vector3 -- along the tongue, 0 to 1; the wave runs out to the tip
			local w = math.sin(q * 5.2 - k * 5 + way) * sway * q
			return V(w * side, w * 0.6, -long * q) + up * q * q
		end
		-- how broad it is there: swells just after the root, then a long thin point
		local function fat(q: number): number return math.min(1, 0.5 + q * 2.6) * (1 - q) ^ 0.8 * 1.25 end
		Tempo.run(time, function(k)
			local head = out(math.min(1, k * 2.6)) * (1 + 0.14 * k)
			local tail = math.max(0, (k - 0.2) / 0.8) ^ 1.4
			local w = math.min(1, k * 9) * (1 - math.max(0, (k - 0.4) / 0.6) ^ 2 * 0.75)
			for _, s in sets do
				local tip = head * s.reach
				local root = math.min(tip - 0.03, tail * 1.1 * s.reach)
				local was: Vector3? = nil
				for i, spot in s.spots do
					local u = (i - 1) / s.pieces
					local q = root + (tip - root) * u
					local p = place(q, k)
					local t = place(q + 0.03, k) - place(q - 0.03, k)
					spot.CFrame = CFrame.lookAt(p, p + t) * CFrame.Angles(0, math.pi / 2, 0)
					if was then
						local x, c = s.beams[i - 1], (p - was).Magnitude / 3
						x.CurveSize0, x.CurveSize1 = c, c
						x.Width0, x.Width1 = s.wide * w * fat(u - 1 / s.pieces), s.wide * w * (if i > s.pieces then 0 else fat(u))
					end
					was = p
				end
			end
		end, function() host:Destroy() end)
	end)
end
-- Many tongues inside a cone round the look of `cf`. None comes between the lens and what is in the
-- middle of the cone: those are thrown out on the far side instead.
function Fire.fan(look: Look, cf: CFrame, n: number, spread: number, long: number, wide: number, time: number, curl: number?)
	local count = Quality.n(n)
	local eye = cf:PointToObjectSpace(workspace.CurrentCamera.CFrame.Position).Unit
	for i = 1, count do
		local q, r = i * 2.4 + rnd(), math.sqrt((i - 0.4) / count) * math.rad(spread)
		-- where it leans, in the plane of the blow: right by -cos, up by sin
		if -math.cos(q) * eye.X + math.sin(q) * eye.Y > 0.1 then q += math.pi end
		Fire.tongue(look, cf * CFrame.Angles(math.sin(q) * r, math.cos(q) * r, 0) * CFrame.new(0, 0, -rnd() * long * 0.12), long * (0.65 + rnd() * 0.6), wide * (0.7 + rnd() * 0.6), time * (0.75 + rnd() * 0.5), curl, rnd() * 0.05)
	end
end
-- Tongues in a ring, leaning outward, on the far side of it as the lens sees it.
function Fire.crown(look: Look, at: Vector3, r: number, n: number, high: number, wide: number, time: number, lean: number?)
	local count = Quality.n(n)
	local eye = ((workspace.CurrentCamera.CFrame.Position - at) * FLAT).Unit
	for i = 1, count do
		local q = (i + rnd() * 0.5) / count * math.pi * 2
		local d = V(math.cos(q), 0, math.sin(q))
		if d:Dot(eye) > 0.1 then d = (d - eye * 2 * d:Dot(eye)).Unit end
		Fire.tongue(look, facing(at + d * r, (d * (lean or 0.7) + Vector3.yAxis).Unit), high * (0.65 + rnd() * 0.6), wide * (0.7 + rnd() * 0.6), time * (0.8 + rnd() * 0.4), 0.01, rnd() * 0.05)
	end
end
-- Ground burnt black, soft at its edge, with embers that go out in it. A few at a time.
local burnt: { { host: Part, gone: boolean } } = {}
function Fire.scorch(look: Look, at: Vector3, r: number, long: number?, dir: Vector3?)
	local _, _, y = Scars.ground(at)
	local go = if dir then dir else CFrame.Angles(0, rnd() * 6, 0).LookVector
	local half = (long or r * 2) / 2
	local host = Grand.holder(facing(V(at.X, y + 0.05, at.Z), go))
	local one = { host = host, gone = false }
	local strips = {}
	for i = 1, 2 do
		local a = Grand.spot(host, CFrame.fromMatrix(V((rnd() - 0.5) * r * 0.4, 0.015 * i, half), -Vector3.zAxis, Vector3.xAxis))
		local b = Grand.spot(host, CFrame.fromMatrix(V((rnd() - 0.5) * r * 0.4, 0.015 * i, -half), -Vector3.zAxis, Vector3.xAxis))
		local x = Instance.new("Beam")
		x.Attachment0, x.Attachment1, x.Width0, x.Width1, x.Segments = a, b, r * 2, r * 2, 1
		x.Texture, x.TextureMode, x.TextureLength, x.TextureSpeed = Grand.TEX.glow, Enum.TextureMode.Stretch, 1, 0
		x.Color, x.LightEmission, x.LightInfluence = ColorSequence.new(look.ink[5]:Lerp(Color3.new(), 0.45)), 0, 1
		x.Transparency = NumberSequence.new(0.1)
		x.Parent = host
		strips[i] = x
	end
	local embers = Grand.emitter(host, { tex = "dot", color = { look.ink[2], look.ink[3], look.ink[4] }, size = { 0.16, 0.12, 0 }, clear = { 0, 0, 1 }, life = { 0.7, 1.5 }, speed = { 1, 4 }, spread = 40, rate = Quality.n(6), fall = V(0, 3, 0), turn = 90, glow = 0.8 })
	embers.EmissionDirection = Enum.NormalId.Top
	host.Size = V(r, 0.05, half * 1.4)
	table.insert(burnt, one)
	local function heal()
		if one.gone then return end
		one.gone = true
		local i = table.find(burnt, one)
		if i then table.remove(burnt, i) end
		embers.Enabled = false
		Tempo.run(1.2, function(k) for _, x in strips do x.Transparency = NumberSequence.new(0.1 + 0.9 * k) end end, function() host:Destroy() end)
	end
	if #burnt > 9 then local first = burnt[1]; first.gone = true; table.remove(burnt, 1); first.host:Destroy() end
	Tempo.after(3.4, function() embers.Enabled = false end)
	Tempo.after(7.4, heal)
end
-- Flame streaming off a part of the body for `time` seconds, against the way it moves.
function Fire.stream(look: Look, m: Model, name: string, time: number, size: number, back: Vector3)
	local owed, long = 0, 0
	Tempo.run(time, function(_, dt)
		if not m.Parent then return end
		owed += dt; long += dt
		if owed > 0.04 then
			owed = 0
			local at = limb(m, name)
			Grand.body(facing(at, back), "Fire", 2, size, 16, 24, 0.34, 9)
		end
		if long > 0.09 then
			long = 0
			Fire.tongue(look, facing(limb(m, name), back), size * 3.4, size * 0.9, 0.3, size * 0.8)
		end
	end)
end
-- Everything a clean hit shares: the star for as long as it is held, then fire that comes out a
-- good way behind the body and is gone before the body gets there. At the bodies themselves there is
-- only the star, a ring and sparks: they are what one has to see.
local BEYOND = 2.6
function Fire.through(look: Look, at: Vector3, dir: Vector3, hold: number, big: number, n: number)
	Wind.star(look, at, 4.2 * big, hold)
	Sfx.play(look.sound.crack, at, 1.2 - 0.15 * big)
	local cf = facing(at + dir * BEYOND, dir)
	Tempo.after(hold * 0.6, function()
		Fire.fan(look, cf, n, 30, 5.2 * big, 1.6 * big, 0.26, big * 0.8)
		if big > 1.2 then Grand.body(cf, "Fire", 4 + 2 * big, 1.1 * big, 44, 20, 0.3) end
		Grand.sparks(cf, "Fire", 10 * big, 80, 26, 40, 0.5)
		Wind.arc(look, facing(at, dir), { r0 = 0.6 * big, r1 = 2.7 * big, from = rnd(), sweep = 0.86, spin = 0.5, wide = 0.36 * big, time = 0.22, back = -1.5 * big })
	end)
end
-- How far ahead the first body stands, plus a clear step behind it; without one, just past the hands.
function Fire.past(cf: CFrame, me: Model, reach: number): number
	local best = nil
	for _, m in Anim.bodies() do
		local to = cf:PointToObjectSpace(Anim.where(m))
		if m ~= me and to.Z < 0 and to.Z > -reach and math.abs(to.X) < 5 and (not best or -to.Z < best) then best = -to.Z end
	end
	return if best then best + BEYOND else 2.6
end
-- Both slide apart when a guard holds.
function Fire.apart(by: Model, foe: Model, dir: Vector3, floor: number, look: Look, b: number, f: number)
	Tempo.after(0.08, function()
		Tempo.run(0.6, function(k)
			local far = if k < 0.4 then out(k / 0.4) else 1 - ((k - 0.4) / 0.6) ^ 2 * (3 - 2 * (k - 0.4) / 0.6)
			Anim.offset(by, dir * -b * far); Anim.offset(foe, dir * f * far)
		end, function() Anim.offset(by, Vector3.zero); Anim.offset(foe, Vector3.zero) end)
		for _, m in { by, foe } do Wind.dust(look, CFrame.new(level(m:GetPivot().Position, floor + 0.3)) * UPWARD, 4, 1.6, 12, 85, 0.5) end
	end)
end
-- A tall column of tongues round `at`, each ring of them later and higher.
function Fire.column(look: Look, at: Vector3, r: number, high: number, time: number)
	for i = 0, 2 do
		Tempo.after(i * 0.05, function()
			Fire.crown(look, at + V(0, i * high * 0.26, 0), r * (1 - i * 0.2), 4 - i, high * (0.66 - i * 0.08), 2.2, time, 0.2)
			Wind.arc(look, CFrame.new(at + V(0, 0.6 + i * high * 0.3, 0)) * UPWARD, { r0 = r * 0.8, r1 = r * 1.9, from = i * 0.37, sweep = 0.5, spin = 1.7, wide = 0.9 - i * 0.15, time = 0.34, back = -4, dark = i == 1 })
		end)
	end
end
Fire.facing, Fire.level, Fire.limb = facing, level, limb
-- The great serpent and the great bird, with half their ribbons. Grand draws every piece of them
-- with four: a flame and three soft layers. Fire keeps the flame and one denser layer, because its
-- films show them together with many tongues.
local function light(make: () -> ()): { Instance }
	local folder = workspace:FindFirstChild("Grand") :: Instance
	local old = {}
	for _, x in folder:GetChildren() do old[x] = true end
	make()
	local new = {}
	for _, host in folder:GetChildren() do
		if old[host] then continue end
		table.insert(new, host)
		local seen: { [Instance]: { [Instance]: number } } = {}
		for _, x in host:GetChildren() do
			if not x:IsA("Beam") then continue end
			local a, b = x.Attachment0 :: Attachment, x.Attachment1 :: Attachment
			local of = seen[a] or {}
			seen[a] = of
			local n = (of[b] or 0) + 1
			of[b] = n
			if n == 2 or n == 4 then x:Destroy() elseif n == 3 then
				local keys = {}
				for i, key in x.Transparency.Keypoints do keys[i] = NumberSequenceKeypoint.new(key.Time, key.Value * (if key.Value < 0.9 then 0.45 else 1)) end
				x.Transparency = NumberSequence.new(keys)
			end
		end
	end
	return new
end
function Fire.serpent(path: (number) -> Vector3, time: number, scale: number) light(function() Grand.serpent("Fire", path, time, scale) end) end
-- `gone`: from the moment it says yes, the bird is no longer shown.
function Fire.bird(path: (number) -> Vector3, time: number, scale: number, gone: (() -> boolean)?)
	local made = light(function() Grand.bird("Fire", path, time, scale) end)
	if gone then Tempo.run(time, function()
		if not gone() then return end
		for _, host in made do
			for _, x in host:GetDescendants() do
				if x:IsA("BasePart") then x.Transparency = 1 elseif x:IsA("Beam") or x:IsA("ParticleEmitter") or x:IsA("Light") then x.Enabled = false end
			end
		end
		table.clear(made)
	end) end
end

return Fire
