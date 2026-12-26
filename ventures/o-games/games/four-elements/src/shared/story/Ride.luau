--!strict
-- Rides: the mine cart and the glider. The body is carried along the route; the player moves it sideways
-- (and up and down on a glider), jumps, and ducks by holding guard. Pure; the client moves its own body
-- with the same function the server and the tests use.
local Course = require("./Course")
export type Obstacle = {
	s: number, -- distance along the route
	kind: string, -- "beam": duck | "gap": jump | "rock": steer clear | "ring": fly through (a glider's goal, costs nothing to miss)
	from: number?, to: number?, -- sideways extent; default the whole width
	y: number?, radius: number?, -- rings
}
export type Ride = { speed: number, half: number, up: number?, obstacles: { Obstacle }, damage: number?, look: string? } -- up: how far it can climb and sink
export type Rider = { s: number, side: number, up: number, vy: number, hop: number, duck: boolean, next: number, rings: number }
local Ride = {}
Ride.STEER, Ride.JUMP, Ride.GRAVITY = 20, 26, 90 -- sideways speed; a hop on the cart

function Ride.new(s: number?): Rider return { s = s or 0, side = 0, up = 0, vy = 0, hop = 0, duck = false, next = 1, rings = 0 } end
-- steer -1 to 1 (right is positive), climb -1 to 1. Returns the obstacles met in this step: { obstacle, hit }.
function Ride.step(r: Ride, b: Rider, steer: number, climb: number, jump: boolean, duck: boolean, dt: number): { { it: Obstacle, hit: boolean } }
	local before = b.s
	b.s += r.speed * dt
	b.side = math.clamp(b.side + steer * Ride.STEER * dt, -r.half, r.half)
	if r.up then b.up = math.clamp(b.up + climb * Ride.STEER * dt, -r.up, r.up) end
	if jump and b.hop <= 0 and not r.up then b.vy = Ride.JUMP end
	b.vy -= Ride.GRAVITY * dt
	b.hop = math.max(0, b.hop + b.vy * dt)
	if b.hop == 0 then b.vy = math.max(0, b.vy) end
	b.duck = duck and b.hop == 0
	local met = {}
	for _, o in r.obstacles do
		if o.s > before and o.s <= b.s then
			local inside = b.side >= (o.from or -r.half) - 1 and b.side <= (o.to or r.half) + 1
			local hit
			if o.kind == "beam" then hit = inside and not b.duck
			elseif o.kind == "gap" then hit = inside and b.hop < 0.8
			elseif o.kind == "ring" then hit = (b.side - (o.from or 0)) ^ 2 + (b.up - (o.y or 0)) ^ 2 <= (o.radius or 5) ^ 2
			else hit = inside end
			if o.kind == "ring" and hit then b.rings += 1 end
			table.insert(met, { it = o, hit = hit })
		end
	end
	return met
end
function Ride.place(route: { Course.Point }, b: Rider): (Course.Point, number, number)
	local p, dx, dz = Course.point(route, b.s)
	return { x = p.x - dz * b.side, y = p.y + b.up + b.hop, z = p.z + dx * b.side }, dx, dz
end
return Ride
