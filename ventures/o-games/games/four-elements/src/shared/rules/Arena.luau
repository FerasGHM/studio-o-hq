--!strict
-- Reactive ground. A grid of cells, each with a base material and live states.
-- Pure logic: the server owns one of these and the client draws the changes.
local Arena = {}
Arena.__index = Arena

Arena.CELL = 4 -- studs
export type Cell = {
	base: string, -- Grass | Stone | Sand | Wood | Pool
	fire: number, wet: number, mud: number, steam: number, dust: number,
	fuel: number, wall: number,
}

local FUEL = { Grass = 1, Wood = 1.8, Stone = 0, Sand = 0, Pool = 0 }
local WALL_HP = 45

function Arena.new(w: number, h: number, baseAt: ((number, number) -> string)?)
	local self = setmetatable({ w = w, h = h, cells = {} :: { Cell }, dirty = {} :: { [number]: boolean }, acc = 0 }, Arena)
	for z = 1, h do
		for x = 1, w do
			local b = if baseAt then baseAt(x, z) else "Grass"
			table.insert(self.cells, { base = b, fire = 0, wet = if b == "Pool" then 1 else 0, mud = 0, steam = 0, dust = 0, fuel = (FUEL :: any)[b], wall = 0 })
		end
	end
	return self
end

export type Arena = typeof(Arena.new(1, 1))

-- World position (arena centred on the origin) to cell index.
function Arena.indexAt(self: Arena, px: number, pz: number): number?
	local x = math.floor(px / Arena.CELL + self.w / 2) + 1
	local z = math.floor(pz / Arena.CELL + self.h / 2) + 1
	if x < 1 or z < 1 or x > self.w or z > self.h then return nil end
	return (z - 1) * self.w + x
end

function Arena.centre(self: Arena, i: number): (number, number)
	local x, z = (i - 1) % self.w, (i - 1) // self.w
	return (x + 0.5 - self.w / 2) * Arena.CELL, (z + 0.5 - self.h / 2) * Arena.CELL
end

function Arena.at(self: Arena, px: number, pz: number): Cell?
	local i = self:indexAt(px, pz)
	return if i then self.cells[i] else nil
end

local function touch(self: Arena, i: number) self.dirty[i] = true end

-- One element touching one cell. Returns the name of the reaction, if any.
local function react(self: Arena, i: number, element: string, p: number): string?
	local c = self.cells[i]
	local out: string? = nil
	if element == "Fire" then
		if c.wet > 0.05 then
			c.steam = math.min(1, c.steam + p)
			if c.base ~= "Pool" then c.wet = math.max(0, c.wet - p) end
			c.mud = math.max(0, c.mud - p) -- baked dry
			out = "Steam"
		elseif c.fuel > 0 then
			c.fire = math.max(c.fire, p)
			out = "Ignite"
		end
	elseif element == "Water" then
		if c.fire > 0.05 then
			c.steam = math.min(1, c.steam + 0.5 + c.fire * 0.5)
			c.fire = 0
			out = "Douse"
		end
		if c.dust > 0.05 then c.dust = 0; out = out or "Settle" end
		c.wet = math.min(1, c.wet + p)
		if (c.base == "Grass" or c.base == "Sand") and c.wet > 0.6 then
			c.mud = math.min(1, c.mud + p * 0.7)
			out = out or "Mud"
		end
	elseif element == "Earth" then
		if c.fire > 0.05 then c.fire = 0; out = "Smother" end
		if c.wet > 0.4 and c.base ~= "Pool" then
			c.mud = 1; out = out or "Mud"
		else
			c.dust = math.min(1, c.dust + p * 0.6); out = out or "Dust"
		end
	elseif element == "Air" then
		if c.fire > 0.05 then c.fire = 1; out = "Fan" end
		if c.steam > 0.05 or c.dust > 0.05 then c.steam = 0; c.dust = 0; out = out or "Clear" end
		if c.base ~= "Pool" then c.wet = math.max(0, c.wet - p * 0.4) end
	end
	touch(self, i)
	return out
end

-- Apply an element over a circle. dirX/dirZ is the wind direction for Air.
-- Returns counts per reaction, used for effects, scoring and bots.
function Arena.apply(self: Arena, element: string, px: number, pz: number, radius: number, power: number, dirX: number?, dirZ: number?): { [string]: number }
	local counts: { [string]: number } = {}
	local r = math.ceil(radius / Arena.CELL)
	local spread: { number } = {}
	for dz = -r, r do
		for dx = -r, r do
			local qx, qz = px + dx * Arena.CELL, pz + dz * Arena.CELL
			local d = math.sqrt((qx - px) ^ 2 + (qz - pz) ^ 2)
			if d <= radius then
				local i = self:indexAt(qx, qz)
				if i then
					local wasFire = self.cells[i].fire > 0.05
					local name = react(self, i, element, power * (1 - 0.4 * d / math.max(radius, 0.1)))
					if name then counts[name] = (counts[name] or 0) + 1 end
					if element == "Air" and wasFire then table.insert(spread, i) end
				end
			end
		end
	end
	-- Wind carries flames two cells downwind.
	if dirX and dirZ then
		for _, i in spread do
			local cx, cz = self:centre(i)
			for step = 1, 2 do
				local j = self:indexAt(cx + dirX * Arena.CELL * step, cz + dirZ * Arena.CELL * step)
				if j and self.cells[j].fuel > 0 and self.cells[j].wet < 0.05 and self.cells[j].fire < 0.05 then
					self.cells[j].fire = 0.8
					counts.Spread = (counts.Spread or 0) + 1
					touch(self, j)
				end
			end
		end
	end
	return counts
end

-- The three cells of a wall across the facing direction. raiseWall puts one of them up.
function Arena.wallCells(self: Arena, px: number, pz: number, dirX: number, dirZ: number): { number }
	local out = {}
	for s = -1, 1 do
		local i = self:indexAt(px - dirZ * s * Arena.CELL, pz + dirX * s * Arena.CELL)
		if i and self.cells[i].base ~= "Pool" and not table.find(out, i) then table.insert(out, i) end
	end
	return out
end
function Arena.raiseWall(self: Arena, i: number)
	self.cells[i].wall = WALL_HP
	self.cells[i].fire = 0
	touch(self, i)
end

-- First wall between two points, or nil.
function Arena.wallBetween(self: Arena, ax: number, az: number, bx: number, bz: number): number?
	local d = math.sqrt((bx - ax) ^ 2 + (bz - az) ^ 2)
	local n = math.max(1, math.ceil(d / (Arena.CELL * 0.5)))
	local own = self:indexAt(ax, az)
	for k = 0, n do
		local i = self:indexAt(ax + (bx - ax) * k / n, az + (bz - az) * k / n)
		if i and i ~= own and self.cells[i].wall > 0 then return i end
	end
	return nil
end

function Arena.damageWall(self: Arena, i: number, amount: number): boolean
	local c = self.cells[i]
	c.wall = math.max(0, c.wall - amount)
	touch(self, i)
	if c.wall == 0 then c.dust = 1; return true end
	return false
end

local STEP = 0.25
function Arena.step(self: Arena, dt: number, rng: () -> number)
	self.acc += dt
	while self.acc >= STEP do
		self.acc -= STEP
		local ignite: { number } = {}
		for i, c in self.cells do
			if c.fire > 0 or c.steam > 0 or c.dust > 0 or c.mud > 0 or c.wall > 0 or (c.wet > 0 and c.base ~= "Pool") then
				touch(self, i)
				if c.fire > 0 then
					c.fuel = math.max(0, c.fuel - STEP * 0.16)
					if c.fuel == 0 then
						c.fire = 0
					elseif rng() < 0.05 then
						local x = (i - 1) % self.w
						local options = { i - self.w, i + self.w, if x > 0 then i - 1 else 0, if x < self.w - 1 then i + 1 else 0 }
						local j = options[math.min(4, math.floor(rng() * 4) + 1)]
						local n = self.cells[j]
						if n and n.fuel > 0.3 and n.wet < 0.05 and n.fire == 0 and n.wall == 0 then table.insert(ignite, j) end
					end
				end
				c.steam = math.max(0, c.steam - STEP * 0.16)
				c.dust = math.max(0, c.dust - STEP * 0.4)
				if c.base ~= "Pool" then c.wet = math.max(0, c.wet - STEP * 0.06) end
				c.mud = math.max(0, c.mud - STEP * 0.07)
				if c.wall > 0 then c.wall = math.max(0, c.wall - STEP * 3.5) end
			elseif c.fuel < (FUEL :: any)[c.base] then
				c.fuel = math.min((FUEL :: any)[c.base], c.fuel + STEP * 0.03) -- grass regrows
				touch(self, i)
			end
		end
		for _, j in ignite do
			self.cells[j].fire = 0.7
			touch(self, j)
		end
	end
end

-- What the ground does to a fighter standing there.
function Arena.effectOn(self: Arena, px: number, pz: number): { speed: number, burn: number, hidden: boolean }
	local c = self:at(px, pz)
	if not c then return { speed = 1, burn = 0, hidden = false } end
	return {
		speed = 1 - 0.35 * c.mud - (if c.base == "Pool" then 0.15 else 0),
		burn = if c.fire > 0.05 then 3 else 0, -- damage per second
		hidden = c.steam > 0.35 or c.dust > 0.6,
	}
end

return Arena
