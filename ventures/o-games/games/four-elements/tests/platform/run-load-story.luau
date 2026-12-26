--!nocheck
-- The load test for the Story place: the real server files, one real screen and bot players at the real
-- controls, in the pretend Roblox of tests/match. Chapters are played by 2, Guardian Fights by 4, the most
-- each takes. Bots cannot fall, so the fight stays as full as it can get.
--   lune run tests/platform/run-load-story.luau                one of each, as in the automatic checks
--   lune run tests/platform/run-load-story.luau all [text]     every step of every chapter and every Guardian
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local C = require("../lib/check")
local World = require("../match/roblox")
local Course = require("../../src/shared/story/Course")
local Host = require("../story/host")
require("../guardians/party") -- teaches the test player what a Guardian Fight asks for
local Pupil = require("../story/pupil")
local Size = require("./size")
local ALL, ONLY = process.args[1] == "all", process.args[2]
local clock, V3 = os.clock, roblox.Vector3
-- As in run-load: 8 ms is the plan's budget; the automatic checks share the processor, so only a jump fails there.
local BUDGET_MS = if ALL then 8 else 24
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }

local function open(ticket, people, save)
	local seats = {}
	for i = 1, people do table.insert(seats, { team = 1, userId = 100 + i, party = 1 }) end
	ticket.seats, ticket.made = seats, 0
	local w = World.new({ seed = 1, ticket = ticket })
	local s = { w = w, people = {}, sent = {}, writes = 0, events = 0, spent = {}, aside = 0, most = 0, parts = 0 }
	w.heard = function(p, remote, ...)
		local from = clock()
		local r = s.sent[remote] or { n = 0, bytes = 0, most = 0 }
		s.sent[remote] = r
		local b = Size.all(...)
		r.n += 1; r.bytes += b; r.most = math.max(r.most, b)
		s.aside += clock() - from -- weighing is the test's work, not the server's
	end
	local load = w.server.load
	local Data, Economy = load("server/common/Data"), load("shared/economy/Economy")
	local Profile, Skills = load("shared/economy/Profile"), load("shared/content/Skills")
	s.guard = load("server/common/Guard")
	local first = Data.load
	Data.load = function(p)
		first(p)
		local lead = (p.UserId - 101) % 4 + 1
		local d = Profile.new(ELEMENTS[lead])
		-- Every element and two sets, the most a player can bring.
		for _, e in ELEMENTS do Economy.give(d, "element:" .. e) end
		Economy.give(d, "slot:2")
		local e = ELEMENTS[lead % 4 + 1]
		local ids = Skills.of("skill", e, "basic")
		Economy.saveSet(d, 2, { skills = { ids[1], ids[2] }, ult = Skills.of("ult", e, "basic")[1], lead = e })
		if save then save(d) end
		Data.create(p, d)
	end
	local keep = Data.save
	Data.save = function(...) s.writes += 1; return keep(...) end
	local log = load("server/common/Analytics").log
	load("server/common/Analytics").log = function(...) s.events += 1; return log(...) end
	-- The running chapter or fight, and the time its server step takes.
	for path, key in { ["shared/story/Stage"] = "stage", ["server/story/guardians/Stage"] = "guardians" } do
		local Stage = load(path)
		local new = Stage.new
		Stage.new = function(...) s[key] = new(...); return s[key] end
	end
	for path, key in { ["server/story/Runner"] = "start", ["server/story/guardians/Guardians"] = "run" } do
		local Runs = load(path)
		local start = Runs[key]
		Runs[key] = function(...)
			local host = start(...)
			local step = host.step
			host.step = function(dt)
				s.aside = 0
				local from = clock()
				step(dt)
				if s.stage or s.guardians then table.insert(s.spent, (clock() - from - s.aside) * 1000) end
			end
			return host
		end
	end
	w.ground = function(x, y, z)
		if s.stage then return (s.stage.course:floor(x, z, s.stage.t, y)) end
		return 0
	end
	for i = 1, people do s.people[i] = w.player("P" .. i, { ["local"] = i == 1, id = 100 + i }) end
	w.boot("server/story/Main.server", "client/story/Main.client")
	return s
end

-- Joins a test player to somebody's controls.
local function drive(s, i)
	local p = s.people[i]
	local brain = Pupil.new(7, Host.rng(i), setmetatable({}, { __index = function() return 40 end, __newindex = function() end }))
	local down, host = false, { bosses = {} }
	brain.host = host
	local function press(kind, value) s.w.says(p, "Press", kind, value) end
	s.w.each(function(dt)
		local stage, guardians = s.stage, s.guardians
		local fight = if stage then stage.fight elseif guardians then guardians.fight else nil
		if not fight or not p.Character or stage and stage.over or guardians and guardians.run.result then return end
		local f = fight.fighters[i]
		if f.state == "dead" or f.gone then return end
		f.hp = f.maxHp or fight.K.HP
		host.stage, host.fight = stage, fight
		if guardians then
			brain.guardians, host.bosses, host.half = guardians, { guardians.boss }, 56
		else host.half = if stage.chapter.ground then (stage.chapter.reach or 52) + 4 else nil end
		local out = brain:input(fight, f, guardians and guardians.boss.f, dt)
		local x, z = out.moveX, out.moveZ
		if stage and stage.step.ride then -- sideways and up become the stick's two directions
			local _, dx, dz = Course.point(stage.step.route, stage.riders[f.id].s)
			local a, b = out.steer or 0, out.climb or 0
			x, z = -dz * a + dx * b, dx * a + dz * b
		end
		local l = math.max(1, math.sqrt(x * x + z * z)) -- a stick or key never sends more than 1
		x, z = x / l, z / l
		local hum = p.Character.Humanoid
		hum:Move(V3.new(x, 0, z))
		local look = V3.new(out.faceX or 0, 0, out.faceZ or 0)
		look = if look.Magnitude > 0.01 then look.Unit else V3.new(0, 0, -1) -- a camera's direction is always 1 long
		if i ~= 1 then s.w.says(p, "Steer", x, z, look.X, look.Z) end
		local root = p.Character.HumanoidRootPart
		root.CFrame = roblox.CFrame.lookAt(root.Position, root.Position + look)
		if out.jump and hum.FloorMaterial ~= roblox.Enum.Material.Air then hum:ChangeState(roblox.Enum.HumanoidStateType.Jumping) end
		if (out.guard == true) ~= down then down = out.guard == true; press("guard", down) end
		if out.strike then press("strike", true) end
		if out.dash then press("dash", true) end
		if out.skill then press("skill", out.skill) end
		if out.ult then press("ult", true) end
		if out.swap then press("swap", if type(out.swap) == "number" then out.swap else 1) end
	end)
end

local rows = {}
print(string.format("%-28s %6s %8s %8s %8s %8s %9s %9s %9s", "fight", "bodies", "step ms", "slow 5%", "longest", "msgs/s", "kB/s", "snapshot", "refused"))
local function judge(name, s, people)
	local spent = s.spent
	local n = #spent
	if n < 300 then C.that(name .. ": was played", false, n .. " steps; " .. tostring(s.w.errors[1] or s.w.warnings[1])); return end
	-- The calmest quarter is judged, so other work on this computer does not count.
	local part, calm = n // 4, math.huge
	for q = 0, 3 do
		local some = table.move(spent, q * part + 1, (q + 1) * part, 1, {})
		table.sort(some)
		calm = math.min(calm, some[math.ceil(#some * 0.95)])
	end
	table.sort(spent)
	local total, msgs, bytes = 0, 0, 0
	for _, v in spent do total += v end
	for _, r in s.sent do msgs += r.n; bytes += r.bytes end
	local seconds = n / 60
	local refused = 0
	for _, p in s.people do refused += s.guard.dropped(p) end
	local r = { name = name, slow = spent[math.ceil(n * 0.95)], calm = calm, kb = bytes / people / seconds / 1000, snapshot = s.sent.Snapshot and s.sent.Snapshot.most or 0, refused = refused, errors = s.w.errors, warnings = s.w.warnings, seconds = seconds, bodies = s.most, writes = s.writes, events = s.events, people = people }
	table.insert(rows, r)
	print(string.format("%-28s %6d %8.2f %8.2f %8.2f %8.1f %9.1f %9d %9d", name, r.bodies, total / n, r.slow, spent[n], msgs / people / seconds, r.kb, r.snapshot, refused))
end
local function crowd(s, fight)
	local n = 0
	for _, f in fight.fighters do if not f.gone and f.state ~= "dead" then n += 1 end end
	s.most = math.max(s.most, n)
end

local function chapter(id, step, seconds)
	local s = open({ kind = "story", mode = id, source = "story" }, 2, function(d) d.story.checkpoint = { chapter = id, phase = step * 10 + 1 } end)
	for i = 1, 2 do drive(s, i) end
	for _ = 1, 12 + seconds do
		s.w.run(1)
		if s.stage then crowd(s, s.stage.fight) end
		if s.stage and s.stage.over or #s.w.errors > 0 then break end
	end
	judge(id .. " step " .. step, s, 2)
end
local function guardian(id, level, seconds)
	local s = open({ kind = "guardian", mode = id .. ":" .. level, source = "guardian" }, 4)
	for i = 1, 4 do drive(s, i) end
	s.w.run(3)
	-- A third of the time in each part of the fight.
	for n = 1, seconds do
		local b = s.guardians and s.guardians.boss
		if b then
			local part = math.min(2, n * 3 // seconds)
			local low = if part == 0 then 1 else b.def.phases[part].untilHealth - 0.01
			b.f.hp = b.f.maxHp * math.min(1, low)
			crowd(s, s.guardians.fight)
		end
		s.w.run(1)
		if #s.w.errors > 0 or s.guardians and s.guardians.run.result then break end
	end
	judge(id .. " " .. level, s, 4)
end

local Book = require("../../src/shared/story/Book")
if ALL then
	local ids = {}
	for id in Book.ById do table.insert(ids, id) end
	table.sort(ids)
	for _, id in ids do if not ONLY or string.match(id, ONLY) then for n in Book.ById[id].steps do chapter(id, n, 20) end end end
	for _, id in { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" } do if not ONLY or string.match(id, ONLY) then guardian(id, "Legend", 60) end end
else
	guardian("EmberFox", "Legend", 30)
	chapter("Ash1", 1, 15)
end
for _, r in rows do
	C.that(r.name .. ": script time inside " .. BUDGET_MS .. " ms", r.calm <= BUDGET_MS, string.format("%.2f ms", r.calm))
	C.that(r.name .. ": honest devices are never refused", r.refused == 0, r.refused)
	C.that(r.name .. ": every snapshot is under 1,000 bytes", r.snapshot <= 1000, r.snapshot)
	C.that(r.name .. ": nothing went wrong", #r.errors + #r.warnings == 0, r.errors[1] or r.warnings[1])
end
C.done()
