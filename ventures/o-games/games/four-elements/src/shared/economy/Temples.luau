--!strict
-- Which story chapters a player may start, from what they have done. Pure. Source: plan/story.md, "Gates".
-- A play-through: Prologue, three temples of nine chapters in the player's order (never their own
-- element's), an Ash duel after the first and the second, then the two-part finale at home.
local Types = require("../api/Types")
local Prices = require("../content/Prices")
local Temples = {}
Temples.ELEMENTS = { "Fire", "Water", "Earth", "Air" }
Temples.LENGTH = 9
type P = Types.Profile

-- "Fire3" -> "Fire", 3. Chapters around the temples have no element.
function Temples.split(id: string): (string?, number)
	local e, n = string.match(id, "^(%a+)(%d)$")
	if e and table.find(Temples.ELEMENTS, e) then return e, tonumber(n) :: number end
	return nil, 0
end
function Temples.finished(p: P): boolean return p.story.done.Finale2 ~= nil end

-- True when the next temple's gate is open: 0, 15, then 30 fights played.
function Temples.gate(p: P): boolean
	local played = #p.story.temples
	return played < 3 and p.fights >= Prices.templeFights[played + 1]
end

local function nextIn(p: P, element: string): string?
	for i = 1, Temples.LENGTH do if not p.story.done[element .. i] then return element .. i end end
	return nil
end

-- Every chapter the player can start now and has not cleared. Several when they have a choice.
-- After the finale: the next chapter of their own temple, which is an extra.
function Temples.open(p: P): { string }
	local done, played = p.story.done, #p.story.temples
	if not done.Prologue then return { "Prologue" } end
	local out = {}
	for i = 1, math.min(2, played) do if not done["Ash" .. i] then table.insert(out, "Ash" .. i) end end
	if Temples.finished(p) then
		local extra = nextIn(p, p.start)
		if extra then table.insert(out, extra) end
		return out
	end
	if played >= 3 then
		table.insert(out, if done.Finale1 then "Finale2" else "Finale1")
		return out
	end
	for _, e in Temples.ELEMENTS do
		if e ~= p.start and done[e .. 1] and not table.find(p.story.temples, e) then
			table.insert(out, nextIn(p, e) :: string) -- a temple once begun is finished before another
			return out
		end
	end
	if Temples.gate(p) then
		for _, e in Temples.ELEMENTS do if e ~= p.start and not table.find(p.story.temples, e) then table.insert(out, e .. 1) end end
	end
	return out
end
function Temples.isNext(p: P, id: string): boolean return table.find(Temples.open(p), id) ~= nil end

-- Notes a first clear. Rewards.chapter calls this.
function Temples.mark(p: P, id: string)
	p.story.done[id] = (p.story.done[id] or 0) + 1
	local e, n = Temples.split(id)
	if e and n == Temples.LENGTH and e ~= p.start and not table.find(p.story.temples, e) then table.insert(p.story.temples, e) end
end

-- How many chapters of the story the player could clear one after another now, without playing more
-- fights; stops counting at `most`. `has` says whether a chapter exists in this version.
function Temples.ahead(p: P, most: number, has: (string) -> boolean): number
	local t: any = { start = p.start, fights = p.fights, story = { done = table.clone(p.story.done), temples = table.clone(p.story.temples) } }
	local n = 0
	while n < most and not Temples.finished(t) do
		local found = nil
		for _, id in Temples.open(t) do if has(id) then found = id; break end end
		if not found then break end
		Temples.mark(t, found)
		n += 1
	end
	return n
end
return Temples
