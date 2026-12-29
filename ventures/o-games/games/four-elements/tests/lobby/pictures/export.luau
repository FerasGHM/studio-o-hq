--!nocheck
-- Writes the lobby's scenery as numbers, for drawing pictures without Roblox Studio.
--   lune run tests/lobby/pictures/export <out.json> [detail 1..3] [awake 0|1] [lobby|room]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local R = require("../roblox")
local out, detail, awake, what = process.args[1], tonumber(process.args[2] or "3"), process.args[3] ~= "0", process.args[4] or "lobby"
local w = R.new()
local modes = w.load("shared/content/Flags").modes
modes.story, modes.guardian = false, false -- as in the first version
local Kit = w.load("client/lobby/world/Kit")
local k = Kit.new("Lobby", detail)
k.folder.Parent = w.workspace
local tally = {}
local function step(name, fn) local n = k.count; fn(); tally[name] = k.count - n end
local land = nil
if what == "room" then
	step("room", function() w.load("client/lobby/world/Room").build(k) end)
else
	step("plaza", function() w.load("client/lobby/world/Plaza").build(k) end)
	for _, e in { "Fire", "Air", "Water", "Earth" } do step(e, function() w.load("client/lobby/world/Temples").build(k, e, awake) end) end
	local Land = w.load("client/lobby/world/Land")
	Land.colours(w.workspace.Terrain)
	land = { span = Land.SPAN, sea = Land.SEA, h = {}, m = {}, colours = {}, extras = {} }
	for z = -Land.SPAN, Land.SPAN, 4 do for x = -Land.SPAN, Land.SPAN, 4 do
		local h = Land.height(x, z)
		table.insert(land.h, math.floor(h * 100) / 100)
		table.insert(land.m, Land.cover(x, z, h).Name)
	end end
	for name, c in w.colours do land.colours[name] = { c.R, c.G, c.B } end
	for _, e in Land.extras() do table.insert(land.extras, { e.x, e.y, e.z, e.r, e.h, e.m.Name }) end
end
for _, m in k.moves do m.fn(1.7) end
local parts, signs = {}, {}
for _, p in k.folder:GetDescendants() do
	if not p:IsA("BasePart") then continue end
	local c = { p.CFrame:GetComponents() }
	for i = 1, 12 do c[i] = math.floor(c[i] * 1e4 + 0.5) / 1e4 end
	if string.match(p.Name, "^Sign_") or string.match(p.Name, "^Pad_") or string.match(p.Name, "^Board_") then table.insert(signs, { p.Name, c[1], c[2], c[3] }) end
	if p.Transparency >= 1 then continue end
	local kind = if p.ClassName == "WedgePart" then "wedge" elseif p:FindFirstChildOfClass("SpecialMesh") then "egg" elseif p.Shape and p.Shape.Name ~= "Block" then p.Shape.Name else "box"
	table.insert(parts, { k = kind, s = { p.Size.X, p.Size.Y, p.Size.Z }, c = c, r = { p.Color.R, p.Color.G, p.Color.B }, m = p.Material.Name, t = p.Transparency, f = p.Reflectance, h = p.CastShadow, i = p.CanCollide })
end
local lights = {}
for _, p in k.folder:GetDescendants() do if p.ClassName == "PointLight" then local q = p.Parent.CFrame.Position; table.insert(lights, { q.X, q.Y, q.Z, p.Color.R, p.Color.G, p.Color.B, p.Range, p.Brightness }) end end
fs.writeFile(out, serde.encode("json", { parts = parts, land = land, signs = signs, lights = lights }))
print("parts", k.count, "moving", #k.moves, "lights", #lights)
for n, c in tally do print("  " .. n, c) end
for _, x in w.warnings do print("WARN", x) end
