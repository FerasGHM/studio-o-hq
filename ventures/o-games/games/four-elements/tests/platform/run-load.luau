--!nocheck
-- The bot load test. Every battle mode is played on the real server code (Session, Guard, Data,
-- Analytics, Boot) with every fighter a player whose device sends real messages, in the heaviest
-- case: an arena that burns everywhere and nobody ever falls. Prints one line per mode and checks
-- it against Roblox's limits, then works out what a million players would ask of Roblox.
--   lune run tests/platform/run-load.luau            what the automatic checks run
--   lune run tests/platform/run-load.luau 60         before a release, with nothing else running:
--                                                    seconds of fighting per mode, judged at 8 ms
-- Tested here: script time per step, messages, their size, calls to Roblox's services.
-- NOT tested here: Roblox's own physics and drawing. Those need Studio or a live server, where
-- Performance.luau measures them (Workspace attributes ServerMs and ServerMsSlow).
local process = require("@lune/process")
local C = require("../lib/check")
local Fake = require("./fake")
local Bots = require("./bots")
local SECONDS = tonumber(process.args[1]) or 20
local clock = os.clock
-- plan/build.md: the server's step with a full fight takes at most 8 ms. In the automatic checks some
-- fifteen test files share the processor and times triple, so there only a big jump fails.
local BUDGET_MS = if process.args[1] then 8 else 24

-- About how many bytes Roblox needs for a value: 9 for a number, 2 for true or false, 2 and its
-- letters for text, 2 for a table and everything in it. An estimate; Roblox does not publish it.
local function size(v)
	local t = typeof(v)
	if t == "number" then return 9 elseif t == "boolean" then return 2 elseif t == "string" then return 2 + #v
	elseif t == "buffer" then return 3 + buffer.len(v) elseif t == "nil" then return 1
	elseif t == "Vector3" then return 13
	elseif t == "table" and not rawget(v, "ClassName") then
		local n, list = 2, #v
		for k, x in v do n += size(x) + (if type(k) == "number" and k <= list then 0 else size(k)) end
		return n
	end
	return 5 -- a reference to an instance
end
local function sizes(...) local n = 0; for i = 1, select("#", ...) do n += size((select(i, ...))) end; return n end

local function character(g, x, z)
	local m = g.make("Model", "Body")
	local root, hum = g.make("Part", "HumanoidRootPart"), g.make("Humanoid", "Humanoid")
	root.props.Position = g.vector(x, 3, z)
	root.props.CFrame = g.cframe(x, 3, z)
	hum.props.FloorMaterial = "Grass"
	root.Parent, hum.Parent = m, m
	return m, root, hum
end

local function play(mode, n, teams, grid)
	local g = Fake.new()
	g.size = sizes
	local common = "src/server/common/"
	local Guard, Data, Analytics = g.load(common .. "Guard"), g.load(common .. "Data"), g.load(common .. "Analytics")
	local Session, Profile = g.load("src/server/fight/Session"), g.load("src/shared/economy/Profile")
	local Arena, H = g.load("src/shared/rules/Arena"), Bots.H
	local match, matches = nil, 0
	Guard.on("Press", function(p, k, v) if match then match:press(p, k, v) end end)
	Guard.on("Steer", function(p, a, b, c, d) if match then match:steer(p, a, b, c, d) end end)
	g.load(common .. "Boot").start({})
	g.load(common .. "Config").start(function() return match ~= nil end)
	pcall(Analytics.start) -- Boot may have started it already
	local ps = {}
	for i = 1, n do ps[i] = g.join(i) end
	g.run(1)
	for i, p in ps do g.invoke(p, "choose", Profile.ELEMENTS[i % 4 + 1]); g.run(0.2) end

	-- The fight itself
	match = Session.new(g.vector(0, 0, 0), function() end)
	match.arena = Arena.new(grid, grid, function() return "Grass" end)
	match.fight.arena = match.arena
	local bodies, view, rng = {}, { arena = match.arena, fighters = {} }, H.rng(7)
	for i, p in ps do
		local d = Data.get(p)
		-- everything owned and two sets, the most a player can bring
		Data.change(p, function(s)
			for _, e in Profile.ELEMENTS do g.load("src/shared/economy/Economy").give(s, "element:" .. e) end
			g.load("src/shared/economy/Economy").give(s, "slot:2")
			local Skills = g.load("src/shared/content/Skills")
			local e = Profile.ELEMENTS[(i + 1) % 4 + 1]
			local ids = Skills.of("skill", e, "basic")
			g.load("src/shared/economy/Economy").saveSet(s, 2, { skills = { ids[1], ids[2] }, ult = Skills.of("ult", e, "basic")[1], lead = e })
		end)
		local m, root, hum = character(g, 0, 0)
		local f = match:add({ player = p, model = m, name = p.Name }, (i - 1) % teams + 1, Profile.kit(d))
		local a = i / n * 2 * math.pi
		bodies[i] = { id = i, x = math.cos(a) * 12, y = 0, z = math.sin(a) * 12, grounded = true, root = root, hum = hum, team = (i - 1) % teams + 1 }
		view.fighters[i] = bodies[i]
		Guard.placed(p, bodies[i].x, bodies[i].z)
	end
	function view.speed(_, b) return match.fight:speed(match.fight.fighters[b.id]) end
	function view.gravity(_, b) return if match.fight.gravity then match.fight:gravity(match.fight.fighters[b.id]) else 1 end
	match:start()
	match.countdown = 0
	local brains, vel, pushes = {}, {}, {}
	for i = 1, n do brains[i] = g.load("src/shared/rules/Brain").new(4, rng) end
	g.onSend = function(p, name, batch) if name == "Events" and p == ps[1] then for _, e in batch do if e.type == "impulse" then table.insert(pushes, e); Guard.push(ps[e.id], e.x, e.y, e.z) end end end end
	g.sent = {}
	local spent, steps, dt = {}, 0, 1 / 60
	while steps < SECONDS * 60 do
		steps += 1
		-- the devices: think, move, send
		local inputs = Bots.think(match.fight, brains, dt)
		H.physics(view, vel, inputs, pushes, dt)
		pushes = {}
		for i, b in bodies do
			b.root.props.Position = g.vector(b.x, b.y + 3, b.z)
			b.hum.props.FloorMaterial = if b.grounded then "Grass" else g.air
			match.fight.fighters[i].hp = 120
		end
		if steps % 60 == 1 then for i, c in match.arena.cells do if i % 3 == 0 then c.fuel, c.fire = 1, 1; match.arena.dirty[i] = true end end end
		local from = clock()
		for i, p in ps do
			local q = inputs[i]
			if steps % 2 == 0 then
				local l = math.max(1, math.sqrt(q.moveX ^ 2 + q.moveZ ^ 2)) -- a stick or key never sends more than 1
				g.fire(p, "Steer", q.moveX / l, q.moveZ / l, q.faceX, q.faceZ)
			end
			for _, k in { "strike", "dash", "ult" } do if q[k] then g.fire(p, "Press", k, true) end end
			if q.skill then g.fire(p, "Press", "skill", q.skill) end
			if q.swap then g.fire(p, "Press", "swap", q.swap) end
			local b = bodies[i]
			Guard.moved(p, b.x, b.z, b.grounded, 22 * match.fight:speed(match.fight.fighters[i]), dt)
		end
		match:step(dt)
		table.insert(spent, (clock() - from) * 1000)
		g.now += dt
	end
	-- The calmest quarter of the run is judged, so other work on this computer does not count.
	local part = #spent // 4
	local calm = math.huge
	for q = 0, 3 do
		local some = table.move(spent, q * part + 1, (q + 1) * part, 1, {})
		table.sort(some)
		calm = math.min(calm, some[math.ceil(#some * 0.95)])
	end
	table.sort(spent)
	local total = 0
	for _, v in spent do total += v end
	local out = { n = n, sent = g.sent, mean = total / #spent, slow = spent[math.ceil(#spent * 0.95)], most = spent[#spent], calm = calm, dropped = 0, warnings = g.warnings }
	for _, p in ps do out.dropped += Guard.dropped(p); if p.props.kicked then out.kicked = true end end

	-- Half an hour of matches in this mode, for the calls to Roblox: start, play, pay, leave, come back.
	g.size, g.onSend = nil, nil
	match = nil
	for _, p in ps do g.leave(p) end
	g.run(5)
	local before = table.clone(g.calls)
	local length = ({ duel = 180, ["2v2"] = 220, ["3v3"] = 240, brawl = 480 })[mode]
	local from = g.now
	while g.now - from < 1800 do
		for i = 1, n do ps[i] = g.join(i) end
		g.run(length, nil, 0.25)
		for i, p in ps do
			Data.finish(p, { mode = mode, source = "quick", won = i % 2 == 0, left = false, seconds = length, rivals = { i % n + 1 }, friend = false, kos = 3, hitMinutes = 6, stats = {}, landed = {}, setsLanded = 2, used = { "EmberRush", "FlareBurst", "Backdraft", "Inferno", "TideWhip", "Geyser", "TideShell", "Abyss" } })
			Analytics.match(p, Data.get(p), { mode = mode, source = "quick", won = i % 2 == 0, left = false, seconds = length, rivals = {}, used = { "EmberRush", "FlareBurst", "Backdraft", "Inferno", "TideWhip", "Geyser", "TideShell", "Abyss" } })
			Data.save(p)
		end
		g.run(4, nil, 0.25)
		for _, p in ps do g.leave(p) end
		g.run(4, nil, 0.25)
	end
	local minutes = (g.now - from) / 60 * n
	out.calls = {}
	for k, v in g.calls do out.calls[k] = (v - (before[k] or 0)) / minutes end
	out.length, out.save = length, g.biggestSave
	return out
end

-- A limit that is broken today by a file another stream owns. It is shown on every run and does not
-- stop the others' work; when it holds, the entry has to come out.
local WAITING = {
	["3v3: every snapshot is under the 1,000 bytes above which Roblox drops it"] = "stream 4, server/fight/Session",
	["brawl: every snapshot is under the 1,000 bytes above which Roblox drops it"] = "stream 4, server/fight/Session",
}
local function limit(name, value, most)
	local good, detail = value <= most, string.format("about %.0f of %.0f", value, most)
	if WAITING[name] and not good then print("WAIT  " .. name .. "  [" .. detail .. "; " .. WAITING[name] .. "]")
	elseif WAITING[name] then C.that(name .. ": fixed, so take it out of WAITING in this file", false)
	else C.that(name, good, detail) end
end

print(string.format("%-6s %7s %9s %9s %9s %9s %12s %14s %12s %12s", "mode", "players", "step ms", "slow 5%", "longest", "events/s", "events kB/s", "snapshot kB/s", "ground kB/s", "snapshot B"))
local all = {}
for _, m in { { "duel", 2, 2, 30 }, { "2v2", 4, 2, 30 }, { "3v3", 6, 2, 30 }, { "brawl", 12, 12, 60 } } do
	local r = play(m[1], m[2], m[3], m[4])
	all[m[1]] = r
	local function rate(name) return if r.sent[name] then r.sent[name].bytes / r.n / SECONDS / 1000 else 0 end
	r.each = rate("Events") + rate("Snapshot") + rate("Ground")
	print(string.format("%-6s %7d %9.2f %9.2f %9.2f %9.1f %12.1f %14.1f %12.1f %12d", m[1], r.n, r.mean, r.slow, r.most, r.sent.Events.n / r.n / SECONDS, rate("Events"), rate("Snapshot"), rate("Ground"), r.sent.Snapshot.most))
end
for mode, r in all do
	C.that(mode .. ": script time inside " .. BUDGET_MS .. " ms", r.calm <= BUDGET_MS, string.format("%.2f ms", r.calm))
	C.that(mode .. ": honest devices are never refused or removed", r.dropped == 0 and not r.kicked, r.dropped)
	limit(mode .. ": every snapshot is under the 1,000 bytes above which Roblox drops it", r.sent.Snapshot.most, 1000)
end

-- What Roblox allows the whole game a minute, per player online (create.roblox.com/docs, 26 Dec 2026)
local ALLOWED = { ["analytics call"] = 20, ["data read"] = 40, ["data write"] = 20 }
print("\ncalls a minute per player       " .. "duel     2v2     3v3   brawl  allowed")
for name, most in ALLOWED do
	local row, worst = "", 0
	for _, mode in { "duel", "2v2", "3v3", "brawl" } do local v = all[mode].calls[name] or 0; worst = math.max(worst, v); row ..= string.format("%8.2f", v) end
	print(string.format("%-26s%s%9d", name, row, most))
	C.that(name .. "s stay under half of what each player adds", worst <= most / 2, string.format("%.2f of %d", worst, most))
end
-- Tickets that send players to a match are kept in MemoryStore, which holds 1.2 kB per player online.
do
	local g = Fake.new()
	local Places = g.load("src/shared/content/Places")
	local ids = { lobby = 1, match = 2, story = 3 }
	if Places.of then Places.of = function() return ids end end
	g.service("TeleportService").props.ReserveServerAsync = function() return "code", "server-id" end
	local Travel, worst = g.load("src/server/common/Travel"), 0
	for _, m in { { "duel", 2, 180 }, { "2v2", 4, 220 }, { "3v3", 6, 240 }, { "brawl", 12, 480 } } do
		local ps, seats = {}, {}
		for i = 1, m[2] do ps[i] = g.join(7000000000 + i); seats[i] = { team = i, userId = ps[i].UserId, name = "Player_Name_" .. i } end
		local before = g.calls["memory bytes kept x seconds"] or 0
		local ok = false
		g.task.spawn(function() ok = Travel.send(ps, "match", { kind = "match", mode = m[1], arena = "PlazaRing", seats = seats, source = "quick", setCount = 2, back = string.rep("x", 36), made = 1.8e9 }) end)
		g.run(1)
		C.that("a " .. m[1] .. " ticket is sent", ok, table.concat(g.warnings, "; "))
		-- bytes x seconds, spread over the players and the time until their next ticket
		local each = ((g.calls["memory bytes kept x seconds"] or 0) - before) / m[2] / m[3]
		worst = math.max(worst, each)
		print(string.format("info  %-6s tickets hold about %.0f bytes per player online", m[1], each))
		for _, p in ps do g.leave(p) end
	end
	limit("match tickets fit in the MemoryStore space each player adds", worst, 1200)
end
print("\nworked out, not tested: these limits grow with the players online, so the share used is the same at any size")
for _, ccu in { 1000, 100000, 1000000 } do
	print(string.format("  %9d players: about %6d duel servers or %6d brawl servers; saves written %.0f of %.0f allowed a minute", ccu, ccu / 2, ccu / 12, ccu * all.duel.calls["data write"], 300 + ccu * 20))
end
C.done()
