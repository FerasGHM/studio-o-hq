--!nocheck
-- Every arena through a whole match: all rounds, knockouts, ultimates and the end, on a strong and a weak
-- device. Nothing fails, nothing stands in the ring, and the cost stays within what a phone can draw.
local C = require("../lib/check")
local World = require("./roblox")
local MOST = { parts = 2000, moving = { 300, 300, 700 }, beams = 40, emitters = 20 } -- moving: by strength of the device; phones start at 2

for _, plain in World.new({}).client.load("shared/content/Arenas") do
	for _, level in { 3, 2, 1 } do
		local w = World.new({ frame = 1 / 30 })
		w.player("P", { ["local"] = true })
		local arena
		for _, a in w.client.load("shared/content/Arenas") do if a.id == plain.id then arena = a end end
		local Quality, Life, Ground = w.client.load("client/fx/Quality"), w.client.load("client/match/stages/Life"), w.client.load("client/fx/Ground")
		Quality.level = level
		local Sceneries = w.client.load("client/match/Sceneries")
		local V3, CF = w.roblox.Vector3, w.roblox.CFrame
		w.task.spawn(function() Ground.build(V3.zero, arena.ground, arena.grid, Sceneries[arena.id]) end)
		w.run(1)
		local name = arena.id .. ", level " .. level
		local ring = arena.grid * 2 - 0.5
		-- Seen as a player sees it: what is behind the camera at the start must not lie about in the ring.
		local cam = w.workspace.CurrentCamera
		local lies
		for turn = 0, 1 do
			local look = V3.new(1 - turn * 2, 0, 0)
			cam.CFrame = CF.lookAt(look * -18 + V3.new(0, 9, 0), look * 20 + V3.new(0, 4, 0))
			if turn == 1 then Ground.build(V3.zero, arena.ground, arena.grid, Sceneries[arena.id]) end
			w.run(1)
			for _, d in w.workspace:GetDescendants() do
				if d:IsA("BasePart") and d.ClassName ~= "Terrain" and d.Transparency < 1 and d.Material.Name ~= "WoodPlanks" then
					local at, s = d.Position, d.Size
					if math.sqrt(at.X ^ 2 + at.Z ^ 2) < ring - math.max(s.X, s.Z) / 2 and at.Y + s.Y / 2 > 0 and at.Y - s.Y / 2 < 14 and s.X * s.Y * s.Z > 3 then lies = tostring(at) .. " size " .. tostring(s) end
				end
			end
		end
		C.that(name .. ": nothing lies in the ring at the start", lies == nil, lies)
		local most, moved, low = 0, 0, nil
		local real = w.workspace.BulkMoveTo
		local bulk = w.raw(w.workspace).own
		bulk.BulkMoveTo = function(self, parts, places, mode)
			local n = 0
			for i, p in parts do
				n += 1
				local at, s = places[i].Position, p.Size
				if at.X ~= at.X or at.Y ~= at.Y or at.Z ~= at.Z then low = p.Name .. " is nowhere" end
				if math.sqrt(at.X ^ 2 + at.Z ^ 2) < ring - math.max(s.X, s.Z) / 2 and at.Y > -2 and at.Y - s.Y / 2 < 14 and p.Transparency < 1 and s.X * s.Y * s.Z > 3 and s.X + s.Y + s.Z - math.max(s.X, s.Y, s.Z) - math.min(s.X, s.Y, s.Z) > 1.6 then low = tostring(at) .. " size " .. tostring(s) end
			end
			moved = math.max(moved, n)
			return real(self, parts, places, mode)
		end
		-- A round that ends early leaves nothing hanging over the ring that moved a moment ago.
		Life.all = true
		local hangs
		for round = 1, 3 do
			local was = {}
			Life.tell("round", { round = round })
			w.run(3)
			for _, d in w.workspace:GetDescendants() do if d:IsA("BasePart") and d.ClassName ~= "Terrain" then was[d] = d.CFrame end end
			w.run(6)
			local moving = {}
			for d, cf in was do if d.CFrame ~= cf then moving[d] = true end end
			Life.tell("round", { round = round + 1 })
			w.run(3)
			for d in moving do was[d] = d.CFrame end
			w.run(1)
			for d in moving do
				local at = d.Position
				if d.CFrame == was[d] and d.Transparency < 1 and at.Y > 1 and math.sqrt(at.X ^ 2 + at.Z ^ 2) < ring then hangs = tostring(at) .. " size " .. tostring(d.Size) .. ", round " .. round end
			end
		end
		C.that(name .. ": nothing hangs in the air after a round", hangs == nil, hangs)
		for round = 1, 4 do
			Life.tell("round", { round = round })
			for k, what in { "heavy", "ult", "ko", "ko", "end" } do
				local a = k * 1.3 + round
				cam.CFrame = CF.lookAt(V3.new(math.cos(a) * 20, 9, math.sin(a) * 20), V3.new(-math.cos(a) * 20, 4, -math.sin(a) * 20))
				w.run(if level == 2 then 7 else 2)
				Life.tell(what, {})
			end
			w.run(3)
		end
		local beams, emitters, inside = 0, 0, nil
		for _, d in w.workspace:GetDescendants() do
			if d.ClassName == "Beam" then beams += 1 elseif d.ClassName == "ParticleEmitter" then emitters += 1 end
			if d:IsA("BasePart") and d.ClassName ~= "Terrain" then
				most += 1
				if d.CanCollide or d.CanQuery or not d.Anchored then inside = d.Name .. " can be touched" end
			end
		end
		C.that(name .. ": no errors", #w.errors == 0, w.errors[1])
		C.that(name .. ": nothing big moves through the ring", low == nil, low)
		C.that(name .. ": nothing stops a fighter", inside == nil, inside)
		C.that(name .. ": within the cost", most <= MOST.parts and moved <= MOST.moving[level] and beams <= MOST.beams and emitters <= MOST.emitters, string.format("%d parts with the floor, %d move, %d beams, %d emitters", most, moved, beams, emitters))
		-- The next arena takes its place, and nothing of the old one goes on.
		Ground.clear()
		w.run(12)
		C.that(name .. ": it ends cleanly", #w.errors == 0, w.errors[1])
	end
end
C.done()
