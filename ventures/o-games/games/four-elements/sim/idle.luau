-- How long a round lasts when one side walks around and lets itself be beaten.
local M = require("./match")
local n, t = 0, 0
for s = 1, 200 do
	local rng = M.rng(s)
	local lazy = { input = function(_, fight, me)
		local o = fight.fighters[3 - me.id]
		local x, z = o.x - me.x, o.z - me.z
		local d = math.max(0.1, math.sqrt(x * x + z * z))
		return { moveX = x / d, moveZ = z / d, faceX = x / d, faceZ = z / d }
	end }
	local _, sec = M.round({ { team = 1, level = 1 + s % 8, sets = M.sets(rng, 1) }, { team = 2, level = 1, sets = M.sets(rng, 1), brain = lazy } }, rng, 99)
	n += 1; t += sec
end
print(string.format("%.1f", t / n))
