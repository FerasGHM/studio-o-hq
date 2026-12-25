--!strict
-- Water, earth and air: what each move looks like when it lands. Fire's are in Epic.
local Aura = require(script.Parent.Aura)
local Epic = require(script.Parent.Epic)
local Forms = require(script.Parent.Forms)
local Grand = require(script.Parent.Grand)
local Tempo = require(script.Parent.Tempo)
type Ctx = Epic.Ctx
local V, UPWARD = Vector3.new, Grand.UPWARD
local L = Epic.LOOK
local PI = math.pi

local function ahead(c: Ctx, z: number): Vector3 return (c.foot * CFrame.new(0, 0, -z)).Position end
-- Call `fn` with the floor under the mover, `n` times over `time`.
local function track(c: Ctx, n: number, time: number, fn: (CFrame, number) -> ())
	local start = c.root.Position.Y - c.foot.Position.Y
	for i = 0, n - 1 do
		Tempo.after(i * time / math.max(1, n - 1), function()
			if not c.root.Parent then return end
			local at = c.root.Position - V(0, start, 0)
			fn(CFrame.lookAt(at, at + c.cf.LookVector), i)
		end)
	end
end
-- Water thrown up out of the floor: column, crown of spray, rings.
local function spout(at: Vector3, r: number, high: number, time: number)
	Grand.pillar(at, "Water", r, high, time)
	for i = 0, 2 do Tempo.after(i * 0.07, function() Grand.shock(CFrame.new(at + V(0, 0.4 + i, 0)) * UPWARD, "Water", r * (12 - i * 3), 0.5, 0.15) end) end
	Grand.sparks(CFrame.new(at + V(0, 1, 0)) * UPWARD, "Water", 30, high * 3, 28, 110, 1)
	Grand.body(CFrame.new(at) * UPWARD, "Water", 10, r * 1.2, 20, 80, 0.7, -14)
end
local function splash(at: Vector3, r: number)
	Grand.shock(CFrame.new(at + V(0, 0.4, 0)) * UPWARD, "Water", r * 4, 0.5, 0.1)
	Grand.body(CFrame.new(at) * UPWARD, "Water", 9 + r, r * 0.6, r * 5, 60, 0.6, -20)
	Grand.sparks(CFrame.new(at) * UPWARD, "Water", 18 + r, r * 10, 60, 100, 0.9)
end

---------------------------------------------------------------- WATER
L.WaterStrike1 = function(c) Epic.blade(c.cf * CFrame.new(0, 0.3, -1.2) * CFrame.Angles(0, 0, -0.25), "Water", 4, 1.8, 0.32, 2) end
L.WaterStrike2 = function(c) Epic.blade(c.cf * CFrame.new(0, 0.4, -1.2) * CFrame.Angles(0, 0, PI + 0.3), "Water", 4, 1.8, 0.32, 2) end
L.WaterStrike3 = function(c)
	Forms.tide(c.foot * CFrame.new(0, 0, -1), 6, 4.5, 8, 0.45)
	Grand.body(c.cf * CFrame.new(0, 0, -2.4), "Water", 9, 2, 44, 18, 0.35)
end
L.WaterStrike4 = function(c)
	Epic.blade(c.cf * CFrame.new(0, 0, -6) * CFrame.Angles(0, PI, 0.4), "Water", 5.4, 2.8, 0.4, 5)
	Epic.pierce(c.cf * CFrame.new(0, 0, -9) * CFrame.Angles(0, PI, 0), "Water", 3, 2.6, 8)
end
-- A living whip: strikes out like a snake, and drags back.
L.TideWhip = function(c)
	Grand.serpent("Water", function(k)
		local reach = if k < 0.4 then (k / 0.4) else 1 - 0.8 * ((k - 0.4) / 0.6)
		return (c.cf * CFrame.new(math.sin(k * 9) * 2.4, 0.6 + math.cos(k * 8) * 1.2, -2 - 23 * reach)).Position
	end, 0.62, 0.8)
	Epic.pierce(c.cf * CFrame.new(0, 0.3, -3), "Water", 6, 3.8, 7)
	Tempo.after(0.14, function() splash(ahead(c, 22), 4) end)
end
L.TideWhipAir = function(c)
	Epic.blade(c.cf * CFrame.new(0, -0.5, -1) * CFrame.Angles(0, 0, -PI / 2), "Water", 6.5, 3, 0.42, 2)
	Epic.blade(c.cf * CFrame.new(0, -0.5, -2) * CFrame.Angles(0, 0.3, -PI / 2 - 0.3), "Water", 5, 2, 0.36, 4)
end
L.Geyser = function(c)
	local at = ahead(c, 14)
	Grand.crater(at, "Water", 5, 1.4)
	spout(at, 3.4, 40, 0.9)
	for i = 0, 5 do local a = i / 6 * PI * 2; Tempo.after(0.08 + i * 0.03, function() Grand.pillar(at + V(math.cos(a), 0, math.sin(a)) * 6, "Water", 0.9, 14, 0.6) end) end
end
L.Slipstream = function(c)
	Aura.ghosts(c.model, 8)
	splash(c.foot.Position, 4)
	track(c, 6, 0.26, function(f, i)
		for _, w in { -1, 1 } do Epic.blade(f * CFrame.new(w * 1.4, 1, 0) * CFrame.Angles(0, w * 0.5, w * 1.2), "Water", 3, 1.6, 0.34, 1) end
		if i % 2 == 0 then Grand.shock(f * CFrame.new(0, 1.5, 0), "Water", 9, 0.3, 0.1) end
	end)
end
L.Undertow = function(c)
	Forms.tide(c.foot * CFrame.new(0, 0, -1), 16, 12, 9, 0.75, 0.25)
	Forms.twist(ahead(c, 8), "Water", 7, 3, 0.9, true)
	Tempo.after(0.2, function() splash(ahead(c, 9), 9); Grand.cracks(ahead(c, 8) + V(0, 0.1, 0), "Water", 8, 7, 1.2) end)
end
L.FrostLance = function(c)
	Grand.shock(c.cf * CFrame.new(0, 0.4, -2), "Water", 11, 0.32)
	Epic.pierce(c.cf * CFrame.new(0, 0.4, -3), "Water", 4, 3, 8)
	Forms.march(c.foot, "Water", 4, 3, 2.4, 3, 1)
	Grand.smoke(c.cf * CFrame.new(0, 0, -2), 6, 2.2, 18, 30, 0.8, Color3.fromRGB(206, 236, 250))
end
L.Maelstrom = function(c)
	local at = ahead(c, 7)
	Forms.twist(at, "Water", 9, 20, 0.85)
	splash(at, 8)
	Grand.crater(at, "Water", 6, 1.2)
	for i = 0, 3 do Tempo.after(i * 0.15, function() Grand.shock(CFrame.new(at + V(0, 1 + i * 3, 0)) * UPWARD, "Water", 26 - i * 3, 0.4, 0.2) end) end
end
L.MaelstromAir = function(c)
	Aura.ghosts(c.model, 6)
	local at = ahead(c, 2)
	Forms.twist(at, "Water", 6, 16, 0.5)
	Tempo.after(0.12, function() spout(at, 2.6, 26, 0.6); splash(at, 9); Grand.crater(at, "Water", 7, 1.5) end)
end
L.GreatWave = function(c)
	Forms.tide(c.foot * CFrame.new(0, 0, 6), 30, 20, 46, 1.2)
	Tempo.after(0.14, function() Forms.tide(c.foot * CFrame.new(0, 0, 12), 40, 28, 46, 1.3) end)
	splash(c.foot.Position, 10)
	for i = 1, 6 do Tempo.after(i * 0.09, function() splash((c.foot * CFrame.new((i % 3 - 1) * 9, 0, -i * 6)).Position, 6) end) end
end
L.Leviathan = function(c)
	local at = ahead(c, 15)
	Grand.crater(at, "Water", 9, 1.8)
	spout(at, 4, 40, 0.8)
	Grand.serpent("Water", function(k)
		local w = k * 6
		return at + V(math.cos(w) * 7 * (1 - k * 0.4), -8 + 44 * k, math.sin(w) * 7 * (1 - k * 0.4))
	end, 1.1, 2.4)
end
L.Abyss = function(c)
	local at = c.foot.Position
	splash(at, 14)
	Forms.twist(at, "Water", 15, 12, 1, true)
	for i = 0, 3 do Tempo.after(i * 0.08, function() Grand.shock(CFrame.new(at + V(0, 1 + i * 2, 0)) * UPWARD, "Water", 60 - i * 9, 0.6, 0.1) end) end
end

---------------------------------------------------------------- EARTH
L.EarthStrike1 = function(c)
	local at = ahead(c, 3)
	Grand.shock(CFrame.new(at + V(0, 0.3, 0)) * UPWARD, "Earth", 12, 0.32, 0.1)
	Grand.cracks(at + V(0, 0.1, 0), "Earth", 4, 5, 0.8)
	Grand.debris(at, 6, 1.4, 16)
end
L.EarthStrike2 = function(c)
	Epic.pierce(c.cf * CFrame.new(0, 0.2, -2), "Earth", 3, 2, 9)
	Grand.smoke(c.cf * CFrame.new(0, -1, -2), 5, 2, 24, 26, 0.6, Color3.fromRGB(160, 138, 112))
	Grand.debris(ahead(c, 3), 4, 1, 14)
end
L.EarthStrike3 = function(c)
	Forms.march(c.foot, "Earth", 3, 3, 2, 3, 0.6)
	Epic.pierce(c.cf * CFrame.new(0, 0.2, -2), "Earth", 3, 2.2, 10)
end
L.EarthStrike4 = function(c)
	local at = ahead(c, 4)
	Forms.spike(at, c.cf.LookVector * 0.3, 9, 3, "Earth", 0.9)
	Forms.ring(at, "Earth", 6, 3, 3.6, 0.8, 0.8)
	Grand.crater(at, "Earth", 4.5, 1)
	Grand.debris(at, 10, 2, 30)
end
L.StoneShot = function(c)
	local at = ahead(c, 2.4)
	Grand.crater(at, "Earth", 3, 0.9)
	Epic.pierce(c.cf * CFrame.new(0, 0.4, -3), "Earth", 4, 3, 10)
	Grand.debris(at, 8, 1.6, 22)
	Grand.smoke(c.cf * CFrame.new(0, -1, -1) * CFrame.Angles(0, PI, 0), 6, 2.4, 22, 34, 0.8, Color3.fromRGB(160, 138, 112))
end
-- A tower drives up out of the floor under them.
L.Pillar = function(c)
	local at = ahead(c, 9)
	Forms.spike(at, V(0, 0, 0), 24, 5, "Earth", 1.3)
	Forms.spike(at + c.foot.RightVector * 2.6, c.foot.RightVector * 0.12, 16, 4, "Earth", 1.2)
	Forms.spike(at - c.foot.RightVector * 2.6, c.foot.RightVector * -0.14, 13, 4, "Earth", 1.1)
	Forms.ring(at, "Earth", 8, 5.5, 5, 0.8, 1.1)
	Grand.crater(at, "Earth", 6, 1.5)
	Grand.debris(at, 16, 3, 44)
	Grand.smoke(CFrame.new(at) * UPWARD, 10, 3.6, 22, 70, 1.2, Color3.fromRGB(160, 138, 112))
end
L.Bulwark = function(c)
	for i = -2, 2 do
		Forms.spike((c.foot * CFrame.new(i * 2.6, 0, -5 + math.abs(i) * 0.9)).Position, c.cf.LookVector * 0.12, 11 - math.abs(i) * 1.6, 3.4, "Earth", 1.2)
	end
	Grand.debris(ahead(c, 5), 12, 5, 24)
	Grand.shock(CFrame.new(ahead(c, 5) + V(0, 0.4, 0)) * UPWARD, "Earth", 26, 0.4, 0.1)
end
L.Quake = function(c)
	local at = c.foot.Position
	Grand.crater(at, "Earth", 9, 1.8)
	for i = 0, 2 do
		Tempo.after(i * 0.09, function()
			Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Earth", 30 + i * 18, 0.5, 0.05)
			Forms.ring(at, "Earth", 7 + i * 3, 6 + i * 4, 5 + i * 1.5, 0.7, 1.1)
			Grand.debris(at, 8, 6 + i * 4, 28)
		end)
	end
	Grand.smoke(CFrame.new(at) * UPWARD, 14, 4, 34, 85, 1.3, Color3.fromRGB(160, 138, 112))
end
L.QuakeAir = L.Quake
-- The ground opens in a straight line, with light far down.
L.FaultLine = function(c)
	Grand.crater(ahead(c, 3), "Earth", 3.5, 1.2)
	Forms.march(c.foot, "Earth", 9, 4, 3.2, 7, 1.2)
	for i = 0, 8 do
		Tempo.after(i * 0.035, function()
			local at = (c.foot * CFrame.new(math.sin(i * 2.1) * 0.7, 0.06, -4 - i * 3.2)).Position
			Grand.cracks(at, "Fire", 3, 3, 1.2)
			if i % 2 == 0 then Grand.pillar(at, "Earth", 0.9, 12, 0.5) end
		end)
	end
end
L.BoulderCharge = function(c)
	local rock = Forms.rock(6)
	Grand.crater(c.foot.Position, "Earth", 5, 1.4)
	local roll = 0
	Tempo.run(0.34, function(k, dt)
		if not c.root.Parent then return end
		roll -= dt * 16
		rock.set(CFrame.lookAt(c.root.Position, c.root.Position + c.cf.LookVector) * CFrame.new(0, 0, -3.6) * CFrame.Angles(roll, 0, 0), math.min(1, 0.4 + k * 3))
	end, rock.burst)
	track(c, 6, 0.32, function(f, i)
		for _, w in { -1, 1 } do Forms.spike((f * CFrame.new(w * 3.4, 0, 1)).Position, f.RightVector * w * 0.8, 4.5, 1.8, "Earth", 0.8) end
		Grand.debris(f.Position, 5, 2, 24)
		Grand.smoke(f * CFrame.new(0, 1, 2) * CFrame.Angles(0, PI, 0), 3, 3.2, 14, 40, 0.9, Color3.fromRGB(160, 138, 112))
		if i == 5 then Grand.crater((f * CFrame.new(0, 0, -4)).Position, "Earth", 6, 1.4); Grand.blast((f * CFrame.new(0, 2, -4)).Position, "Earth", 8, f.Position.Y) end
	end)
end
L.BoulderChargeAir = function(c)
	local rock = Forms.rock(7)
	Tempo.run(0.2, function(k) if c.root.Parent then rock.set(CFrame.new(c.root.Position - V(0, 4 + k, 0)) * CFrame.Angles(k * 3, 0, 0)) end end, function()
		rock.burst()
		local at = V(c.root.Position.X, c.foot.Position.Y, c.root.Position.Z)
		Grand.crater(at, "Earth", 8, 1.7)
		Forms.ring(at, "Earth", 9, 7, 6, 0.8, 1.1)
		Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Earth", 44, 0.5, 0.05)
	end)
end
L.Upheaval = function(c)
	local at = c.foot.Position
	for i = 1, 3 do Tempo.after((i - 1) * 0.09, function() Forms.ring(at, "Earth", 5 + i * 3, i * 6, 8 + i * 3, 0.5, 1.6); Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Earth", 30 * i, 0.6, 0.05) end) end
	Grand.crater(at, "Earth", 8, 2)
	Grand.debris(at, 26, 14, 44)
end
L.Colossus = function(c)
	local at = ahead(c, 13)
	local g = Forms.giant(1.5)
	local place = c.foot * CFrame.new(0, 0, 6)
	Tempo.run(0.9, function(k)
		local hit = math.clamp((k - 0.2) / 0.2, 0, 1) ^ 2
		g.pose(place * CFrame.Angles(-0.4 * hit, 0, 0), V(-3, 11 - 9 * hit, -3 - 8 * hit), V(3, 11 - 9 * hit, -3 - 8 * hit), math.min(1, k * 6))
	end, g.burst)
	Tempo.after(0.34, function() Grand.blast(at + V(0, 2, 0), "Earth", 13, at.Y); Forms.ring(at, "Earth", 10, 9, 7, 0.8, 1.2) end)
end
L.Mountainfall = function(c)
	local at = ahead(c, 18)
	local rock = Forms.rock(20, true)
	Tempo.run(0.34, function(k) rock.set(CFrame.new(at + V(0, 44 - 38 * k * k, 0)) * CFrame.Angles(k * 0.5, k, 0)) end, function()
		rock.burst()
		Grand.crater(at, "Earth", 14, 2)
		Forms.ring(at, "Earth", 14, 13, 9, 0.8, 1.5)
		Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Earth", 90, 0.7, 0.05)
	end)
end

---------------------------------------------------------------- AIR
L.AirStrike1 = function(c) Epic.blade(c.cf * CFrame.new(0, 1.2, -1.2) * CFrame.Angles(0, 0, 1.3), "Air", 4.2, 1.3, 0.24, 2) end
L.AirStrike2 = function(c) Epic.blade(c.cf * CFrame.new(0, 0.6, -0.8), "Air", 4.4, 1.3, 0.24, 1); Grand.shock(CFrame.new(c.cf.Position) * UPWARD, "Air", 11, 0.26, 0.3) end
L.AirStrike3 = function(c) Epic.pierce(c.cf * CFrame.new(0, 0.3, -2), "Air", 4, 2.4, 8); Grand.sparks(c.cf * CFrame.new(0, 0, -2), "Air", 12, 90, 12, 0, 0.4) end
L.AirStrike4 = function(c)
	Epic.blade(c.cf * CFrame.new(0, 1, -1.4) * CFrame.Angles(0, 0, PI / 2), "Air", 6, 2, 0.32, 3)
	Forms.twist(ahead(c, 3), "Air", 3, 12, 0.45)
end
L.GustPalm = function(c)
	for i = 0, 5 do Tempo.after(i * 0.025, function() Grand.shock(c.cf * CFrame.new(0, 0.3, -2 - i * 3), "Air", 6 + i * 4, 0.34, 0.05) end) end
	Grand.body(c.cf * CFrame.new(0, 0, -2), "Air", 14, 2.6, 90, 22, 0.5, 0)
	Grand.sparks(c.cf * CFrame.new(0, 0, -2), "Air", 26, 150, 22, 0, 0.6)
	for _, w in { -0.5, 0, 0.5 } do Epic.blade(c.cf * CFrame.new(0, w * 2, -3) * CFrame.Angles(0, w * 0.6, w), "Air", 5, 1.4, 0.4, 14) end
end
L.Cyclone = function(c)
	local at = ahead(c, 5)
	Forms.twist(at, "Air", 9, 26, 0.95)
	Forms.twist(at, "Air", 4, 30, 0.95)
	Grand.shock(CFrame.new(at + V(0, 0.4, 0)) * UPWARD, "Air", 34, 0.45, 0.1)
	Grand.debris(at, 10, 5, 34)
end
L.Skystep = function(c)
	Aura.ghosts(c.model, 9)
	Grand.shock(CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, "Air", 20, 0.36, 0.05)
	Epic.pierce(c.cf * CFrame.Angles(0.5, 0, 0), "Air", 6, 3.4, 9)
	track(c, 4, 0.2, function(f) Grand.body(f * CFrame.new(0, 2.6, 1) * CFrame.Angles(0, PI, 0), "Air", 4, 1.8, 26, 20, 0.4, 0) end)
end
L.Crescent = function(c)
	Epic.blade(c.cf * CFrame.new(0, 0.3, -2), "Air", 6, 2.2, 0.4, 12)
	Epic.blade(c.cf * CFrame.new(0, 0.5, -2) * CFrame.Angles(0, 0, 0.35), "Air", 5, 1.4, 0.36, 9)
	Grand.shock(c.cf * CFrame.new(0, 0.3, -2), "Air", 10, 0.3, 0.1)
end
-- The sky falls: a column of wind from above that flattens the ground.
L.Downburst = function(c)
	local at = ahead(c, 6)
	for i = 0, 5 do Tempo.after(i * 0.03, function() Grand.shock(CFrame.new(at + V(0, 34 - i * 6.6, 0)) * UPWARD, "Air", 12 + i * 3, 0.4, 0.05) end) end
	Grand.body(CFrame.new(at + V(0, 30, 0)) * UPWARD:Inverse(), "Air", 16, 4, 110, 6, 0.5, -60)
	Tempo.after(0.14, function()
		Grand.pillar(at, "Air", 3.2, 38, 0.5)
		for i = 0, 2 do Tempo.after(i * 0.07, function() Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Air", 34 + i * 14, 0.5, 0.05) end) end
		Grand.crater(at, "Earth", 7, 1.4)
		Grand.smoke(CFrame.new(at) * UPWARD, 12, 3.6, 44, 88, 1, Color3.fromRGB(196, 206, 210))
	end)
end
L.Vacuum = function(c)
	for i = 0, 6 do Tempo.after(i * 0.03, function() Grand.shock(c.cf * CFrame.new(0, 0.3, -28 + i * 4), "Air", 16 - i * 1.8, 0.34, 0.05) end) end
	Grand.sparks(c.cf * CFrame.new(0, 0, -28) * CFrame.Angles(0, PI, 0), "Air", 30, 160, 10, 0, 0.6)
	Grand.body(c.cf * CFrame.new(0, 0, -26) * CFrame.Angles(0, PI, 0), "Air", 12, 2.6, 100, 12, 0.5, 0)
end
L.Tempest = function(c)
	local at = ahead(c, 8)
	Forms.twist(at, "Air", 16, 44, 1.4)
	Forms.twist(at, "Air", 7, 50, 1.4)
	Grand.debris(at, 20, 12, 50)
	Grand.shock(CFrame.new(at + V(0, 0.5, 0)) * UPWARD, "Air", 70, 0.6, 0.05)
end
L.Skybreaker = function(c)
	Aura.ghosts(c.model, 10)
	Epic.pierce(c.cf, "Air", 8, 5.5, 18)
	Grand.shock(CFrame.new(c.foot.Position + V(0, 0.4, 0)) * UPWARD, "Air", 34, 0.4, 0.05)
	track(c, 6, 0.4, function(f) Grand.crater(f.Position, "Air", 2.6, 0.9) end)
end
L.StormEye = function(c)
	local at = c.foot.Position
	Forms.twist(at, "Air", 19, 20, 1.5, true)
	for i = 0, 3 do Tempo.after(i * 0.1, function() Grand.shock(CFrame.new(at + V(0, 1 + i * 3, 0)) * UPWARD, "Air", 70 - i * 10, 0.6, 0.1) end) end
	Grand.debris(at, 18, 16, 30, 0.8)
end

for id, look in { TideWhip = "TideWhipAir", Quake = "QuakeAir", Maelstrom = "MaelstromAir", BoulderCharge = "BoulderChargeAir" } do Epic.AIR[id] = look end
return nil
