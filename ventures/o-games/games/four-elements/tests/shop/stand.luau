--!nocheck
-- A stand with bodies on it for looking at looks without Roblox Studio: the game's own drawing code runs in the
-- pretend Roblox of tests/lobby, the joints are really bent, and particles, trails and beams are worked out
-- roughly (their place, size, colour and time; not Roblox's own textures).
--   local s = Stand.new(); local m = s.body("Me", CFrame); s.pass(1.2); s.save(file, camera from, camera to)
-- tests/shop/look.mjs turns what save writes into a picture.
local fs, serde, rbx = require("@lune/fs"), require("@lune/serde"), require("@lune/roblox")
local R = require("../lobby/roblox")
local V3, CF = rbx.Vector3, rbx.CFrame
local Stand = {}

-- joint, part, on, size, where it holds on to the other, where it is held
local LIMBS = {
	{ "Root", "LowerTorso", "HumanoidRootPart", V3.new(2, 0.4, 1), V3.new(0, -1, 0), V3.new(0, -0.2, 0) },
	{ "Waist", "UpperTorso", "LowerTorso", V3.new(2, 1.6, 1), V3.new(0, 0.2, 0), V3.new(0, -0.8, 0) },
	{ "Neck", "Head", "UpperTorso", V3.new(1.2, 1.2, 1.2), V3.new(0, 0.8, 0), V3.new(0, -0.6, 0) },
}
for side, s in { Right = 1, Left = -1 } do
	for _, l in {
		{ side .. "Shoulder", side .. "UpperArm", "UpperTorso", V3.new(1, 1.17, 1), V3.new(s, 0.563, 0), V3.new(-0.5 * s, 0.394, 0) },
		{ side .. "Elbow", side .. "LowerArm", side .. "UpperArm", V3.new(1, 1.05, 1), V3.new(0, -0.334, 0), V3.new(0, 0.259, 0) },
		{ side .. "Wrist", side .. "Hand", side .. "LowerArm", V3.new(1, 0.3, 1), V3.new(0, -0.501, 0), V3.new(0, 0.125, 0) },
		{ side .. "Hip", side .. "UpperLeg", "LowerTorso", V3.new(1, 1.22, 1), V3.new(0.5 * s, -0.2, 0), V3.new(0, 0.421, 0) },
		{ side .. "Knee", side .. "LowerLeg", side .. "UpperLeg", V3.new(1, 1.19, 1), V3.new(0, -0.401, 0), V3.new(0, 0.379, 0) },
		{ side .. "Ankle", side .. "Foot", side .. "LowerLeg", V3.new(1, 0.3, 1), V3.new(0, -0.547, 0), V3.new(0, 0.102, 0) },
	} do table.insert(LIMBS, l) end
end

local WHITE, PLAIN = rbx.ColorSequence.new(rbx.Color3.new(1, 1, 1)), { [0.5] = rbx.NumberSequence.new(0.5), [1] = rbx.NumberSequence.new(1), [0] = rbx.NumberSequence.new(0) }
local function at(seq, k, plain) -- a NumberSequence or ColorSequence at 0 to 1; `plain` = Roblox's own when none was given
	seq = seq or (if plain then PLAIN[plain] else WHITE)
	local keys = seq.Keypoints
	for i = 2, #keys do
		local a, b = keys[i - 1], keys[i]
		if k <= b.Time then
			local u = if b.Time > a.Time then (k - a.Time) / (b.Time - a.Time) else 1
			return if type(a.Value) == "number" then a.Value + (b.Value - a.Value) * u else a.Value:Lerp(b.Value, u)
		end
	end
	return keys[#keys].Value
end

-- The limbs of a body around its root part, each on its joint.
function Stand.limbs(new, m, cloth)
	for _, l in LIMBS do
		local p = new("Part")
		p.Name, p.Size, p.Transparency = l[2], l[4], 0
		p.Color = if string.find(l[2], "Torso") then cloth or rbx.Color3.fromRGB(72, 120, 158) elseif string.find(l[2], "Leg") or string.find(l[2], "Foot") then rbx.Color3.fromRGB(52, 50, 66) else rbx.Color3.fromRGB(224, 172, 136)
		p.Material = rbx.Enum.Material.SmoothPlastic
		p.Parent = m
		local j = new("Motor6D")
		j.Name, j.C0, j.C1, j.Transform = l[1], CF.new(l[5]), CF.new(l[6]), CF.new()
		j.Part0, j.Part1 = m:FindFirstChild(l[3]), p
		j.Parent = p
	end
end
function Stand.new(o)
	local w = R.new(o)
	local s = { w = w, bodies = {}, sounds = {} }
	local flying, live, tracks, seed = {}, {}, {}, 7
	local function roll() seed = seed * 48271 % 2147483647; return seed / 2147483647 end
	local function whole(a) -- the place of an Attachment or a part
		if a:IsA("BasePart") then return a.CFrame or CF.new() end
		return (a.Parent and a.Parent.CFrame or CF.new()) * (a.CFrame or CF.new(a.Position or V3.zero))
	end
	local function throw(e, n)
		if not e.Parent then return end
		local host = whole(e.Parent)
		for _ = 1, n do
			local dir = host
			local spread = e.SpreadAngle or rbx.Vector2.new()
			dir = dir * CF.Angles(math.rad((roll() * 2 - 1) * spread.Y), math.rad((roll() * 2 - 1) * spread.X), 0)
			local from = host.Position
			local p = e.Parent
			if p:IsA("BasePart") and p.Size then from = host * V3.new((roll() - 0.5) * p.Size.X, (roll() - 0.5) * p.Size.Y, (roll() - 0.5) * p.Size.Z) end
			local sp, li = e.Speed or rbx.NumberRange.new(0), e.Lifetime or rbx.NumberRange.new(1)
			table.insert(flying, { e = e, at = from, v = dir.LookVector * (sp.Min + (sp.Max - sp.Min) * roll()), t = 0, life = math.max(0.01, li.Min + (li.Max - li.Min) * roll()), turn = roll() * 6, on = if e.LockedToPart then host:PointToObjectSpace(from) else nil })
		end
	end
	local new = w.env.Instance.new
	-- Places inside places, which the lobby's tests never needed: an Attachment knows where it is in the world.
	local kind = getmetatable(new("Folder"))
	local read, write = kind.__index, kind.__newindex
	kind.__index = function(i, key)
		if key == "WorldPosition" or key == "WorldCFrame" then return if key == "WorldPosition" then whole(i).Position else whole(i) end
		local v = read(i, key)
		if v == nil and key == "CFrame" then return CF.new() end
		return if v == nil and key == "Position" then (rawget(i, "__props").CFrame or CF.new()).Position else v
	end
	kind.__newindex = function(i, key, v)
		if rawget(i, "__class") == "Attachment" and (key == "WorldPosition" or key == "Position") then
			local on = i.Parent
			local p = if key == "WorldPosition" and on and on:IsA("BasePart") and on.ClassName ~= "Terrain" then on.CFrame:PointToObjectSpace(v) else v
			key, v = "CFrame", CF.new(p) * (rawget(i, "__props").CFrame or CF.new()).Rotation
		end
		write(i, key, v)
	end
	w.env.Instance.new = function(class, parent)
		local i = new(class, parent)
		if class == "ParticleEmitter" then
			i.Emit = function(self, n) throw(self, n) end
			live[i] = 0
		elseif class == "Trail" or class == "Beam" then tracks[i] = {}
		elseif class == "Sound" then table.insert(s.sounds, i) end
		return i
	end
	w.env.Random.new = function(sd)
		local q = (sd or 7) * 7919 % 2147483647 + 1
		local function r() q = q * 48271 % 2147483647; return q / 2147483647 end
		return {
			NextNumber = function(_, a, b) return (a or 0) + r() * ((b or 1) - (a or 0)) end, NextInteger = function(_, a, b) return a + math.floor(r() * (b - a + 1)) end,
			NextUnitVector = function() local v = V3.new(r() - 0.5, r() - 0.5, r() - 0.5); return if v.Magnitude > 0.01 then v.Unit else V3.new(0, 1, 0) end,
		}
	end
	w.env.game:GetService("Debris").AddItem = function(_, i, sec) w.env.task.delay(sec or 10, function() i:Destroy() end) end
	w.workspace.GlobalWind = V3.zero
	w.strict = false

	-- A body, plain and in cloth of one colour, standing on the floor at `cf`.
	function s.body(name, cf, cloth)
		local m = new("Model")
		m.Name = name
		local root = new("Part")
		root.Name, root.Size, root.Transparency, root.CFrame, root.AssemblyLinearVelocity = "HumanoidRootPart", V3.new(2, 2, 1), 1, cf * CF.new(0, 3, 0), V3.zero
		root.Parent = m
		Stand.limbs(new, m, cloth)
		local h = new("Humanoid")
		h.HipHeight, h.Parent = 2, m
		m.Parent = w.workspace
		s.bodies[name] = m
		s.bend(m)
		return m
	end
	function s.bend(m)
		for _, l in LIMBS do
			local p = m:FindFirstChild(l[2])
			local j = p and p:FindFirstChild(l[1])
			if j then p.CFrame = j.Part0.CFrame * j.C0 * j.Transform * j.C1:Inverse() end
		end
	end
	s.move = nil -- (dt) -> (): moves the bodies' roots before each picture
	function s.pass(seconds)
		local n = math.max(1, math.floor(seconds * 30 + 0.5))
		for _ = 1, n do
			local dt = 1 / 30
			if s.move then s.move(dt) end
			w.pass(dt)
			for _, m in s.bodies do if m.Parent then s.bend(m) end end
			for e, due in live do
				if rawget(e, "__gone") then live[e] = nil; continue end
				if not e:IsDescendantOf(w.workspace) or not e.Enabled then continue end
				due += (e.Rate or 0) * dt
				throw(e, math.floor(due))
				live[e] = due % 1
			end
			for i = #flying, 1, -1 do
				local p = flying[i]
				p.t += dt * (p.e.TimeScale or 1)
				if p.t >= p.life or rawget(p.e, "__gone") then flying[i] = flying[#flying]; flying[#flying] = nil; continue end
				if p.on then p.at = whole(p.e.Parent) * p.on; continue end
				p.v = (p.v + (p.e.Acceleration or V3.zero) * dt) * math.exp(-dt * (p.e.Drag or 0) * 0.69)
				p.at += p.v * dt
			end
			for t, list in tracks do
				if rawget(t, "__gone") then tracks[t] = nil; continue end
				if t.ClassName == "Trail" and t:IsDescendantOf(w.workspace) and t.Attachment0 then
					for i = #list, 1, -1 do if w.now - list[i].t > (t.Lifetime or 2) then table.remove(list, i) end end
					if t.Enabled ~= false then table.insert(list, { t = w.now, a = whole(t.Attachment0).Position, b = whole(t.Attachment1).Position }) end
				end
			end
		end
	end
	local function three(v) return { v.X, v.Y, v.Z } end
	local function rgb(c) return { c.R, c.G, c.B } end
	function s.picture(eye, to)
		local parts, dots, bands = {}, {}, {}
		for _, p in w.workspace:GetDescendants() do
			if not p:IsA("BasePart") or p.ClassName == "Terrain" or not p.Size or not p.CFrame then continue end
			local clear = 1 - (1 - (p.Transparency or 0)) * (1 - (p.LocalTransparencyModifier or 0))
			if clear >= 0.99 then continue end
			table.insert(parts, { shape = if p.ClassName == "WedgePart" then "Wedge" elseif p.Shape then p.Shape.Name else "Block", size = three(p.Size), cf = { p.CFrame:GetComponents() }, color = rgb(p.Color or rbx.Color3.new(0.6, 0.6, 0.6)), clear = clear, neon = p.Material ~= nil and p.Material.Name == "Neon" })
		end
		for _, p in flying do
			local k, e = p.t / p.life, p.e
			local tex = string.match(tostring(e.Texture), "([%w_]+)%.%a+$") or "glow"
			table.insert(dots, { at = three(p.at + (eye - p.at).Unit * (e.ZOffset or 0)), size = at(e.Size, k, 1), color = rgb(at(e.Color, k)), clear = at(e.Transparency, k, 0), glow = e.LightEmission or 0, bright = e.Brightness or 1, tex = tex, turn = p.turn + k, squash = if e.Squash then at(e.Squash, k) else 0, flat = e.Orientation == rbx.Enum.ParticleOrientation.VelocityPerpendicular, along = if e.Orientation == rbx.Enum.ParticleOrientation.VelocityParallel then three(p.v) else nil, way = three(p.v) })
		end
		for t, list in tracks do
			if not t:IsDescendantOf(w.workspace) then continue end
			local rows = {}
			if t.ClassName == "Trail" then
				for i = #list, 1, -1 do
					local k = (w.now - list[i].t) / (t.Lifetime or 2)
					local mid, half = (list[i].a + list[i].b) / 2, (list[i].a - list[i].b) / 2 * (if t.WidthScale then at(t.WidthScale, k) else 1)
					if t.FaceCamera then
						local next_ = list[math.max(1, i - 1)]
						local along = mid - (next_.a + next_.b) / 2
						local side = along:Cross(eye - mid)
						if side.Magnitude > 0.001 then half = side.Unit * half.Magnitude end
					end
					table.insert(rows, { a = three(mid + half), b = three(mid - half), color = rgb(at(t.Color, k)), clear = at(t.Transparency, k, 0.5) })
				end
			elseif t.Attachment0 and t.Attachment1 and t.Enabled ~= false then
				local a, b = whole(t.Attachment0), whole(t.Attachment1)
				local p0, p3 = a.Position, b.Position
				local p1, p2 = p0 + a.XVector * (t.CurveSize0 or 0), p3 - b.XVector * (t.CurveSize1 or 0)
				local last = p0
				for i = 0, 12 do
					local u = i / 12
					local p = p0 * (1 - u) ^ 3 + p1 * 3 * u * (1 - u) ^ 2 + p2 * 3 * u * u * (1 - u) + p3 * u ^ 3
					local along = if i == 0 then p1 - p0 else p - last
					if along.Magnitude < 0.001 then along = p3 - p0 end
					local side = if t.FaceCamera then along:Cross(eye - p) else a.YVector:Lerp(b.YVector, u)
					if not t.FaceCamera then side = a.ZVector:Lerp(b.ZVector, u) end
					local wide = (t.Width0 or 1) + ((t.Width1 or 1) - (t.Width0 or 1)) * u
					side = if side.Magnitude > 0.001 then side.Unit * wide / 2 else V3.zero
					table.insert(rows, { a = three(p + side), b = three(p - side), color = rgb(at(t.Color, u)), clear = at(t.Transparency, u, 0.5) })
					last = p
				end
			end
			if #rows > 1 then table.insert(bands, { rows = rows, glow = t.LightEmission or 0 }) end
		end
		return { parts = parts, dots = dots, bands = bands, eye = three(eye), to = three(to) }
	end
	-- `list`: { { name, picture } }, drawn side by side
	function s.sheet(file, list, across, wide, high) fs.writeFile(file, serde.encode("json", { list = list, across = across or 4, wide = wide or 320, high = high or 320 })) end
	return s
end
return Stand
