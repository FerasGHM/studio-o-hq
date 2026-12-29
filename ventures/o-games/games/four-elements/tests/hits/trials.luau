--!nocheck
-- One move at a time, moved in small steps around everything that could matter: distance, angle, height
-- and what the other one is doing.   lune run tests/hits/trials.luau <first seed> <how many> <file or -> [move]
-- Prints or writes the judge's causes, and for each move and situation what happened to the victim.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Screens = require("./screens")
local Judge = require("./judge")
local World = require("../match/roblox")
local W = World.new({})
local Moves = W.server.load("shared/rules/Moves")
local a = process.args
local first, many, only = tonumber(a[1]) or 1, tonumber(a[2]) or 1, a[4]

local DOING = { "stands", "walks away", "walks closer", "walks aside", "guards", "jumps", "dashes", "strikes", "uses a skill", "was just hit" }
local LAGS = { 0.015, 0.05, 0.08, 0.13, 0.2 }
local names = {}
for _, e in Moves.ELEMENTS do
	table.insert(names, "strikes " .. e)
	for _, m in Moves.Skills[e] do if m.shape.kind ~= "none" then table.insert(names, m.id) end end
	for _, m in Moves.Ultimates[e] do table.insert(names, m.id) end
end
local causes, order, counts, table_ = {}, {}, {}, {}
for seed = first, first + many - 1 do
	local x = (seed * 48271 + 777) % 2147483646 + 1
	local function roll() x = x * 48271 % 2147483647; return x / 2147483647 end
	for _ = 1, 3 do roll() end
	local function one(l) return l[1 + math.floor(roll() * #l)] end
	local move = only or names[(seed - 1) % #names + 1]
	local strikes = string.match(move, "^strikes (%a+)")
	local m = Moves.ById[move]
	local e = strikes or m.element
	local function first3(el, id) local l = {}; if id and not m.ultimate then table.insert(l, id) end; for _, k in Moves.Skills[el] do if #l < 3 and k.id ~= id then table.insert(l, k.id) end end; return l end
	local other = one(Moves.ELEMENTS)
	local seats = {
		{ team = 1, kit = { sets = { { skills = first3(e, if strikes then nil else move), ult = if m and m.ultimate then move else Moves.Ultimates[e][1].id, lead = e, name = "" } } }, lag = one(LAGS) },
		{ team = 2, kit = { sets = { { skills = first3(other), ult = Moves.Ultimates[other][1].id, lead = other, name = "" } } }, lag = one(LAGS) },
	}
	local s = Screens.new({ seed = seed, seats = seats })
	local V3 = s.server.roblox.Vector3
	local j = Judge.new(s, true)
	local fight = s.session.fight
	local shape = if strikes then Moves.Strikes[e][1].shape else m.shape
	local reach = shape.range + (shape.radius or 0) + (if m and m.travel then m.travel * m.active else 0)
	s.run(1)
	local A, B = s.seats[1], s.seats[2]
	local plan = {}
	for n = 1, 8 do
		-- A third close to the outer edge in tenths of a stud, a third close to the inner one, a third anywhere
		local r = roll()
		local d = if r < 0.35 then reach + 1.5 + (roll() - 0.5) * 2 elseif r < 0.5 and shape.kind == "sphere" and shape.range > (shape.radius or 0) then shape.range - (shape.radius or 0) - 1.5 + (roll() - 0.5) * 2 else 3 + roll() * reach
		d = math.clamp(d, 2.5, 45)
		local way, turn = roll() * 6.28, 0
		local doing, air = one(DOING), roll() < 0.25 and not (m and m.ultimate)
		-- Anywhere in the arena, also against its edge
		local far = if roll() < 0.25 then 50 else roll() * 25
		local ax, az = math.cos(way) * far, math.sin(way) * far
		local go = roll() * 6.28
		local bx, bz = ax + math.cos(go) * d, az + math.sin(go) * d
		if math.max(math.abs(bx), math.abs(bz), (math.abs(bx) + math.abs(bz)) * 0.7071) > 56 then bx, bz = ax - math.cos(way) * d, az - math.sin(way) * d end
		for _, f in fight.fighters do f.hp, f.energy, f.ult, f.guard, f.dashCd, f.escapeCd = 120, 100, 100, 60, 0, 0; table.clear(f.cds); f.ultSafe = 0 end
		s.session:put(1, V3.new(ax, 3, az)); s.session:put(2, V3.new(bx, 3, bz))
		s.run(1.05)
		local ux, uz = (bx - ax) / d, (bz - az) / d
		if doing == "walks away" then B.move(ux, uz) elseif doing == "walks closer" then B.move(-ux, -uz) elseif doing == "walks aside" then B.move(-uz, ux) end
		local seen = #j.screens[1].events
		local delay = roll() * 0.35
		if doing == "guards" then B.press("guard", true)
		elseif doing == "jumps" then B.world.task.delay(delay, function() B.press("jump") end)
		elseif doing == "dashes" then B.move(-uz, ux); B.world.task.delay(delay, function() B.press("dash", true) end)
		elseif doing == "strikes" then B.world.task.delay(delay, function() B.press("strike", true) end)
		elseif doing == "uses a skill" then B.world.task.delay(delay, function() B.press("skill", 1 + math.floor(roll() * 3)) end)
		elseif doing == "was just hit" then A.press("strike", true); s.run(0.3) end
		if air then A.press("jump"); s.run(0.08 + roll() * 0.2) end
		if strikes then for k = 1, 5 do A.world.task.delay((k - 1) * 0.36, function() A.press("strike", true) end) end
		elseif m.ultimate then A.press("ult", true) else A.press("skill", 1) end
		s.run(if m and m.ultimate then 5 elseif strikes then 3.4 else 2.6)
		if doing == "guards" then B.press("guard", false) end
		B.move(0, 0)
		s.run(0.4)
		local got = "missed"
		for k = seen + 1, #j.screens[1].events do local v = j.screens[1].events[k].e; if v.id == 2 and v.from == 1 and (v.type == "hit" or v.type == "blocked" or v.type == "perfect" or v.type == "guardbreak" or v.type == "defend" or v.type == "cine") then got = v.type; break end end
		local key = (strikes and move or move .. (if air then " (air)" else "")) .. " | " .. doing .. " | " .. got
		table_[key] = (table_[key] or 0) + 1
	end
	j.verdict()
	for k, n in j.counts do counts[k] = (counts[k] or 0) + n end
	counts.trials = (counts.trials or 0) + 8
	for _, f in j.faults do
		local key = f.code .. " | " .. f.key
		local c = causes[key]
		if not c then c = { n = 0, code = f.code, key = f.key, examples = {} }; causes[key] = c; table.insert(order, c) end
		c.n += 1
		if #c.examples < 4 then table.insert(c.examples, string.format("trial %d (%s) at %.2f: %s", seed, move, f.t, f.detail)) end
	end
end
if a[3] and a[3] ~= "-" then fs.writeFile(a[3], serde.encode("json", { counts = counts, causes = order, table = table_ }))
else
	table.sort(order, function(x, y) return x.n > y.n end)
	for _, c in order do print(string.format("%5d  %s | %s\n         %s", c.n, c.code, c.key, c.examples[1])) end
	for k, n in table_ do print(n, k) end
end
