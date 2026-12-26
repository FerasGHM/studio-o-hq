--!nocheck
-- Three players for the screens: just past the prologue, half way, and one who owns everything.
local Skills = require("../../src/shared/content/Skills")
local Saves = {}
local function quests(p, list) p.quests = { day = 1, list = list } end
function Saves.new(p)
	p.story.done.Prologue = 1
	p.essence = 150
	quests(p, { { id = "playMode", arg = "duel", need = 2, got = 0 }, { id = "landElement", arg = "Fire", need = 10, got = 4 }, { id = "chapter", need = 1, got = 0 } })
end
function Saves.middle(p)
	p.start, p.elements = "Water", { "Water", "Fire" }
	p.skills = { TideShell = true, Geyser = true, TideWhip = true, Backdraft = true }
	p.ults = { Abyss = true, Leviathan = true }
	p.slots = 2
	p.sets = { { skills = { "TideShell", "Geyser", "TideWhip" }, ult = "Abyss", lead = "Water", name = "" }, { skills = { "Backdraft" }, ult = "Leviathan", lead = "Fire", name = "" } }
	p.essence, p.fights = 12480, 22
	p.story.done.Prologue = 1
	for i = 1, 9 do p.story.done["Fire" .. i] = 1 end
	p.story.temples = { "Fire" }
	p.guardians["EmberFox:Challenger"] = 151
	-- 19 of the 22 battles are in the record; 3 are older.
	p.stats.wins = 12
	p.record = {
		["duel:quick"] = { played = 5, won = 3, lost = 1, drawn = 1, left = 2 }, ["duel:pad"] = { played = 2, won = 1, lost = 1 }, ["2v2:quick"] = { played = 4, won = 3, lost = 1 },
		["3v3:pad"] = { played = 2, won = 1, lost = 1 }, ["brawl:quick"] = { played = 3, won = 1, lost = 2, late = 1, places = { ["1"] = 1, ["3"] = 1, ["7"] = 1 } },
		["pc:pc"] = { played = 3, won = 2, lost = 1 }, ["guardian:EmberFox:Challenger"] = { played = 5, won = 1, lost = 4 },
	}
	quests(p, { { id = "playMode", arg = "brawl", need = 3, got = 3, paid = true }, { id = "combo", need = 6, got = 4 }, { id = "guardian", need = 2, got = 1 } })
end
function Saves.all(p)
	p.elements = { "Fire", "Water", "Earth", "Air" }
	for _, s in Skills.List do p.skills[s.id] = true end
	for _, u in Skills.Ultimates do p.ults[u.id] = true end
	p.slots = 2
	p.sets[2] = { skills = { "Geyser", "TideShell", "TideWhip" }, ult = "Abyss", lead = "Water", name = "" }
	p.essence, p.fights = 1234567, 412
	for _, e in p.elements do for i = 1, 9 do p.story.done[e .. i] = 1 end end
	for _, id in { "Prologue", "Finale1", "Finale2" } do p.story.done[id] = 1 end
	p.story.temples = { "Water", "Earth", "Air" }
	for _, g in { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" } do for _, l in { "Challenger", "Champion", "Legend" } do p.guardians[g .. ":" .. l] = 200 end end
	quests(p, { { id = "playMode", arg = "3v3", need = 4, got = 4, paid = true }, { id = "perfectGuard", need = 8, got = 8, paid = true }, { id = "otherMode", arg = "2v2", need = 1, got = 1, paid = true } })
end
return Saves
