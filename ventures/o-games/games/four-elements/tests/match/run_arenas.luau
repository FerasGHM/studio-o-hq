--!nocheck
-- The ground of every arena as it is once everything has been drawn: the floor is whole, and the land
-- round it has erased nothing.
local C = require("../lib/check")
local World = require("./roblox")
local Vector3 = require("@lune/roblox").Vector3
local SHOWN = { Grass = "Grass", Stone = "Limestone", Sand = "Sand", Wood = "Grass", Pool = "Water" }

-- Sizes as plain numbers: reading them from Roblox values every time is slow.
local function measure(terrain)
	for _, t in terrain do
		local at, size = t.cf.Position, t.size
		t.x, t.y, t.z, t.sx, t.sy, t.sz = at.X, at.Y, at.Z, size.X / 2, size.Y / 2, size.Z / 2
		t.reach = if t.kind == "voxels" then 1e9 else math.sqrt(t.sx ^ 2 + t.sy ^ 2 + t.sz ^ 2)
	end
end
-- What fills this point: the last thing drawn there.
local function filled(terrain, x, y, z)
	for i = #terrain, 1, -1 do
		local t = terrain[i]
		local dx, dy, dz = x - t.x, y - t.y, z - t.z
		if math.abs(dx) > t.reach or math.abs(dy) > t.reach or math.abs(dz) > t.reach then continue end
		if t.kind == "voxels" then
			if math.abs(dx) < t.sx and math.abs(dy) < t.sy and math.abs(dz) < t.sz then return t.mats[(dx + t.sx) // 4 + 1][(dy + t.sy) // 4 + 1][(dz + t.sz) // 4 + 1].Name end
		elseif t.kind == "block" then
			local p = t.cf:PointToObjectSpace(Vector3.new(x, y, z))
			if math.abs(p.X) < t.sx and math.abs(p.Y) < t.sy and math.abs(p.Z) < t.sz then return t.m end
		elseif t.kind == "cylinder" then
			if math.abs(dy) < t.sy and math.sqrt(dx * dx + dz * dz) < t.sx then return t.m end
		elseif math.sqrt(dx * dx + dy * dy + dz * dz) < t.sx then return t.m end
	end
	return "Air"
end

local list = World.new({}).client.load("shared/content/Arenas")
for _, plain in list do
	local w = World.new({})
	w.player("P", { ["local"] = true })
	local arena
	for _, a in w.client.load("shared/content/Arenas") do if a.id == plain.id then arena = a end end
	local V3 = w.roblox.Vector3
	w.task.spawn(function() w.client.load("client/fx/Ground").build(V3.zero, arena.ground, arena.grid, w.client.load("client/match/Sceneries")[arena.id]) end)
	w.run(2)
	C.that(arena.id .. ": no errors", #w.errors == 0, w.errors[1])
	local fires = {}
	for _, d in w.workspace:GetDescendants() do if d.ClassName == "Fire" then table.insert(fires, d) end end
	if fires[1] then
		local cam = w.workspace.CurrentCamera
		local was = cam.CFrame
		cam.CFrame = w.roblox.CFrame.new(fires[1].Parent.Parent.Position + V3.new(3, 0, 0))
		w.run(0.1)
		local near = fires[1].Enabled
		cam.CFrame = w.roblox.CFrame.new(fires[1].Parent.Parent.Position + V3.new(0, 0, 60))
		w.run(0.1)
		C.that(arena.id .. ": a torch goes out only while the camera stands in it", near == false and fires[1].Enabled == true)
		cam.CFrame = was
	end
	measure(w.terrain)
	local half = arena.grid / 2
	local wrong, cells = 0, 0
	for x = 1, arena.grid do
		for z = 1, arena.grid do
			local px, pz = (x - 0.5 - half) * 4, (z - 0.5 - half) * 4
			if math.sqrt(px * px + pz * pz) >= half * 4 then continue end
			cells += 1
			if filled(w.terrain, px, -3, pz) ~= SHOWN[arena.ground(x, z)] or filled(w.terrain, px, -6, pz) ~= "Sand" then wrong += 1 end
		end
	end
	C.that(arena.id .. ": the whole floor is there", wrong == 0 and cells > 600, wrong .. " of " .. cells .. " cells missing")
	local lost, added = 0, 0
	for _, t in w.terrain do
		if t.kind == "voxels" then continue end
		local p = t.cf.Position
		added += 1
		if filled(w.terrain, p.X, p.Y, p.Z) == "Air" then lost += 1 end
	end
	C.that(arena.id .. ": no rock has been erased", lost == 0, lost .. " of " .. added)
end
C.done()
