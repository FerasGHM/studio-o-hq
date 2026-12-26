--!strict
-- Parties inside one lobby. A party keeps its number while its players are away in a match, so they
-- find each other again on return (Desk stores the number). Pure.
local Parties = {}
Parties.__index = Parties
type Who = any
export type Party = { id: string, members: { Who } }
Parties.MAX = 4 -- Guardian Fights take four; Quick Match checks its own limit
Parties.INVITE = 30 -- seconds an invitation stands

function Parties.new(id: () -> string)
	return setmetatable({ newId = id, of = {} :: { [Who]: Party }, invites = {} :: { [Who]: { [Who]: number } } }, Parties)
end
export type Parties = typeof(Parties.new(nil :: any))

function Parties.members(self: Parties, who: Who): { Who }
	local party = self.of[who]
	return if party then table.clone(party.members) else { who }
end
function Parties.invite(self: Parties, from: Who, to: Who, now: number): boolean
	local mine, theirs = self.of[from], self.of[to]
	if from == to or (mine and (mine == theirs or #mine.members >= Parties.MAX)) then return false end
	local list = self.invites[to] or {}
	self.invites[to] = list
	if list[from] and now < list[from] then return false end -- asked already
	list[from] = now + Parties.INVITE
	return true
end
-- Whether `who` may still join the party of `from`.
function Parties.invited(self: Parties, who: Who, from: Who, now: number): boolean
	local till = self.invites[who] and self.invites[who][from]
	local party = self.of[from]
	return till ~= nil and now < till and not (party and #party.members >= Parties.MAX)
end
local function put(self: Parties, who: Who, party: Party)
	table.insert(party.members, who)
	self.of[who] = party
end
function Parties.join(self: Parties, who: Who, from: Who): Party
	self:quit(who)
	self.invites[who] = nil
	local party = self.of[from]
	if not party then
		party = { id = self.newId(), members = {} }
		put(self, from, party)
	end
	put(self, who, party)
	return party
end
-- Someone who came back to the lobby with a stored party number.
function Parties.back(self: Parties, who: Who, id: string): Party?
	if self.of[who] then return nil end
	for _, party in self.of do
		if party.id == id then
			if #party.members >= Parties.MAX then return nil end
			put(self, who, party)
			return party
		end
	end
	local party = { id = id, members = {} }
	put(self, who, party)
	return party
end
-- Takes a player out; returns those who stay.
function Parties.quit(self: Parties, who: Who): { Who }
	local party = self.of[who]
	self.of[who] = nil
	if not party then return {} end
	table.remove(party.members, table.find(party.members, who) :: number)
	return table.clone(party.members)
end
-- The player left the server.
function Parties.forget(self: Parties, who: Who): { Who }
	self.invites[who] = nil
	for _, list in self.invites do list[who] = nil end
	return self:quit(who)
end
return Parties
