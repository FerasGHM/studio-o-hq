--!strict
-- The great version of each move: what the arena sees when it lands. Any move without an
-- entry here falls back to its smaller look in MoveFx.
local Grand = require(script.Parent.Grand)
local Aura = require(script.Parent.Aura)
local Sky = require(script.Parent.Sky)
local Tempo = require(script.Parent.Tempo)
local Anim = require(script.Parent.Anim)
local Acts = require(script.Parent.Acts)
local Fx = require(script.Parent.Fx)
local Director = require(script.Parent.Director)
local Palette = require(script.Parent.Palette)
local Card = require(script.Parent.Card)
local MoveFx = require(script.Parent.MoveFx)
local Cine = require(script.Parent.Cine)
local Wind = require(script.Parent.Wind)
local Sfx = require(script.Parent.Sfx)
local Storm = require(script.Parent.Storm)
local Scars = require(script.Parent.Scars)
local Players = game:GetService("Players")
local Epic = {}
local UPWARD = Grand.UPWARD
local V = Vector3.new
-- ahead: studs in front where the move comes down (rules/Moves.ahead, or its usual range); foes: the
-- living enemies' bodies. Both are given by Show for a move that lands; an answer has neither.
export type Ctx = { cf: CFrame, foot: CFrame, model: Model, root: BasePart, element: string, ahead: number?, foes: { Model }? }
-- Looks an element may give for things Show draws itself. Each is optional:
--   wallLate(look, at)             a cell of a wall that rises a moment after the others
--   wallChip(look, at, back, floorY)  a blow stopped by a standing wall; back points at the striker
Epic.Extra = {} :: { [string]: (...any) -> () }

local folder = Instance.new("Folder")
folder.Name = "Epic"
folder.Parent = workspace

-- Fire left on the floor after a blow: low enough to see the legs of whoever stands in it.
function Epic.burn(at: Vector3, el: string, r: number, time: number)
	local p = Grand.part(V(r * 1.5, 0.1, r * 1.5), Color3.new(), Enum.Material.Plastic)
	p.Transparency, p.CFrame, p.Parent = 1, CFrame.new(at), folder
	local ink = Grand.INK[el]
	local e = Grand.emitter(p, { tex = if el == "Fire" then "flame" else "smoke", color = { ink[1], ink[2], ink[4] }, size = { 0.45, 1.1, 0.15 }, clear = { 0.4, 0.15, 1 }, life = { 0.3, 0.55 }, speed = { 0.6, 1.8 }, spread = 8, rate = math.min(36, 4.5 * r), turn = 90, fall = V(0, 1, 0), bright = 2.2, front = -1.5, glow = if el == "Earth" then 0 else 1 })
	e.EmissionDirection = Enum.NormalId.Top
	Tempo.after(time, function() e.Enabled = false; Tempo.clean(p, 0.9) end)
end
-- A blade of the element: two crescents, one hot and thin, one wide, that open and fly.
function Epic.blade(cf: CFrame, el: string, reach: number, wide: number, time: number, fly: number?)
	local ink = Grand.INK[el]
	local host = Grand.holder(cf)
	local a = Grand.spot(host, CFrame.fromMatrix(V(-reach * 0.85, 0, 0), -Vector3.zAxis, Vector3.xAxis))
	local b = Grand.spot(host, CFrame.fromMatrix(V(reach * 0.85, 0, 0), Vector3.zAxis, Vector3.xAxis))
	local tex = if el == "Fire" then "flame" else "smoke"
	local set = {
		{ Grand.ribbon(host, a, b, "glow", { ink[3], ink[4] }, 1, 1, 0.5, 0, 400, 1.6), 2.1 },
		{ Grand.ribbon(host, a, b, tex, { ink[2], ink[3] }, 1, 1, 0, 3, reach * 1.2, 3), 1.25 },
		{ Grand.ribbon(host, a, b, "solid", { ink[2] }, 1, 1, 0, 0, 1, 1.3), 0.34 },
		{ Grand.ribbon(host, a, b, "solid", { ink[1] }, 1, 1, 0, 0, 1, 1.6), 0.15 },
	}
	for _, s in set do s[1].CurveSize0, s[1].CurveSize1, s[1].Segments = reach * 1.15, reach * 1.15, 18 end
	Tempo.run(time, function(k)
		host.CFrame = cf * CFrame.new(0, 0, -(fly or 2) * (1 - (1 - k) ^ 2))
		local head, tail = math.clamp(k * 3, 0.03, 1), math.clamp((k - 0.35) / 0.65, 0, 0.98)
		local swell = wide * math.sin(math.pi * math.clamp(k * 0.9 + 0.12, 0, 1))
		for i, s in set do
			s[1].Width0, s[1].Width1 = swell * s[2] * 0.5, swell * s[2]
			local keys = { NumberSequenceKeypoint.new(0, 1) }
			local solid = if i == 1 or i == 3 then 0.5 else 0
			if tail > 0.02 and tail < head - 0.06 then table.insert(keys, NumberSequenceKeypoint.new(tail, 1)) end
			local mid = math.clamp((tail + head) / 2 + 0.02, 0.03, 0.96)
			table.insert(keys, NumberSequenceKeypoint.new(mid, solid + (1 - solid) * tail))
			if head < 0.95 and head > mid + 0.01 then table.insert(keys, NumberSequenceKeypoint.new(head, 1)) end
			table.insert(keys, NumberSequenceKeypoint.new(1, 1))
			s[1].Transparency = NumberSequence.new(keys)
		end
	end, function() host:Destroy() end)
	Grand.sparks(cf, el, 10, reach * 9, 70, 20, 0.5)
end
-- Rings along a line, as when something breaks through the air.
function Epic.pierce(cf: CFrame, el: string, n: number, gap: number, size: number)
	for i = 0, n - 1 do Tempo.after(i * 0.035, function() Grand.shock(cf * CFrame.new(0, 0, -i * gap), el, size * (1 - i * 0.12), 0.3, 0.05) end) end
end
-- Eruptions that march away along a line.
function Epic.march(foot: CFrame, el: string, n: number, first: number, gap: number, r: number, height: number)
	for i = 0, n - 1 do
		Tempo.after(i * 0.055, function()
			local at = (foot * CFrame.new(0, 0, -first - i * gap)).Position
			Grand.pillar(at, el, r * (0.7 + i * 0.16), height * (0.6 + i * 0.2), 0.5)
			Grand.debris(at, 4, r, 18, nil, el)
		end)
	end
end

local LOOK: { [string]: (Ctx) -> () } = {
	-- Only seen when it catches nobody: the scene sweeps it away.
	Tempest = function(c)
		local look = Palette.of("Air", c.model)
		local at = c.foot.Position + c.cf.LookVector * 7
		local s = Storm.rise(look, at, 9, 22)
		Tempo.after(0.45, function() s.pull(0.15) end)
		Tempo.after(0.62, s.burst)
		Wind.haze(look, at, 9, 6)
	end,
	GustPalm = function(c) Wind.palm(Palette.of(c.element, c.model), c.cf, c.foot, c.cf.LookVector * V(1, 0, 1)) end,
	FireStrike1 = function(c)
		Grand.body(c.cf * CFrame.new(0.4, 0.3, -2.2), "Fire", 9, 2, 46, 12, 0.3)
		Grand.shock(c.cf * CFrame.new(0.4, 0.3, -3), "Fire", 5, 0.22, 0.1)
		Grand.sparks(c.cf * CFrame.new(0.4, 0.3, -2), "Fire", 8, 60, 16)
	end,
	FireStrike2 = function(c) Epic.blade(c.cf * CFrame.new(0, 0.5, -1) * CFrame.Angles(0, 0, 0.2), "Fire", 3.6, 1.5, 0.28) end,
	FireStrike3 = function(c)
		Grand.body(c.cf * CFrame.new(0.3, 0, -2.6) * CFrame.Angles(0.15, 0, 0), "Fire", 12, 2.4, 56, 14, 0.34)
		Epic.pierce(c.cf * CFrame.new(0.2, 0, -2.4), "Fire", 3, 1.8, 6)
	end,
	FireStrike4 = function(c)
		Epic.blade(c.cf * CFrame.new(0, 0.8, -1) * CFrame.Angles(0, 0, -1.15), "Fire", 5, 2.6, 0.36, 3)
		local at = (c.foot * CFrame.new(0, 0, -4)).Position
		Grand.blast(at + V(0, 1.5, 0), "Fire", 5, at.Y)
	end,
	-- A comet with a fighter inside it.
	EmberRush = function(c)
		Aura.ghosts(c.model, 7)
		Aura.surge(c.model, 0.6)
		Epic.pierce(c.cf * CFrame.new(0, 0, -2), "Fire", 5, 3.4, 13)
		Grand.body(c.cf * CFrame.new(0, -0.4, 1) * CFrame.Angles(0, math.pi, 0), "Fire", 22, 3.4, 62, 16, 0.55)
		Grand.light(c.cf.Position, Grand.INK.Fire[3], 34, 7, 0.5)
		-- The floor catches along the whole path.
		local start = c.root.Position.Y - c.foot.Position.Y
		for i = 0, 4 do
			Tempo.after(i * 0.045, function()
				if not c.root.Parent then return end
				local at = c.root.Position - V(0, start, 0)
				Epic.burn(at, "Fire", 2.6, 1.3)
				Grand.sparks(CFrame.new(at) * UPWARD, "Fire", 7, 40, 40)
				if i == 4 then Grand.blast(at + V(0, 2.6, 0) + c.cf.LookVector * 3, "Fire", 6.5, at.Y) end
			end)
		end
	end,
	EmberRushAir = function(c)
		local at = (c.foot * CFrame.new(0, 0, -2)).Position
		Grand.blast(at + V(0, 1, 0), "Fire", 10, at.Y)
		Grand.pillar(at, "Fire", 2.6, 26, 0.55)
		Epic.burn(at, "Fire", 8, 1.8)
	end,
	-- The breath of something much larger than a man.
	FlareBurst = function(c)
		Aura.surge(c.model, 0.6)
		for i = 0, 3 do
			Tempo.after(i * 0.04, function()
				Grand.body(c.cf * CFrame.new(0, 0.2 + i * 0.4, -2 - i * 2), "Fire", 13, 3.6 + i * 1.5, 82, 21, 0.6, 14)
				Grand.shock(c.cf * CFrame.new(0, 0.4 + i * 0.5, -3 - i * 3.6), "Fire", 7 + i * 5, 0.34, 0.1)
			end)
		end
		Grand.sparks(c.cf * CFrame.new(0, 0, -2), "Fire", 34, 130, 26, 10, 0.8)
		Grand.light((c.cf * CFrame.new(0, 2, -8)).Position, Grand.INK.Fire[3], 50, 8, 0.7)
		for _, a in { -0.34, 0, 0.34 } do
			local line = c.foot * CFrame.Angles(0, a, 0)
			Epic.march(line, "Fire", 3, 5.5, 4.4, 1.1, 9)
			Epic.burn((line * CFrame.new(0, 0, -9)).Position, "Fire", 5, 1.7)
		end
	end,
	FlareBurstAir = function(c)
		Grand.blast(c.cf.Position, "Fire", 9, c.foot.Position.Y)
		for i = 0, 5 do Grand.body(c.cf * CFrame.Angles(0, i * math.pi / 3, 0), "Fire", 5, 3.4, 60, 14, 0.5) end
		for i = 0, 2 do Tempo.after(i * 0.05, function() Grand.shock(c.cf * CFrame.Angles(i * 1.1, i * 2, 0), "Fire", 22 - i * 3, 0.42) end) end
	end,
	-- The heel drags a serpent up out of the floor.
	CinderKick = function(c)
		Epic.blade(c.cf * CFrame.new(0, 0.6, -0.4) * CFrame.Angles(0, 0, math.pi / 2), "Fire", 6.6, 3.2, 0.42, 1)
		Tempo.after(0.06, function() Epic.blade(c.cf * CFrame.new(0, 2.6, -0.8) * CFrame.Angles(0, 0.35, math.pi / 2 + 0.2), "Fire", 8, 2.6, 0.42, 2) end)
		local foot = (c.foot * CFrame.new(0, 0, -3)).Position
		Grand.shock(CFrame.new(foot + V(0, 0.3, 0)) * UPWARD, "Fire", 20, 0.4)
		Grand.cracks(foot + V(0, 0.12, 0), "Fire", 7, 6, 1.4)
		Grand.debris(foot, 8, 2.5, 26, nil, "Fire")
		Grand.serpent("Fire", function(k)
			local a = k * 7.5
			local r = 3.6 * (1 - k * 0.55)
			return foot + V(math.cos(a) * r, -3 + k * 31, math.sin(a) * r)
		end, 0.85, 0.95)
		Epic.burn(foot, "Fire", 5, 1.6)
	end,
	CinderKickAir = function(c)
		for i = 0, 2 do Tempo.after(i * 0.07, function() Epic.blade(c.cf * CFrame.new(0, 0.4 - i * 0.6, 0) * CFrame.Angles(0, i * 2.1, 0.3), "Fire", 6.4, 2.4, 0.32, 0.5) end) end
		Grand.shock(c.cf * CFrame.Angles(math.pi / 2, 0.3, 0), "Fire", 20, 0.4)
	end,
	Firebomb = function(c)
		Grand.shock(c.cf * CFrame.new(0.5, 0.8, -2), "Fire", 10, 0.3)
		Grand.body(c.cf * CFrame.new(0.5, 0.8, 0) * CFrame.Angles(0, math.pi, 0), "Fire", 12, 2.4, 30, 40, 0.4)
	end,
	-- One breath in, then a ring of day.
	SolarRing = function(c)
		local at = c.foot.Position
		Aura.surge(c.model, 0.8)
		Grand.blast(c.cf.Position, "Fire", 8, at.Y)
		for i = 0, 2 do Tempo.after(i * 0.06, function() Grand.shock(CFrame.new(at + V(0, 0.6 + i * 1.6, 0)) * UPWARD, "Fire", 46 - i * 9, 0.5) end) end
		for i = 1, 9 do
			local a = i / 9 * math.pi * 2
			Tempo.after(0.05, function() Grand.pillar(at + V(math.cos(a), 0, math.sin(a)) * 10, "Fire", 1.3, 13, 0.55) end)
			if i % 3 == 0 then Epic.burn(at + V(math.cos(a), 0, math.sin(a)) * 9, "Fire", 6, 1.8) end
		end
		local sun = Grand.sun("Fire", 5)
		Tempo.run(0.34, function(k) sun.set(c.cf.Position + V(0, 1, 0), math.sin(math.min(1, k * 1.2) * math.pi)) end, sun.stop)
	end,
	CometDrive = function(c)
		Aura.ghosts(c.model, 9)
		Aura.surge(c.model, 0.9)
		local start = c.root.Position.Y - c.foot.Position.Y
		Grand.blast((c.foot * CFrame.new(0, 1.5, 1)).Position, "Fire", 7, c.foot.Position.Y)
		Epic.pierce(c.cf, "Fire", 6, 6, 17)
		-- The comet itself: a sun carried on the fist, and a wall of fire either side of the track.
		local sun = Grand.sun("Fire", 2.6)
		Tempo.run(0.34, function(k)
			if c.root.Parent then sun.set(c.root.Position + c.root.CFrame.LookVector * 2.4 + V(0, 0.6, 0), math.min(1, k * 6)) end
		end, function()
			sun.stop()
			if not c.root.Parent then return end
			local at = c.root.Position - V(0, start, 0)
			Grand.blast(at + V(0, 2.6, 0), "Fire", 11, at.Y)
			Grand.pillar(at, "Fire", 2.6, 28, 0.6)
			Epic.burn(at, "Fire", 8, 2.2)
		end)
		for i = 0, 5 do
			Tempo.after(i * 0.045, function()
				if not c.root.Parent then return end
				local here = CFrame.lookAt(c.root.Position - V(0, start, 0), c.root.Position - V(0, start, 0) + c.cf.LookVector)
				for _, w in { -1, 1 } do Grand.pillar((here * CFrame.new(w * 3, 0, 1)).Position, "Fire", 1, 8, 0.45) end
				Epic.burn(here.Position, "Fire", 3.4, 1.8)
			end)
		end
	end,
	CometDriveAir = function(c)
		Aura.ghosts(c.model, 7)
		Aura.surge(c.model, 0.8)
		local sun = Grand.sun("Fire", 2.6)
		Tempo.run(0.26, function() if c.root.Parent then sun.set(c.root.Position - V(0, 1.6, 0), 1) end end, function()
			sun.stop()
			if not c.root.Parent then return end
			local at = V(c.root.Position.X, c.foot.Position.Y, c.root.Position.Z)
			Grand.blast(at + V(0, 2, 0), "Fire", 12, at.Y)
			Grand.pillar(at, "Fire", 3, 30, 0.6)
			Epic.burn(at, "Fire", 9, 2)
		end)
	end,
	Sunfall = function(c)
		local at = (c.foot * CFrame.new(0, 0, -16)).Position
		Grand.blast(at + V(0, 3, 0), "Fire", 13, at.Y)
		Grand.pillar(at, "Fire", 5, 60, 0.9)
		Epic.burn(at, "Fire", 11, 2.6)
	end,
	Firebird = function(c)
		Aura.ghosts(c.model, 8)
		local from = c.cf.Position
		Grand.blast(from, "Fire", 6, c.foot.Position.Y)
		Grand.bird("Fire", function(k) return from + c.cf.LookVector * (60 * k) + V(0, 2 + 26 * k ^ 3, 0) end, 0.75, 1.2)
	end,
	-- Two serpents and a torrent. When it connects, the cinematic takes over from here.
	Inferno = function(c)
		Aura.surge(c.model, 1.6)
		for i = 0, 8 do
			Tempo.after(i * 0.06, function()
				Grand.body(c.cf * CFrame.new(0, 0.6, -2) * CFrame.Angles(0, math.sin(i * 1.7) * 0.2, 0), "Fire", 9, 7, 120, 12, 0.62, 10)
				if i % 2 == 0 then Grand.shock(c.cf * CFrame.new(0, 0.6, -3 - i * 2.6), "Fire", 10 + i * 2, 0.36) end
			end)
		end
		for _, side in { -1, 1 } do
			Grand.serpent("Fire", function(k)
				local w = math.sin(k * math.pi)
				return (c.cf * CFrame.new(side * (1 + 6.5 * w * math.cos(k * 5)), 1 + 5 * w * math.sin(k * 5 + side), -2 - k * 38)).Position
			end, 0.95, 1.15)
		end
		Grand.crater(c.foot.Position, "Fire", 5, 1.6)
		Grand.light((c.cf * CFrame.new(0, 4, -12)).Position, Grand.INK.Fire[3], 60, 9, 1)
		for i = 1, 5 do Tempo.after(i * 0.07, function() Epic.burn((c.foot * CFrame.new(0, 0, -i * 5.5)).Position, "Fire", 5, 2) end) end
	end,
}
local AIR: { [string]: string } = { EmberRush = "EmberRushAir", FlareBurst = "FlareBurstAir", CinderKick = "CinderKickAir", CometDrive = "CometDriveAir" }
Epic.LOOK, Epic.AIR = LOOK, AIR

-- Heat, dust or spray drawn in while an attack gathers, so the wind-up reads from afar.
local function yours(m: Model): boolean return Players.LocalPlayer.Character == m end
-- Moves with an act of their own land with an impact of their own.
local LAND: { [string]: (by: Model, at: Vector3, dir: Vector3, floor: number, victim: Model?, hold: number) -> () } = {
	GustPalm = function(by, at, dir, floor, victim, hold)
		Wind.palmHit(Palette.of("Air", by), at, dir, floor, victim, hold)
		if victim and (yours(by) or yours(victim)) then
			Director.thrown(by, victim, dir, hold)
			Fx.kick(0.4)
			Sky.dim(0.16, hold + 0.12, 0.5)
			Tempo.after(hold, function() Fx.kick(1.1) end)
		end
	end,
}
-- And their own wind-up, with the time the rules give it.
local START: { [string]: (model: Model, root: BasePart, dir: Vector3, time: number) -> () } = {
	Tempest = function(model, root, dir, time)
		local look = Palette.of("Air", model)
		local near = Players.LocalPlayer.Character
		local mine = yours(model) or (near and #Anim.bodies() <= 2 and (near:GetPivot().Position - root.Position).Magnitude < 26) -- a bystander in a bigger fight keeps their own camera
		Sfx.play(look.sound.inhale, root.Position, 0.8)
		Wind.palmIn(look, root, dir, time)
		Wind.gust(-dir, 40, time)
		if mine then
			Director.face(model, dir, time + 0.06, math.min(0.42, time * 0.7))
			Cine.open(time + 0.3)
			Card.show("Tempest", look.ink[3], time)
			Sky.veil(look.ink[3], 0.06, 0.16, time + 0.4, 0.5)
		end
	end,
	GustPalm = function(model, root, dir, time)
		Wind.palmIn(Palette.of("Air", model), root, dir, time)
		if yours(model) then Director.coil(model, dir, time) end
	end,
}
-- Whoever was hit is the closest body to the blow that is not the one striking.
local function struck(at: Vector3, by: Model): Model?
	local best, who = 7, nil
	for _, m in Anim.bodies() do
		local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
		if m ~= by and root and (root.Position - at).Magnitude < best then best, who = (root.Position - at).Magnitude, m end
	end
	return who
end
-- A guard that holds: the palm stops dead and both slide back.
local STOPPED: { [string]: (by: Model, foe: Model, at: Vector3, dir: Vector3, floor: number) -> () } = {
	GustPalm = function(by, foe, at, dir, floor)
		Wind.palmStopped(Palette.of("Air", by), at, dir, floor)
		Anim.act(by, "GustStopped", 0.01, at)
		Anim.freeze(foe, 0.08, 0.25)
		if yours(by) or yours(foe) then Fx.kick(0.5) end
		Tempo.after(0.08, function()
			Tempo.run(0.62, function(k)
				if Cine.active(by) or Cine.active(foe) then return end
				local far = if k < 0.4 then 1 - (1 - k / 0.4) ^ 3 else 1 - ((k - 0.4) / 0.6) ^ 2 * (3 - 2 * (k - 0.4) / 0.6)
				Anim.offset(by, dir * -1.5 * far); Anim.offset(foe, dir * 1.9 * far)
			end, function() if not Cine.active(by) then Anim.offset(by, Vector3.zero) end; if not Cine.active(foe) then Anim.offset(foe, Vector3.zero) end end)
			for _, m in { by, foe } do
				local p = m:GetPivot().Position
				Wind.dust(Palette.of("Air", by), CFrame.new(p.X, floor + 0.3, p.Z) * UPWARD, 4, 1.6, 12, 85, 0.5)
			end
		end)
	end,
}
MoveFx.guarded = function(at: Vector3): boolean
	local name, by = Anim.striking(at)
	if not name or not by or not STOPPED[name] then return false end
	local foe = struck(at, by)
	if not foe then return false end
	local go = (foe:GetPivot().Position - by:GetPivot().Position) * V(1, 0, 1)
	local _, _, floor = Scars.ground(at)
	STOPPED[name](by, foe, at, if go.Magnitude > 0.1 then go.Unit else by:GetPivot().LookVector, floor)
	return true
end
function Epic.gather(root: BasePart, el: string, time: number, great: boolean)
	local model = root.Parent :: Model
	local act = Anim.acting(model)
	if act and START[act] then
		local flat = root.CFrame.LookVector * V(1, 0, 1)
		START[act](model, root, if flat.Magnitude > 0.1 then flat.Unit else Vector3.xAxis, time)
		return
	end
	local ink = Grand.INK[el]
	local a = Grand.spot(root)
	local r = if great then 11 else 5
	local e = Grand.emitter(a, { tex = "glow", color = { ink[3], ink[1] }, size = { 0.2, 0.9, 0.1 }, clear = { 1, 0.1, 0.3 }, life = { math.max(0.16, time * 0.45) }, speed = { r / math.max(0.16, time * 0.45) }, spread = 180, rate = if great then 90 else 60, bright = 2, squash = 1.5 })
	e.ShapeInOut, e.Shape, e.ShapeStyle = Enum.ParticleEmitterShapeInOut.Inward, Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface
	Tempo.after(time * 0.7, function() e.Enabled = false; Tempo.clean(a, 0.5) end)
	if great then
		local foot = root.Position - V(0, 2.8, 0)
		Grand.cracks(foot + V(0, 0.1, 0), el, 11, 9, time + 0.6)
		Grand.debris(foot, 14, 7, 20, time * 0.9, el)
		for i = 0, 3 do Tempo.after(i * time / 4, function() Grand.shock(CFrame.new(foot + V(0, 0.3 + i, 0)) * UPWARD, el, 10 + i * 7, 0.4, 0.2) end) end
	end
end
function Epic.contact(id: string, air: boolean, c: Ctx): boolean
	local look = LOOK[if air then AIR[id] or id else id]
	if look then
		if not string.find(id, "Strike") and not Acts.All[id] then Sky.dim(0.14, 0.3) end
		look(c)
	end
	return look ~= nil
end
-- The blow itself, scaled by weight. `at` is where the bodies meet.
function Epic.impact(at: Vector3, dir: Vector3, el: string, heavy: boolean)
	local name, by = Anim.striking(at)
	if name and by and LAND[name] then
		local victim = struck(at, by)
		local flat = dir * V(1, 0, 1)
		local go = if flat.Magnitude > 0.1 then flat.Unit else by:GetPivot().LookVector
		local _, _, floor = Scars.ground(at)
		-- Hit by somebody else's move: the close-up that follows is seen from your own view.
		if victim and yours(victim) and not yours(by) then Director.struck((Acts.All[name].stop or 0.1) + 0.35) end
		LAND[name](by, at, go, floor, victim, Acts.All[name].stop or 0.1)
		return
	end
	local cf = CFrame.lookAt(at, at + (if dir.Magnitude > 0.1 then dir else Vector3.xAxis))
	Grand.flare(at, el, if heavy then 9 else 4.5, if heavy then 0.2 else 0.12)
	Grand.shock(cf, el, if heavy then 14 else 6, if heavy then 0.32 else 0.2)
	Grand.sparks(cf, el, if heavy then 30 else 12, if heavy then 120 else 70, if heavy then 34 else 26, 40, 0.5)
	if heavy then
		Grand.body(cf, el, 12, 3, 54, 28, 0.45)
		Grand.glow(at, el, 10, 0.2, 0.6)
		Grand.light(at, Grand.INK[el][3], 26, 6, 0.35)
	end
end
-- Each element keeps its own moves in looks/<Element>.luau; an entry there replaces the older one.
-- Looks.luau writes its old entries after this file has loaded, so it calls Epic.own() again at its end.
local OWN: { any } = {}
for _, make in { require(script.Parent.looks.Fire), require(script.Parent.looks.Water), require(script.Parent.looks.Earth), require(script.Parent.looks.Air) } :: { any } do
	table.insert(OWN, make(Epic))
end
function Epic.own()
	for _, own in OWN do
		for id, fn in own.LOOK do LOOK[id] = fn end
		for id, name in own.AIR do AIR[id] = name end
		for id, fn in own.START do START[id] = fn end
		for id, fn in own.LAND do LAND[id] = fn end
		for id, fn in own.STOPPED do STOPPED[id] = fn end
	end
end
Epic.own()
return Epic
