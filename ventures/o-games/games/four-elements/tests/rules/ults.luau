--!strict
-- How often each level avoids an ultimate that was fired at it while it was free to act.
--   lune run tests/rules/ults.luau [matches per level]
local process = require("@lune/process")
local H = require("./harness")

local n = tonumber(process.args[1]) or 200
for level = 1, 8 do
	local count: { [string]: number } = { free = 0, caught = 0, dashed = 0, blocked = 0, perfect = 0, missed = 0, combo = 0, comboCaught = 0 }
	for seed = 1, n do
		local rng = H.rng(seed * 17)
		local open: { [any]: any } = {}
		H.best({ { team = 1, level = level, sets = H.sets(rng, 2) }, { team = 2, level = level, sets = H.sets(rng, 2) } }, seed, 99, function(fight, events)
			if open.fight ~= fight then open = { fight = fight } end
			for i, a in fight.fighters do
				local state = fight.fighters[3 - i].state
				if not open[i] and a.state == "startup" and a.move and a.move.ultimate then
					open[i] = { free = state ~= "stun" and state ~= "knocked" and state ~= "down" }
				end
			end
			for _, e in events do
				local c = open[e.from]
				if c and not c.how then
					c.how = if e.type == "cine" then "caught" elseif e.type == "guardbreak" or e.type == "blocked" then "blocked" elseif e.type == "perfect" then "perfect" else nil
				end
				if e.type == "dash" and open[3 - e.id] then open[3 - e.id].dash = true end
			end
			for i, a in fight.fighters do
				local c = open[i]
				if c and not (a.state ~= "recovery" and a.move and a.move.ultimate) then
					local how = c.how or (if c.dash then "dashed" else "missed")
					if c.free then count.free += 1; count[how] += 1
					else count.combo += 1; if how == "caught" then count.comboCaught += 1 end end
					open[i] = nil
				end
			end
		end)
	end
	local function part(k: string): number return count[k] / math.max(1, count.free) * 100 end
	print(string.format("level %d  caught %2.0f%%  dashed %2.0f%%  blocked %2.0f%%  blocked just in time %2.0f%%  out of reach %2.0f%%  (n=%d)   after a hit: caught %2.0f%% (n=%d)",
		level, part("caught"), part("dashed"), part("blocked"), part("perfect"), part("missed"), count.free, count.comboCaught / math.max(1, count.combo) * 100, count.combo))
end
