--!nocheck
-- Writes an arena, as the game's own code builds and moves it, to a file that stage.cjs draws.
--   lune run tools/stage/stage.luau <arena id> <out.json> [from=6] [time=6] [fps=12] [round=1] [ko=2] [ult=4]
--     from   seconds after it was built at which the picture starts
--     round  which round it is;  ko, ult: seconds into the film at which these happen
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local World = require("../../tests/match/roblox")
local id, out = process.args[1], process.args[2]
local o = { from = 6, time = 0, fps = 12, round = 1 }
for i = 3, #process.args do local k, v = string.match(process.args[i], "^(%w+)=(.+)$"); o[k] = tonumber(v) end
local w = World.new({ frame = 1 / 60 })
w.player("P", { ["local"] = true })
-- Particles are thrown by the viewer; bursts are noted here.
local bursts, emitters, eid = {}, {}, {}
local now = 0
local make = w.client.env.Instance.new
w.client.env.Instance = { new = function(class, parent)
	local x = make(class, parent)
	if class == "ParticleEmitter" then
		table.insert(emitters, x)
		eid[x] = #emitters
		w.raw(x).own.Emit = function(_, n) table.insert(bursts, { now, eid[x], n }) end
	end
	return x
end }
local arena
for _, a in w.client.load("shared/content/Arenas") do if a.id == id then arena = a end end
assert(arena, "no arena " .. tostring(id))
local Sceneries = w.client.load("client/match/Sceneries")
local Life = w.client.load("client/match/stages/Life")
local V3 = w.roblox.Vector3
w.workspace.CurrentCamera.CFrame = w.roblox.CFrame.lookAt(V3.new(-18, 9, 7), V3.new(10, 4, -2))
w.task.spawn(function() w.client.load("client/fx/Ground").build(V3.zero, arena.ground, arena.grid, Sceneries[id]) end)
w.run(1)
if Life then Life.all = true end -- everything moves, wherever the viewer looks
if Life then Life.tell("round", { round = o.round }) end
w.run(o.from)
assert(#w.errors == 0, w.errors[1])

local function round(x) return math.floor(x * 1000 + 0.5) / 1000 end
local function nums(cf) local t = { cf:GetComponents() }; for i, x in t do t[i] = round(x) end; return t end
local function rgb(c) return { round(c.R), round(c.G), round(c.B) } end
local parts, index, seen = {}, {}, {}
local function shot()
	local here, list = {}, {}
	for _, d in w.workspace:GetDescendants() do
		if d:IsA("BasePart") and d.ClassName ~= "Terrain" then
			here[d] = true
			local cf, c, t = nums(d.CFrame), rgb(d.Color), round(math.max(d.Transparency, d.LocalTransparencyModifier))
			local s = d.Size
			local key = table.concat(cf, ",") .. table.concat(c, ",") .. t .. s.X .. s.Y .. s.Z
			if not index[d] then
				local mesh = d:FindFirstChildOfClass("SpecialMesh")
				table.insert(parts, { shape = if mesh then "Ball" elseif d.ClassName == "WedgePart" then "Wedge" elseif d.ClassName == "CornerWedgePart" then "Corner" else d.Shape.Name, m = d.Material.Name })
				index[d] = #parts
			end
			if seen[d] ~= key then seen[d] = key; table.insert(list, { index[d], cf, c, t, { s.X, s.Y, s.Z } }) end
		end
	end
	for d in seen do if not here[d] then seen[d] = nil; table.insert(list, { index[d] }) end end
	local L = w.services.Lighting
	local A, G = L.Atmosphere, L:FindFirstChildOfClass("ColorCorrectionEffect")
	local hosts = {}
	for i, e in emitters do
		local a = e.Parent
		if a and e:IsDescendantOf(w.workspace) and e.Enabled then
			hosts[tostring(i)] = nums(if a.ClassName == "Attachment" then a.WorldCFrame else a.CFrame)
		elseif a and e:IsDescendantOf(w.workspace) then hosts["-" .. i] = nums(if a.ClassName == "Attachment" then a.WorldCFrame else a.CFrame) end
	end
	return { t = now, parts = list, hosts = hosts, light = { clock = L.ClockTime, bright = L.Brightness, expose = L.ExposureCompensation, ambient = rgb(L.Ambient), outdoor = rgb(L.OutdoorAmbient), air = rgb(A.Color), decay = rgb(A.Decay), density = A.Density, haze = A.Haze, tint = rgb(G.TintColor) } }
end
local frames = { shot() }
local told = {}
while now < o.time do
	for _, k in { "ko", "ult" } do if o[k] and now >= o[k] and not told[k] then told[k] = true; Life.tell(k, {}) end end
	w.run(1 / o.fps)
	now += 1 / o.fps
	table.insert(frames, shot())
end
assert(#w.errors == 0, w.errors[1])

local function seq(s) local r = {}; for _, k in s.Keypoints do table.insert(r, if type(k.Value) == "number" then { k.Time, k.Value } else { k.Time, k.Value.R, k.Value.G, k.Value.B }) end; return r end
local kinds, beams, fires = {}, {}, {}
for i, e in emitters do
	local a = e.Parent
	local s = if a and a:IsA("BasePart") then a.Size else V3.zero
	kinds[i] = { tex = tostring(e.Texture), color = seq(e.Color), size = seq(e.Size), clear = seq(e.Transparency), rate = e.Rate, life = { e.Lifetime.Min, e.Lifetime.Max }, speed = { e.Speed.Min, e.Speed.Max }, spread = { e.SpreadAngle.X, e.SpreadAngle.Y }, way = e.EmissionDirection.Name, pull = { e.Acceleration.X, e.Acceleration.Y, e.Acceleration.Z }, drag = e.Drag, glow = e.LightEmission, turn = { e.Rotation.Min, e.Rotation.Max }, box = { s.X, s.Y, s.Z } }
end
for _, d in w.workspace:GetDescendants() do
	if d.ClassName == "Beam" and d.Attachment0 and d.Attachment1 then
		table.insert(beams, { a = nums(d.Attachment0.WorldCFrame), b = nums(d.Attachment1.WorldCFrame), c0 = d.CurveSize0, c1 = d.CurveSize1, w0 = d.Width0, w1 = d.Width1, color = seq(d.Color), clear = seq(d.Transparency), tex = tostring(d.Texture), len = d.TextureLength, speed = d.TextureSpeed, glow = d.LightEmission, face = d.FaceCamera, wrap = d.TextureMode.Name ~= "Stretch" })
	elseif d.ClassName == "Fire" then
		local p = d.Parent.WorldPosition
		table.insert(fires, { p.X, p.Y, p.Z, d.Size, rgb(d.Color), rgb(d.SecondaryColor) })
	end
end
-- Terrain: the top of every column, and the shapes added to it
local tops, water, shapes = {}, {}, {}
for _, x in w.terrain do
	if x.kind ~= "voxels" then table.insert(shapes, { x.kind, nums(x.cf), { x.size.X, x.size.Y, x.size.Z }, x.m }); continue end
	local lo = x.cf.Position - x.size / 2
	for i, plane in x.occ do
		for zi = 1, #plane[1] do
			for y = #plane, 1, -1 do
				if plane[y][zi] > 0 then
					local m = x.mats[i][y][zi].Name
					local at = { lo.X + i * 4 - 2, round(lo.Y + (y - 1 + plane[y][zi]) * 4), lo.Z + zi * 4 - 2, m }
					if m == "Water" then if y == #plane or plane[y + 1][zi] == 0 then table.insert(water, at) end else table.insert(tops, at); break end
				end
			end
		end
	end
end
local colors = {}
for m, c in w.ground or {} do colors[m] = rgb(c) end
local total, moving = 0, 0
for _, f in { frames[1] } do total = #f.parts end
for i = 2, #frames do moving = math.max(moving, #frames[i].parts) end
fs.writeFile(out, serde.encode("json", { grid = arena.grid, shapes = shapes, tops = tops, water = water, kinds = kinds, bursts = bursts, beams = beams, fires = fires, parts = parts, frames = frames }))
local rate = 0
for _, k in kinds do rate += k.rate end
print(string.format("%s: %d parts, at most %d moving in a frame, %d beams, %d emitters (%.0f particles alive), %d fires", id, total, moving, #beams, #kinds, (function() local n = 0; for _, k in kinds do n += k.rate * (k.life[1] + k.life[2]) / 2 end; return n end)(), #fires))
process.exit(0)
