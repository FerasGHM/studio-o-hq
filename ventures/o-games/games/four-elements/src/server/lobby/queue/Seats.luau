--!strict
-- Writes the ticket a match server is opened with: who sits where, and the bots with their sets.
local Seats = {}
Seats.__index = Seats
type Set = { skills: { string }, ult: string, lead: string, name: string }
export type Seat = { team: number, userId: number?, party: number?, botLevel: number?, kit: { sets: { Set } }? }
type Content = { Skills: any, Moves: any }

function Seats.new(content: Content, rng: Random | any, now: () -> number)
	return setmetatable({ content = content, rng = rng, now = now }, Seats)
end
export type Seats = typeof(Seats.new({ Skills = nil, Moves = nil }, nil, nil :: any))

local function shuffle(list: { any }, rng: any): { any }
	for i = #list, 2, -1 do
		local j = rng:NextInteger(1, i)
		list[i], list[j] = list[j], list[i]
	end
	return list
end
-- Real sets under the players' rules, one element each. A gentle bot brings less.
function Seats.kit(self: Seats, sets: number, level: number): { sets: { Set } }
	local Skills, Moves = self.content.Skills, self.content.Moves
	local elements = shuffle({ "Fire", "Water", "Earth", "Air" }, self.rng)
	local out: { Set } = {}
	for i = 1, sets do
		local e = elements[i]
		local ids = {}
		for _, s in Skills.List do if s.element == e and Moves.ById[s.id] and (level > 2 or s.tier == "basic") then table.insert(ids, s.id) end end
		shuffle(ids, self.rng)
		local ults = Skills.of("ult", e, "basic")
		out[i] = { skills = { ids[1], ids[2], if level > 1 then ids[3] else nil }, ult = ults[self.rng:NextInteger(1, #ults)], lead = e, name = "" }
	end
	return { sets = out }
end
function Seats.bot(self: Seats, team: number, sets: number, level: number): Seat
	return { team = team, botLevel = level, kit = if level > 0 then self:kit(sets, level) else nil }
end
function Seats.ticket(self: Seats, mode: string, source: string, seats: { Seat }, arena: string?, setCount: number?): any
	return { kind = "match", mode = mode, arena = arena, seats = seats, source = source, setCount = setCount, made = math.floor(self.now()) }
end
-- people: user ids per team. bots: the set count of each bot, per team.
function Seats.teams(self: Seats, mode: string, source: string, people: { { number } }, bots: { { number } }, level: number, arena: string?): any
	local seats: { Seat } = {}
	for team = 1, 2 do
		for _, id in people[team] do table.insert(seats, { team = team, userId = id }) end
		for _, sets in bots[team] do table.insert(seats, self:bot(team, sets, level)) end
	end
	return self:ticket(mode, source, seats, arena)
end
-- Everyone for themselves. Without `setCount` the server stays closed to Quick Match.
function Seats.brawl(self: Seats, source: string, people: { number }, bots: number, sets: number, level: number, setCount: number?): any
	local seats: { Seat } = {}
	for _, id in people do table.insert(seats, { team = #seats + 1, userId = id }) end
	for _ = 1, bots do table.insert(seats, self:bot(#seats + 1, sets, level)) end
	return self:ticket("brawl", source, seats, nil, setCount)
end
-- Seats of people who came together carry the same number; the match pays the friend bonus from it.
function Seats.mark(ticket: any, party: { [number]: number })
	for _, seat in ticket.seats do if seat.userId then seat.party = party[seat.userId] end end
end
-- A match found by Pairing.
function Seats.group(self: Seats, g: any): any
	local people: { { number } } = { {}, {} }
	for team = 1, 2 do for _, e in g.teams[team] do for _, p in e.people do table.insert(people[team], p.id) end end end
	local ticket = self:teams(g.mode, "quick", people, g.bots, g.level)
	local party: { [number]: number }, n = {}, 0
	for team = 1, 2 do
		for _, e in g.teams[team] do
			if #e.people > 1 then
				n += 1
				for _, p in e.people do party[p.id] = n end
			end
		end
	end
	Seats.mark(ticket, party)
	return ticket
end
return Seats
