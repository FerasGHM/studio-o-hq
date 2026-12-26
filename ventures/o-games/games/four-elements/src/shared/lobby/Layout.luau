--!strict
-- Where everything in the lobby stands. Read by the server (who is on a pad) and the client (what to
-- draw, what to open). Studs; +x is east, -z is north; the plaza floor is y = 0. Source: plan/lobby.md.
local Layout = {}

Layout.RADIUS = 100 -- the plaza
Layout.DAIS = 20 -- the round steps under the Great Bell
Layout.COURT = { width = 72, depth = 84, floor = 4 } -- each temple's court starts at the plaza's edge

-- A direction from the centre. `side` is to the right when looking outward.
export type Way = { x: number, z: number }
local function way(degrees: number): Way -- clockwise from north
	local a = math.rad(degrees)
	return { x = math.sin(a), z = -math.cos(a) }
end
function Layout.at(w: Way, side: number, out: number): (number, number)
	return w.x * out - w.z * side, w.z * out + w.x * side
end

export type Temple = { element: string, name: string, mentor: string, guardian: string, ult: string, way: Way }
Layout.Temples = {
	Fire = { element = "Fire", name = "Emberhold", mentor = "Brannoc", guardian = "The Firebird", ult = "Firebird", way = way(0) },
	Air = { element = "Air", name = "Skyhaven", mentor = "Wren", guardian = "The Storm Eye", ult = "StormEye", way = way(90) },
	Water = { element = "Water", name = "Tidewatch", mentor = "Sela", guardian = "The Leviathan", ult = "Leviathan", way = way(180) },
	Earth = { element = "Earth", name = "Stonereach", mentor = "Odo", guardian = "The Colossus", ult = "Colossus", way = way(270) },
} :: { [string]: Temple }

-- Distances outward from the centre inside every temple.
Layout.MENTOR = { side = -12, out = 118 }
Layout.RING = { side = 0, out = 134, radius = 13 } -- where skills are tried on a dummy
Layout.ALTAR = { side = 0, out = 162 }
Layout.ROOST = { side = 0, out = 206 }

-- What a player can walk up to. `opens` is a screen in api/Events.SCREENS.
export type Station = { id: string, x: number, z: number, radius: number, opens: string?, element: string?, height: number }
local list: { Station } = {}
local function station(id: string, w: Way, side: number, out: number, radius: number, height: number, opens: string?, element: string?)
	local x, z = Layout.at(w, side, out)
	table.insert(list, { id = id, x = x, z = z, radius = radius, height = height, opens = opens, element = element })
end
Layout.Ways = { battle = way(45), guardian = way(135), event = way(225), story = way(315), east = way(90) }
local W = Layout.Ways
station("table", W.east, 14, 30, 8, 9, "sets")
station("story", W.story, 0, 78, 13, 34, "story")
station("guardian", W.guardian, 0, 78, 13, 32, "guardians")
station("market", W.east, -31, 64, 10, 17, "shop")
station("mirror", W.east, 25, 62, 6, 15, "tryon")
station("limited", W.east, 37, 60, 5, 12, "shop")
station("vip", W.east, 41, 74, 5, 10, "shop")
for _, e in { "Fire", "Air", "Water", "Earth" } do
	local t = Layout.Temples[e]
	station("altar", t.way, Layout.ALTAR.side, Layout.ALTAR.out, 10, 13, "skills", e)
	station("mentor", t.way, Layout.MENTOR.side, Layout.MENTOR.out, 7, 11, nil, e)
	station("roost", t.way, 0, 176, 8, 16, nil, e)
end
Layout.Stations = list

-- The Battle Gate's six pads. A pad with two sides is split down the middle; `id` "quick" and "pc" open
-- a screen, the other four are challenge pads and are Modes ids.
export type Pad = { id: string, side: number, out: number, wide: number, deep: number, sides: number, places: number, x: number, z: number }
local function pad(id: string, side: number, out: number, wide: number, deep: number, sides: number, places: number): Pad
	local x, z = Layout.at(W.battle, side, out)
	return { id = id, side = side, out = out, wide = wide, deep = deep, sides = sides, places = places, x = x, z = z }
end
Layout.Pads = {
	pad("quick", 0, 53, 15, 11, 1, 0),
	pad("duel", -25, 60, 14, 8, 2, 2),
	pad("pc", 25, 60, 11, 9, 1, 1),
	pad("2v2", -26, 77, 17, 11, 2, 4),
	pad("3v3", 0, 74, 20, 13, 2, 6),
	pad("brawl", 26, 77, 17, 13, 1, 12),
} :: { Pad }

-- Which pad a spot on the ground belongs to, and which side of it (1 = left when facing the gate).
function Layout.padAt(x: number, z: number): (Pad?, number)
	local w = W.battle
	local out, side = x * w.x + z * w.z, -x * w.z + z * w.x
	for _, p in Layout.Pads do
		if math.abs(side - p.side) <= p.wide / 2 and math.abs(out - p.out) <= p.deep / 2 then
			return p, if p.sides == 2 and side > p.side then 2 else 1
		end
	end
	return nil, 1
end

-- The empty Event Ground, beyond the plaza wall.
Layout.EVENT = { out = 190, radius = 56, stones = 12 }
-- The small room a new player sees once, high above everything else.
Layout.ROOM = { x = 0, y = 600, z = 0 }

return Layout
