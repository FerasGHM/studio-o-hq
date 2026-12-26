--!strict
-- The auras that are earned: worn in the lobby and on the winner's stage, never in a fight.
--   local a = Auras.put(model, id, element?); a.step(t, dt); a.stop()     t = seconds since it was put on
-- Harmony is the four elements at peace; the others are the four Guardians, small and tame.
local Client = script.Parent.Parent
local Forms = require(Client.fx.Forms)
local Grand = require(Client.fx.Grand)
local Quality = require(Client.fx.Quality)
local Props = require(script.Parent.Props)
local Auras = {}
export type On = { step: (number, number) -> (), stop: () -> () }
local V, C, CF, A, M = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles, Enum.Material
local BALL, PI = Enum.PartType.Ball, math.pi
local sin, cos = math.sin, math.cos

local function root(model: Model): BasePart return model:FindFirstChild("HumanoidRootPart") :: BasePart end
local function torso(model: Model): BasePart return (model:FindFirstChild("UpperTorso") or root(model)) :: BasePart end
local function grow(t: number): number local k = math.min(1, t * 1.4); return 1 - (1 - k) ^ 3 end
-- Particles that hang on a body part for as long as the aura is worn.
local function mist(part: BasePart, cf: CFrame, s: Grand.Spray): () -> ()
	local at = Grand.spot(part, cf)
	s.rate = (s.rate or 10) * Quality.level / 3
	local e = Grand.emitter(at, s)
	return function() e.Enabled = false; task.delay(1.5, function() at:Destroy() end) end
end

local MAKE: { [string]: (Model, string?) -> On } = {
	Harmony = function(model, first)
		-- The wearer's own element leads and is the brightest; the other three follow it round.
		local order = { first or "Fire" }
		for _, e in { "Fire", "Water", "Earth", "Air" } do if e ~= order[1] then table.insert(order, e) end end
		local orbs = {}
		for i, e in order do orbs[i] = Props.orb(e, if i == 1 then 0.8 else 0.62) end
		return {
			step = function(t)
				local k, base = grow(t), CF(root(model).Position)
				for i, o in orbs do
					local a = t * 1.15 + i * PI / 2
					o.set(base * CF(cos(a) * 2.7 * k, 0.5 + sin(a * 2 + t * 0.6) * 0.45, sin(a) * 2.7 * k) * A(t * 1.3, t, 0), k)
				end
			end,
			stop = function() for _, o in orbs do o.stop() end end,
		}
	end,
	EmberFoxAura = function(model) -- three tails of fire
		local tails, n = {}, 7
		for i = 1, 3 do
			local bits = {}
			for j = 1, n do
				local o, size = Props.thing(), 0.42 + 0.62 * sin(PI * (j / n) ^ 0.8)
				local tip = j >= n - 1
				o.add(V(size, size, size * 1.35), CF(), if tip then C(255, 244, 214) else C(255, 150, 54):Lerp(C(226, 70, 24), (n - j) / n), M.Neon, BALL, 0.08)
				if j == n then Grand.emitter(o.parts[1], { tex = "flame", color = { C(255, 240, 190), C(255, 150, 50), C(200, 50, 20) }, size = { 0.6, 0.9, 0.1 }, clear = { 0.15, 0.4, 1 }, life = { 0.25, 0.5 }, rate = 14 * Quality.level / 3, speed = { 0, 1 }, spread = 60, fall = V(0, 7, 0), turn = 120, bright = 1.6 }) end
				bits[j] = o
			end
			tails[i] = bits
		end
		return {
			step = function(t)
				local k = grow(t)
				local base = ((model:FindFirstChild("LowerTorso") or root(model)) :: BasePart).CFrame * CF(0, 0, 0.5)
				for i, bits in tails do
					local cf = base * A(0, (i - 2) * 0.85, 0) * A(0.25, 0, 0)
					for j, o in bits do
						cf *= A(-0.21 + sin(t * 1.8 - j * 0.55 + i) * 0.06, sin(t * 2.1 - j * 0.6 + i * 1.7) * 0.13, 0) * CF(0, 0, 0.47 * k)
						o.set(cf, k)
					end
				end
			end,
			stop = function() for _, bits in tails do for _, o in bits do o.stop() end end end,
		}
	end,
	FrostStagAura = function(model) -- antlers of ice above the shoulders, and cold at the feet
		local sides = {}
		for _, s in { -1, 1 } do
			local o = Props.thing()
			local function branch(at: CFrame, long: number, thick: number)
				o.add(V(thick, long, thick), at * CF(0, long / 2, 0), C(200, 238, 255), M.Glass, nil, 0.12)
				o.add(V(thick, long, thick) * 0.5, at * CF(0, long / 2, 0), C(170, 226, 255), M.Neon, nil, 0.2)
				o.add(V(1, 1, 1) * thick * 0.8, at * CF(0, long, 0) * A(PI / 4, 0, PI / 4), C(236, 250, 255), M.Neon)
			end
			local stem = A(0, 0, -s * 0.85)
			branch(stem, 1.5, 0.24)
			local knee = stem * CF(0, 1.5, 0) * A(0, 0, s * 0.75)
			branch(knee, 1.5, 0.2)
			branch(stem * CF(0, 0.9, 0) * A(0, 0, s * 1.05), 0.9, 0.16)
			branch(knee * CF(0, 0.5, 0) * A(0, 0, -s * 0.8), 0.8, 0.15)
			branch(knee * CF(0, 0.95, 0) * A(0, 0, s * 0.7), 0.6, 0.13)
			table.insert(sides, { o = o, s = s })
		end
		local cold = mist(root(model), CF(0, -2.7, 0), { tex = "smoke", color = { C(236, 250, 255), C(176, 222, 250) }, size = { 0.8, 2.4, 3 }, clear = { 1, 0.7, 1 }, life = { 1.4, 2.2 }, rate = 7, speed = { 0.6, 1.8 }, spread = 180, turn = 25, glow = 0.25, drag = 1 })
		local snow = mist(root(model), CF(0, 2.6, 0), { tex = "star", color = { C(255, 255, 255), C(190, 230, 255) }, size = { 0, 0.42, 0 }, clear = { 0, 0.1, 0.6 }, life = { 1.6, 2.6 }, rate = 8, speed = { 1.4, 2.8 }, spread = 180, fall = V(0, -1.7, 0), drag = 0.9, turn = 60, glow = 0.7 })
		return {
			step = function(t)
				local base = torso(model).CFrame * CF(0, 0.55 + sin(t * 1.4) * 0.06, 0.75)
				for _, x in sides do x.o.set(base * CF(x.s * 0.75, 0, 0) * A(-0.12, 0, x.s * sin(t * 1.4) * 0.03), grow(t)) end
			end,
			stop = function() for _, x in sides do x.o.stop() end; cold(); snow() end,
		}
	end,
	SandWyrmAura = function(model) -- a small wyrm of sand that never tires of circling
		local n, bits = 17, {}
		for j = 1, n do
			local o, size = Props.thing(), if j == 1 then 0.85 else 0.78 * (1 - (j / n) ^ 2 * 0.72)
			o.add(V(size, size * 0.86, 0.62), CF(), C(222, 184, 120):Lerp(C(176, 134, 82), (j % 2) * 0.6), M.Sand, BALL)
			if j == 1 then
				for _, s in { -1, 1 } do
					o.add(V(0.16, 0.16, 0.16), CF(s * 0.26, 0.2, -0.24), C(120, 240, 214), M.Neon, BALL)
					o.add(V(0.14, 0.14, 0.62), CF(s * 0.25, 0.42, 0.16) * A(0.5, 0, 0), C(118, 88, 58), M.Slate)
				end
			elseif j % 2 == 0 and j < 13 then
				o.add(V(0.12, 0.42, 0.26), CF(0, size * 0.48, 0) * A(0.5, 0, 0), C(118, 88, 58), M.Slate)
			end
			bits[j] = o
		end
		local dust = mist(root(model), CF(0, -2.8, 0), { tex = "smoke", color = { C(232, 200, 142), C(206, 170, 112) }, size = { 0.5, 1.6, 2 }, clear = { 1, 0.66, 1 }, life = { 0.8, 1.3 }, rate = 9, speed = { 1, 3 }, spread = 180, turn = 90, glow = 0, drag = 1 })
		local function at(t: number): Vector3
			local a = t * 1.7
			return V(cos(a) * 2.5, sin(a * 0.5) * 1.2 - 0.5 + sin(a * 1.5) * 0.25, sin(a) * 2.5)
		end
		return {
			step = function(t)
				local k, base = grow(t), CF(root(model).Position)
				for j, o in bits do
					local u = t - j * 0.115
					o.set(base * CFrame.lookAt(at(u), at(u + 0.05)), k)
				end
			end,
			stop = function() for _, o in bits do o.stop() end; dust() end,
		}
	end,
	ThunderRocAura = function(model) -- wings of storm cloud, with lightning running down them
		local wings = {}
		for _, s in { -1, 1 } do
			local feathers = {}
			for j = 1, 6 do
				local o, long = Props.thing(), ({ 2.9, 3.1, 2.9, 2.5, 2, 1.5 })[j]
				o.add(V(0.46, long, 0.1), CF(0, long / 2, 0), C(56, 64, 98):Lerp(C(92, 102, 146), j / 6), M.SmoothPlastic)
				o.add(V(0.1, long * 0.94, 0.13), CF(0, long / 2, 0), C(190, 186, 255), M.Neon, nil, 0.25)
				o.add(V(0.34, 0.34, 0.1), CF(0, long, 0) * A(0, 0, PI / 4), C(214, 210, 255), M.Neon, nil, 0.1)
				feathers[j] = o
			end
			table.insert(wings, { s = s, feathers = feathers })
		end
		local spit = mist(torso(model), CF(0, 0, 0.8), { tex = "dot", color = { C(255, 255, 255), C(180, 176, 255) }, size = { 0.16, 0 }, life = { 0.3, 0.7 }, rate = 9, speed = { 2, 7 }, spread = 180, fall = V(0, -8, 0) })
		local due = 1.2
		return {
			step = function(t)
				local k, beat = grow(t), sin(t * 1.9)
				local back = torso(model).CFrame * CF(0, 0.45, 0.62)
				for _, w in wings do
					for j, o in w.feathers do
						local out = 0.55 + (j - 1) * 0.31 + beat * (0.1 + 0.02 * (6 - j))
						o.set(back * CF(w.s * 0.35, 0, j * 0.03) * A(0, -w.s * (0.35 + beat * 0.12), 0) * A(0, 0, -w.s * out) * CF(0, 0.45 * k, 0), k)
					end
				end
				if t > due then
					due = t + 1.5 + math.random() * 2
					local w = wings[math.random(2)]
					local p = w.feathers[math.random(3)].parts[1]
					Forms.bolt((p.CFrame * CF(0, -1.2, 0)).Position, (p.CFrame * CF(0, 1.5, 0)).Position, 0.13, 0.2, 1)
				end
			end,
			stop = function() for _, w in wings do for _, o in w.feathers do o.stop() end end; spit() end,
		}
	end,
}
Auras.All = MAKE
function Auras.put(model: Model, id: string, element: string?): On?
	local make = MAKE[id]
	return if make and model:FindFirstChild("HumanoidRootPart") then make(model, element) else nil
end
return Auras
