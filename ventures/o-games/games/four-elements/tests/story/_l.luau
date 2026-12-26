local Host = require("./host")
local Parts = require("../../src/shared/content/Chapters/FireParts") :: any
local Fire = require("../../src/shared/content/Chapters/Fire") :: any
local c = Fire[3]
local h = Host.chapter(c, { seed = 1, level = 4.5, rank = 2, from = 2, kit = Host.kit("Water","Air"), memory = {} })
local last = 0
h:run(36, function()
	if h.t - last > 1 then last = h.t
		local s, me, b = h.stage, h.players[1], h.stage.boss
		local w = c.steps[2].solve(s, me)
		print(string.format("%.0f me %.0f,%.0f %s hp %.0f boss %.0f,%.0f %s wet %s want %s %s now %s foes %d energy %.0f", h.t, me.x, me.z, me.state, me.hp, b.f.x, b.f.z, b.mode, tostring(Parts.isWet(s, b.f.x, b.f.z)), w.act, w.x and string.format("%.0f,%.0f", w.x, w.z) or "", tostring(w.now), #s.foes, me.energy), b.f.hp)
	end
	return false end)
