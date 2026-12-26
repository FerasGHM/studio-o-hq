--!strict
-- The battle spots of one lobby: who stands where, the countdown, START NOW. Pure.
-- A spot never needs its full number (Feras, 26 Dec, after the children played): two people start a
-- countdown, others join until it ends, and a full spot starts sooner. Everyone standing there can
-- press START NOW; when all have, it starts at once. Empty places are for Trainees.
-- `who` is any value that stands for a player.
local Pads = {}
Pads.__index = Pads
type Who = any
export type Pad = {
	id: string, mode: string, places: number, sides: { { Who } }, -- places: per side
	since: { [Who]: number }, pressed: { [Who]: boolean },
	ends: number?,
}
export type Start = { pad: string, mode: string, sides: { { Who } } }
export type Spot = { id: string, mode: string? } -- several spots may have the same mode
type Rules = { from: number, wait: number, full: number }
Pads.RULES = {
	from = 2, -- people who start the countdown
	wait = 20, -- its length, so others can join
	full = 5, -- what is left of it once every place is taken
} :: Rules

function Pads.new(spots: { Spot }, modes: { [string]: { size: number, teams: number } }, rules: Rules?)
	local pads: { [string]: Pad } = {}
	for _, s in spots do
		local mode = s.mode or s.id
		-- The Quick Match and Versus PC spots are not places to wait for each other.
		if modes[mode] and mode ~= "pc" and mode ~= "quick" then
			pads[s.id] = { id = s.id, mode = mode, places = if mode == "brawl" then modes.brawl.teams else modes[mode].size, sides = { {}, {} }, since = {}, pressed = {}, ends = nil }
		end
	end
	return setmetatable({ pads = pads, on = {} :: { [Who]: Pad }, rules = rules or Pads.RULES, changed = {} :: { [string]: boolean } }, Pads)
end
export type Pads = typeof(Pads.new({}, {}))

function Pads.standing(pad: Pad): { Who }
	local all = table.clone(pad.sides[1])
	table.move(pad.sides[2], 1, #pad.sides[2], #all + 1, all)
	return all
end
function Pads.most(pad: Pad): number return if pad.mode == "brawl" then pad.places else pad.places * 2 end
-- How many more people until the countdown runs.
function Pads.need(self: Pads, pad: Pad): number return math.max(0, self.rules.from - #Pads.standing(pad)) end
function Pads.ready(pad: Pad): number
	local n = 0
	for _ in pad.pressed do n += 1 end
	return n
end
-- After someone came or went. The end of a running countdown only ever moves closer, so nobody can
-- hold the others up by stepping on and off.
local function count(self: Pads, pad: Pad, now: number)
	local n, r = #Pads.standing(pad), self.rules
	if n < r.from then pad.ends = nil
	else
		pad.ends = pad.ends or now + r.wait
		if n >= Pads.most(pad) then pad.ends = math.min(pad.ends :: number, now + r.full) end
	end
	self.changed[pad.id] = true
end
-- False when that side is full or the player already stands somewhere.
function Pads.stand(self: Pads, who: Who, id: string, side: number, now: number): boolean
	local pad = self.pads[id]
	if not pad or self.on[who] then return false end
	local place = pad.sides[if pad.mode == "brawl" then 1 else side]
	if not place or #place >= pad.places then return false end
	table.insert(place, who)
	self.on[who] = pad
	pad.since[who] = now
	count(self, pad, now)
	return true
end
local function remove(self: Pads, pad: Pad, who: Who)
	for _, side in pad.sides do
		local i = table.find(side, who)
		if i then table.remove(side, i) end
	end
	self.on[who], pad.since[who], pad.pressed[who] = nil, nil, nil
end
function Pads.step(self: Pads, who: Who, now: number): boolean
	local pad = self.on[who]
	if not pad then return false end
	remove(self, pad, who)
	count(self, pad, now)
	return true
end
-- START NOW.
function Pads.press(self: Pads, who: Who): boolean
	local pad = self.on[who]
	if not pad then return false end
	pad.pressed[who] = true
	self.changed[pad.id] = true
	return true
end
-- Call often. Returns the battles that start now; their players are off the spot.
function Pads.tick(self: Pads, now: number): { Start }
	local starts: { Start } = {}
	for _, pad in self.pads do
		local all = Pads.standing(pad)
		if (pad.ends and now >= pad.ends) or (#all > 0 and Pads.ready(pad) == #all) then
			table.insert(starts, { pad = pad.id, mode = pad.mode, sides = { table.clone(pad.sides[1]), table.clone(pad.sides[2]) } })
			for _, who in all do remove(self, pad, who) end
			count(self, pad, now)
		end
	end
	return starts
end
return Pads
