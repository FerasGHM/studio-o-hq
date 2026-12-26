--!strict
-- The four challenge pads of one lobby: who stands where, the countdown, the two buttons. Pure.
-- Rules: plan/modes.md "Challenge pads". `who` is any value that stands for a player.
local Pads = {}
Pads.__index = Pads
type Who = any
export type Pad = {
	id: string, places: number, sides: { { Who } },
	since: { [Who]: number }, offered: { [Who]: boolean }, pressed: { [Who]: boolean },
	ends: number?,
}
export type Start = { pad: string, sides: { { Who } }, fill: boolean }
type Rules = { botsAfter: number, padCountdown: number, padBrawlCountdown: number, padBrawlFrom: number }

local function fresh(id: string, places: number): Pad
	return { id = id, places = places, sides = { {}, {} }, since = {}, offered = {}, pressed = {}, ends = nil }
end
function Pads.new(modes: { [string]: { size: number, teams: number } }, rules: Rules)
	local pads: { [string]: Pad } = {}
	for _, id in { "duel", "2v2", "3v3" } do pads[id] = fresh(id, modes[id].size) end
	pads.brawl = fresh("brawl", modes.brawl.teams)
	return setmetatable({ pads = pads, on = {} :: { [Who]: Pad }, rules = rules, changed = {} :: { [string]: boolean } }, Pads)
end
export type Pads = typeof(Pads.new({}, nil :: any))

function Pads.standing(pad: Pad): { Who }
	local all = table.clone(pad.sides[1])
	table.move(pad.sides[2], 1, #pad.sides[2], #all + 1, all)
	return all
end
-- Starts or stops the countdown after someone came or went.
local function count(self: Pads, pad: Pad, now: number)
	local r = self.rules
	local ready, wait
	if pad.id == "brawl" then ready, wait = #pad.sides[1] >= r.padBrawlFrom, r.padBrawlCountdown
	else ready, wait = #pad.sides[1] == pad.places and #pad.sides[2] == pad.places, r.padCountdown end
	pad.ends = if ready then pad.ends or now + wait else nil
	self.changed[pad.id] = true
end
-- False when that side is full or the player already stands somewhere.
function Pads.stand(self: Pads, who: Who, id: string, side: number, now: number): boolean
	local pad = self.pads[id]
	if not pad or self.on[who] then return false end
	local place = pad.sides[if id == "brawl" then 1 else side]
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
	self.on[who], pad.since[who], pad.offered[who], pad.pressed[who] = nil, nil, nil, nil
end
function Pads.step(self: Pads, who: Who, now: number): boolean
	local pad = self.on[who]
	if not pad then return false end
	remove(self, pad, who)
	count(self, pad, now)
	return true
end
function Pads.offered(self: Pads, who: Who): boolean
	local pad = self.on[who]
	return pad ~= nil and pad.ends == nil and pad.offered[who] == true
end
-- "Fill with Trainees". Only for someone who was given the button.
function Pads.fill(self: Pads, who: Who): boolean
	if not self:offered(who) then return false end
	self.on[who].pressed[who] = true
	self.changed[self.on[who].id] = true
	return true
end
local function everyonePressed(pad: Pad): boolean
	local all = Pads.standing(pad)
	for _, who in all do if not pad.pressed[who] then return false end end
	-- Teams need a person on each side.
	return #all > 0 and (pad.places == 1 or pad.id == "brawl" or (#pad.sides[1] > 0 and #pad.sides[2] > 0))
end
-- Call often. Returns the battles that start now (their players are off the pad) and who gets the buttons now.
function Pads.tick(self: Pads, now: number): ({ Start }, { Who })
	local starts: { Start }, offers = {}, {} :: { Who }
	for _, pad in self.pads do
		if not pad.ends then
			for who, t in pad.since do
				if now - t >= self.rules.botsAfter and not pad.offered[who] then
					pad.offered[who] = true
					table.insert(offers, who)
				end
			end
		end
		local full = pad.ends ~= nil and now >= pad.ends
		if full or (not pad.ends and everyonePressed(pad)) then
			table.insert(starts, { pad = pad.id, sides = { table.clone(pad.sides[1]), table.clone(pad.sides[2]) }, fill = not full })
			for _, who in Pads.standing(pad) do remove(self, pad, who) end
			count(self, pad, now)
		end
	end
	return starts, offers
end
return Pads
