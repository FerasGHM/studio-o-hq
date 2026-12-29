--!strict
-- What a player has played: every battle counted by its type and by how it was started. Pure.
-- The save keeps raw counts, and screens ask Record.of, so what is shown can change without losing history.
--
-- save.record["<type>:<how>"] = counts. Types: pc, duel, 2v2, 3v3, brawl, guardian.
--   how: quick (Quick Match) | pad (a battle spot) | pc; for guardian "<Guardian>:<level>".
-- Counts, left out while 0:
--   played   finished battles; always won + lost + drawn. Over all types but guardian, these are save.fights,
--            the number that opens temples and elements
--   won lost drawn    in a free for all only first place is a win; places holds the rest
--   left     left before the end: no battle played, so it is not in played or lost. Leaving a free for all is
--            allowed and not counted
--   late     free-for-all rounds joined while running: paid, but no battle played
--   places   free for all: place -> times
--   kos seconds       totals over finished battles
local Types = require("../api/Types")
local Record = {}
export type Counts = { played: number?, won: number?, lost: number?, drawn: number?, left: number?, late: number?, kos: number?, seconds: number?, places: { [string]: number }? }
export type Sum = { played: number, won: number, lost: number, drawn: number, left: number, late: number, kos: number, seconds: number, top3: number }
export type Shown = { total: Sum, earlier: number, modes: { [string]: Sum }, ways: { [string]: { [string]: Sum } } }
Record.MODES = { "pc", "duel", "2v2", "3v3", "brawl", "guardian" }
local KEYS = { "played", "won", "lost", "drawn", "left", "late", "kos", "seconds" }

local function counts(save: any, mode: string, how: string): any
	local key = mode .. ":" .. how
	save.record = save.record or {}
	save.record[key] = save.record[key] or {}
	return save.record[key]
end
local function up(c: any, key: string, n: number) if n > 0 then c[key] = (c[key] or 0) + n end end
local function finished(c: any, outcome: string, seconds: number, kos: number)
	up(c, "played", 1)
	up(c, outcome, 1)
	up(c, "seconds", math.floor(seconds + 0.5))
	up(c, "kos", kos)
end

-- One battle, finished or left. Rewards.match calls this; the still dummy never gets here.
function Record.battle(save: Types.Profile, result: Types.Result)
	local r = result :: any
	if r.left then
		if r.mode ~= "brawl" and r.mode ~= "pc" then up(counts(save, r.mode, r.source), "left", 1) end
		return
	end
	local c = counts(save, r.mode, r.source)
	if r.partial then up(c, "late", 1); return end
	finished(c, if r.draw then "drawn" elseif r.won then "won" else "lost", r.seconds, r.stats.kos or r.kos or 0)
	if r.place and r.place > 0 then
		c.places = c.places or {}
		up(c.places, tostring(r.place), 1)
	end
end
-- One Guardian Fight seen to its end. Never part of the battles played.
function Record.guardian(save: Types.Profile, id: string, level: string, won: boolean, seconds: number)
	finished(counts(save, "guardian", id .. ":" .. level), if won then "won" else "lost", seconds, 0)
end

local function zero(): Sum return { played = 0, won = 0, lost = 0, drawn = 0, left = 0, late = 0, kos = 0, seconds = 0, top3 = 0 } end
local function add(to: any, c: any)
	for _, k in KEYS do to[k] += c[k] or 0 end
	for place, n in c.places or {} do if (tonumber(place) or 99) <= 3 then to.top3 += n end end
end
-- Everything a screen needs, from a save on the server or Save.data() on the client.
--   total    all battle types together, without Guardian Fights; total.played is save.fights
--   earlier  battles from before results were kept. They are in total.played, but not in lost or drawn
--   modes    per type, always all of Record.MODES;  ways  the same split by how it was started
function Record.of(save: any): Shown
	local out: Shown = { total = zero(), earlier = 0, modes = {}, ways = {} }
	for _, m in Record.MODES do out.modes[m], out.ways[m] = zero(), {} end
	for key, c in save.record or {} do
		local mode, how = string.match(key, "^(%w+):(.+)$")
		if not mode or not how or not out.modes[mode] then continue end
		add(out.modes[mode], c)
		local ways = out.ways[mode]
		ways[how] = ways[how] or zero()
		add(ways[how], c)
		if mode ~= "guardian" then add(out.total, c) end
	end
	out.earlier = math.max(0, save.fights - out.total.played)
	out.total.played = save.fights
	out.total.won = math.max(out.total.won, save.stats.wins or 0) -- wins were already counted before the types were
	return out
end
return Record
