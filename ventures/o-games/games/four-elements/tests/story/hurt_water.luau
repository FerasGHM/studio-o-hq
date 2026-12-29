--!strict
-- What a boss's attacks really do: how often each was shown, how often it hit, damage in all; and how long each phase took.
--   lune run tests/story/hurt_water.luau Water9 2 4 900      chapter, level 1 to 3, seeds, seconds
local Host = require("./host")
local Read = require("./read")
local args = require("@lune/process").args
local i = tonumber(args[2]) or 2
for _, c in require("../../src/shared/content/Chapters/Water") :: any do
	if c.id ~= args[1] then continue end
	local shown, hits, took, dealt = {}, {}, {}, {}
	for seed = 1, tonumber(args[3]) or 3 do
		local kit = if i == 1 then Host.kit("Earth") else Host.kit("Earth", "Fire")
		local last = {}
		local h: any = Host.chapter(c, { seed = seed, level = Read.PLAYERS[i].level, rank = i, kit = kit, memory = {}, watch = function(kind, info, host)
			local b = host.stage and host.stage.boss
			if kind == "boss" and info.mode == "show" then local k = info.phase .. " " .. info.attack; shown[k] = (shown[k] or 0) + 1 end
		end })
		local me = h.players[1]
		h:run(tonumber(args[4]) or 900, function()
			local b = h.stage.boss
			if b then
				local k = b.phase .. " " .. (if b.attack then b.attack.pose or b.attack.id else "?")
				local d = (last[me.id] or me.hp) - me.hp
				if d > 0.5 then took[k] = (took[k] or 0) + d; hits[k] = (hits[k] or 0) + 1 end
				local e = (last[0] or b.f.hp) - b.f.hp
				if e > 0 and e < 200 then local p = b.phase .. " " .. b.mode; dealt[p] = (dealt[p] or 0) + e end
				last[0] = b.f.hp
			end
			last[me.id] = me.hp
			return h.stage.over ~= nil
		end)
	end
	local out = {}
	for k, n in shown do table.insert(out, string.format("%-14s shown %3d  hits %3d  damage %4.0f", k, n, hits[k] or 0, took[k] or 0)) end
	table.sort(out)
	print(table.concat(out, "\n"))
	for k, v in dealt do print("dealt", k, math.floor(v)) end
end
