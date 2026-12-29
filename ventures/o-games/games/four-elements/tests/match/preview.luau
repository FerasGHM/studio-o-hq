--!nocheck
-- Writes what an arena is made of to a file, so it can be looked at without Studio (preview.html).
--   lune run tests/match/preview.luau out.json EmberholdTerrace
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local World = require("./roblox")
local out, id = process.args[1], process.args[2]
local w = World.new({})
w.player("P", { ["local"] = true })
local arena
for _, a in w.client.load("shared/content/Arenas") do if a.id == id then arena = a end end
assert(arena, "no arena " .. tostring(id))
local Sceneries = w.client.load("client/match/Sceneries")
local V3 = w.roblox.Vector3
w.task.spawn(function() w.client.load("client/fx/Ground").build(V3.zero, arena.ground, arena.grid, Sceneries[id]) end)
w.run(3)
assert(#w.errors == 0, w.errors[1])
local function nums(cf) return { cf:GetComponents() } end
local parts, count = {}, 0
for _, d in w.services.Workspace:GetDescendants() do
	if d:IsA("BasePart") and d.ClassName ~= "Terrain" then
		count += 1
		local mesh = d:FindFirstChildOfClass("SpecialMesh")
		if d.Transparency < 1 then table.insert(parts, { cf = nums(d.CFrame), size = { d.Size.X, d.Size.Y, d.Size.Z }, color = { d.Color.R, d.Color.G, d.Color.B }, shape = if mesh then "Ball" else d.Shape.Name, m = d.Material.Name, t = d.Transparency }) end
	end
end
local terrain, voxels = {}, 0
for _, x in w.terrain do
	if x.kind ~= "voxels" then table.insert(terrain, { kind = x.kind, cf = nums(x.cf), size = { x.size.X, x.size.Y, x.size.Z }, m = x.m })
	else
		-- only the top of each column is drawn
		local lo = x.cf.Position - x.size / 2
		local cols = {}
		for i, plane in x.occ do
			for zi = 1, #plane[1] do
				for y = #plane, 1, -1 do
					voxels += 1
					if plane[y][zi] > 0 then
						table.insert(cols, { lo.X + i * 4 - 2, lo.Y + (y - 1 + plane[y][zi]) * 4, lo.Z + zi * 4 - 2, x.mats[i][y][zi].Name })
						if x.mats[i][y][zi].Name ~= "Water" then break end
					end
				end
			end
		end
		if cols[1] then table.insert(terrain, { kind = "columns", cols = cols }) end
	end
end
local L = w.services.Lighting
fs.writeFile(out, serde.encode("json", { grid = arena.grid, parts = parts, terrain = terrain, clock = L.ClockTime, air = { L.Atmosphere.Color.R, L.Atmosphere.Color.G, L.Atmosphere.Color.B } }))
print(id, count .. " parts", #terrain .. " terrain pieces")
process.exit(0)
