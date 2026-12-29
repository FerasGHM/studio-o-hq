--!nocheck
-- Many random fights:  lune run tests/hits/many.luau <first seed> <how many> [seconds each] [kind] [show code]
-- Prints one line a cause, most frequent first, with a seed to see it again.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Fight = require("./fight")
local a = process.args
local first, many, seconds = tonumber(a[1]) or 1, tonumber(a[2]) or 1, tonumber(a[3]) or 30
local causes, counts, order = {}, {}, {}
local moments = {} -- one wrong blow in a battle of twelve is seen on twelve screens: counted once here
for seed = first, first + many - 1 do
	local j, kind = Fight.play(seed, { seconds = seconds, kind = if a[4] ~= "" and a[4] ~= "-" then a[4] else nil })
	for k, n in j.counts do counts[k] = (counts[k] or 0) + n end
	counts["fights " .. kind] = (counts["fights " .. kind] or 0) + 1
	table.sort(j.faults, function(x, y) return x.t < y.t end)
	local last = {}
	for _, f in j.faults do
		if f.t - (last[f.code] or -9) > 0.35 then moments[f.code] = (moments[f.code] or 0) + 1 end
		last[f.code] = f.t
		local key = f.code .. " | " .. f.key
		local c = causes[key]
		if not c then c = { n = 0, code = f.code, key = f.key, examples = {} }; causes[key] = c; table.insert(order, c) end
		c.n += 1
		if #c.examples < 4 then table.insert(c.examples, string.format("seed %d (%s) at %.2f: %s", seed, kind, f.t, f.detail)) end
	end
end
if a[5] then fs.writeFile(a[5], serde.encode("json", { counts = counts, moments = moments, causes = order })); return end
table.sort(order, function(x, y) return x.n > y.n end)
for k, n in counts do print(string.format("%-24s %d", k, n)) end
for _, c in order do print(string.format("%5d  %s | %s\n         %s", c.n, c.code, c.key, c.examples[1])) end
