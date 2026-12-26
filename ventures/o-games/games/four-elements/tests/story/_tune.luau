-- _tune.luau <chapter> <boss: Firebird|KennelMaster|Twins> <health k> <damage k> <runs> [rank] : last step only
local Host = require("./host")
local Parts = require("../../src/shared/content/Chapters/FireParts") :: any
local Fire = require("../../src/shared/content/Chapters/Fire") :: any
local a = require("@lune/process").args
local c = Fire[tonumber(a[1])]
local defs = if a[2] == "Twins" then Parts.Twins else { Parts[a[2]] }
for _, d in defs do
	d.health *= tonumber(a[3])
	for _, p in d.phases do for _, x in p.attacks do x.damage *= tonumber(a[4]); if x.leave then x.leave = table.clone(x.leave); x.leave.dps = tonumber(a[7] or 4) end end end
end
for rank, lvl in { 3, 4.5, 6 } do
	if a[6] and a[6] ~= "0" and tonumber(a[6]) ~= rank then continue end
	local t, l, by, won = 0, {}, {}, 0
	for seed = 1, tonumber(a[5]) do
		local me, hp
		local h
		h = Host.chapter(c, { seed = seed, level = lvl, rank = rank, from = #c.steps, kit = if rank == 1 then Host.kit("Water") else Host.kit("Water", "Air"), memory = {}, watch = function(kind, info, host) if kind == "failed" then local p = "p" .. host.stage.bosses[1].phase; by[p] = (by[p] or 0) + 1 end end })
		h:run(1800, function()
			for _, e in h.events do if e.type == "hit" and e.id == h.players[1].id then local k = tostring(e.move or e.name); by[k] = (by[k] or 0) + (e.damage or 0) end end
			return h.stage.over ~= nil end)
		t += h.t; table.insert(l, h.stage.losses .. (if h.stage.over then "" else "X"))
	end
	local s = {}
	for k, v in by do table.insert(s, k .. "=" .. string.format("%.0f", v)) end
	table.sort(s)
	print(rank, string.format("%.1f min", t / 60 / tonumber(a[5])), table.concat(l, ","), table.concat(s, " "))
end
