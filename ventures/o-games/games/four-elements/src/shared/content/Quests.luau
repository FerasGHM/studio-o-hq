--!strict
-- The daily quest pool. Owner: economy (stream 2). Source: plan/progression.md, "Daily quests".
-- need = sizes for a Newcomer (under 15 fights), Regular (15 to 64) and Veteran (65 or more).
-- when = the condition for offering it, checked in economy/Daily. One quest per group per day.
export type Quest = { id: string, group: string, need: { number }, when: string? }
return {
	Tiers = { 0, 15, 65 },
	Defends = { "Backdraft", "TideShell", "Deflect" }, -- the skills that count as stopping an attack (Fighter.stats.defended); Bulwark's wall does not
	List = {
		{ id = "playMode", group = "play", need = { 2, 3, 4 } },
		{ id = "winMode", group = "play", need = { 1, 2, 3 } },
		{ id = "brawlKos", group = "play", need = { 3, 5, 8 }, when = "favouriteIsBrawl" },
		{ id = "landElement", group = "skill", need = { 10, 15, 25 } },
		{ id = "reactions", group = "skill", need = { 10, 20, 30 } },
		{ id = "combo", group = "skill", need = { 5, 6, 8 } },
		{ id = "landUltimates", group = "skill", need = { 1, 3, 5 } },
		{ id = "perfectGuard", group = "skill", need = { 2, 5, 8 } },
		{ id = "defend", group = "skill", need = { 1, 1, 1 }, when = "ownsDefend" },
		{ id = "bothSets", group = "skill", need = { 1, 1, 1 }, when = "ownsSecondSet" },
		{ id = "chapter", group = "next", need = { 1, 1, 2 }, when = "nextChapterOpen" },
		{ id = "guardian", group = "next", need = { 1, 2, 3 }, when = "guardianUnbeaten" }, -- start a fight, reach phase 2, reach phase 3
		{ id = "tryNew", group = "next", need = { 1, 1, 1 }, when = "boughtThisWeek" },
		{ id = "otherMode", group = "next", need = { 1, 1, 1 } },
	} :: { Quest },
}
