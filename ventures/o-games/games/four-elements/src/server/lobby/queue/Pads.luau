--!strict
-- The battle spots of one lobby: who stands where, the countdown, START NOW. Pure.
-- A full spot counts down by itself, a Brawl from four people. Before that, whoever stepped on first may
-- press START NOW and it starts at once with those who are there (Feras, 26 Dec); when they step off, that
-- passes to the next who came. Empty places are for Trainees.
-- `who` is any value that stands for a player.
local Pads = {}
Pads.__index = Pads
type Who = any
export type Pad = {
	id: string, mode: string, places: number, sides: { { Who } }, -- places: per side
	order: { Who }, -- everyone standing there, first come first
	pressed: boolean, ends: number?,
}
export type Start = { pad: string, mode: string, sides: { { Who } } }
export type Spot = { id: string, mode: string? } -- several spots may have the same mode
type Rules = { padCountdown: number, padBrawlCountdown: number, padBrawlFrom: number } -- content/Modes.Queue

function Pads.new(spots: { Spot }, modes: { [string]: { size: number, teams: number } }, rules: Rules)
	local pads: { [string]: Pad } = {}
	for _, s in spots do
		local mode = s.mode or s.id
		-- The Quick Match and Versus PC spots are not places to wait for each other.
		if modes[mode] and mode ~= "pc" and mode ~= "quick" then
			pads[s.id] = { id = s.id, mode = mode, places = if mode == "brawl" then modes.brawl.teams else modes[mode].size, sides = { {}, {} }, order = {}, pressed = false, ends = nil }
		end
	end
	return setmetatable({ pads = pads, on = {} :: { [Who]: Pad }, rules = rules, changed = {} :: { [string]: boolean } }, Pads)
end
export type Pads = typeof(Pads.new({}, {}, nil :: any))

function Pads.standing(pad: Pad): { Who }
	local all = table.clone(pad.sides[1])
	table.move(pad.sides[2], 1, #pad.sides[2], #all + 1, all)
	return all
end
function Pads.most(pad: Pad): number return if pad.mode == "brawl" then pad.places else pad.places * 2 end
-- How many more people until it counts down by itself.
function Pads.need(self: Pads, pad: Pad): number
	return math.max(0, (if pad.mode == "brawl" then self.rules.padBrawlFrom else Pads.most(pad)) - #Pads.standing(pad))
end
-- Who has the START NOW button: the one who came first. Nobody needs it on a full spot.
function Pads.starter(pad: Pad): Who?
	return if #pad.order < Pads.most(pad) then pad.order[1] else nil
end
-- Starts or stops the countdown after someone came or went.
local function count(self: Pads, pad: Pad, now: number)
	local r = self.rules
	pad.ends = if self:need(pad) > 0 then nil else pad.ends or now + (if pad.mode == "brawl" then r.padBrawlCountdown else r.padCountdown)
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
	table.insert(pad.order, who)
	count(self, pad, now)
	return true
end
local function remove(self: Pads, pad: Pad, who: Who)
	if pad.order[1] == who then pad.pressed = false end
	for _, side in { pad.sides[1], pad.sides[2], pad.order } do
		local i = table.find(side, who)
		if i then table.remove(side, i) end
	end
	self.on[who] = nil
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
	if not pad or Pads.starter(pad) ~= who then return false end
	pad.pressed = true
	return true
end
-- Call often. Returns the battles that start now; their players are off the spot.
function Pads.tick(self: Pads, now: number): { Start }
	local starts: { Start } = {}
	for _, pad in self.pads do
		if #pad.order > 0 and (pad.pressed or (pad.ends and now >= pad.ends)) then
			table.insert(starts, { pad = pad.id, mode = pad.mode, sides = { table.clone(pad.sides[1]), table.clone(pad.sides[2]) } })
			for _, who in Pads.standing(pad) do remove(self, pad, who) end
			count(self, pad, now)
		end
	end
	return starts
end
return Pads
