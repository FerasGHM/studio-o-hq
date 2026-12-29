--!strict
-- The things that win poses and emotes are done with, each built from a few parts and moved by hand:
--   local p = Props.make(name, model, element); p.step(t, now, k); p.stop()
--   t = seconds since it began, now = seconds in the dance (it loops), k = 0 to 1 while it appears
local Client = script.Parent.Parent
local Grand = require(Client.fx.Grand)
local Palette = require(Client.fx.Palette)
local Quality = require(Client.fx.Quality)
local Tempo = require(Client.fx.Tempo)
local Props = {}
export type Prop = { step: (number, number, number) -> (), stop: () -> () }
local V, C, CF, A, M = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles, Enum.Material
local BALL, TUBE = Enum.PartType.Ball, Enum.PartType.Cylinder
local PI, UPWARD = math.pi, Grand.UPWARD
local SHINE: { [string]: number } = { Fire = 1, Water = 0.35, Earth = 0, Air = 0.2 }

local folder = Instance.new("Folder")
folder.Name = "Looks"
folder.Parent = workspace
Props.folder = folder

-- A thing made of parts that moves as one and grows into place.
export type Thing = { add: (Vector3, CFrame, Color3, Enum.Material, Enum.PartType?, number?) -> Part, set: (CFrame, number) -> (), stop: () -> (), parts: { Part } }
function Props.thing(): Thing
	local list: { { p: Part, size: Vector3, at: CFrame } } = {}
	local parts: { Part } = {}
	return {
		parts = parts,
		add = function(size, at, color, material, shape, clear)
			local p = Grand.part(size, color, material, shape)
			p.Transparency, p.Parent = clear or 0, folder
			table.insert(list, { p = p, size = size, at = at })
			table.insert(parts, p)
			return p
		end,
		set = function(cf, k)
			k = math.max(0.02, k)
			for _, x in list do
				x.p.Size = x.size * k
				x.p.CFrame = cf * CF(x.at.Position * k) * x.at.Rotation
			end
		end,
		-- What still flies finishes its way; the solid parts go at once.
		stop = function()
			for _, p in parts do
				for _, d in p:GetDescendants() do if d:IsA("ParticleEmitter") or d:IsA("Trail") then d.Enabled = false elseif d:IsA("PointLight") then d:Destroy() end end
				p.Transparency = 1
				Tempo.clean(p, 1.2)
			end
		end,
	}
end
-- A small ball of one element, alive on its own.
function Props.orb(element: string, size: number): Thing
	local o = Props.thing()
	local ink = Palette.of(element).ink
	local full = Quality.level / 3
	if element == "Earth" then
		o.add(V(size, size * 0.86, size * 0.94), A(0.4, 0.6, 0.2), C(132, 108, 80), M.Slate)
		o.add(V(size * 0.8, size, size * 0.7), A(0.9, 0.2, 1.1), C(104, 86, 66), M.Slate)
		local dust = Grand.emitter(o.parts[1], { tex = "smoke", color = { ink[2], ink[3] }, size = { size * 0.3, size * 0.7 }, clear = { 0.75, 1 }, life = { 0.4, 0.7 }, rate = 9 * full, glow = 0, turn = 60 })
		dust.LockedToPart = false
	elseif element == "Water" then
		o.add(V(size, size, size), CF(), ink[3], M.Glass, BALL, 0.25)
		o.add(V(size, size, size) * 0.6, CF(), ink[2], M.Neon, BALL, 0.45)
		Grand.emitter(o.parts[1], { tex = "glow", color = { ink[1], ink[2] }, size = { size * 0.22, 0 }, clear = { 0.2, 1 }, life = { 0.4, 0.7 }, rate = 16 * full, fall = V(0, -14, 0), glow = 0.4 })
	elseif element == "Fire" then
		o.add(V(size, size, size) * 0.62, CF(), ink[2], M.Neon, BALL)
		Grand.emitter(o.parts[1], { tex = "flame", color = { ink[1], ink[2], ink[4] }, size = { size * 0.7, size * 1.1, size * 0.3 }, clear = { 0.1, 0.35, 1 }, life = { 0.25, 0.45 }, rate = 40 * full, fall = V(0, 12, 0), turn = 160, bright = 2, front = 0.2 })
	else
		o.add(V(size, size, size) * 0.5, CF(), ink[1], M.Neon, BALL, 0.45)
		Grand.emitter(o.parts[1], { tex = "wisp", color = { ink[1], ink[2] }, size = { size * 0.9, size * 1.3, size * 0.8 }, clear = { 1, 0.45, 1 }, life = { 0.35, 0.6 }, rate = 26 * full, turn = 500, lock = true, glow = SHINE.Air, front = 0.2 })
	end
	return o
end

local function limb(model: Model, name: string): BasePart
	return (model:FindFirstChild(name) or model:FindFirstChild("HumanoidRootPart")) :: BasePart
end
local function groundOf(model: Model): CFrame
	local root = limb(model, "HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	return root.CFrame * CF(0, -(root.Size.Y / 2 + (if hum then hum.HipHeight else 2)), 0)
end
Props.ground = groundOf
-- One thing carried by a body part.
local function held(o: Thing, model: Model, name: string, at: CFrame): Prop
	return { step = function(_, _, k) o.set(limb(model, name).CFrame * at, k) end, stop = o.stop }
end
-- Balls going from hand to hand: high over, low back.
local function juggling(model: Model, balls: { Thing }): Prop
	local n = #balls
	return {
		step = function(t, _, k)
			local root = limb(model, "HumanoidRootPart").CFrame
			for i, b in balls do
				local p = (t / (0.7 * n) + i / n) % 1
				local x, y
				if p < 0.78 then
					local u = p / 0.78
					x, y = 1.2 - 2.4 * u, 0.2 + 4 * 2.7 * u * (1 - u)
				else
					local u = (p - 0.78) / 0.22
					x, y = -1.2 + 2.4 * u, 0.2 - 4 * 0.28 * u * (1 - u)
				end
				b.set(root * CF(x, y, -1.75) * A(t * 5, t * 3, 0), k)
			end
		end,
		stop = function() for _, b in balls do b.stop() end end,
	}
end

local MAKE: { [string]: (Model, string) -> Prop } = {}
MAKE.thumb = function(model)
	local o, hand = Props.thing(), limb(model, "RightHand")
	local s = hand.Size
	o.add(V(s.X * 0.34, s.Y * 2.2, s.Z * 0.34), CF(), hand.Color, M.SmoothPlastic)
	return { step = function(_, _, k)
		local now = limb(model, "RightHand")
		o.set(CF(now.Position) * limb(model, "HumanoidRootPart").CFrame.Rotation * CF(-s.X * 0.15, s.Z * 0.5 + s.Y * 0.7, 0), k)
	end, stop = o.stop }
end
-- Slow rings on the floor and a few motes that rise.
MAKE.calm = function(model, element)
	local o = Props.thing()
	local ink = Palette.of(element, model).ink
	local host = o.add(V(3, 0.1, 3), CF(), ink[2], M.Neon, nil, 1)
	Grand.emitter(Grand.spot(host, CF() * UPWARD), { tex = "ring", color = { ink[2], ink[3] }, size = { 2, 7, 9 }, clear = { 1, 0.6, 1 }, life = { 2.4 }, speed = { 0.02 }, rate = 0.8, facing = "flat", glow = 0.4 })
	Grand.emitter(host, { tex = "glow", color = { ink[1], ink[3] }, size = { 0, 0.3, 0 }, clear = { 0.2, 0.2, 1 }, life = { 1.6, 2.6 }, speed = { 0.6, 1.6 }, rate = 9, fall = V(0, 1, 0), glow = 0.6 })
	return { step = function(_, _, k) o.set(groundOf(model) * CF(0, 0.15, 0), k) end, stop = o.stop }
end
local function cup(): Thing
	local o = Props.thing()
	o.add(V(0.62, 0.72, 0.72), A(0, 0, PI / 2), C(240, 234, 220), M.SmoothPlastic, TUBE)
	o.add(V(0.12, 0.76, 0.76), CF(0, 0.12, 0) * A(0, 0, PI / 2), C(64, 118, 150), M.SmoothPlastic, TUBE)
	local tea = o.add(V(0.06, 0.6, 0.6), CF(0, 0.31, 0) * A(0, 0, PI / 2), C(120, 74, 36), M.SmoothPlastic, TUBE)
	Grand.emitter(tea, { tex = "smoke", color = { C(255, 255, 255) }, size = { 0.2, 0.7 }, clear = { 1, 0.7, 1 }, life = { 0.8, 1.4 }, rate = 5, fall = V(0, 2.4, 0), glow = 0.3, turn = 50 })
	return o
end
-- Held level whatever the wrist does.
local function level(model: Model, o: Thing): (number) -> ()
	return function(k)
		local hand, root = limb(model, "RightHand"), limb(model, "HumanoidRootPart")
		local tip = math.clamp((hand.Position.Y - root.Position.Y - 0.3) * 0.7, 0, 0.8)
		o.set(CF(hand.Position) * root.CFrame.Rotation * CF(-0.1, 0.42, -0.34) * A(tip, 0, 0), k)
	end
end
MAKE.cup = function(model)
	local o = cup()
	local set = level(model, o)
	return { step = function(_, _, k) set(k) end, stop = o.stop }
end
MAKE.teaset = function(model)
	local o, rug = cup(), Props.thing()
	local set = level(model, o)
	rug.add(V(6.4, 0.12, 5), CF(0, 0.06, -0.4), C(150, 52, 58), M.Fabric)
	rug.add(V(5.8, 0.14, 4.4), CF(0, 0.07, -0.4), C(222, 178, 104), M.Fabric)
	rug.add(V(5.2, 0.16, 3.8), CF(0, 0.08, -0.4), C(122, 40, 52), M.Fabric)
	rug.add(V(0.3, 1.8, 1.8), CF(-2, 0.7, -1.4) * A(0, 0, PI / 2), C(104, 70, 44), M.Wood, TUBE)
	rug.add(V(0.5, 0.3, 0.3), CF(-2, 0.35, -1.4) * A(0, 0, PI / 2), C(84, 56, 36), M.Wood, TUBE)
	rug.add(V(1, 1, 1), CF(-2, 1.3, -1.4), C(64, 118, 150), M.SmoothPlastic, BALL)
	rug.add(V(0.2, 0.3, 0.3), CF(-2, 1.85, -1.4) * A(0, 0, PI / 2), C(240, 234, 220), M.SmoothPlastic, TUBE)
	local spout = rug.add(V(0.7, 0.22, 0.22), CF(-1.35, 1.45, -1.4) * A(0, 0, 0.7), C(64, 118, 150), M.SmoothPlastic, TUBE)
	Grand.emitter(Grand.spot(spout, CF(0.35, 0, 0)), { tex = "smoke", color = { C(255, 255, 255) }, size = { 0.2, 0.9 }, clear = { 1, 0.65, 1 }, life = { 0.9, 1.6 }, rate = 5, fall = V(0, 2.2, 0), glow = 0.3, turn = 50 })
	return { step = function(_, _, k) set(k); rug.set(groundOf(model), k) end, stop = function() o.stop(); rug.stop() end }
end
MAKE.waterballs = function(model) return juggling(model, { Props.orb("Water", 0.95), Props.orb("Water", 0.95), Props.orb("Water", 0.95) }) end
MAKE.elementballs = function(model) return juggling(model, { Props.orb("Fire", 1), Props.orb("Water", 1), Props.orb("Earth", 1), Props.orb("Air", 1) }) end
MAKE.rocks = function(model)
	local o = {}
	for i, s in { { 1.5, 0.7, 1.3 }, { 1, 0.62, 0.95 }, { 0.62, 0.5, 0.6 } } do
		local r = Props.thing()
		r.add(V(s[1], s[2], s[3]), CF(), C(150 - i * 14, 134 - i * 14, 116 - i * 12), M.Slate)
		r.add(V(s[1] * 0.8, s[2] * 0.9, s[3] * 0.96), A(0, 0.8, 0), C(136 - i * 14, 120 - i * 12, 104 - i * 12), M.Slate)
		o[i] = r
	end
	return {
		step = function(t, _, k)
			local hand, root = limb(model, "RightHand"), limb(model, "HumanoidRootPart")
			local at = CF(hand.Position) * root.CFrame.Rotation * CF(0, 0.5, 0)
			local sway = math.sin(t * 2.2) * 0.12
			for i, r in o do
				at *= A(0, 0, sway * (0.4 + i * 0.35)) * CF(sway * 0.6, 0, 0)
				r.set(at * A(0, i * 1.1, 0), k)
				at *= CF(0, 0.6 - i * 0.03, 0)
			end
		end,
		stop = function() for _, r in o do r.stop() end end,
	}
end
MAKE.kite = function(model)
	local o, line = Props.thing(), Props.thing()
	local cloth, other = C(236, 98, 86), C(250, 214, 120)
	for i, q in { { 0.62, 0.62 }, { -0.62, 0.62 }, { -0.62, -0.62 }, { 0.62, -0.62 } } do
		o.add(V(1.22, 0.06, 1.22), CF(q[1], 0, q[2]), if i % 2 == 1 then cloth else other, M.Fabric)
	end
	local tail = o.add(V(0.2, 0.2, 0.2), CF(1.3, 0, 1.3), cloth, M.Fabric)
	local a, b = Grand.spot(tail, CF(0, 0.22, 0)), Grand.spot(tail, CF(0, -0.22, 0))
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1, t.Lifetime, t.LightInfluence = a, b, 0.9, 1
	t.Color, t.Transparency, t.WidthScale = ColorSequence.new(other, cloth), NumberSequence.new(0, 0.4), NumberSequence.new(1, 0.3)
	t.Parent = tail
	local rope = line.add(V(0.05, 0.05, 1), CF(), C(240, 236, 226), M.Fabric)
	return {
		step = function(time, _, k)
			local root, hand = limb(model, "HumanoidRootPart"), limb(model, "RightHand")
			local q = time * 2.6
			local at = root.Position + V(math.cos(q) * 4.2, 5.8 + math.sin(time * 3.7) * 1.1, math.sin(q) * 4.2)
			local way = V(-math.sin(q), 0.2 * math.cos(time * 3.7), math.cos(q))
			o.set(CFrame.lookAt(at, at + way) * A(0.5, 0, -0.7) * A(0, PI / 4, 0), k)
			local from = hand.Position
			rope.Size = V(0.05, 0.05, (at - from).Magnitude)
			rope.CFrame = CFrame.lookAt((at + from) / 2, at)
		end,
		stop = function() o.stop(); line.stop() end,
	}
end
-- A small warm sun that rises between the hands.
MAKE.sun = function(model)
	local o = Props.thing()
	local core = o.add(V(1.1, 1.1, 1.1), CF(), C(255, 206, 110), M.Neon, BALL)
	Grand.emitter(core, { tex = "glow", color = { C(255, 214, 120), C(255, 150, 70) }, size = 3.4, clear = { 1, 0.6, 1 }, life = { 0.6 }, rate = 7, lock = true, front = -0.6, glow = 0.7 })
	Grand.emitter(core, { tex = "dot", color = { C(255, 240, 190), C(255, 170, 80) }, size = { 0.16, 0 }, life = { 0.8, 1.4 }, speed = { 0.5, 2 }, spread = 180, rate = 12, fall = V(0, 1.5, 0) })
	return {
		step = function(_, now, k)
			local r, l = limb(model, "RightHand"), limb(model, "LeftHand")
			local mid = (r.Position + l.Position) / 2
			local up = math.clamp((now - 0.8) / 0.9, 0, 1) * (1 - math.clamp((now - 5.2) / 0.6, 0, 1))
			o.set(CF(mid + V(0, 0.8, 0)), k * up)
		end,
		stop = o.stop,
	}
end
-- A pale double that turns the other way.
MAKE.twin = function(model)
	local o, from = Props.thing(), {}
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
			o.add(p.Size, CF(), C(206, 236, 236), M.Neon, if p.Name == "Head" then BALL else nil, 0.55)
			table.insert(from, p)
		end
	end
	return {
		step = function(_, _, k)
			local root = limb(model, "HumanoidRootPart").CFrame
			for i, p in from do
				-- The mirror image, a step to the side.
				local at = root:ToObjectSpace(p.CFrame)
				local x, y, z = at:ToEulerAnglesXYZ()
				o.parts[i].Size = p.Size * math.max(0.02, k)
				o.parts[i].CFrame = root * CF(-at.X + 4.4 * k, at.Y, at.Z) * A(x, -y, -z)
			end
		end,
		stop = o.stop,
	}
end
MAKE.throne = function(model)
	local o = Props.thing()
	local stone, dark = C(126, 116, 104), C(88, 80, 76)
	o.add(V(4.4, 0.5, 4), CF(0, 0.25, 0.7), dark, M.Slate)
	o.add(V(3.2, 1.05, 2.5), CF(0, 0.98, 0.75), stone, M.Slate)
	o.add(V(3.2, 5.2, 0.7), CF(0, 3.1, 1.95) * A(0.08, 0, 0), stone, M.Slate)
	for _, s in { -1, 1 } do
		o.add(V(0.6, 1.1, 2.4), CF(s * 1.75, 2, 0.75), dark, M.Slate)
		o.add(V(0.8, 0.8, 0.8), CF(s * 1.75, 2.6, -0.3) * A(0.7, 0.7, 0), stone, M.Slate)
		o.add(V(0.8, 6.4, 0.9), CF(s * 1.75, 3.3, 2) * A(0.08, 0, -s * 0.05), dark, M.Basalt)
	end
	o.add(V(1.1, 1.1, 0.5), CF(0, 5.5, 2.05) * A(0.08, 0, PI / 4), C(214, 172, 92), M.Neon)
	local risen = false
	return {
		step = function(t)
			local g = groundOf(model)
			local k = math.clamp(t / 0.55, 0, 1)
			k = 1 - (1 - k) ^ 3
			if not risen and t > 0.05 then
				risen = true
				Grand.debris(g.Position, 9, 2.4, 14)
				Grand.smoke(g * UPWARD, 8, 2, 12, 80, 0.9, C(160, 138, 112))
			end
			o.set(g * CF(0, -6.6 * (1 - k), 0.1), 1)
		end,
		stop = function()
			Grand.smoke(groundOf(model) * CF(0, 2, 0.6) * UPWARD, 8, 2, 8, 120, 0.8, C(160, 138, 112))
			o.stop()
		end,
	}
end
MAKE.cloud = function(model)
	local o = Props.thing()
	for i, b in { { 0, 0, 2.7 }, { 1.7, 0.1, 2.3 }, { -1.7, 0.05, 2.4 }, { 3, -0.15, 1.6 }, { -3, -0.1, 1.7 }, { 0.8, -0.3, 2.4 }, { -0.9, -0.35, 2.3 } } do
		o.add(V(b[3] * 1.3, b[3] * 0.74, b[3] * 1.15), CF(b[1], b[2], (i % 3 - 1) * 0.5), C(248, 250, 255), M.SmoothPlastic, nil, 1)
		local puff = Grand.emitter(o.parts[i], { tex = "smoke", color = { C(255, 255, 255), C(226, 236, 248) }, size = { b[3] * 0.7, b[3] * 1.05, b[3] * 0.8 }, clear = { 1, 0.15, 1 }, life = { 0.9, 1.4 }, rate = 7, turn = 20, glow = 0.05, lock = true })
		puff.LightInfluence = 0.5
	end
	return {
		step = function(_, _, k)
			local root, torso = limb(model, "HumanoidRootPart"), limb(model, "UpperTorso")
			o.set(CF(root.Position.X, torso.Position.Y - 1.5, root.Position.Z) * root.CFrame.Rotation, k)
		end,
		stop = o.stop,
	}
end
MAKE.flames = function(model)
	local bits = {}
	local ink = Palette.of("Fire", model).ink
	for _, n in { "RightHand", "LeftHand" } do
		local o = Props.thing()
		local p = o.add(V(0.5, 0.5, 0.5), CF(), ink[2], M.Neon, BALL, 0.2)
		Grand.emitter(p, { tex = "flame", color = { ink[1], ink[2], ink[4] }, size = { 1.1, 1.7, 0.4 }, clear = { 0.05, 0.3, 1 }, life = { 0.3, 0.55 }, rate = 60 * Quality.level / 3, fall = V(0, 14, 0), turn = 200, bright = 2 })
		Grand.emitter(p, { tex = "dot", color = { ink[1], ink[3] }, size = { 0.18, 0 }, life = { 0.5, 1 }, speed = { 1, 5 }, spread = 180, rate = 18 * Quality.level / 3, fall = V(0, 4, 0) })
		local a, b = Grand.spot(p, CF(0, 0.3, 0)), Grand.spot(p, CF(0, -0.3, 0))
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1, t.Lifetime, t.LightEmission = a, b, 0.4, 0.8
		t.Color, t.Transparency, t.WidthScale = ColorSequence.new(ink[2], ink[4]), NumberSequence.new(0.2, 1), NumberSequence.new(1, 0.1)
		t.Parent = p
		table.insert(bits, held(o, model, n, CF(0, -0.45, 0)))
	end
	return { step = function(t, now, k) for _, b in bits do b.step(t, now, k) end end, stop = function() for _, b in bits do b.stop() end end }
end
-- Four small lights, one of each element, turning slowly over the open palm.
MAKE.motes = function(model)
	local o = Props.thing()
	local all = {}
	for i, e in { "Fire", "Water", "Earth", "Air" } do
		local ink = Palette.of(e).ink
		local p = o.add(V(0.34, 0.34, 0.34), CF(), ink[3], M.Neon, BALL)
		Grand.emitter(p, { tex = "glow", color = { ink[2], ink[3] }, size = 1, clear = { 1, 0.6, 1 }, life = { 0.4 }, rate = 8, lock = true, glow = 0.5 })
		all[i] = p
	end
	return {
		step = function(t, now, k)
			local hand = limb(model, "RightHand").Position
			local open = k * (1 - math.clamp((now - 2.2) / 0.8, 0, 1) + math.clamp((now - 4.6) / 0.8, 0, 1))
			for i, p in all do
				local q = t * 1.6 + i * PI / 2
				p.Size = V(0.34, 0.34, 0.34) * math.max(0.02, open)
				p.CFrame = CF(hand + V(math.cos(q) * 0.7 * open, 0.9 + math.sin(t * 2 + i) * 0.12, math.sin(q) * 0.7 * open))
			end
		end,
		stop = o.stop,
	}
end
MAKE.ash = function(model)
	local o = Props.thing()
	local host = o.add(V(3, 1, 3), CF(), C(120, 112, 112), M.SmoothPlastic, nil, 1)
	Grand.emitter(host, { tex = "dot", color = { C(150, 142, 142), C(84, 78, 80) }, size = { 0.18, 0.14, 0 }, clear = { 0.1, 0.2, 1 }, life = { 1.4, 2.6 }, speed = { 0.4, 1.6 }, spread = 180, rate = 24 * Quality.level / 3, fall = V(0, 1.6, 0), turn = 200, glow = 0 })
	Grand.emitter(host, { tex = "dot", color = { C(255, 190, 90), C(210, 60, 20) }, size = { 0.14, 0 }, life = { 1, 2 }, speed = { 0.4, 2 }, spread = 180, rate = 8 * Quality.level / 3, fall = V(0, 2.4, 0) })
	return { step = function(_, _, k) o.set(groundOf(model) * CF(0, 1, 0), k) end, stop = o.stop }
end
MAKE.hammer = function(model)
	local o = Props.thing()
	o.add(V(0.28, 3, 0.28), CF(0, 0, 0), C(110, 72, 44), M.Wood)
	o.add(V(1.9, 1, 1), CF(0, 1.6, 0), C(98, 96, 104), M.Metal)
	o.add(V(0.24, 1.14, 1.14), CF(0.86, 1.6, 0), C(214, 150, 70), M.Metal)
	o.add(V(0.24, 1.14, 1.14), CF(-0.86, 1.6, 0), C(214, 150, 70), M.Metal)
	return {
		step = function(_, now, k)
			local root, hand = limb(model, "HumanoidRootPart").CFrame, limb(model, "RightHand").Position
			-- On the shoulder: head behind, handle in the hand.
			local rest = CF(hand) * root.Rotation * A(1.05, 0, 0) * CF(0, 0.9, 0)
			if now < 2.7 or now > 4.1 then o.set(rest, k); return end
			local u = (now - 2.7) / 1.4
			local up = root * CF(1.2, 1.2 + 4 * 3.4 * u * (1 - u), -1 + 0.6 * u)
			local turn = up.Position
			local free = CF(turn) * root.Rotation * A(1.05 - PI * 4 * u, 0, 0) * CF(0, 0.4, 0)
			local mix = math.min(1, math.min(u, 1 - u) / 0.12)
			o.set(rest:Lerp(free, mix), k)
		end,
		stop = o.stop,
	}
end
MAKE.slabs = function(model)
	local sides = {}
	for i, s in { -1, 1 } do
		local o = Props.thing()
		o.add(V(1.9, 3.4, 0.5), CF(), C(128, 116, 100), M.Slate)
		o.add(V(1.5, 0.22, 0.56), CF(0, 0.9, 0), C(232, 184, 92), M.Neon)
		o.add(V(0.22, 1.8, 0.56), CF(-0.64 * s, 0, 0), C(232, 184, 92), M.Neon)
		o.add(V(0.9, 0.22, 0.56), CF(-0.2 * s, -0.8, 0), C(232, 184, 92), M.Neon)
		sides[i] = { o = o, s = s }
	end
	local struck = false
	return {
		step = function(t, _, k)
			local g = groundOf(model)
			if not struck and t > 0.7 then
				struck = true
				Grand.shock(g * CF(0, 0.2, 0) * UPWARD, "Earth", 12, 0.45, 0.2)
				Grand.debris(g.Position, 7, 2, 12)
			end
			local up = math.clamp((t - 0.7) / 0.5, 0, 1)
			up = 1 - (1 - up) ^ 3
			for _, x in sides do x.o.set(g * CF(x.s * 3, -2 + 5.4 * up + math.sin(t * 1.7 + x.s) * 0.16, 0.5) * A(0, -x.s * 0.35, x.s * 0.06), k * math.max(0.02, up)) end
		end,
		stop = function() for _, x in sides do x.o.stop() end end,
	}
end
function Props.make(name: string, model: Model, element: string): Prop
	return MAKE[name](model, element)
end
return Props
