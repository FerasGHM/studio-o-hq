--!strict
-- What is drawn on the ground: warnings of attacks, their landing, and what stays there and burns or slows.
-- The colour says what to do: orange = move or guard, gold = guard at the last moment, violet = move, no
-- guard helps, light blue = jump. The filling reaches the edge at the moment it lands.
--   Draw.message(kind, info)   Draw.step(dt)   Draw.clear()
local Client = script.Parent.Parent
local Fx = require(Client.fx.Fx)
local MoveFx = require(Client.fx.MoveFx)
local Quality = require(Client.fx.Quality)
local Sfx = require(Client.fx.Sfx)
local Cast = require(script.Parent.Cast)
local Draw = {}
Draw.origin = Vector3.zero
Draw.where = function(_id: number): Vector3? return nil end -- a fighter's feet in the chapter's coordinates; Play answers
local C = Color3.fromRGB
Draw.COLORS = { move = C(255, 112, 52), perfect = C(255, 204, 64), no = C(196, 92, 255), jump = C(96, 214, 255), safe = C(140, 255, 170) }
-- Not too bright: Neon glows, and a pale colour turns solid white.
local ZONE = { Fire = C(255, 96, 30), Water = C(70, 150, 230), Earth = C(140, 108, 70), Air = C(110, 104, 220), Hush = C(120, 120, 130) }
local LIFT = 0.22 -- above the ground, so nothing flickers

type Mark = { info: any, t: number, landed: number?, parts: { BasePart }, fill: { BasePart }, tint: Color3, x: number, z: number, y: number, fx: number, fz: number, still: boolean } -- still: it has not moved since the last frame
local marks: { [number]: Mark } = {}
local zones: { [number]: { parts: { BasePart }, left: number, all: number } } = {}
local folder: Folder? = nil
local function home(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "StoryMarks", workspace
		folder = f
	end
	return folder :: Folder
end

local function slab(tint: Color3, clear: number, shape: string?): BasePart
	local p: any = Instance.new(if shape == "Wedge" then "WedgePart" else "Part")
	if shape == "Disc" then p.Shape = Enum.PartType.Cylinder end
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, tint, clear
	p.Parent = home()
	return p
end
local LAY = CFrame.Angles(0, 0, math.pi / 2)
local function disc(p: BasePart, at: Vector3, radius: number)
	p.Size, p.CFrame = Vector3.new(0.12, math.max(0.1, radius * 2), math.max(0.1, radius * 2)), CFrame.new(at) * LAY
end
-- A flat strip from `from` studs to `to` studs ahead of a frame.
local function strip(p: BasePart, cf: CFrame, from: number, to: number, half: number)
	p.Size, p.CFrame = Vector3.new(math.max(0.1, half * 2), 0.12, math.max(0.1, to - from)), cf * CFrame.new(0, 0, -(from + to) / 2)
end
-- A circle's line, made of short strips.
local function hoop(parts: { BasePart }, first: number, n: number, at: Vector3, radius: number, thick: number)
	local long = 2 * math.pi * radius / n + 0.3
	for i = 0, n - 1 do
		local p = parts[first + i]
		p.Size = Vector3.new(long, 0.14, thick)
		p.CFrame = CFrame.new(at) * CFrame.Angles(0, i / n * math.pi * 2, 0) * CFrame.new(0, 0, -radius)
	end
end
local function frameOf(m: Mark): CFrame
	local at = Draw.origin + Vector3.new(m.x, m.y + LIFT, m.z)
	return CFrame.lookAt(at, at + Vector3.new(m.fx, 0, if m.fx == 0 and m.fz == 0 then 1 else m.fz))
end
local function hoopSize(radius: number): number return math.clamp(math.ceil(radius * 1.2), 12, 40) end

-- Each shape: build(mark) makes the parts, move(mark, k, landing) puts them. k = 0 to 1 until it lands; then
-- landing = 0 to 1 while it is dangerous.
local KIND: { [string]: { build: (Mark, any) -> (), move: (Mark, any, number, number?) -> () } } = {}
KIND.circle = {
	build = function(m, s)
		table.insert(m.parts, slab(m.tint, 0.78, "Disc"))
		table.insert(m.fill, slab(m.tint, 0.5, "Disc"))
		for _ = 1, hoopSize(s.radius) do table.insert(m.parts, slab(m.tint, 0.1)) end
		if s.inner then table.insert(m.parts, slab(Draw.COLORS.safe, 0.6, "Disc")) end
	end,
	move = function(m, s, k)
		local at = frameOf(m).Position
		disc(m.fill[1], at + Vector3.new(0, 0.08, 0), (s.inner or 0) + (s.radius - (s.inner or 0)) * k)
		if m.still then return end
		disc(m.parts[1], at, s.radius)
		hoop(m.parts, 2, hoopSize(s.radius), at + Vector3.new(0, 0.1, 0), s.radius, 0.35)
		if s.inner then disc(m.parts[#m.parts], at + Vector3.new(0, 0.2, 0), s.inner) end
	end,
}
KIND.lane = {
	build = function(m)
		table.insert(m.parts, slab(m.tint, 0.78))
		table.insert(m.parts, slab(m.tint, 0.1)); table.insert(m.parts, slab(m.tint, 0.1)); table.insert(m.parts, slab(m.tint, 0.1))
		table.insert(m.fill, slab(m.tint, 0.5))
	end,
	move = function(m, s, k)
		local cf = frameOf(m)
		strip(m.fill[1], cf * CFrame.new(0, 0.08, 0), 0, s.range * k, s.width)
		if m.still then return end
		strip(m.parts[1], cf, 0, s.range, s.width)
		strip(m.parts[2], cf * CFrame.new(-s.width, 0.05, 0), 0, s.range, 0.17)
		strip(m.parts[3], cf * CFrame.new(s.width, 0.05, 0), 0, s.range, 0.17)
		strip(m.parts[4], cf * CFrame.new(0, 0.05, 0), s.range - 0.35, s.range, s.width)
	end,
}
-- A cone is a fan of narrow triangles, each two wedges back to back.
local STEP = 11
local function fan(s: any): number return math.max(2, math.ceil(s.angle * 2 / STEP)) end
KIND.cone = {
	build = function(m, s)
		for _ = 1, fan(s) * 2 do table.insert(m.parts, slab(m.tint, 0.72, "Wedge")) end
		for _ = 1, fan(s) * 2 do table.insert(m.fill, slab(m.tint, 0.45, "Wedge")) end
		for _ = 1, fan(s) + 2 do table.insert(m.parts, slab(m.tint, 0.1)) end
	end,
	move = function(m, s, k)
		local cf, n = frameOf(m), fan(s)
		local each = math.rad(s.angle * 2 / n)
		local function lay(list: { BasePart }, range: number, up: number)
			local deep, half = range * math.cos(each / 2), range * math.sin(each / 2)
			for i = 0, n - 1 do
				local c = cf * CFrame.new(0, up, 0) * CFrame.Angles(0, math.rad(s.angle) - each * (i + 0.5), 0)
				for side = 0, 1 do
					-- A wedge on its side: its right angle lies in the middle of the far edge, its slope runs back to the point.
					local p = list[i * 2 + side + 1]
					p.Size = Vector3.new(0.12, math.max(0.05, half), math.max(0.05, deep))
					local out = if side == 0 then 1 else -1
					p.CFrame = c * CFrame.fromMatrix(Vector3.new(out * half / 2, 0, -deep / 2), Vector3.new(0, out, 0), Vector3.new(out, 0, 0), Vector3.new(0, 0, -1))
				end
			end
		end
		lay(m.fill, s.range * math.max(0.02, k), 0.08)
		if m.still then return end
		lay(m.parts, s.range, 0)
		for i = 0, n - 1 do
			local c = cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.rad(s.angle) - each * (i + 0.5), 0)
			local p = m.parts[n * 2 + i + 1]
			p.Size, p.CFrame = Vector3.new(2 * s.range * math.sin(each / 2) + 0.2, 0.14, 0.35), c * CFrame.new(0, 0, -s.range * math.cos(each / 2))
		end
		for i = 0, 1 do strip(m.parts[n * 3 + i + 1], cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, math.rad(s.angle) * (i * 2 - 1), 0), 0, s.range, 0.17) end
	end,
}
-- A wave: shown as the place it starts from and how far it runs, then a wall of light runs out.
KIND.ring = {
	build = function(m, s)
		for _ = 1, hoopSize(s.range) do table.insert(m.parts, slab(m.tint, 0.35)) end
		for _ = 1, hoopSize(s.range) do table.insert(m.fill, slab(m.tint, 0.15)) end
	end,
	move = function(m, s, k, landing)
		local at = frameOf(m).Position
		local n = hoopSize(s.range)
		if not m.still then hoop(m.parts, 1, n, at, s.range, 0.4) end
		local from = s.inner or 0
		if landing then
			local r = from + (s.range - from) * landing
			local long = 2 * math.pi * r / n + 0.4
			for i = 0, n - 1 do
				local p = m.fill[i + 1]
				p.Size = Vector3.new(long, 1.6, s.width * 1.2)
				p.CFrame = CFrame.new(at) * CFrame.Angles(0, i / n * math.pi * 2, 0) * CFrame.new(0, 0.7, -r)
			end
		else hoop(m.fill, 1, n, at + Vector3.new(0, 0.05, 0), math.max(1, from + 5 * (1 - k)), 0.5 + k) end
	end,
}
KIND.sweep = {
	build = function(m)
		table.insert(m.parts, slab(m.tint, 0.7)); table.insert(m.fill, slab(m.tint, 0.3))
		for _ = 1, 5 do table.insert(m.parts, slab(m.tint, 0.82)) end
	end,
	move = function(m, s, k, landing)
		local cf = frameOf(m)
		-- lookAt's frame has its right side opposite to the turn of the rules, hence the minus.
		local function arm(turn: number): CFrame return cf * CFrame.Angles(0, -math.rad(turn), 0) end
		if not m.still then strip(m.parts[1], arm(0), 0, s.range, s.width) end
		for i = 1, if m.still then 0 else 5 do strip(m.parts[i + 1], arm(math.sign(s.turn) * i * 9), 0, s.range * (1 - i * 0.05), s.width * (0.9 - i * 0.13)) end -- which way it will turn
		if landing then
			local p, c = m.fill[1], arm(s.turn * landing)
			p.Size, p.CFrame = Vector3.new(s.width * 2, 1.6, s.range), c * CFrame.new(0, 0.7, -s.range / 2)
		else strip(m.fill[1], arm(0) * CFrame.new(0, 0.08, 0), 0, s.range * k, s.width) end
	end,
}
KIND.all = {
	build = function(m, s)
		table.insert(m.parts, slab(m.tint, 0.86, "Disc"))
		table.insert(m.fill, slab(m.tint, 0.72, "Disc"))
		for _, c in s.safe or {} do
			table.insert(m.parts, slab(Draw.COLORS.safe, 0.55, "Disc"))
			for _ = 1, hoopSize(c.radius) do table.insert(m.parts, slab(Draw.COLORS.safe, 0)) end
		end
	end,
	move = function(m, s, k)
		local at = frameOf(m).Position
		local r = math.min(s.range, 80)
		disc(m.fill[1], at + Vector3.new(0, 0.06, 0), r * k)
		if m.still then return end
		disc(m.parts[1], at, r)
		local n = 2
		for _, c in s.safe or {} do
			local p = Draw.origin + Vector3.new(c.x, m.y + LIFT + 0.14, c.z)
			disc(m.parts[n], p, c.radius)
			hoop(m.parts, n + 1, hoopSize(c.radius), p + Vector3.new(0, 0.06, 0), c.radius, 0.5)
			n += 1 + hoopSize(c.radius)
		end
	end,
}

local function drop(id: number)
	local m = marks[id]
	if not m then return end
	marks[id] = nil
	for _, p in m.parts do p:Destroy() end
	for _, p in m.fill do p:Destroy() end
end
local function dropZone(id: number)
	local z = zones[id]
	if not z then return end
	zones[id] = nil
	for _, p in z.parts do p:Destroy() end
end
local function tintOf(i: any): Color3
	local c = Draw.COLORS
	return if i.jump then c.jump elseif i.guard == "no" then c.no elseif i.guard == "perfect" then c.perfect else c.move
end
local function lay(m: Mark)
	local s = m.info.shape
	local k = math.clamp(m.t / math.max(0.05, m.info.delay), 0, 1)
	local landing = if m.landed then math.clamp((m.t - m.landed) / math.max(0.05, m.info.active), 0, 1) else nil
	KIND[s.kind].move(m, s, k, landing)
	m.still = true
end

function Draw.message(kind: string, info: any)
	if kind == "telegraph" then
		if not KIND[info.shape.kind] then return end
		drop(info.id)
		local m: Mark = { info = info, t = 0, landed = nil, parts = {}, fill = {}, tint = tintOf(info), x = info.x, z = info.z, y = info.y or Cast.floor(info.x, info.z), fx = info.fx, fz = info.fz, still = false }
		marks[info.id] = m
		KIND[info.shape.kind].build(m, info.shape)
		lay(m)
	elseif kind == "land" then
		local m = marks[info.id]
		if not m then return end
		m.landed = m.t
		local s, el = m.info.shape, Cast.tint(m.info.element)
		local cf = frameOf(m)
		if s.kind == "circle" then
			MoveFx.wave(cf, el, 1, s.radius, 1.6, 0.35)
			MoveFx.sparks(cf * CFrame.Angles(math.pi / 2, 0, 0), el, Quality.n(8), 26, 0.8)
		elseif s.kind == "lane" or s.kind == "cone" then MoveFx.jet(cf, el, Quality.n(10), 2, s.range * 2, if s.kind == "cone" then s.angle else 6, 0.4)
		elseif s.kind == "all" then MoveFx.wave(cf, el, 4, math.min(60, s.range), 4, 0.6) end
		Sfx.play(el .. "Heavy", cf.Position)
		local cam = workspace.CurrentCamera
		local d = (cam.CFrame.Position - cf.Position).Magnitude
		if d < 70 then Fx.kick(0.35 * (1 - d / 70)) end
	elseif kind == "unmark" then drop(info.id)
	elseif kind == "zone" then
		dropZone(info.id)
		local color = ZONE[info.element] or ZONE.Hush
		local at = Draw.origin + Vector3.new(info.x, Cast.floor(info.x, info.z) + LIFT - 0.06, info.z)
		local p = slab(color, if info.slow then 0.45 elseif info.element == "Air" then 0.75 else 0.6, "Disc")
		disc(p, at, info.radius)
		local z = { parts = { p }, left = info.time, all = info.time }
		if not info.slow and Quality.at(2) then
			local e = Instance.new("ParticleEmitter")
			e.Texture = "rbxasset://textures/particles/fire_main.dds"
			e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.4), color)
			e.Size, e.LightEmission = NumberSequence.new(info.radius * 0.35, 0), 0.8
			e.Rate, e.Lifetime, e.Speed = Quality.n(14), NumberRange.new(0.5, 0.9), NumberRange.new(3, 7)
			e.EmissionDirection = Enum.NormalId.Right -- the disc lies on its side: its right is up
			e.Parent = p
		end
		zones[info.id] = z
	elseif kind == "sweep" then
		for id in table.clone(zones) do dropZone(id) end
		for id, m in table.clone(marks) do if not m.landed then drop(id) end end
	end
end
function Draw.step(dt: number)
	for id, m in table.clone(marks) do
		m.t += dt
		local i = m.info
		if not m.landed then
			if i.follow and i.delay - m.t > (i.lock or 0) then
				local p = Draw.where(i.follow)
				if p then m.still, m.x, m.z = false, p.X, p.Z; if not i.y then m.y = Cast.floor(p.X, p.Z) end end
			end
			-- The blow is announced by its own message; without one the mark goes by itself.
			if m.t > i.delay + 1.2 then drop(id); continue end
		elseif m.t - m.landed > i.active + 0.06 then drop(id); continue end
		lay(m)
	end
	for id, z in table.clone(zones) do
		z.left -= dt
		if z.left <= 0 then dropZone(id); continue end
		if z.left < 0.6 then z.parts[1].Transparency = 1 - 0.4 * z.left / 0.6 end
	end
end
function Draw.clear()
	for id in table.clone(marks) do drop(id) end
	for id in table.clone(zones) do dropZone(id) end
end
Draw.SHAPES = KIND
return Draw
