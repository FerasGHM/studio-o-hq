--!strict
-- One level of player, several seeds, short limit: time per step and where they stop.
--   lune run tests/story/sum_water.luau Water3 2 4      chapter, 1 to 3 = beginner, average, good, seeds
local Host = require("./host")
local Read = require("./read")
local args = require("@lune/process").args
local i = tonumber(args[2]) or 2
local who = Read.PLAYERS[i]
for _, c in require("../../src/shared/content/Chapters/Water") :: any do
	if c.id ~= args[1] then continue end
	local n = tonumber(args[3]) or 4
	local steps, lost, total, line = {}, {}, 0, ""
	for seed = 1, n do
		local kit = if i == 1 then Host.kit("Earth") else Host.kit("Earth", "Fire")
		local from, at = 0, "1"
		local h: any = nil
		h = Host.chapter(c, { seed = seed, level = who.level, rank = i, kit = kit, memory = {}, watch = function(kind, info, host)
			if not host.stage then return end
			local s = host.stage
			local now = s.n .. (if s.boss then "." .. s.boss.phase else "")
			if kind == "failed" then lost[now] = (lost[now] or 0) + 1 end
			if now ~= at then steps[at] = (steps[at] or 0) + (s.t - from) / n; from, at = s.t, now end
		end })
		h:run(tonumber(args[4]) or 1300, function() return h.stage.over ~= nil end)
		steps[at] = (steps[at] or 0) + (h.stage.t - from) / n
		total += h.t / n / 60
		if not h.stage.over then
			local me = h.players[1]
			line ..= string.format("  \n      seed %d stopped in step %s at %.0f %.0f %.0f", seed, at, me.x, me.y, me.z)
			for _, e in h.stage.foes do line ..= string.format(" %s(%.0f %.0f %.0f hp%.0f %s)", e.kind, e.f.x, e.f.y, e.f.z, e.f.hp, if e.hidden then "hidden" else e.f.state) end
		end
	end
	local out = {}
	for k, v in steps do table.insert(out, string.format("%s: %.0f s%s", k, v, if lost[k] then string.format(" (lost %.1f)", lost[k] / n) else "")) end
	table.sort(out)
	print(string.format("%s %-8s %.1f min | %s%s", c.id, who.name, total, table.concat(out, ", "), line))
end
