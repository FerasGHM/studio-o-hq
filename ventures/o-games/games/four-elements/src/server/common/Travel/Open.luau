--!strict
-- One line per Brawl server that takes players from Quick Match: who is there and which places are
-- kept for people on their way. Lobbies and Brawl servers change it only through these. Pure.
local Open = {}
export type Line = { n: number, held: { [string]: number } } -- held: user id -> until when
Open.KEEP = 35 -- seconds a place is kept, and a line stays after a server's last sign of life

local function taken(line: Line, now: number): number
	local n = line.n
	for _, till in line.held do if now < till then n += 1 end end
	return n
end
Open.taken = taken
function Open.list(sets: number): string return "brawl:" .. sets end
-- A place for each of `ids`, or nil when there is no room for all of them.
function Open.hold(line: Line, ids: { number }, places: number, now: number): Line?
	local held = {}
	for id, till in line.held do if now < till then held[id] = till end end
	for _, id in ids do held[tostring(id)] = now + Open.KEEP end
	local new = { n = line.n, held = held }
	return if taken(new, now) <= places then new else nil
end
-- What the Brawl server writes: everyone here now, and the kept places of those not here yet.
function Open.beat(line: Line?, here: { number }, now: number): Line
	local held = {}
	if line then for id, till in line.held do if now < till and not table.find(here, tonumber(id) :: number) then held[id] = till end end end
	return { n = #here, held = held }
end
return Open
