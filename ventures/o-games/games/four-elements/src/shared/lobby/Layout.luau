--!strict
-- Where everything in the lobby stands. Read by the server (who is on a pad) and the client (what to
-- draw, what to open). Studs; +x is east, -z is north; the plaza floor is y = 0. Source: plan/lobby.md.
local Flags = require("../content/Flags")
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
Layout.Ways = { battle = way(180), guardian = way(135), event = way(225), story = way(315) }
local W = Layout.Ways
if Flags.modes.story then station("story", W.story, 0, 78, 13, 34, "story") end
if Flags.modes.guardian then station("guardian", W.guardian, 0, 78, 13, 32, "guardians") end
-- The stage in front of the Great Bell: what is new in the shop, each worn by a figure on its own round stand.
-- `reach` is how close a player has to come to one of them.
Layout.STAGE = { z = 26, wide = 18, floor = 1.6, stand = 3.4, across = 8, reach = 11 }
Layout.STANDS = 4
-- The middle of stand n: x and z. On the client, Plaza.stand(n) is its top, looking at the players who arrive.
function Layout.stand(n: number): (number, number)
	local x = (n - (Layout.STANDS + 1) / 2) * 8.2
	return x, Layout.STAGE.z + 9 - x * x / 34
end
-- The big book beside the arrival point: the guide to read.
Layout.BOOK = { side = -10.5, out = 77 }
station("book", W.battle, Layout.BOOK.side, Layout.BOOK.out, 8, 7, "book")
for _, e in { "Fire", "Air", "Water", "Earth" } do
	local t = Layout.Temples[e]
	station("altar", t.way, Layout.ALTAR.side, Layout.ALTAR.out, 10, 13, "skills", e)
	station("mentor", t.way, Layout.MENTOR.side, Layout.MENTOR.out, 7, 11, nil, e)
	if Flags.modes.guardian then station("roost", t.way, 0, 176, 8, 16, nil, e) end
end
Layout.Stations = list

-- The battle pads: four groups on both sides of the path from the arrival point to the stage. One colour and
-- one big sign for each way to fight; every pad of a group does the same. `mode` is a Modes id. A pad with two
-- sides is split down the middle. tests/lobby checks that nothing stands on, over or in front of any of them.
-- `side` counts to the left of a player who arrives.
export type Group = { mode: string, side: number, out: number, wide: number, deep: number }
Layout.Groups = {
	{ mode = "duel", side = 56, out = 33, wide = 27, deep = 23 },
	{ mode = "2v2", side = 25, out = 48, wide = 17, deep = 25 },
	{ mode = "3v3", side = -25, out = 48, wide = 17, deep = 25 },
	{ mode = "brawl", side = -56, out = 33, wide = 27, deep = 23 },
} :: { Group }
export type Pad = { id: string, mode: string, side: number, out: number, wide: number, deep: number, sides: number, places: number, x: number, z: number }
local function pad(id: string, mode: string, side: number, out: number, wide: number, deep: number, sides: number, places: number): Pad
	local x, z = Layout.at(W.battle, side, out)
	return { id = id, mode = mode, side = side, out = out, wide = wide, deep = deep, sides = sides, places = places, x = x, z = z }
end
Layout.Pads = {
	pad("duel", "duel", 49.4, 38.5, 11, 8.5, 2, 2),
	pad("duel2", "duel", 62.6, 38.5, 11, 8.5, 2, 2),
	pad("duel3", "duel", 49.4, 27.5, 11, 8.5, 2, 2),
	pad("duel4", "duel", 62.6, 27.5, 11, 8.5, 2, 2),
	pad("2v2", "2v2", 25, 54, 14, 10, 2, 4),
	pad("2v2b", "2v2", 25, 42, 14, 10, 2, 4),
	pad("3v3", "3v3", -25, 54, 14, 10, 2, 6),
	pad("3v3b", "3v3", -25, 42, 14, 10, 2, 6),
	pad("brawl", "brawl", -56, 38.5, 24, 9, 1, 12),
	pad("brawl2", "brawl", -56, 27.5, 24, 9, 1, 12),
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

-- Where a player arrives: on the path from the south, the pads on both sides and the stage straight ahead.
-- Far enough back that on a phone the four boards stand between the buttons at the screen's edges.
-- Never two players on one spot. x and z; they look north.
function Layout.arrive(userId: number): (number, number)
	local n = userId % 12
	return (n % 6 - 2.5) * 2.2, 84 + n // 6 * 4
end

-- The empty Event Ground, beyond the plaza wall. Not built in the first version.
Layout.EVENT = { out = 190, radius = 56, stones = 12 }
-- The small room a new player sees once, high above everything else.
Layout.ROOM = { x = 0, y = 600, z = 0 }

return Layout
