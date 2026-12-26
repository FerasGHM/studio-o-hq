--!strict
-- Earth's own building blocks: rock that is torn out of this floor, carries, breaks and falls.
-- Only the Earth stream edits this file; looks/Earth and scenes/Earth use it.
-- Colours come from the wearer's palette and from the floor itself.
local Fx = script.Parent.Parent
local Anim = require(Fx.Anim)
local Grand = require(Fx.Grand)
local Palette = require(Fx.Palette)
local Quality = require(Fx.Quality)
local Scars = require(Fx.Scars)
local Sfx = require(Fx.Sfx)
local Tempo = require(Fx.Tempo)
local Wind = require(Fx.Wind)
type Look = Palette.Look
local Stone = {}
local V, rnd, UPWARD, FLAT = Vector3.new, math.random, Grand.UPWARD, Vector3.new(1, 0, 1)
local TAU = math.pi * 2
Stone.FLAT = FLAT
local AWAY = CFrame.new(0, -200, 0) -- where a piece waits, out of sight, until it is put in its place

local folder = workspace:FindFirstChild("Forms") :: Folder
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "Forms"
	folder.Parent = workspace
end

local function out(k: number): number return 1 - (1 - k) ^ 3 end
Stone.out = out
function Stone.part(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end
function Stone.smooth(k: number): number return k * k * (3 - 2 * k) end
-- Fades a part that the lens is about to pass through, or that hides a fighter from it.
local function shy(p: BasePart, reach: number)
	local d = (workspace.CurrentCamera.CFrame.Position - p.Position).Magnitude - p.Size.Magnitude * 0.35
	p.LocalTransparencyModifier = math.clamp((reach - d) / reach, 0, 1)
end
-- Broken rock is lighter than weathered rock, so no two neighbours are the same.
function Stone.color(look: Look): Color3 return look.ink[3]:Lerp(look.ink[4], rnd() ^ 1.6 * 0.6) end
function Stone.block(look: Look, size: Vector3): Part
	local p = Grand.part(size, Stone.color(look), if rnd() < 0.3 then Enum.Material.Basalt else Enum.Material.Slate)
	p.CastShadow = Quality.at(3)
	p.CFrame = AWAY
	p.Parent = folder
	return p
end
local function corner(size: Vector3, color: Color3): BasePart
	local p = Instance.new("CornerWedgePart")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size, p.Color, p.Material, p.CFrame = size, color, Enum.Material.Slate, AWAY
	p.Parent = folder
	return p
end

export type Bit = { p: BasePart, v: Vector3, spin: Vector3 }
-- Broken pieces under gravity: they bounce once or twice, lie for a moment and sink.
function Stone.fall(bits: { Bit }, floor: number, stay: number)
	local list = {}
	for _, b in bits do table.insert(list, { p = b.p, v = b.v, spin = b.spin, at = b.p.Position, turn = b.p.CFrame.Rotation, rest = floor + math.min(b.p.Size.X, b.p.Size.Y, b.p.Size.Z) * 0.36, still = false }) end
	Tempo.run(stay, function(_, dt)
		for _, b in list do
			if not b.still then
				b.v -= V(0, 150 * dt, 0)
				b.at += b.v * dt
				b.turn = CFrame.Angles(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) * b.turn
				if b.at.Y < b.rest and b.v.Y < 0 then
					b.at = V(b.at.X, b.rest, b.at.Z)
					if b.v.Y > -14 then b.still = true end
					b.v = V(b.v.X * 0.5, -b.v.Y * 0.28, b.v.Z * 0.5)
					b.spin *= 0.4
				end
				b.p.CFrame = CFrame.new(b.at) * b.turn
			end
			shy(b.p, 9)
		end
	end, function()
		Tempo.run(0.5, function(k) for _, b in list do b.p.CFrame = CFrame.new(b.at - V(0, b.p.Size.Magnitude * 0.8 * k * k, 0)) * b.turn end end, function() for _, b in list do b.p:Destroy() end end)
	end)
end
-- Pieces of rock thrown from a point along `dir`, inside `wide` (0 straight to 1 half a sphere).
function Stone.shards(look: Look, at: Vector3, dir: Vector3, n: number, speed: number, wide: number, big: number, floor: number)
	local bits = {}
	local ground = Scars.ground(V(at.X, floor, at.Z))
	for _ = 1, Quality.n(n) do
		local s = big * (0.35 + rnd() ^ 2)
		local p = Stone.block(look, V(s, s * (0.5 + rnd() * 0.4), s * (0.6 + rnd() * 0.6)))
		p.Color = p.Color:Lerp(ground, rnd() * 0.45)
		local go = (dir + V(rnd() - 0.5, rnd() - 0.4, rnd() - 0.5) * 2 * wide).Unit * speed * (0.45 + rnd() * 0.75)
		p.CFrame = CFrame.new(at + V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * big) * CFrame.Angles(rnd() * 6, rnd() * 6, 0)
		table.insert(bits, { p = p, v = go, spin = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 26 } :: Bit)
	end
	Stone.fall(bits, floor, 0.9 + rnd() * 0.3)
end
-- Dust pushed out along the floor on all sides, low and fast, with a slower cloud over it.
function Stone.puff(look: Look, at: Vector3, n: number, size: number, speed: number)
	Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, n, size, speed, 86, 0.9, 0.12)
	Wind.dust(look, CFrame.new(at + V(0, 0.4, 0)) * UPWARD, math.ceil(n * 0.4), size * 1.3, speed * 0.45, 40, 1.3, 0.35)
end
-- Slabs of this floor tipped up in a ring, leaning away from the middle. They stay.
function Stone.ring(at: Vector3, r: number, n: number, size: number, tip: number, first: number?)
	local m = Quality.n(n)
	for i = 1, m do
		local a = CFrame.new(at) * CFrame.Angles(0, (first or 0) + i / m * TAU + (rnd() - 0.5) * 0.3, 0)
		Scars.slab((a * CFrame.new(0, 0, -r * (0.92 + rnd() * 0.16))).Position, a.LookVector, size * (0.8 + rnd() * 0.4), tip)
	end
end
-- The floor itself jumps: a ring of tiles heaves up and drops back. Rings one after another make a wave.
-- `arc` in degrees round the look direction of `foot`.
function Stone.heave(foot: CFrame, r: number, high: number, time: number, arc: number?)
	local color, made, y = Scars.ground((foot * CFrame.new(0, 0, -math.min(r, 6))).Position)
	local wide = math.rad(arc or 360)
	local n = Quality.n(math.clamp(math.floor(r * wide * 0.27), 3, 16))
	local list = {}
	for i = 1, n do
		local a = foot * CFrame.Angles(0, ((i - 0.5) / n - 0.5) * wide + (rnd() - 0.5) * 0.1, 0) * CFrame.new(0, 0, -r)
		local w = r * wide / n * (0.86 + rnd() * 0.3)
		local p = Grand.part(V(w, 1.6 + high * 0.6, 1.8 + rnd() * 0.9), color:Lerp(Color3.fromRGB(120, 96, 70), rnd() * 0.5), made)
		p.Parent = folder
		table.insert(list, { p = p, cf = CFrame.new(a.X, y, a.Z) * a.Rotation, h = high * (0.6 + rnd() * 0.6), lag = rnd() * 0.15 })
		p.CFrame = CFrame.new(a.X, y - 6, a.Z)
	end
	Tempo.run(time, function(k)
		for _, s in list do
			local q = math.clamp((k - s.lag) / (1 - s.lag), 0, 1)
			local up = math.sin(math.min(1, q * 1.02) ^ 0.6 * math.pi)
			s.p.CFrame = s.cf * CFrame.new(0, s.h * up - s.p.Size.Y / 2 - 0.05, 0) * CFrame.Angles(0.5 * up, 0, 0)
			shy(s.p, 7)
		end
	end, function() for _, s in list do s.p:Destroy() end end)
end
-- Teeth of rock: each { x, z (forward), long, thick, lean sideways, lean forward, wait }.
function Stone.teeth(look: Look, foot: CFrame, list: { { number } }, stay: number)
	for _, t in list do
		Tempo.after(t[7] or 0, function()
			local long, thick = t[3], t[4]
			local base = foot * CFrame.new(t[1], 0, -t[2])
			local axis = base * CFrame.Angles(-(t[6] or 0), 0, -(t[5] or 0)) * CFrame.Angles(0, rnd() * TAU, 0)
			if Grand.covers((base * CFrame.new(0, long * 0.5, 0)).Position, long * 0.7) then long *= 0.55 end
			local color = Stone.color(look)
			local set = {}
			for q = 0, 3 do
				table.insert(set, { p = corner(V(thick * 0.5, long * 1.25, thick * 0.5), color:Lerp(Color3.new(), q * 0.07)), cf = axis * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(-thick * 0.25, 0, thick * 0.25) })
			end
			local function put(h: number) for _, s in set do s.p.CFrame = s.cf * CFrame.new(0, h - long * 0.625, 0); shy(s.p, 6) end end
			put(0)
			-- Shoots past its height, sits back into the floor.
			Tempo.run(0.16, function(k) put(long * (if k < 0.5 then out(k * 2) * 1.12 else 1.12 - 0.12 * (k - 0.5) * 2)) end)
			Tempo.run(stay, function(k) if k > 0.25 then put(long) end end, function()
				Tempo.run(0.45, function(k) put(long * (1 - k * k)) end, function() for _, s in set do s.p:Destroy() end end)
			end)
		end)
	end
end
-- Pebbles and crumbs shaken loose round someone who gathers earth; they hang, then drop with the blow.
function Stone.loosen(look: Look, at: Vector3, r: number, n: number, high: number, time: number)
	local list = {}
	for i = 1, Quality.n(n) do
		local a, d = i * 2.4 + rnd(), r * math.sqrt((i - 0.5) / n + 0.05)
		local s = 0.28 + rnd() ^ 2 * 0.75
		table.insert(list, { p = Stone.block(look, V(s, s * 0.7, s * 0.85)), at = at + V(math.cos(a) * d, 0, math.sin(a) * d), h = high * (0.35 + rnd() * 0.65), lag = rnd() * 0.45, spin = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 9 })
	end
	Tempo.run(time, function(k)
		for _, s in list do
			local q = math.clamp((k - s.lag) / (1 - s.lag), 0, 1)
			s.p.CFrame = CFrame.new(s.at + V(math.sin(k * 60 + s.lag * 9) * 0.05, s.h * out(q) - 0.2, 0)) * CFrame.Angles(s.spin.X * k, s.spin.Y * k, s.spin.Z * k)
			shy(s.p, 8)
		end
	end, function()
		local bits = {}
		for _, s in list do table.insert(bits, { p = s.p, v = V((rnd() - 0.5) * 14, 6 + rnd() * 10, (rnd() - 0.5) * 14), spin = s.spin * 2 } :: Bit) end
		Stone.fall(bits, at.Y, 0.55)
	end)
end

-- A square column of stacked rock with the turf still on its head. `set` says how high it stands.
export type Column = { set: (number) -> (), high: () -> number, shatter: (Vector3, number) -> (), stop: () -> () }
function Stone.column(look: Look, foot: CFrame, wide: number, tall: number): Column
	local ground, made = Scars.ground(foot.Position)
	local rows = if Quality.at(2) then 5 else 3
	local set: { { p: BasePart, cf: CFrame } } = {} -- cf: from the top of the column down
	local row = tall / rows
	for i = 1, rows do
		local w = wide * (0.92 + 0.07 * i) * (0.94 + rnd() * 0.12)
		table.insert(set, { p = Stone.block(look, V(w, row * 1.06, w * (0.9 + rnd() * 0.16))), cf = CFrame.new((rnd() - 0.5) * wide * 0.12, -row * (i - 0.5) - 0.3, (rnd() - 0.5) * wide * 0.12) * CFrame.Angles((rnd() - 0.5) * 0.06, (rnd() - 0.5) * 0.35, (rnd() - 0.5) * 0.06) })
	end
	table.insert(set, { p = Grand.part(V(wide * 1.12, 0.7, wide * 1.08), ground, made), cf = CFrame.new(0, -0.1, 0) * CFrame.Angles(0, 0.12, 0) })
	-- Splinters that were torn up with it and cling to its sides.
	for i = 1, Quality.n(5) do
		local a, l = i * 1.26 + rnd() * 0.4, tall * (0.45 + rnd() * 0.35)
		table.insert(set, { p = Stone.block(look, V(wide * (0.3 + rnd() * 0.2), l, wide * 0.34)), cf = CFrame.Angles(0, a, 0) * CFrame.new(0, -tall + l * 0.42, -wide * 0.56) * CFrame.Angles(-0.12 - rnd() * 0.1, 0, (rnd() - 0.5) * 0.12) })
	end
	for _, s in set do s.p.Parent = folder end
	local live, now = true, 0
	local function put(h: number)
		now = h
		for _, s in set do
			s.p.CFrame = foot * CFrame.new(0, h, 0) * s.cf
			shy(s.p, 6)
		end
	end
	put(0)
	return {
		set = function(h: number) if live then put(h) end end,
		high = function() return now end,
		-- Breaks from the head down, thrown along `v`.
		shatter = function(v: Vector3, force: number)
			if not live then return end
			live = false
			local bits, stump = {}, {}
			for i, s in set do
				-- The lower half drops back into its hole; only the upper half flies.
				if s.p.Position.Y < foot.Position.Y + now * 0.5 then table.insert(stump, { p = s.p, cf = s.p.CFrame }); continue end
				local side = (s.p.Position - foot.Position) * FLAT * 0.3 + V(rnd() - 0.5, 0, rnd() - 0.5)
				s.p.LocalTransparencyModifier = 0
				-- A little smaller than it stood, and far enough out that the middle stays clear
				-- for whoever comes down there.
				s.p.Size *= V(0.72, 0.8, 0.72)
				local a = i * 2.4 + rnd()
				local go = (side.Unit * 0.5 + V(math.cos(a), 0, math.sin(a))).Unit * force * (0.8 + rnd() * 0.5)
				table.insert(bits, { p = s.p, v = go + v * (0.5 + rnd() * 0.6) + V(0, force * (0.15 + rnd() * 0.45), 0), spin = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 11 } :: Bit)
			end
			Stone.fall(bits, foot.Position.Y, 0.6 + rnd() * 0.15)
			local down = now * 0.75 + 2
			Tempo.run(0.16, function(k) for _, s in stump do s.p.CFrame = s.cf - V(0, down * k * k, 0) end end, function() for _, s in stump do s.p:Destroy() end end)
		end,
		stop = function()
			if not live then return end
			live = false
			local h = now
			Tempo.run(0.35, function(k) for _, s in set do s.p.CFrame = foot * CFrame.new(0, h - (h + 1) * k * k, 0) * s.cf end end, function() for _, s in set do s.p:Destroy() end end)
		end,
	}
end

-- Calls `fn` once, when the drawn body comes down on the floor (or after `most` seconds).
function Stone.lands(model: Model, act: string, floor: number, after: number, most: number, fn: (Vector3) -> ())
	local done = false
	Tempo.run(most + 0.3, function()
		if done then return end
		local name, t = Anim.acting(model)
		if name ~= act then done = t > 0 or name ~= nil; return end
		local at = Anim.where(model)
		if t > after and (at.Y - floor < 1.7 or t > most) then done = true; fn(V(at.X, floor, at.Z)) end
	end)
end
-- A body that hits the floor hard: it leaves its dent.
function Stone.dent(look: Look, foot: Vector3, dir: Vector3, size: number)
	Sfx.play("thump", foot, 0.85)
	Stone.puff(look, foot, 9 + size * 2, 1.8 + size * 0.4, 18 + size * 3)
	Scars.crack(CFrame.lookAt(foot, foot + dir), 2.6 + size, 2, 360)
	Stone.ring(foot, 3 + size * 0.2, 3, 1.4 + size * 0.2, 0.42, rnd() * 6) -- low, so that the body in it can be seen
	Stone.shards(look, foot + V(0, 0.5, 0), Vector3.yAxis, 4 + size, 20 + size * 3, 0.7, 0.8, foot.Y)
end
-- A blow or shot stopped by a raised wall: chips fly back at whoever struck. `at` is on the face of the
-- wall, `back` points from the wall to them.
function Stone.chipped(look: Look, at: Vector3, back: Vector3, floor: number)
	Sfx.play(look.sound.crack, at, 1.3)
	Stone.shards(look, at, back + Vector3.yAxis * 0.5, 6, 32, 0.4, 0.8, floor)
	Wind.dust(look, CFrame.lookAt(at, at + back), 5, 1.8, 16, 50, 0.5, 0.2)
end
-- A piece of a wall that comes up later than the rest, because somebody stood there: crumbs and a little
-- dust at its foot, no shake and no loud sound; the wall has had those already.
function Stone.late(look: Look, foot: Vector3)
	Stone.puff(look, foot, 4, 2, 14)
	Stone.shards(look, foot + V(0, 1, 0), Vector3.yAxis, 2, 26, 0.35, 0.8, foot.Y)
end
-- Both bodies give way along the blow and slide back a little: a guard that held.
function Stone.both(by: Model, foe: Model, dir: Vector3, back: number, away: number, busy: (Model?) -> boolean)
	Tempo.run(0.62, function(k)
		local far = if k < 0.35 then out(k / 0.35) else 1 - Stone.smooth((k - 0.35) / 0.65)
		if not busy(by) then Anim.offset(by, dir * -back * far) end
		if not busy(foe) then Anim.offset(foe, dir * away * far) end
	end, function() for _, m in { by, foe } do if not busy(m) then Anim.offset(m, Vector3.zero) end end end)
end
-- The body nearest to a spot on the floor, other than `not_`; one of `only`, when that is given.
function Stone.near(at: Vector3, reach: number, not_: Model, only: { Model }?): Model?
	local best, who = reach, nil
	for _, m in Anim.bodies() do
		if m == not_ or (only and not table.find(only, m)) then continue end
		local d = ((Anim.where(m) - at) * FLAT).Magnitude
		if d < best and Anim.where(m).Y - at.Y < 14 then best, who = d, m end
	end
	return who
end

-- Any larger body of rock put together from blocks: { size, place, turf? }. `set` puts it somewhere,
-- `shatter` throws its pieces apart along `v`. With `show`, pieces between the lens and that point turn
-- to glass: an onlooker may stand on any side. With `glass`, all of it is.
export type Mass = { set: (CFrame, Vector3?, boolean?) -> (), shatter: (Vector3, number, number) -> (), stop: () -> () }
function Stone.mass(look: Look, blocks: { { any } }, floor: Vector3): Mass
	local ground, made = Scars.ground(floor)
	local set: { { p: BasePart, cf: CFrame } } = {}
	for _, b in blocks do
		local p = Stone.block(look, b[1])
		if b[3] then p.Color, p.Material = ground, made end
		table.insert(set, { p = p, cf = b[2] })
	end
	local live = true
	return {
		set = function(cf: CFrame, show: Vector3?, glass: boolean?)
			if not live then return end
			local eye = workspace.CurrentCamera.CFrame.Position
			local line = if show then show - eye else Vector3.zero
			for _, s in set do
				s.p.CFrame = cf * s.cf
				shy(s.p, 7)
				if glass then s.p.LocalTransparencyModifier = math.max(s.p.LocalTransparencyModifier, 0.86)
				elseif show then
					local k = (s.p.Position - eye):Dot(line) / math.max(1, line:Dot(line))
					if k > 0 and k < 0.96 and (s.p.Position - eye - line * k).Magnitude < s.p.Size.Magnitude * 0.6 + 2 then s.p.LocalTransparencyModifier = math.max(s.p.LocalTransparencyModifier, 0.82) end
				end
			end
		end,
		shatter = function(v: Vector3, force: number, y: number)
			if not live then return end
			live = false
			local bits, mid = {}, Vector3.zero
			for _, s in set do mid += s.p.Position / #set end
			for _, s in set do
				s.p.LocalTransparencyModifier = 0
				s.p.Size *= 0.46
				-- Away from the middle: whoever lay under it stays in sight.
				local off = (s.p.Position - mid) * FLAT + V(rnd() - 0.5, 0, rnd() - 0.5)
				table.insert(bits, { p = s.p, v = v * (0.5 + rnd() * 0.7) + (off.Unit * (0.7 + rnd() * 0.6) + V(0, rnd() * 0.6, 0)) * force, spin = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 9 } :: Bit)
			end
			Stone.fall(bits, y, 0.8 + rnd() * 0.2)
		end,
		stop = function() live = false; for _, s in set do s.p:Destroy() end end,
	}
end
-- A piece of cliff: `wide` along its face, standing on its foot, broken rows of rock with turf on top.
function Stone.cliff(look: Look, floor: Vector3, wide: number, tall: number, deep: number): Mass
	local list: { { any } } = {}
	local rows, cols = if Quality.at(2) then 4 else 3, if Quality.at(2) then 3 else 2
	for r = 1, rows do
		for c = 1, cols do
			local w, h = wide / cols, tall / rows
			table.insert(list, { V(deep * (0.85 + rnd() * 0.35), h * 1.12, w * 1.1), CFrame.new((rnd() - 0.5) * deep * 0.22, h * (r - 0.5), w * (c - 0.5) - wide / 2) * CFrame.Angles((rnd() - 0.5) * 0.12, (rnd() - 0.5) * 0.16, (rnd() - 0.5) * 0.1) })
		end
	end
	for c = 1, cols do table.insert(list, { V(deep * 1.15, 1, wide / cols * 1.12), CFrame.new(0, tall + 0.3 + rnd() * 0.5, wide / cols * (c - 0.5) - wide / 2) * CFrame.Angles(0, (rnd() - 0.5) * 0.2, 0), true }) end
	return Stone.mass(look, list, floor)
end

-- A hill torn out of the land: broken rock with turf and trees on its head and one long root under
-- it that ends in a point, `Stone.ROOT` of its size below its middle.
Stone.ROOT = 1.1
function Stone.hill(look: Look, floor: Vector3, size: number): Mass
	local list: { { any } } = {}
	local n = if Quality.at(2) then 8 else 5
	for i = 1, n do
		local a = i / n * TAU + rnd() * 0.4
		local w = size * (0.42 + rnd() * 0.16)
		table.insert(list, { V(w, size * (0.4 + rnd() * 0.22), w * 0.9), CFrame.Angles(0, a, 0) * CFrame.new(0, size * (0.02 + rnd() * 0.16), -size * 0.27) * CFrame.Angles(0.24 + rnd() * 0.16, rnd() - 0.5, (rnd() - 0.5) * 0.3) })
	end
	table.insert(list, { V(size * 0.7, size * 0.5, size * 0.66), CFrame.new(0, size * 0.08, 0) })
	for i = 1, 3 do
		local a = CFrame.Angles(0, i * 2.1, 0)
		table.insert(list, { V(size * 0.62, size * 0.09, size * 0.56), a * CFrame.new(0, size * (0.36 + rnd() * 0.05), -size * 0.17) * CFrame.Angles(0.08, rnd(), 0), true })
	end
	local mass = Stone.mass(look, list, floor)
	-- The root: four corner wedges make one point, a few smaller ones hang beside it.
	local more = {}
	local function spike(at: CFrame, thick: number, long: number)
		for q = 0, 3 do
			-- Seen from below it is all shade, so its faces are lit earth, each a tone of its own.
			local p = corner(V(thick / 2, long, thick / 2), look.ink[3]:Lerp(look.ink[2], 0.12 + 0.16 * ((q * 2 + #more) % 5)))
			p.Material = Enum.Material.Ground
			table.insert(more, { p = p, cf = at * CFrame.Angles(math.pi, 0, 0) * CFrame.new(0, long / 2, 0) * CFrame.Angles(0, q * math.pi / 2, 0) * CFrame.new(-thick / 4, 0, thick / 4) })
		end
	end
	spike(CFrame.new(0, -size * 0.12, 0), size * 0.8, size * (Stone.ROOT - 0.12))
	for i = 1, if Quality.at(2) then 4 else 2 do
		spike(CFrame.Angles(0, i * 1.6 + 0.5, 0) * CFrame.new(0, -size * 0.1, -size * 0.27) * CFrame.Angles(0.14, 0, 0), size * (0.3 + rnd() * 0.1), size * (0.42 + rnd() * 0.2))
	end
	-- Roots that were torn off with it still hang round the edge.
	for i = 1, Quality.n(9) do
		local l = size * (0.22 + rnd() * 0.3)
		local a = CFrame.Angles(0, i * 0.7 + rnd() * 0.4, 0) * CFrame.new(0, -size * (0.1 + rnd() * 0.2), -size * (0.3 + rnd() * 0.1)) * CFrame.Angles(0.35 - rnd() * 0.6, 0, (rnd() - 0.5) * 0.6)
		local root = Grand.part(V(0.35, l, 0.35), Color3.fromRGB(150, 112, 76), Enum.Material.Wood)
		root.CFrame, root.Parent = AWAY, folder
		table.insert(more, { p = root, cf = a * CFrame.new(0, -l / 2, 0) })
	end
	for i = 1, Quality.n(4) do
		local a = CFrame.Angles(0, i * 1.7, 0) * CFrame.new(0, size * 0.4, -size * (0.1 + rnd() * 0.24))
		local trunk = Grand.part(V(0.7, size * 0.18, 0.7), Color3.fromRGB(104, 76, 54), Enum.Material.Wood)
		local crown = Grand.part(Vector3.one * size * 0.16, Color3.fromRGB(86, 132, 60), Enum.Material.Grass, Enum.PartType.Ball)
		trunk.CFrame, crown.CFrame = AWAY, AWAY
		trunk.Parent, crown.Parent = folder, folder
		table.insert(more, { p = trunk, cf = a * CFrame.new(0, size * 0.09, 0) })
		table.insert(more, { p = crown, cf = a * CFrame.new(0, size * 0.22, 0) })
	end
	local live = true
	local function drop() live = false; for _, s in more do s.p:Destroy() end end
	return {
		set = function(cf: CFrame) mass.set(cf); if live then for _, s in more do s.p.CFrame = cf * s.cf; shy(s.p, 7) end end end,
		shatter = function(v: Vector3, force: number, y: number) drop(); mass.shatter(v, force, y) end,
		stop = function() drop(); mass.stop() end,
	}
end

-- A giant of rock that stands in the floor up to its waist. Hands are given in its own space, in
-- units of `s` studs (shoulders at 6, forward is -Z); `up` 0 to 1 is how far it has climbed out.
Stone.FIST = 1.35 -- from the middle of a fist to its knuckles, in those units
export type Giant = { pose: (CFrame, Vector3, Vector3, number) -> (), crumble: (Vector3, number) -> (), stop: () -> () }
function Stone.giant(look: Look, floor: Vector3, s: number): Giant
	local ground, made = Scars.ground(floor)
	local body: { { p: BasePart, at: CFrame } } = {}
	local all: { BasePart } = {}
	local function add(size: Vector3): Part
		local p = Stone.block(look, size * s)
		p.Color, p.Material = look.ink[3]:Lerp(look.ink[2], 0.08 + rnd() * 0.42), Enum.Material.Slate -- lighter than loose rock: it stands against the sky
		table.insert(all, p)
		return p
	end
	local function on(size: Vector3, at: CFrame): Part
		local p = add(size)
		table.insert(body, { p = p, at = CFrame.new(at.Position * s) * at.Rotation })
		return p
	end
	on(V(3.4, 3.6, 2.6), CFrame.new(0, 1.2, 0.1) * CFrame.Angles(0, 0.1, 0))
	on(V(4.4, 2.4, 3), CFrame.new(0, 3.7, 0) * CFrame.Angles(0.08, -0.05, 0.03))
	on(V(2.7, 2.2, 1.2), CFrame.new(-1.3, 5.2, -1) * CFrame.Angles(-0.1, 0.16, 0.05)) -- the two halves of the chest
	on(V(2.7, 2.2, 1.2), CFrame.new(1.3, 5.2, -1) * CFrame.Angles(-0.1, -0.16, -0.05))
	on(V(5, 2.2, 2.4), CFrame.new(0, 5.6, 0.5) * CFrame.Angles(0.16, 0, 0))
	on(V(1.7, 1.7, 1.8), CFrame.new(0, 7.3, -0.9) * CFrame.Angles(-0.12, 0, 0))
	on(V(2.1, 0.55, 1.2), CFrame.new(0, 8, -1.4) * CFrame.Angles(-0.25, 0, 0)) -- brow
	on(V(1.5, 0.7, 1.3), CFrame.new(0, 6.5, -1.5)) -- jaw
	for _, w in { -1, 1 } do
		on(V(2.4, 1.9, 2.8), CFrame.new(3.1 * w, 6.2, 0) * CFrame.Angles(0, 0.1 * w, -0.3 * w))
		local turf = on(V(2.3, 0.4, 2.5), CFrame.new(3.3 * w, 7.25, 0.05) * CFrame.Angles(0, 0.3 * w, -0.3 * w))
		turf.Color, turf.Material = ground, made
		local eye = on(V(0.44, 0.22, 0.2), CFrame.new(0.45 * w, 7.5, -1.84) * CFrame.Angles(0, 0, 0.25 * w))
		eye.Color, eye.Material = look.ink[2], Enum.Material.Neon
	end
	local arms = {}
	for _, w in { -1, 1 } do
		arms[w] = { upper = add(V(1.5, 1.5, 1)), lower = add(V(1.9, 1.8, 1)), fist = add(V(2.2, 2, 1.9)), knuckle = add(V(2.35, 0.95, 0.8)), thumb = add(V(0.7, 0.8, 1.5)) }
	end
	local live = true
	local function limb(p: BasePart, a: Vector3, b: Vector3)
		p.Size = V(p.Size.X, p.Size.Y, (b - a).Magnitude * 1.1)
		p.CFrame = CFrame.lookAt((a + b) / 2, b)
	end
	return {
		pose = function(cf: CFrame, left: Vector3, right: Vector3, up: number)
			if not live then return end
			local root = cf * CFrame.new(0, -9.5 * s * (1 - up), 0)
			for _, x in body do x.p.CFrame = root * x.at end
			for w, hand in { [-1] = left, [1] = right } do
				local arm = arms[w]
				local shoulder, fist = root * (V(3.4 * w, 6, 0) * s), root * (hand * s)
				local mid, span = (shoulder + fist) / 2, (fist - shoulder).Magnitude
				local bend = math.sqrt(math.max(0.2, (3.9 * s) ^ 2 - (span / 2) ^ 2))
				local elbow = mid + root:VectorToWorldSpace(V(0.8 * w, -0.5, 0.5).Unit) * math.min(bend, 2.8 * s)
				limb(arm.upper, shoulder, elbow)
				limb(arm.lower, elbow, fist)
				local f = CFrame.lookAt(fist, fist + (fist - elbow))
				arm.fist.CFrame = f
				arm.knuckle.CFrame = f * CFrame.new(0, 0.5 * s, -0.95 * s)
				arm.thumb.CFrame = f * CFrame.new(-1.15 * w * s, -0.2 * s, -0.4 * s)
			end
			for _, p in all do shy(p, 6) end
		end,
		-- Back to loose stones, thrown a little along `v`.
		crumble = function(v: Vector3, y: number)
			if not live then return end
			live = false
			local bits = {}
			for _, p in all do
				p.LocalTransparencyModifier = 0
				p.Size *= 0.46
				table.insert(bits, { p = p, v = v * (0.6 + rnd() * 0.8) + V(rnd() - 0.5, rnd() * 0.4, rnd() - 0.5) * 26, spin = V(rnd() - 0.5, rnd() - 0.5, rnd() - 0.5) * 7 } :: Bit)
			end
			Stone.fall(bits, y, 1)
		end,
		stop = function() live = false; for _, p in all do p:Destroy() end end,
	}
end
return Stone
