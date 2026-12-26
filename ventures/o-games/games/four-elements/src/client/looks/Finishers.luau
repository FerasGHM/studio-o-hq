--!strict
-- What happens to the loser on the knock-out that wins the match, when the winner wears a finisher.
-- The rules are done by then: this is a scene of a little over two seconds, seen by everyone in the fight.
--   Finishers.play(id, winner, loser, floor) -> boolean      false = there is no such finisher
-- The real body is hidden and a copy (Husk) acts, so nothing here touches a fighter.
-- Finishers.free() shows the hidden bodies again; Looks calls it when another fight starts.
local Client = script.Parent.Parent
local Aura = require(Client.fx.Aura)
local Director = require(Client.fx.Director)
local Forms = require(Client.fx.Forms)
local Fx = require(Client.fx.Fx)
local Grand = require(Client.fx.Grand)
local Palette = require(Client.fx.Palette)
local Quality = require(Client.fx.Quality)
local Sfx = require(Client.fx.Sfx)
local Sky = require(Client.fx.Sky)
local Tempo = require(Client.fx.Tempo)
local Husk = require(script.Parent.Husk)
local Props = require(script.Parent.Props)
local Finishers = {}
-- foot: the floor under the loser, looking away from the winner. look: what the camera follows.
type Scene = { h: Husk.Husk, foot: CFrame, at: Vector3, home: CFrame, look: Vector3, far: number }
-- turn: 1 = seen from beyond the loser, the winner small behind; -1 = from the winner's side
type Finisher = { time: number, far: number, turn: number, play: (Scene) -> () }
local V, C, CF, A, M = Vector3.new, Color3.fromRGB, CFrame.new, CFrame.Angles, Enum.Material
local BALL, TUBE, PI, UPWARD, rnd = Enum.PartType.Ball, Enum.PartType.Cylinder, math.pi, Grand.UPWARD, math.random
local UP = Vector3.yAxis
local WHITE = C(255, 255, 255)
local HIDDEN = 90 -- seconds: longer than any results screen
local function out(k: number): number return 1 - (1 - k) ^ 3 end
local function smooth(k: number): number k = math.clamp(k, 0, 1); return k * k * (3 - 2 * k) end
local function span(k: number, a: number, b: number): number return math.clamp((k - a) / (b - a), 0, 1) end
local function up(at: Vector3): CFrame return CF(at) * UPWARD end
local function ball(size: number, color: Color3, material: Enum.Material, clear: number?): Part
	local p = Grand.part(V(size, size, size), color, material, BALL)
	p.Transparency, p.Parent = clear or 0, Props.folder
	return p
end
-- Motes of one colour thrown from a place.
local function motes(at: CFrame, n: number, color: { Color3 }, size: number, speed: number, spread: number, fall: number, life: number, tex: string?)
	Grand.burst(at, n, { tex = tex or "dot", color = color, size = { size, size * 0.7, 0 }, life = { life * 0.5, life }, speed = { speed * 0.3, speed }, spread = spread, fall = V(0, fall, 0), drag = 1.2, turn = 120, glow = 0.8 })
end

local stands: { Props.Thing } = {} -- what stays until the next fight
local ALL: { [string]: Finisher } = {
	Statue = { time = 1.7, far = 12, turn = 1, play = function(s) -- stone climbs from the feet to the hair; a plinth lifts what is left
		table.sort(s.h.bits, function(a, b) return a.p.Position.Y < b.p.Position.Y end)
		local low, high = s.at.Y, s.at.Y + 5.4
		for _, b in s.h.bits do
			Tempo.after(0.1 + 0.55 * math.clamp((b.p.Position.Y - low) / (high - low), 0, 1), function()
				s.h.coat(C(158, 152, 142):Lerp(C(134, 128, 120), rnd()), M.Slate, nil, b)
				Grand.smoke(CF(b.p.Position), 1, 0.9, 4, 180, 0.5, C(180, 172, 158))
			end)
		end
		Tempo.after(0.66, function() for _, d in s.h.model:GetChildren() do if d:IsA("Clothing") then d:Destroy() end end; Sfx.play("EarthHeavy", s.at) end)
		local plinth = Props.thing()
		plinth.add(V(4.6, 0.7, 4.6), CF(0, 0.35, 0), C(112, 104, 94), M.Slate)
		plinth.add(V(3.8, 1.1, 3.8), CF(0, 1.15, 0), C(140, 132, 120), M.Slate)
		plinth.add(V(4.2, 0.3, 4.2), CF(0, 1.75, 0), C(160, 150, 134), M.Slate)
		plinth.add(V(2.2, 0.6, 0.12), CF(0, 1.1, 1.92), C(220, 176, 84), M.Metal)
		plinth.set(CF(s.at - UP * 3) * s.foot.Rotation, 1)
		Tempo.after(0.72, function()
			Sfx.play("Pillar", s.at)
			Fx.kick(0.6)
			Grand.smoke(up(s.at), 9, 2.4, 14, 85, 0.9, C(176, 164, 146))
			Tempo.run(0.34, function(k)
				local y = 1.9 * out(k)
				plinth.set(CF(s.at + UP * (y - 1.9)) * s.foot.Rotation, 1)
				s.h.set(s.home + UP * y)
				s.look = s.at + UP * (3 + y * 0.7)
			end)
		end)
		Tempo.after(1.3, function() motes(CF(s.at + UP * 6.4), 3, { WHITE, C(255, 236, 180) }, 1.7, 2, 180, 0, 0.7, "star") end)
		table.insert(stands, plinth)
	end },
	WashedAway = { time = 2, far = 22, turn = -1, play = function(s) -- a great wave takes the loser along
		local from = s.foot * CF(0, 0, 13)
		Sfx.play("WaterUlt", s.at)
		Forms.tide(from, 18, 11, 46, 2.1, 0.1)
		Tempo.after(0.62, function() Fx.kick(1); Sfx.play("WaterHeavy", s.at) end)
		Tempo.run(2.1, function(k)
			-- The same run as Forms.tide's, so that the body rides just ahead of the crest.
			local gone = 46 * math.clamp((k - 0.1) / 0.9, 0, 1) ^ 1.4 - 15.5
			local ride = math.max(0, gone)
			local lift = 7 * smooth(ride / 6)
			local cf = s.foot * CF(math.sin(k * 9) * 1.2 * smooth(ride / 6), 3 + lift, -ride)
			s.h.set(if ride > 0 then CF(cf.Position) * s.home.Rotation * A(math.sin(k * 14) * 0.5 + 1.2 * smooth(ride / 6), k * 5 * smooth(ride / 6), math.sin(k * 11) * 0.5) else s.home)
			s.h.clear(span(k, 0.86, 1))
			s.look = s.foot * V(0, 4, -ride * 0.5)
		end)
	end },
	LanternRise = { time = 2.2, far = 16, turn = 1, play = function(s) -- carried off gently under a sky of paper lanterns
		Sky.dim(0.16, 2)
		Sfx.play("SolarRing", s.at, 1.5, 0.35)
		local lamps = {}
		for i = 0, Quality.n(12) do
			local o, size = Props.thing(), if i == 0 then 2.6 else 0.9 + rnd() * 0.6
			o.add(V(size, size * 1.1, size), CF(), C(255, 190, 104), M.Neon, nil, 0.12)
			o.add(V(size * 1.08, size * 0.1, size * 1.08), CF(0, size * 0.55, 0), C(150, 54, 40), M.Fabric)
			o.add(V(size * 1.08, size * 0.1, size * 1.08), CF(0, -size * 0.55, 0), C(150, 54, 40), M.Fabric)
			o.add(V(size * 0.1, size * 0.7, size * 0.1), CF(0, -size * 0.9, 0), C(214, 70, 54), M.Fabric)
			local a, r = i * 2.4, 3 + rnd() * 6
			lamps[i + 1] = { o = o, x = if i == 0 then 0 else math.cos(a) * r, z = if i == 0 then 0 else math.sin(a) * r, y = if i == 0 then 6.6 else rnd() * 3 - 1, lag = if i == 0 then 0.12 else rnd() * 0.3, sway = rnd() * 6 }
		end
		Grand.light(s.at + UP * 6, C(255, 180, 96), 26, 1.6, 2.2)
		Tempo.run(3, function(k)
			local t = k * 3
			for i, l in lamps do
				local u = math.max(0, t - l.lag)
				local rise = 1.1 * u * u * (if i == 1 then 1 else 1.15)
				l.o.set(CF(s.at + V(l.x + math.sin(t * 1.6 + l.sway) * 0.4, l.y + 0.8 + rise, l.z)) * A(0, l.sway, math.sin(t * 1.9 + l.sway) * 0.09), smooth(u * 3) * (1 - span(k, 0.86, 1)))
			end
			local lift = 1.1 * math.max(0, t - 0.12) ^ 2 * smooth((t - 0.3) * 2)
			s.h.set(CF(0, lift, 0) * s.home * A(-0.25 * smooth(t * 1.5), 0, math.sin(t * 1.9) * 0.09))
			s.h.clear(span(k, 0.72, 0.86))
			s.look = s.at + UP * (3 + math.min(lift * 0.8, 9))
		end, function() for _, l in lamps do l.o.stop() end end)
	end },
	WhirlwindLift = { time = 2.1, far = 17, turn = 1, play = function(s) -- round and round, and then only a twinkle
		Sfx.play("AirUlt", s.at)
		local twist = Forms.twist(s.at, "Air", 5, 15, 1.7)
		Grand.smoke(up(s.at), 10, 3, 18, 85, 1, C(196, 186, 166))
		Grand.debris(s.at, 8, 4, 14, 1)
		Tempo.run(1.35, function(k)
			local a, r = 2 + k * k * 26, 2.6 * math.sin(math.min(1, k * 1.3) * PI * 0.62)
			local p = V(math.cos(a) * r, 11 * smooth(k), math.sin(a) * r)
			s.h.set((s.home + p * smooth(k * 4)) * A(k * 1.2, k * k * 30, k))
			s.look = s.at + UP * (3 + 6 * smooth(k))
		end, function()
			twist.stop()
			Sfx.play("rush", s.at, 1.2)
			local from = s.at + UP * 12
			local far = s.foot.LookVector * 60 + UP * 46
			Grand.shock(CFrame.lookAt(from, from + far), "Air", 10, 0.35)
			Tempo.run(0.42, function(k)
				local p = from + far * k
				s.h.set(CF(p) * A(k * 9, k * 7, 0))
				s.look = from + far * k * 0.8
			end, function()
				s.h.clear(1)
				Sfx.play("parry", nil, 1.7, 0.6)
				Grand.burst(CF(from + far), 1, { tex = "star", color = { WHITE }, size = { 0, 15, 0 }, life = { 0.7 }, speed = { 0 }, turn = 200, bright = 3 })
			end)
		end)
	end },
	Fireworks = { time = 2.3, far = 26, turn = 1, play = function(s) -- goes up with a whistle
		local tints = { { C(255, 236, 170), C(255, 120, 60) }, { C(226, 246, 255), C(70, 160, 255) }, { C(236, 255, 214), C(110, 214, 96) }, { C(255, 232, 250), C(236, 96, 186) }, { C(255, 250, 220), C(255, 206, 84) } }
		Sfx.play("EmberRush", s.at, 1.35)
		Sky.dim(0.14, 2.2)
		Grand.smoke(up(s.at), 10, 2.4, 16, 80, 1, C(200, 190, 180))
		local high = 19
		local function pop(at: Vector3, tint: { Color3 }, size: number)
			Sfx.play("FlareBurst", at, 1.25)
			Grand.light(at, tint[2], 50, 2.4, 0.6)
			Grand.burst(CF(at), 2, { tex = "glow", color = { tint[1], tint[2] }, size = { size * 0.3, size, size * 0.4 }, clear = { 0.2, 0.6, 1 }, life = { 0.35 }, speed = { 0 } })
			Grand.burst(CF(at), 46, { tex = "dot", color = { tint[1], tint[2], tint[2] }, size = { 0.5, 0.42, 0 }, life = { 0.9, 1.4 }, speed = { size * 1.9, size * 2.6 }, spread = 180, drag = 2.4, fall = V(0, -7, 0), squash = 1.4, facing = "along", glow = 0.6 })
			Grand.burst(CF(at), 16, { tex = "star", color = { tint[1], tint[2] }, size = { 0, 1.5, 0 }, life = { 0.8, 1.7 }, speed = { size * 0.5, size * 1.8 }, spread = 180, drag = 2.4, fall = V(0, -5, 0), turn = 200 })
		end
		local tail = ball(0.4, WHITE, M.Neon, 1)
		local fire = Grand.emitter(tail, { tex = "dot", color = { WHITE, C(255, 206, 110), C(255, 110, 40) }, size = { 0.45, 0.3, 0 }, life = { 0.3, 0.8 }, speed = { 2, 9 }, spread = 40, rate = 120 * Quality.level / 3, fall = V(0, -20, 0) })
		Tempo.run(0.85, function(k)
			local go = k ^ 1.8
			local p = s.home + V(math.sin(k * 22) * 0.5, high * go, 0)
			s.h.set(p * A(0, k * 16, 0))
			tail.CFrame = p * CF(0, -3, 0)
			s.look = s.at + UP * (3 + high * go * 0.8)
		end, function()
			fire.Enabled = false
			Tempo.clean(tail, 1)
			s.h.clear(1)
			local mid = s.at + UP * (high + 3)
			pop(mid, tints[5], 15)
			Fx.kick(0.8)
			local right = s.foot.RightVector
			for i, at in { mid + right * 11 - UP * 3, mid - right * 11 + UP * 1, mid + right * 5 + UP * 7, mid - right * 4 - UP * 6 } do Tempo.after(0.2 * i, function() pop(at, tints[i], 10) end) end
		end)
	end },
	Bubble = { time = 2.2, far = 14, turn = 1, play = function(s) -- floats off, and the bubble bursts
		Sfx.play("TideShell", s.at)
		local skin = ball(1, C(170, 226, 255), M.Glass, 0.62)
		skin.Reflectance = 0.18
		local shine = { ball(1, WHITE, M.Neon, 0.2), ball(1, WHITE, M.Neon, 0.3) }
		local rim = Grand.emitter(Grand.spot(skin), { tex = "ring", color = { C(230, 250, 255), C(255, 200, 240), C(160, 220, 255) }, size = { 8.6, 8.9 }, clear = { 1, 0.35, 1 }, life = { 0.7 }, rate = 5, lock = true, turn = 40, glow = 0.5 })
		Tempo.run(1.55, function(k)
			local open, t = out(math.min(1, k * 4)), k * 1.55
			local size = 7.6 * open
			local p = s.at + V(math.sin(t * 2.6) * 0.7, 3.1 + 7.5 * smooth(k * 1.1 - 0.1), 0)
			local wob = math.sin(t * 13) * 0.05
			skin.Size, skin.CFrame = V(size, size, size) * (1 + wob * 0.6), CF(p)
			for i, b in shine do
				b.Size = V(1, 1, 1) * (if i == 1 then 0.9 else 0.45) * open
				b.CFrame = CFrame.lookAt(p, workspace.CurrentCamera.CFrame.Position) * CF((if i == 1 then -0.22 else -0.3) * size, (if i == 1 then 0.27 else 0.13) * size, -0.36 * size)
			end
			s.h.set(CF(p) * s.home.Rotation * A(-0.5 * open + math.sin(t * 2) * 0.2, t * 1.1, 0.35 * math.sin(t * 1.6)))
			s.look = p
		end, function()
			local p = skin.Position
			rim.Enabled, skin.Transparency = false, 1
			Tempo.clean(skin, 0.8)
			for _, b in shine do b:Destroy() end
			Sfx.play("snap", p, 1.3)
			Sfx.play("WaterSwing", p, 1.3)
			motes(CF(p), 40, { WHITE, C(150, 220, 255) }, 0.42, 26, 180, -34, 1)
			Grand.burst(CF(p), 2, { tex = "ring", color = { WHITE, C(150, 220, 255) }, size = { 6, 11 }, clear = { 0.2, 1 }, life = { 0.25 }, speed = { 0 } })
			local from = CF(p) * (s.h.bits[1].p.CFrame * s.h.bits[1].at:Inverse()).Rotation
			local lie = CF(s.at + UP * 0.7) * s.foot.Rotation * A(PI / 2, 0, 0)
			local drop = 0.42
			Tempo.run(drop, function(k)
				s.h.set(CF(p:Lerp(lie.Position, k * k)) * from.Rotation:Lerp(lie.Rotation, k))
				s.look = p:Lerp(s.at + UP * 2, k * k)
			end, function()
				Sfx.play("thump", s.at)
				Fx.kick(0.4)
				Grand.smoke(up(s.at), 6, 1.8, 11, 85, 0.6, C(170, 156, 136))
			end)
		end)
	end },
	Sunbeam = { time = 2.2, far = 15, turn = 1, play = function(s) -- called up into the light
		Sfx.play("SolarRing", s.at, 1.1, 0.7)
		Sky.dim(0.1, 1.8)
		local gold = { C(255, 252, 232), C(255, 226, 150), C(255, 186, 90) }
		local shafts = {}
		for i, w in { 7.2, 4.6, 2.2 } do
			local p = Grand.part(V(90, w, w), gold[4 - i], M.Neon, TUBE)
			p.Transparency, p.Parent = 1, Props.folder
			shafts[i] = { p = p, w = w }
		end
		local glow = Grand.holder(up(s.at))
		local dust = Grand.emitter(glow, { tex = "star", color = { WHITE, gold[2] }, size = { 0, 0.9, 0 }, life = { 0.8, 1.5 }, speed = { 5, 13 }, spread = 22, rate = 34 * Quality.level / 3, turn = 120 })
		glow.Size = V(6, 6, 0.1)
		Grand.burst(CF(s.at + UP * 0.2) * UPWARD, 3, { tex = "ring", color = { WHITE, gold[3] }, size = { 1, 11, 14 }, clear = { 0.1, 0.4, 1 }, life = { 0.5, 1 }, speed = { 0.02 }, facing = "flat" })
		Grand.light(s.at + UP * 4, gold[2], 34, 2.4, 2.2)
		Tempo.run(2.15, function(k)
			local open = out(math.min(1, k * 6)) * (1 - span(k, 0.84, 1) ^ 2)
			for i, x in shafts do
				local w = x.w * open * (1 + math.sin(k * 40 + i) * 0.03)
				x.p.Size, x.p.CFrame = V(90, w, w), CF(s.at + UP * 45) * A(0, 0, PI / 2)
				x.p.Transparency = 1 - ({ 0.14, 0.2, 0.34 })[i] * open
			end
			local lift = 10 * smooth((k - 0.18) / 0.72) ^ 1.3
			s.h.set((s.home + UP * lift) * A(-0.35 * smooth(k * 3), k * 2.4, 0))
			s.look = s.at + UP * (3 + lift * 0.7)
			s.h.clear(span(k, 0.55, 0.82))
		end, function() dust.Enabled = false; for _, x in shafts do x.p:Destroy() end; Tempo.clean(glow, 1.6) end)
		Tempo.after(0.75, function() s.h.coat(gold[2], M.Neon) end)
		for i = 0, 6 do Tempo.after(0.95 + i * 0.12, function() local b = s.h.bits[1]; motes(CF(b.p.Position + V((rnd() - 0.5) * 2, rnd() * 4, 0)), 9, gold, 0.32, 7, 180, 9, 1) end) end
	end },
	---------------------------------------------------------------- From the Guardians
	Foxfire = { time = 2.1, far = 13, turn = 1, play = function(s) -- the Ember Fox's little lights gather, and take the loser with them
		local fire = { C(255, 246, 214), C(255, 176, 74), C(214, 66, 24) }
		Sfx.play("FireGather", s.at)
		Sky.dim(0.12, 1.8)
		local lights = {}
		for i = 1, 7 do
			local b = ball(0.62, fire[1], M.Neon)
			Grand.emitter(b, { tex = "flame", color = fire, size = { 1, 1.5, 0.2 }, clear = { 0.1, 0.35, 1 }, life = { 0.25, 0.5 }, rate = 34 * Quality.level / 3, speed = { 0, 1.5 }, spread = 180, fall = V(0, 9, 0), turn = 160, bright = 1.8 })
			lights[i] = b
		end
		Tempo.run(1.05, function(k)
			for i, b in lights do
				local a = i / 7 * PI * 2 + k * k * 9
				local r = 7 * (1 - k * k * k) + 0.4
				b.CFrame = CF(s.at + V(math.cos(a) * r, 1 + 2.4 * k + math.sin(a * 2 + k * 6) * 0.8 * (1 - k), math.sin(a) * r))
			end
			s.h.set(s.home * CF(0, math.sin(k * PI * 0.5) * 0.9, 0) * A(-0.2 * k, 0, 0))
			s.look = s.at + UP * 3
		end, function()
			for _, b in lights do b.Transparency = 1; for _, e in b:GetDescendants() do if e:IsA("ParticleEmitter") then e.Enabled = false end end; Tempo.clean(b, 0.8) end
			s.h.coat(fire[2], M.Neon)
			Sfx.play("FlareBurst", s.at)
			Fx.kick(1)
			Grand.pillar(s.at, "Fire", 2.6, 26, 0.7)
			Grand.shock(up(s.at + UP * 0.2), "Fire", 22, 0.5)
			motes(up(s.at + UP * 2), 44, fire, 0.4, 24, 60, 12, 1.5)
			Tempo.run(0.45, function(k) s.h.clear(k); s.h.coat(fire[2]:Lerp(C(70, 40, 40), k), M.Neon) end)
			-- What is left looks like a fox for a moment: two ears and a face of flame.
			for _, e in { { -1.3, 6.6, 1.5 }, { 1.3, 6.6, 1.5 }, { 0, 4.6, 3 }, { 0, 3.4, 1.4 } } do
				Grand.burst(s.foot * CF(e[1], e[2], 0) * UPWARD, 5, { tex = "flame", color = fire, size = { e[3], e[3] * 1.6, 0.3 }, clear = { 0.2, 0.4, 1 }, life = { 0.6, 1 }, speed = { 1, 3 }, spread = 20, fall = V(0, 3, 0), turn = 40, bright = 1.6 })
			end
		end)
	end },
	Shatter = { time = 2, far = 13, turn = 1, play = function(s) -- the Frost Stag's cold: still, white, and then in pieces
		Sfx.play("WaterGather", s.at)
		for _, b in s.h.bits do
			Tempo.after(0.05 + rnd() * 0.4, function()
				s.h.coat(C(190, 232, 255):Lerp(C(130, 196, 246), rnd()), M.Ice, 0.12, b)
				motes(CF(b.p.Position), 2, { WHITE, C(180, 226, 255) }, 0.5, 4, 180, -3, 0.7, "star")
			end)
		end
		Tempo.after(0.25, function() Forms.ring(s.at, "Water", 9, 3.4, 3.6, 0.35, 0.95); Sfx.play("FrostLanceEnd", s.at, 0.9) end)
		Grand.burst(up(s.at + UP * 0.3), 14, { tex = "smoke", color = { WHITE, C(180, 224, 250) }, size = { 2, 4.5, 6 }, clear = { 0.6, 0.7, 1 }, life = { 1.2, 2 }, speed = { 3, 9 }, spread = 88, drag = 2, turn = 30, glow = 0.2 })
		Tempo.run(1.18, function(k) s.h.set(s.home * CF(math.sin(k * 160) * 0.05 * span(k, 0.8, 1), 0, 0)); s.look = s.at + UP * 3 end, function()
			Sfx.play("shatter", s.at)
			Sfx.play("slam", s.at, 1.2)
			Fx.kick(1.2)
			Grand.shock(up(s.at + UP * 0.3), "Water", 24, 0.5)
			motes(CF(s.at + UP * 3), 46, { WHITE, C(150, 214, 255) }, 0.4, 36, 180, -40, 1.1)
			local shards = {}
			for _, b in s.h.bits do
				b.p.Transparency = 1
				local size = b.p.Size
				for _ = 1, if size.Magnitude > 1.6 then 3 else 1 do
					local p = Instance.new("WedgePart")
					p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
					local g = math.min(1, size.Magnitude * 0.4)
					p.Size, p.Color, p.Material, p.Transparency = V(0.3 + rnd() * 0.4, 0.5 + rnd() * 0.8, 0.4 + rnd() * 0.5) * g, C(204, 238, 255):Lerp(C(120, 192, 246), rnd()), M.Ice, 0.08
					p.Parent = Props.folder
					local from = (b.p.CFrame * CF((rnd() - 0.5) * size.X, (rnd() - 0.5) * size.Y, (rnd() - 0.5) * size.Z)).Position
					local away = (from - s.at - UP * 2) * V(1, 0.6, 1)
					table.insert(shards, { p = p, from = from, v = (if away.Magnitude > 0.1 then away.Unit else UP) * (12 + rnd() * 16) + UP * (8 + rnd() * 12), spin = V(rnd(), rnd(), rnd()) * 14, rest = 0.15 + rnd() * 0.15 })
				end
			end
			Tempo.run(2.4, function(k)
				local t = k * 2.4
				for _, x in shards do
					local fall = 34
					local ground = (x.v.Y + math.sqrt(math.max(0, x.v.Y ^ 2 + 4 * fall * (x.from.Y - s.at.Y)))) / (2 * fall)
					local u = math.min(t, ground)
					x.p.CFrame = CF(x.from + V(x.v.X * u, x.v.Y * u - fall * u * u + x.rest, x.v.Z * u)) * A(x.spin.X * u, x.spin.Y * u, x.spin.Z * u)
					x.p.Transparency = 0.08 + 0.92 * span(k, 0.7, 1)
				end
			end, function() for _, x in shards do x.p:Destroy() end end)
		end)
	end },
	Sinkhole = { time = 2.1, far = 14, turn = 1, play = function(s) -- the Sand Wyrm was underneath all along
		local sand, dark = C(226, 190, 128), C(120, 90, 58)
		Sfx.play("EarthGather", s.at)
		local hole = Props.thing()
		for i = 0, 4 do hole.add(V(0.12 + i * 0.03, 10 - i * 2, 10 - i * 2), CF(0, 0.05, 0) * A(0, 0, PI / 2), sand:Lerp(dark, i / 4 * 1.1), M.Sand, TUBE) end
		-- Ridges that run round and in: the pull is seen, not only the disc.
		local ridges = {}
		for i = 1, Quality.n(14) do
			local p = Grand.part(V(1.7, 0.35, 0.5), sand:Lerp(dark, rnd() * 0.5), M.Sand)
			p.Parent = Props.folder
			ridges[i] = { p = p, lag = i / 14 }
		end
		Tempo.run(1.45, function(k)
			local open = out(math.min(1, k * 3)) * (1 - 0.9 * span(k, 0.9, 1))
			hole.set(CF(s.at), open)
			for i, r in ridges do
				local u = (k * 2 + r.lag) % 1
				local a, far = i * 2.4 + u * 5, 5.2 * (1 - u) * open
				r.p.CFrame = CF(s.at + V(math.cos(a) * far, 0.08, math.sin(a) * far)) * A(0, -a - PI / 2, 0)
				r.p.Size = V(1.7, 0.35, 0.5) * math.max(0.05, open * (1 - u * 0.6))
			end
			local down = 6.4 * smooth((k - 0.12) / 0.7) ^ 1.4
			s.h.set((s.home - UP * down) * A(math.sin(k * 24) * 0.07, k * k * 11, math.sin(k * 19) * 0.1))
			if k > 0.84 then s.h.clear(1) end
			s.look = s.at + UP * (2.8 - 1.4 * k)
		end, function() for _, r in ridges do r.p:Destroy() end; hole.stop() end)
		for i = 0, 9 do Tempo.after(i * 0.12, function() Grand.smoke(up(s.at + V((rnd() - 0.5) * 7, 0.2, (rnd() - 0.5) * 7)), 2, 1.8, 6, 70, 0.8, sand) end) end
		Tempo.after(1.42, function() -- and it says thank you
			Sfx.play("Undertow", s.at, 0.8)
			Fx.kick(0.9)
			Grand.burst(up(s.at), 40, { tex = "dot", color = { sand, C(190, 146, 90) }, size = { 0.34, 0.2 }, life = { 0.7, 1.2 }, speed = { 20, 46 }, spread = 16, fall = V(0, -62, 0), glow = 0 })
			Grand.smoke(up(s.at), 14, 3.4, 26, 26, 1.1, sand)
			Grand.shock(up(s.at + UP * 0.2), "Earth", 16, 0.45)
		end)
	end },
	Thunderclap = { time = 2, far = 15, turn = 1, play = function(s) -- three strikes from the Thunder Roc's own cloud
		Sky.dim(0.2, 1.7, 0.4)
		Sfx.play("AirGather", s.at)
		Grand.burst(CF(s.at + UP * 25), 16, { tex = "smoke", color = { C(74, 80, 108), C(40, 44, 66) }, size = { 7, 13, 15 }, clear = { 1, 0.25, 1 }, life = { 1.8, 2.3 }, speed = { 1, 7 }, spread = 180, drag = 1.6, turn = 24, glow = 0 })
		local function strike(at: Vector3, wide: number)
			local from = at + V((rnd() - 0.5) * 12, 26, (rnd() - 0.5) * 12)
			Forms.bolt(from, at, wide, 0.34, 3)
			Sfx.play("snap", at, 0.8)
			Sfx.play("FlareBurst", at, 0.7)
			Grand.light(at + UP * 3, C(196, 206, 255), 44, 3, 0.35)
			Grand.shock(up(at + UP * 0.2), "Air", 13 * wide, 0.35)
			motes(up(at + UP * 0.4), 18, { WHITE, C(180, 190, 255) }, 0.34, 34, 80, -50, 0.8)
			Fx.kick(0.5 * wide)
		end
		Tempo.after(0.4, function() strike(s.at + s.foot.RightVector * 4.4, 0.8) end)
		Tempo.after(0.66, function() strike(s.at - s.foot.RightVector * 4.2 + s.foot.LookVector * 2, 0.8) end)
		Tempo.after(1, function()
			s.h.coat(C(236, 240, 255), M.Neon)
			strike(s.at + UP * 5.6, 1.9)
			strike(s.at, 1.4)
			Grand.cracks(s.at + UP * 0.1, "Air", 7, 8, 1.4)
		end)
		Tempo.after(1.14, function() s.h.coat(C(138, 144, 172), M.Slate) end)
		Tempo.run(1, function(k) s.h.set(s.home * CF(0, 0.5 * smooth(k), 0)); s.look = s.at + UP * 3.4 end, function()
			Tempo.run(0.3, function(k) s.h.set(s.home * CF(math.sin(k * 40) * 0.14, 0.5, 0)) end, function()
				-- Stiff as a board, all the way to the floor, smoking.
				local feet = s.home * CF(0, -3, 0)
				Tempo.run(0.4, function(k) s.h.set(feet * CF(0, 0.5 * (1 - k), 0) * A(PI / 2 * k * k, 0, 0) * CF(0, 3, 0)) end, function()
					Sfx.play("thump", s.at)
					for i = 0, 5 do Tempo.after(i * 0.3, function() Grand.smoke(up(s.at + s.foot.LookVector * -(1 + i % 3 * 1.6) + UP * 0.8), 2, 1.1, 5, 20, 1.2, C(66, 62, 70)) end) end
				end)
			end)
		end)
	end },
}
Finishers.All = ALL

local gone: { [Model]: boolean } = {}
local husks: { Husk.Husk } = {}
function Finishers.free()
	for m in gone do Aura.fade(m, 0) end
	table.clear(gone)
	for _, h in husks do h.stop() end
	table.clear(husks)
	for _, t in stands do t.stop() end
	table.clear(stands)
end
-- The loser is wanted again (an emote after the match): its own body comes back.
function Finishers.back(m: Model) if gone[m] then Finishers.free() end end
function Finishers.play(id: string, winner: Model, loser: Model, floor: number): boolean
	local f = ALL[id]
	local root, by = loser:FindFirstChild("HumanoidRootPart") :: BasePart?, winner:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not f or not root or not by then return false end
	local h = Husk.of(loser, Props.folder)
	if not h then return false end
	table.insert(husks, h)
	Aura.fade(loser, HIDDEN)
	gone[loser] = true
	local at = V(root.Position.X, floor, root.Position.Z)
	local away = (root.Position - by.Position) * V(1, 0, 1)
	away = if away.Magnitude > 0.1 then away.Unit else by.CFrame.LookVector
	-- Whatever pose the blow left it in, the copy starts there and comes upright while it is taken.
	local s: Scene = { h = h, foot = CFrame.lookAt(at, at + away), at = at, home = CF(at + UP * 3) * (CFrame.lookAt(Vector3.zero, -away)).Rotation, look = root.Position, far = f.far }
	local stood = root.CFrame
	Tempo.run(0.18, function(k) h.set(stood:Lerp(s.home, k)) end)
	-- The camera stands to one side, the winner at the edge of the picture, and follows what happens.
	local seen = s.look
	Director.play(function(k)
		seen = seen:Lerp(s.look, 0.12)
		local a = f.turn * (0.35 + k * 0.45)
		local side = s.foot.RightVector * math.cos(a) + s.foot.LookVector * math.sin(a)
		return V(seen.X, s.at.Y + 2.6 + (seen.Y - s.at.Y) * 0.35, seen.Z) + side * s.far, seen, 0, 0
	end, f.time + 1.2, 8, 0.2, 0.4)
	Fx.kick(1)
	Tempo.slow(0.25, 0.22)
	-- A finisher has colours of its own, whatever theme the winner wears.
	Tempo.after(0.18, function() Palette.with(nil, nil, function() f.play(s) end) end)
	return true
end
return Finishers
