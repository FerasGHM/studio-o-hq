--!strict
-- Shows where a test player spends its time.  lune run tests/story/probe_water.luau Water3 [level] [seed] [limit]
local Host = require("./host")
local args = require("@lune/process").args
for _, c in require("../../src/shared/content/Chapters/Water") :: any do
	if c.id ~= args[1] then continue end
	local last, h = 0, nil :: any
	h = Host.chapter(c, { seed = tonumber(args[3]) or 1, level = tonumber(args[2]) or 4.5, rank = 2, kit = if args[5] then Host.kit("Earth") else Host.kit("Earth", "Fire"), memory = {}, watch = function(kind, info, host)
		if kind == "step" or kind == "failed" or kind == "safe" or kind == "device" or kind == "bossbar" or kind == "fell" or kind == "hint" then
			local t = host.stage and host.stage.t or 0
			local me = host.players and host.players[1]
			print(string.format("%6.1f %-8s %s%s", t, kind, tostring(info.n or info.id or info.phase or info.losses or ""), if me then string.format("  hp %.0f at %.0f %.0f %.0f", me.hp, me.x, me.y, me.z) else ""))
			last = t
		end
	end })
	local limit = tonumber(args[4]) or 600
	local mark = 0
	while h.t < limit and not h.stage.over do
		h:step()
		if h.t - mark > 10 and h.t - last > 20 then
			mark = h.t
			local me = h.players[1]
			local foe = h:foe(me)
			print(string.format("%6.1f  ... at %.1f %.1f %.1f %s flood %.0f foe %s", h.t, me.x, me.y, me.z, me.state, h.stage.flood, if foe then string.format("%s %.0f %.0f %.0f hp %.0f", tostring(foe.kin), foe.x, foe.y, foe.z, foe.hp) else "none"))
		end
	end
	print("over", h.stage.over, h.t, "losses", h.stage.losses)
end
