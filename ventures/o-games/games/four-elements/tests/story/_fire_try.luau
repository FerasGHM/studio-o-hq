local Host = require("./host")
local Read = require("./read")
local Fire = require("../../src/shared/content/Chapters/Fire") :: any
local args = require("@lune/process").args
for _, p in Read.problems(Fire) do print(p) end
for _, c in Fire do
	if #c.steps == 0 or (args[1] and c.id ~= args[1]) then continue end
	for i, who in Read.PLAYERS do
		local steps, last, n0 = {}, 0, 1
		local r = {won=0}
		local kit = if i == 1 then Host.kit("Water") else Host.kit("Water","Air")
		local runs = tonumber(args[2]) or 2
		for seed = 1, runs do
			local h = Host.chapter(c, { seed = seed, level = who.level, rank = i, kit = kit, memory = {} })
			local n, at = 1, 0
			h:run(tonumber(args[3]) or 700, function()
				if h.stage.n ~= n then steps[n] = (steps[n] or 0) + (h.t - at) / runs; n, at = h.stage.n, h.t end
				return h.stage.over ~= nil end)
			steps[n] = (steps[n] or 0) + (h.t - at) / runs
			r.won += if h.stage.over == "won" then 1 else 0
			r[seed] = h.stage.losses .. (if h.stage.over then "" else " STUCK n" .. h.stage.n .. string.format(" at %.0f,%.0f,%.0f", h.players[1].x, h.players[1].y, h.players[1].z) .. (function() local t = "" for _, e in h.stage.foes do t ..= string.format(" %s@%.0f,%.0f,%.0f", e.kind, e.f.x, e.f.y, e.f.z) end for _, b in h.stage.bosses do t ..= " boss" .. b.phase .. string.format(":%.0f", b.f.hp) end return t end)())
		end
		local t = {}
		local sum = 0
		for k = 1, #c.steps do table.insert(t, string.format("%.0f", steps[k] or -1)); sum += steps[k] or 0 end
		print(c.id, who.name, r.won .. "/" .. runs, string.format("%.1f min", sum / 60), "steps s: " .. table.concat(t, " "), "losses " .. table.concat(r, ","))
	end
end
