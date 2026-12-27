--!strict
-- What each seat did over a whole match, in the shape the pay and the quests need (Types.Result).
-- Pure. A round's numbers are added when the round closes, because every round is a new Fight.
local Tally = {}
Tally.__index = Tally
export type Line = { stats: { [string]: number }, landed: { [string]: number }, sets: { [any]: boolean }, minutes: { [number]: boolean }, seconds: number }
local function line(): Line return { stats = {}, landed = {}, sets = {}, minutes = {}, seconds = 0 } end

function Tally.new() return setmetatable({ lines = {} :: { [any]: Line } }, Tally) end
function Tally.of(self: any, key: any): Line
	local l = self.lines[key]
	if not l then l = line(); self.lines[key] = l end
	return l
end
-- A landed hit makes that minute of the round count.
function Tally.hit(self: any, key: any, time: number) self:of(key).minutes[math.floor(time / 60)] = true end
function Tally.close(self: any, key: any, f: any, seconds: number)
	local l = self:of(key)
	for name, v in f.stats do
		l.stats[name] = if name == "maxCombo" then math.max(l.stats[name] or 0, v) else (l.stats[name] or 0) + v
	end
	for e, n in f.landedBy or {} do l.landed[e] = (l.landed[e] or 0) + n end
	for s in f.setsHit or {} do l.sets[s] = true end
	l.seconds += seconds
end
-- Paid already, so somebody who comes back starts from nothing.
function Tally.drop(self: any, key: any) self.lines[key] = nil end
function Tally.count(t: { [any]: any }): number
	local n = 0
	for _ in t do n += 1 end
	return n
end
return Tally
