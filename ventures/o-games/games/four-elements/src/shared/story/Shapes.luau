--!strict
-- Ground shapes of boss attacks: the same numbers draw the warning and decide who is hit.
-- A shape is placed by a frame: a point and the direction it faces. Studs and degrees.
--   circle  radius, inner?          a disc, or a band when `inner` is set
--   cone    range, angle            `angle` to each side
--   lane    range, width            a strip from the frame forward; `width` to each side
--   ring    range, width, inner?    a wave running outward from `inner` to `range` while it lands
--   sweep   range, width, turn      an arm that turns by `turn` degrees while it lands
--   all     range, safe?            everything within `range`, except the safe circles { x, z, radius }
local Types = require("../api/Types")
export type Shape = Types.Shape & { inner: number?, turn: number?, safe: { { x: number, z: number, radius: number } }? }
export type Frame = { x: number, z: number, fx: number, fz: number, y: number? } -- y: only reaches people at this height; nil = all
local Shapes = {}
Shapes.KINDS = { circle = { "radius" }, cone = { "range", "angle" }, lane = { "range", "width" }, ring = { "range", "width" }, sweep = { "range", "width", "turn" }, all = { "range" } } :: { [string]: { string } }
local BODY = 1.2 -- how far a fighter's body reaches from its centre

-- k = how far the landing has run, 0 to 1. Only rings and sweeps change with it.
-- grow = studs added on every side; bots use it to keep a margin.
function Shapes.inside(s: Shape, at: Frame, k: number, px: number, pz: number, grow: number?): boolean
	local pad = BODY + (grow or 0)
	local dx, dz = px - at.x, pz - at.z
	local d = math.sqrt(dx * dx + dz * dz)
	if s.kind == "circle" then
		return d <= (s.radius :: number) + pad and d >= (s.inner or -99) - pad
	elseif s.kind == "cone" then
		if d > s.range + pad then return false end
		if d < 2.5 then return true end
		return (dx * at.fx + dz * at.fz) / d >= math.cos(math.min(math.pi, math.rad(s.angle :: number) + pad / d))
	elseif s.kind == "lane" then
		local along = dx * at.fx + dz * at.fz
		return along >= -pad and along <= s.range + pad and math.abs(dx * at.fz - dz * at.fx) <= (s.width :: number) + pad
	elseif s.kind == "ring" then
		local r = (s.inner or 0) + (s.range - (s.inner or 0)) * k
		return math.abs(d - r) <= (s.width :: number) + pad
	elseif s.kind == "sweep" then
		local a = math.rad((s.turn :: number) * k)
		local c, n = math.cos(a), math.sin(a)
		return Shapes.inside({ kind = "lane", range = s.range, width = s.width } :: any, { x = at.x, z = at.z, fx = at.fx * c - at.fz * n, fz = at.fx * n + at.fz * c }, 0, px, pz, grow)
	elseif s.kind == "all" then
		if d > s.range + pad then return false end
		for _, c in s.safe or {} do
			if (px - c.x) ^ 2 + (pz - c.z) ^ 2 <= math.max(0, c.radius - (grow or 0)) ^ 2 then return false end
		end
		return true
	end
	return false
end

-- What is wrong with a shape, or nil.
function Shapes.problem(s: Shape): string?
	local need = Shapes.KINDS[s.kind]
	if not need then return "unknown shape " .. tostring(s.kind) end
	for _, key in need do
		if type((s :: any)[key]) ~= "number" then return s.kind .. " needs " .. key end
	end
	return nil
end
return Shapes
