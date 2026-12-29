--!strict
-- What the guide to read says: a few short pages, opened at the big book by the arrival point or from the menu.
-- The words are in content/Strings/Lobby ("book_..."), every number comes from the game's own values, so a page can
-- never be out of date. Screen: client/lobby/screens/Book.
--   Book.pages()   the pages in order; every row has a title "<key>_t" and one or two sentences "<key>"
local Rules = require("../content/FightRules")
local Modes = require("../content/Modes")
local Pay = require("../content/Pay")
local Prices = require("../content/Prices")
local Book = {}

-- `icon` borrows the picture of a move, `tint` is an element or nil for gold. `keys` = the words for touch,
-- keyboard and gamepad are "<key>_1" to "<key>_3" and go in at {key}.
export type Row = { key: string, icon: string, tint: string?, keys: boolean?, n: { [string]: any }? }
export type Page = { id: string, rows: { Row }, practice: boolean? }

local function money(n: number): string return if n >= 1000 then string.format("%d,%03d", n // 1000, n % 1000) else tostring(n) end
local function most(list: { number }): number return math.max(table.unpack(list)) end
local M, Q = Modes.ById, Modes.Queue
local E = Prices.elements
local PAGES: { Page } = {
	{ id = "fight", practice = true, rows = {
		{ key = "strike", icon = "CinderKick", keys = true },
		{ key = "guard", icon = "Backdraft", tint = "Water", keys = true },
		{ key = "dash", icon = "Slipstream", tint = "Air", keys = true, n = { n = Rules.ESCAPE_CD } },
		{ key = "round", icon = "Sunfall", tint = "Fire", n = { n = M.duel.rounds } },
	} },
	{ id = "battles", rows = {
		{ key = "duel", icon = "EmberRush", tint = "Fire", n = { n = M.duel.rounds } },
		{ key = "teams", icon = "Backdraft", tint = "Water", n = { n = M["2v2"].rounds } },
		{ key = "brawl", icon = "Quake", tint = "Earth", n = { n = M.brawl.teams, minutes = M.brawl.seconds // 60, points = Modes.Brawl.ko } },
		{ key = "start", icon = "FlareBurst", tint = "Air" },
	} },
	{ id = "elements", rows = {
		{ key = "Fire", icon = "Inferno", tint = "Fire" },
		{ key = "Water", icon = "Geyser", tint = "Water" },
		{ key = "Earth", icon = "Pillar", tint = "Earth" },
		{ key = "Air", icon = "Slipstream", tint = "Air" },
	} },
	{ id = "sets", rows = {
		{ key = "set", icon = "Backdraft", tint = "Water", n = { n = Rules.SKILL_SLOTS } },
		{ key = "energy", icon = "FlareBurst", tint = "Air" },
		{ key = "ult", icon = "Inferno", tint = "Fire" },
		{ key = "second", icon = "Slipstream", tint = "Earth", n = { cost = money(Prices.secondSet) } },
	} },
	{ id = "essence", rows = {
		{ key = "earn", icon = "Sunfall", n = { win = Pay.win, loss = Pay.loss } },
		{ key = "earnAll", icon = "Quake", tint = "Earth", n = { ko = Pay.brawlKo, minute = Pay.brawlMinute, most = Pay.brawlMax } },
		{ key = "quests", icon = "FlareBurst", tint = "Air", n = { n = Pay.questsPerDay, each = Pay.quest } },
		{ key = "spend", icon = "Pillar", tint = "Fire", n = { from = money(math.min(Prices.thirdBasicFirst, Prices.thirdBasicLater)), to = money(most(Prices.advanced)), element = money(E[1]), last = money(E[3]) } },
	} },
	{ id = "leave", rows = {
		{ key = "pad", icon = "Slipstream", tint = "Water" },
		{ key = "battle", icon = "EmberRush", tint = "Fire" },
		{ key = "cost", icon = "Quake", tint = "Earth", n = { n = Q.leaves, minutes = Q.leavePause // 60 } },
		{ key = "home", icon = "Pillar" },
	} },
}
function Book.pages(): { Page } return PAGES end
return Book
