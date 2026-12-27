--!nocheck
-- The rules' own side of one moment: lune run tests/hits/rules.luau <seed> <kind or -> <from> <to> <fighter> [fighter ...]
-- Prints where the server has each fighter, which way they face, their state and every event.
local process = require("@lune/process")
local a = process.args
local Fight = require("./fight")
local from, to, who = tonumber(a[3]), tonumber(a[4]), {}
for i = 5, #a do table.insert(who, tonumber(a[i])) end
Fight.play(tonumber(a[1]), { seconds = to - 100 + 0.1, kind = if a[2] == "-" then nil else a[2], probe = function(s)
	local stepped = s.watch.stepped
	s.watch.stepped = function(fight, events)
		stepped(fight, events)
		if s.t + 100 < from or s.t + 100 > to then return end
		for _, e in events do print(string.format("   %.2f %s %s id %s from %s", s.t + 100, e.type, tostring(e.move or ""), tostring(e.id), tostring(e.from))) end
		local line = {}
		for _, i in who do
			local f = fight.fighters[i]
			table.insert(line, string.format("[%d] %.1f %.1f %.1f face %.2f %.2f %s %.2f %s inv %.2f", i, f.x, f.y, f.z, f.fx, f.fz, f.state, f.t, if f.move then f.move.id else "-", f.invuln))
		end
		local a, b = fight.fighters[who[1]], fight.fighters[who[2] or who[1]]
		if fight.arena:wallBetween(a.x, a.z, b.x, b.z) then table.insert(line, "WALL between the first two") end
		print(string.format("%.2f  %s", s.t + 100, table.concat(line, "  ")))
	end
end })
