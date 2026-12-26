-- who takes damage where
local Host = require("./host")
local Fire = require("../../src/shared/content/Chapters/Fire") :: any
local args = require("@lune/process").args
for _, c in Fire do
	if c.id ~= args[1] then continue end
	local lvl, rank = tonumber(args[3]) or 4.5, tonumber(args[4]) or 2
	local h
	h = Host.chapter(c, { seed = tonumber(args[5]) or 1, level = lvl, rank = rank, from = tonumber(args[2]), kit = Host.kit("Water","Air"), memory = {}, watch = function(kind, info, host)
		if kind == "telegraph" or kind == "zone" or kind == "clock" or kind == "land" or kind == "foe" or kind=="pose" or kind=="unmark" then return end
		local me = host.players and host.players[1]
		print(string.format("%.1f %s", host.t, kind), info.id or "", info.n or info.key or "", if info.on ~= nil then tostring(info.on) else "", info.mode or "", info.attack or "", info.phase or "", (if h and h.stage and h.stage.boss then string.format("boss %.0f at %.0f,%.0f ", h.stage.boss.f.hp, h.stage.boss.f.x, h.stage.boss.f.z) else "") .. if me then string.format("| me %.0f,%.0f,%.0f hp %.0f", me.x, me.y, me.z, me.hp) else "")
	end })
	local hp = 120
	h:run(tonumber(args[6]) or 90, function()
		local me = h.players[1]
		if me.hp < hp - 0.5 or me.hp > hp + 20 then print(string.format("   %.1f hp %.0f -> %.0f at %.0f,%.0f,%.0f flood", h.t, hp, me.hp, me.x, me.y, me.z), me.hurtBy and next(me.hurtBy)) ; hp = me.hp end
		return h.stage.over ~= nil end)
end
