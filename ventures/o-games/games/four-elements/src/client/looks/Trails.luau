--!strict
-- What a player leaves behind: in the lobby while walking, in a fight only on a dash, so that nobody is
-- harder to read. Each trail is a few emitters at the back, a ribbon, prints on the floor, or a companion.
--   local t = Trails.put(model, id); t.step(moving, dt); t.stop()
local Client = script.Parent.Parent
local Grand = require(Client.fx.Grand)
local Forms = require(Client.fx.Forms)
local Quality = require(Client.fx.Quality)
local Tempo = require(Client.fx.Tempo)
local Props = require(script.Parent.Props)
local Trails = {}
export type On = { step: (boolean, number) -> (), stop: () -> () }
type Ribbon = { a: Vector3, b: Vector3, color: { Color3 }, life: number, clear: number, glow: number, thin: number?, tex: string? }
type Trail = {
	spray: { Grand.Spray }?, -- from the small of the back; life, speed and rate as in fx/Grand
	low: { Grand.Spray }?, -- the same, at the heels
	ribbon: { Ribbon }?, -- from { x, y, z } to { x, y, z } behind the body
	every: number?, print: ((CFrame, number) -> ())?, -- each so many studs, on the floor: where, and which step (1, 2, 3 ...)
	friend: ((Model) -> Props.Prop)?, -- something that follows along
}
local V, C, CF, A, M = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles, Enum.Material
local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder
local PI, UPWARD, rnd = math.pi, Grand.UPWARD, math.random
local WHITE = C(255, 255, 255)

-- A flat print on the floor: glows or lies there, then fades.
local function print(cf: CFrame, bits: { { any } }, color: Color3, material: Enum.Material, stay: number, clear: number?)
	for _, b in bits do
		local p = Grand.part(b[1], color, material, b[3])
		p.CFrame, p.Transparency, p.Parent = cf * b[2], clear or 0, Props.folder
		Tempo.run(stay, function(k) p.Transparency = (clear or 0) + (1 - (clear or 0)) * math.max(0, (k - 0.5) * 2) end, function() p:Destroy() end)
	end
end
local function disc(r: number, x: number, z: number): { any } return { V(0.07, r * 2, r * 2), CF(x, 0.05, z) * A(0, 0, PI / 2), TUBE } end
local PAW = { disc(0.42, 0, 0.12), disc(0.17, -0.42, -0.42), disc(0.18, 0, -0.6), disc(0.17, 0.42, -0.42) }
local HOOF = { { V(0.3, 0.07, 0.8), CF(-0.24, 0.05, 0) * A(0, 0.16, 0) }, { V(0.3, 0.07, 0.8), CF(0.24, 0.05, 0) * A(0, -0.16, 0) } }
local function side(n: number): number return if n % 2 == 0 then 0.55 else -0.55 end
-- Feathers, petals and flakes: small bent slips that sway on the way down.
local function slips(color: { Color3 }, size: number, squash: number, rate: number, glow: number?): Grand.Spray
	return { tex = "dot", color = color, size = { size, size, size * 0.7 }, clear = { 0, 0.05, 1 }, life = { 1.1, 2 }, speed = { 1, 4 }, spread = 60, rate = rate, drag = 1.6, fall = V(0, -3.2, 0), turn = 220, squash = squash, glow = glow or 0 }
end
local function sparks(color: { Color3 }, size: number, rate: number, rise: number): Grand.Spray
	return { tex = "dot", color = color, size = { size, size * 0.7, 0 }, life = { 0.5, 1.1 }, speed = { 1, 5 }, spread = 70, rate = rate, drag = 1, fall = V(0, rise, 0) }
end
local function stars(color: { Color3 }, size: number, rate: number): Grand.Spray
	return { tex = "star", color = color, size = { 0, size, 0 }, clear = { 0, 0.1, 1 }, life = { 0.5, 1 }, speed = { 0.4, 2 }, spread = 180, rate = rate, turn = 90, fall = V(0, 0.6, 0) }
end
-- Koi that swim after the player through the air, tails beating.
local function koi(body: Color3, spot: Color3, n: number): (Model) -> Props.Prop
	return function(model)
		local fish = {}
		for i = 1, n do
			local o, tail = Props.thing(), Props.thing()
			o.add(V(0.62, 0.72, 1.7), CF(), body, M.Neon, BALL, 0.12)
			o.add(V(0.5, 0.5, 0.8), CF(0, 0.1, -0.62), spot, M.SmoothPlastic, BALL)
			o.add(V(1.5, 0.08, 0.5), CF(0, -0.05, -0.2) * A(0, 0, 0), body, M.Neon, nil, 0.35)
			tail.add(V(0.08, 0.95, 0.9), CF(0, 0, 0.45), body, M.Neon, nil, 0.3)
			Grand.emitter(o.parts[1], { tex = "dot", color = { WHITE, body }, size = { 0.16, 0 }, life = { 0.4, 0.8 }, rate = 9 * Quality.level / 3, speed = { 0, 1 }, spread = 180, fall = V(0, -4, 0) })
			fish[i] = { o = o, tail = tail, at = nil :: Vector3?, dir = Vector3.zAxis, s = if i % 2 == 0 then 1 else -1 }
		end
		return {
			step = function(t, _, k)
				local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
				if not root then return end
				for i, f in fish do
					local q = t * 1.7 + i * 2.2
					local want = (root.CFrame * CF(f.s * (1.9 + math.sin(q) * 0.7), 0.6 + math.sin(q * 1.3 + i) * 0.8, 1.8 + i * 0.9 + math.cos(q) * 1.1)).Position
					local was = f.at or want
					local now = was:Lerp(want, 0.14)
					local go = now - was
					if go.Magnitude > 0.004 then f.dir = f.dir:Lerp(go.Unit, 0.25) end
					f.at = now
					local cf = CFrame.lookAt(now, now + f.dir) * A(0, math.sin(t * 9 + i) * 0.16, 0)
					f.o.set(cf, k)
					f.tail.set(cf * CF(0, 0, 0.75 * k) * A(0, math.sin(t * 9 + i - 1) * 0.7, 0), k)
				end
			end,
			stop = function() for _, f in fish do f.o.stop(); f.tail.stop() end end,
		}
	end
end

local ALL: { [string]: Trail } = {
	---------------------------------------------------------------- For sale
	Embers = {
		spray = { sparks({ C(255, 240, 190), C(255, 150, 50), C(190, 40, 16) }, 0.26, 26, 6) },
		low = { { tex = "flame", color = { C(255, 206, 110), C(255, 120, 40), C(170, 36, 14) }, size = { 0.5, 1.2, 0.2 }, clear = { 0.15, 0.4, 1 }, life = { 0.25, 0.5 }, speed = { 1, 4 }, spread = 40, rate = 26, fall = V(0, 9, 0), turn = 160, bright = 1.8 } },
	},
	Droplets = {
		spray = { { tex = "glow", color = { C(226, 248, 255), C(90, 180, 255) }, size = { 0.42, 0.34, 0.1 }, clear = { 0, 0.1, 0.8 }, life = { 0.6, 1 }, speed = { 3, 8 }, spread = 50, rate = 24, fall = V(0, -26, 0), squash = 0.7, facing = "along", glow = 0.4 } },
		every = 3.4, print = function(at) Grand.burst(at * CF(0, 0.12, 0) * UPWARD, 1, { tex = "ring", color = { C(214, 244, 255), C(80, 170, 250) }, size = { 0.3, 1.7, 2.3 }, clear = { 0.1, 0.35, 1 }, life = { 0.7 }, speed = { 0.02 }, facing = "flat", glow = 0.4 }) end,
	},
	Pebbles = {
		low = { { tex = "smoke", color = { C(190, 168, 136), C(150, 130, 104) }, size = { 0.5, 1.5, 1.9 }, clear = { 0.45, 0.65, 1 }, life = { 0.5, 0.9 }, speed = { 1, 3 }, spread = 60, rate = 11, turn = 50, glow = 0 } },
		every = 1.7, print = function(at)
			local s = 0.24 + rnd() * 0.34
			local p = Grand.part(V(s, s * 0.8, s * 1.1), C(146, 126, 104):Lerp(C(96, 84, 74), rnd()), M.Slate)
			local v, turn = V((rnd() - 0.5) * 7, 9 + rnd() * 7, (rnd() - 0.5) * 7), V(rnd(), rnd(), rnd()) * 12
			p.Parent = Props.folder
			Tempo.run(0.95, function(k)
				local t = k * 0.95
				local y = v.Y * t - 34 * t * t
				if y < 0 then y = math.abs(math.sin(t * 9)) * 0.3 * (1 - k) end
				p.CFrame = at * CF(v.X * t, s / 2 + y, v.Z * t) * A(turn.X * t, turn.Y * t, turn.Z * t)
				p.Transparency = math.max(0, (k - 0.75) * 4)
			end, function() p:Destroy() end)
		end,
	},
	Feathers = { spray = { slips({ C(255, 255, 255), C(214, 232, 240) }, 0.34, 1.5, 13), slips({ C(190, 224, 232), C(150, 196, 210) }, 0.26, 1.5, 7) } },
	Petals = { spray = { slips({ C(255, 196, 214), C(246, 148, 178) }, 0.27, 0.35, 20), slips({ C(255, 236, 242), C(255, 206, 222) }, 0.22, 0.35, 10) } },
	Sparks = {
		spray = { sparks({ WHITE, C(255, 236, 130), C(255, 170, 40) }, 0.22, 30, -14), stars({ WHITE, C(255, 230, 120) }, 1.1, 7) },
	},
	DawnSparks = { -- limited
		spray = { stars({ C(255, 250, 236), C(255, 190, 150), C(255, 150, 170) }, 1.3, 11), sparks({ C(255, 240, 200), C(255, 176, 140), C(240, 120, 160) }, 0.22, 24, 3) },
		ribbon = { { a = V(-0.7, 0.4, 0.6), b = V(0.7, 0.4, 0.6), color = { C(255, 214, 150), C(255, 160, 150), C(214, 130, 190) }, life = 0.55, clear = 0.45, glow = 0.8 } },
	},
	GoldKoi = { friend = koi(C(255, 196, 72), C(250, 246, 236), 2) }, -- with VIP
	FounderTrail = { -- a pair of gold and white bands with a star now and then
		ribbon = {
			{ a = V(-0.95, 0.95, 0.6), b = V(-0.95, 0.35, 0.6), color = { C(255, 226, 150), C(230, 166, 60) }, life = 0.7, clear = 0.15, glow = 0.5 },
			{ a = V(0.95, 0.95, 0.6), b = V(0.95, 0.35, 0.6), color = { WHITE, C(220, 226, 236) }, life = 0.7, clear = 0.2, glow = 0.5 },
		},
		spray = { stars({ WHITE, C(255, 220, 130) }, 1, 5) },
	},
	---------------------------------------------------------------- From the story
	AshTrail = {
		spray = { slips({ C(150, 142, 142), C(74, 70, 74) }, 0.22, 0.2, 22), sparks({ C(255, 200, 110), C(214, 60, 24) }, 0.18, 9, 5) },
		low = { { tex = "smoke", color = { C(86, 78, 82), C(48, 44, 50) }, size = { 0.6, 1.8, 2.4 }, clear = { 0.5, 0.7, 1 }, life = { 0.7, 1.2 }, speed = { 0.5, 2 }, spread = 50, rate = 10, fall = V(0, 2.5, 0), turn = 40, glow = 0 } },
	},
	CinderTrail = { every = 2.6, print = function(at, n) -- the hound's paws, burnt into the floor
		print(at * CF(side(n), 0, 0) * A(0, 0, 0), PAW, C(44, 34, 34), M.Basalt, 1.8, 0.1)
		Grand.burst(at * CF(side(n), 0.2, 0) * UPWARD, 4, { tex = "dot", color = { C(255, 210, 110), C(220, 70, 24) }, size = { 0.18, 0 }, life = { 0.4, 0.9 }, speed = { 1, 5 }, spread = 40, fall = V(0, 3, 0) })
	end },
	BellToll = { every = 7, print = function(at) -- every few steps a bell is heard to ring: rings on the floor and in the air
		for i = 0, 2 do
			Tempo.after(i * 0.13, function()
				Grand.burst(at * CF(0, 0.15 + i * 0.7, 0) * UPWARD, 1, { tex = "ring", color = { C(255, 236, 180), C(94, 190, 214) }, size = { 0.6, 4.2 - i * 0.6, 5.4 - i * 0.8 }, clear = { 0.15, 0.4, 1 }, life = { 0.85 }, speed = { 0.02 }, facing = "flat", glow = 0.5 })
			end)
		end
	end },
	BurrowTrail = { every = 1.5, print = function(at, n) -- something digs along underneath
		local s = 1.15 + (n * 7 % 5) * 0.12
		for i = 1, 2 do
			local p = Grand.part(V(s, 0.8, s * 0.9) / i, C(134, 102, 70):Lerp(C(104, 80, 58), i - 1), M.Ground)
			local up = at * CF((i - 1.5) * 0.7, 0.05, (n % 3 - 1) * 0.3) * A(0.5, n * 1.3 + i, 0.4)
			p.Parent = Props.folder
			Tempo.run(1.3, function(k) p.CFrame = up - V(0, 0.8 * (1 - math.min(1, k * 7)) + 0.9 * math.max(0, k - 0.7) / 0.3, 0) end, function() p:Destroy() end)
		end
		Grand.smoke(at * UPWARD, 1, 1, 4, 60, 0.6, C(160, 130, 98))
	end },
	KiteTrail = { ribbon = { -- the tails of the Kite Thief's kites
		{ a = V(-0.75, 1, 0.6), b = V(-0.75, 0.62, 0.6), color = { C(240, 96, 84), C(250, 176, 120) }, life = 0.95, clear = 0, glow = 0, thin = 0.35 },
		{ a = V(0, 0.75, 0.6), b = V(0, 0.37, 0.6), color = { C(252, 214, 110), C(255, 240, 190) }, life = 1.1, clear = 0, glow = 0, thin = 0.35 },
		{ a = V(0.75, 1, 0.6), b = V(0.75, 0.62, 0.6), color = { C(70, 170, 196), C(170, 226, 226) }, life = 0.95, clear = 0, glow = 0, thin = 0.35 },
	} },
	---------------------------------------------------------------- From the Guardians
	EmberPaw = {
		every = 2.6, print = function(at, n)
			print(at * CF(side(n), 0, 0), PAW, C(255, 130, 40), M.Neon, 1.5, 0.1)
			Grand.burst(at * CF(side(n), 0.2, 0) * UPWARD, 3, { tex = "flame", color = { C(255, 226, 140), C(255, 130, 40), C(190, 40, 16) }, size = { 0.4, 1, 0.2 }, clear = { 0.1, 0.3, 1 }, life = { 0.4, 0.7 }, speed = { 1, 3 }, spread = 25, fall = V(0, 8, 0), turn = 120, bright = 1.8 })
		end,
	},
	FrostHoof = {
		every = 3, print = function(at, n)
			print(at * CF(side(n), 0, 0), HOOF, C(196, 238, 255), M.Neon, 1.7, 0.15)
			for i = 1, 3 do
				local p = Grand.part(V(0.16, 0.9 - i * 0.16, 0.16), C(206, 240, 255), M.Ice)
				local cf = at * CF(side(n) + (i - 2) * 0.42, 0, 0.3 * (i % 2)) * A(0.35 * (i % 2), 0, (2 - i) * 0.4)
				p.Parent = Props.folder
				Tempo.run(1.2, function(k) p.CFrame = cf * CF(0, 0.42 - 0.9 * math.max(1 - k * 8, (k - 0.75) * 4, 0), 0) end, function() p:Destroy() end)
			end
		end,
		low = { { tex = "smoke", color = { C(236, 250, 255), C(170, 220, 250) }, size = { 0.6, 1.7, 2.2 }, clear = { 0.6, 0.78, 1 }, life = { 0.7, 1.1 }, speed = { 0.4, 1.6 }, spread = 60, rate = 8, turn = 30, glow = 0.2 } },
	},
	Dune = {
		low = {
			{ tex = "smoke", color = { C(232, 200, 140), C(206, 168, 108) }, size = { 0.8, 2.3, 3 }, clear = { 0.3, 0.55, 1 }, life = { 0.6, 1.1 }, speed = { 2, 6 }, spread = 45, rate = 16, turn = 60, glow = 0 },
			{ tex = "dot", color = { C(250, 222, 160), C(214, 170, 104) }, size = { 0.13, 0.1 }, life = { 0.4, 0.8 }, speed = { 4, 11 }, spread = 40, rate = 34, fall = V(0, -26, 0), glow = 0 },
		},
		ribbon = { { a = V(-1.2, -2.6, 0.2), b = V(1.2, -2.6, 0.2), color = { C(236, 204, 146), C(206, 164, 104) }, life = 0.6, clear = 0.5, glow = 0, thin = 1.5 } },
	},
	StormFeather = {
		spray = { slips({ C(70, 82, 116), C(48, 54, 82) }, 0.36, 1.5, 12), slips({ C(214, 206, 255), C(150, 150, 236) }, 0.26, 1.5, 5, 0.6) },
		every = 6.5, print = function(at) Forms.bolt((at * CF((rnd() - 0.5) * 2, 3.6, (rnd() - 0.5))).Position, (at * CF((rnd() - 0.5) * 3, 0.1, rnd() * 1.6)).Position, 0.16, 0.22, 1) end,
	},
}
Trails.All = ALL

function Trails.put(model: Model, id: string): On?
	local def = ALL[id]
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not def or not root then return nil end
	local emitters: { ParticleEmitter }, bits: { Instance } = {}, {}
	local share = Quality.level / 3
	local function host(cf: CFrame, list: { Grand.Spray }?)
		if not list then return end
		local a = Grand.spot(root, cf)
		table.insert(bits, a)
		for _, s in list do
			local own = table.clone(s)
			own.rate = (s.rate or 10) * share
			local e = Grand.emitter(a, own)
			e.Enabled = false
			table.insert(emitters, e)
		end
	end
	host(CF(0, -0.2, 0.7) * A(0.3, PI, 0), def.spray)
	host(CF(0, -2.6, 0.5) * A(0.4, PI, 0), def.low)
	local bands: { Trail } = {}
	for _, r in def.ribbon or {} do
		local a, b = Grand.spot(root, CF(r.a)), Grand.spot(root, CF(r.b))
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.MinLength, t.LightEmission, t.LightInfluence = a, b, r.life, 0.05, r.glow, 1 - r.glow
		local keys = {}
		for i, c in r.color do table.insert(keys, ColorSequenceKeypoint.new((i - 1) / (#r.color - 1), c)) end
		t.Color, t.Transparency = ColorSequence.new(keys), NumberSequence.new(r.clear, 1)
		t.WidthScale, t.Enabled, t.Parent = NumberSequence.new(1, r.thin or 0.2), false, root
		table.insert(bands, t)
		for _, x in { a, b, t } :: { Instance } do table.insert(bits, x) end
	end
	local friend = if def.friend then def.friend(model) else nil
	local on, gone, n, time, last = false, 0, 0, 0, root.Position
	return {
		step = function(moving, dt)
			time += dt
			if moving ~= on then
				on = moving
				for _, e in emitters do e.Enabled = on end
				for _, t in bands do t.Enabled = on end
			end
			if friend then friend.step(time, time, math.min(1, time * 2)) end
			local go = (root.Position - last) * V(1, 0, 1)
			last = root.Position
			if not on or not def.every or not def.print or go.Magnitude > 20 then return end
			gone += go.Magnitude
			if gone >= def.every and go.Magnitude > 0.001 then
				gone = 0
				n += 1
				local foot = Props.ground(model).Position
				def.print(CFrame.lookAt(foot, foot + go), n)
			end
		end,
		stop = function()
			for _, e in emitters do e.Enabled = false end
			for _, t in bands do t.Enabled = false end
			for _, b in bits do Tempo.clean(b, 1.2) end
			if friend then friend.stop() end
		end,
	}
end
return Trails
