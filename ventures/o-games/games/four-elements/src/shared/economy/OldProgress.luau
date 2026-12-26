--!strict
-- The level system of the first test version, kept only so its saves can be carried over by
-- Profile.fromOld. Nothing else may use it.
local Old = {}
export type Data = { v: number, level: number, xp: number, start: string, elements: { string }, skills: { [string]: boolean }, loadout: { [string]: { string } }, ults: { [string]: boolean }, ult: { [string]: string }, mute: { [string]: boolean }?, learned: { [string]: boolean }? }
local FIRST = { Fire = "Inferno", Water = "GreatWave", Earth = "Upheaval", Air = "Tempest" } :: { [string]: string }

-- Schema 1 saves are from before there were ultimates to choose from: each element gets its first one.
function Old.migrate(d: Data): Data
	d.ults, d.ult = d.ults or {}, d.ult or {}
	for _, e in d.elements do
		d.ults[FIRST[e]] = true
		if not d.ult[e] or not d.ults[d.ult[e]] then d.ult[e] = FIRST[e] end
	end
	d.v = 2
	return d
end
function Old.need(level: number): number return 60 + 35 * (level - 1) end
return Old
