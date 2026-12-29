--!nocheck
-- A crowd that does anything at any time: plays, buys, parties, walks onto spots, goes home, closes the
-- game, comes back. Roblox misbehaves too: slow and failing stores, refused journeys, a server that dies.
-- Whatever happens, nobody may lose what they had, get what they did not earn, or be stuck somewhere.
--   lune run tests/game/run_crowd.luau [seed] [minutes] [people]
local Life = require("./life")
local Net = require("./net")
local process = require("@lune/process")
local seed, minutes, many = tonumber(process.args[1]) or 7, tonumber(process.args[2]) or 10, tonumber(process.args[3]) or 8
local net = Net.new({ seed = seed })
net.prepare = function(place)
	Life.prepare(place)
	-- What a person has is noted at every change, not only when this test looks: a battle can pay in the
	-- moment they leave. A change made on a visit that is not kept does not count.
	local D = place.w.server.load("server/common/Data")
	local change = D.change
	D.change = function(p, fn)
		local out = table.pack(change(p, fn))
		for _, who in net.people do
			local d = who.id == p.UserId and D.safe(p) and D.get(p)
			if d then who.had = { job = place.job, d = Life.copy(d), essence = d.essence, fights = d.fights, t = net.t } end
		end
		return table.unpack(out, 1, out.n)
	end
end
local dice = seed * 7919 % 2147483647
local function roll(n) dice = dice * 48271 % 2147483647; return dice % n + 1 end
local function any(list) return list[roll(#list)] end
local faults, done = {}, {}
local function fault(who, what)
	local text = string.format("%.0f s %s: %s", net.t, who.name, what)
	if #faults < 25 then table.insert(faults, text); print("  FAULT " .. text) end
end
local function count(what) done[what] = (done[what] or 0) + 1 end

local people = {}
for i = 1, many do
	local who = net:person("P" .. i)
	who.nextAt, who.last_ = net.t + i, nil
	table.insert(people, who)
end
-- A request that is not waited for, as a hurried player sends it.
local function press(who, ...)
	local at, p = who.at, who.p
	local a = table.pack(...)
	at.w.task.spawn(function()
		local fn = at.w.raw(at.w.services.ReplicatedStorage.Remotes.Action).own.OnServerInvoke
		who.answer = fn(p, table.unpack(a, 1, a.n))
	end)
end
local function kinds(e) return Life.BASIC[e] end
local LOBBY = {
	function(who) press(who, "play", any({ "duel", "2v2", "3v3", "brawl" })) end,
	function(who) press(who, "play", any({ "duel", "2v2" })) end,
	function(who) press(who, "pc", roll(8)) end,
	function(who) press(who, "play", any({ "duel", "2v2", "3v3" })) end,
	function(who) press(who, "pc", roll(8)) end,
	function(who, d, load) local open = load("shared/economy/Temples").open(d); if #open > 0 then press(who, "chapter", any(open)) end end,
	function(who) press(who, "guardian", any({ "EmberFox", "FrostStag" }), any({ "Challenger", "Champion" })) end,
	function(who) press(who, "cancel") end,
	function(who) press(who, "party", "invite", any(people).id) end,
	function(who) press(who, "party", "accept", any(people).id) end,
	function(who) press(who, "party", "leave") end,
	function(who, _, load)
		local body = who.p.Character
		if not body then return end
		local L = load("shared/lobby/Layout")
		local p = any(L.Pads)
		local x, z = L.at(L.Ways.battle, p.side + (if p.sides == 2 then any({ -1, 1 }) * p.wide / 4 else 0), p.out)
		if roll(4) == 1 then x, z = 0, 0 end
		body:PivotTo(who.at.w.server.env.CFrame.new(x, 4, z))
	end,
	function(who) press(who, "pad", any({ "fill", "quick" })) end,
}
local function shop(who, d)
	local e = any(Life.ELEMENTS)
	press(who, "buy", any({ "element:" .. e, "slot:2", "skill:" .. any(kinds(e)), "ult:" .. any(Life.ULTS[e]), "skill:Quake" }), if roll(2) == 1 then { kinds(e)[1], kinds(e)[3] } else nil)
end
local function set(who, d)
	local mine = {}
	for id in d.skills do table.insert(mine, id) end
	table.sort(mine)
	local ults = {}
	for id in d.ults do table.insert(ults, id) end
	table.sort(ults)
	press(who, "setSave", roll(2), { skills = { any(mine), any(mine), any(mine) }, ult = any(ults), lead = any(d.elements) })
end
local function claim(who, d, load)
	local e = load("shared/story/Picks").pending(d)
	if e then press(who, "claim", e, { kinds(e)[2], kinds(e)[3] }) end
end
local function act(who)
	local at = who.at
	if not at then
		if who.quit or not who.moving then net:enter(who); count("joined") end
		return
	end
	local D = net:data(who)
	if not D.loaded(who.p) then if roll(12) == 1 then net:quit(who); count("closed while loading") end; return end
	local d, load = D.get(who.p), at.w.server.load
	if not d then
		local e = any(Life.ELEMENTS)
		press(who, "choose", e, { kinds(e)[1], kinds(e)[2] }, Life.ULTS[e][roll(2)])
		-- Every other one is past the first three gentle Quick Matches, and searches for real people.
		if D.get(who.p) and who.id % 2 == 0 then D.change(who.p, function(x) x.skill.quick = 20 end) end
		return
	end
	local n = roll(100)
	if n <= 3 then net:quit(who); count("closed in the " .. at.kind); return
	elseif n <= 8 then shop(who, d); return
	elseif n <= 11 then set(who, d); return
	elseif n <= 16 then claim(who, d, load); return end
	if at.kind == "lobby" then any(LOBBY)(who, d, load); return end
	if n <= 18 then press(who, "home"); count("went home early"); return end
	if n <= 20 then press(who, "chapter", any({ "Water1", "Fire1", "Air2", "Ash1", "Prologue" })); return end
	local b, s, g = at.battle, at.stage, at.guardian
	if b and b.session and b.state == "fight" and b.session.countdown <= 0 and b.session.ready then
		if b.board then b.session.options.seconds = b.session.fight.time + 0.1; count("Brawl ended")
		elseif b.round == 1 and roll(2) == 1 then return
		else
			local team = roll(3) == 1 and 2 or 1
			for _, f in b.session.fight.fighters do if f.team == team then f.hp, f.state = 0, "dead" end end
			count("round ended")
		end
	elseif s and not s.over then s.n = math.max(s.n, #s.chapter.steps - roll(2) + 1); s:advance(); if s.over then count("chapter cleared") end
	elseif g and not g.run.result then g.boss.f.hp, g.boss.f.state = 0, "dead"; count("Guardian beaten")
	else press(who, "home") end
end

---------------------------------------------------------------- What must always hold
local function owned(d)
	local n = d.slots + #d.elements
	for _ in d.skills do n += 1 end
	for _ in d.ults do n += 1 end
	return n
end
local GROW = { "fights", "slots" }
local function check(who)
	local at = who.at
	local D = at and net:data(who)
	local d = D and D.loaded(who.p) and D.get(who.p)
	if D and D.loaded(who.p) and not D.safe(who.p) then
		-- A visit that is not kept. Only failing stores or a dead server may cause one.
		who.unkept = who.unkept or net.t
		if net.t - who.unkept > 1.5 and net.t > (who.risk or -1) then fault(who, "plays in " .. at.job .. " without a save"); who.unkept = math.huge end
		return
	end
	who.unkept = nil
	if not d then
		if D and D.loaded(who.p) and D.safe(who.p) and who.had then fault(who, "a player with a save is asked to choose again") end
		return
	end
	local h = who.had
	if h and h.job ~= at.job then
		-- Another server: nothing may be less than it was, unless a server died in the last moments.
		if net.t > (who.risk or -1) then
			for _, k in GROW do if d[k] < h.d[k] then fault(who, k .. " fell from " .. h.d[k] .. " to " .. d[k] .. " between " .. h.job .. " and " .. at.job) end end
			for k in h.d.story.done do if not d.story.done[k] then fault(who, k .. " is no longer cleared") end end
			for _, k in { "ults" } do for id in h.d[k] do if not d[k][id] then fault(who, id .. " is gone") end end end
			if #d.elements < #h.d.elements then fault(who, "an element is gone") end
			-- Bought in the last moment before leaving: the Essence went into something.
			if d.essence ~= h.d.essence and not (d.essence < h.d.essence and owned(d) > owned(h.d)) then fault(who, "Essence " .. h.d.essence .. " became " .. d.essence .. " between " .. h.job .. " and " .. at.job) end
		end
		if who.risk == math.huge then who.risk = nil end
	end
	if not h or h.essence ~= d.essence or h.fights ~= d.fights or h.job ~= at.job or net.t > h.t + 5 then
		local P, R = at.w.server.load("shared/economy/Profile"), at.w.server.load("shared/economy/Record")
		local wrong = P.problems(d)
		if #wrong > 0 then fault(who, "save has problems: " .. table.concat(wrong, ", ")) end
		local r = R.of(d).total
		if r.played ~= d.fights or r.played ~= r.won + r.lost + r.drawn then fault(who, "the profile does not add up") end
		if d.essence < 0 then fault(who, "Essence below nothing") end
	end
	if not h or h.essence ~= d.essence or h.fights ~= d.fights or h.job ~= at.job or who.dirty ~= nil or net.t > h.t + 0.1 then who.had = { job = at.job, d = Life.copy(d), essence = d.essence, fights = d.fights, t = net.t } end
end
-- Nobody may wait anywhere for ever.
local function stuck(who)
	local at = who.at
	local spot
	if who.quit then spot = "away"
	elseif not at then spot = "between places"
	elseif at.kind == "match" and not (at.battle and at.battle:has(who.p)) then spot = "match without a battle"
	elseif at.kind == "story" and not at.stage and not at.guardian then spot = "story without a chapter"
	else spot = "fine" end
	if who.spot ~= spot then who.spot, who.spotAt = spot, net.t end
	if spot ~= "fine" and spot ~= "away" and net.t - who.spotAt > 130 then fault(who, "stuck: " .. spot .. " " .. (at and at.job or "")); who.spotAt = net.t end
end

local clock = os.clock()
local trouble = net.t + 60
local till = net.t + minutes * 60
while net.t < till do
	net:run(0.2)
	for _, who in people do
		check(who)
		stuck(who)
		if net.t >= who.nextAt then who.nextAt = net.t + 0.4 + roll(40) / 10; act(who) end
	end
	if net.t > trouble and net.t < till - 120 then
		trouble = net.t + 30 + roll(40)
		local kind, from, long = roll(6), net.t, 5 + roll(25)
		net.slow, net.fail, net.refuse, net.early = 0.1, nil, nil, false
		if kind == 1 then net.slow = 4; count("trouble: slow stores")
		elseif kind == 2 then
			-- What is earned while nothing can be written may be lost when the player also changes servers; the game says so.
			net.fail = function() return net.t - from < long end
			for _, who in people do who.risk = net.t + long + 60 end
			count("trouble: failing stores")
		elseif kind == 3 then net.refuse = function() return if net.t - from < long then "refused" else nil end; count("trouble: refused journeys")
		elseif kind == 4 then net.early = true; count("trouble: early arrivals")
		elseif kind == 5 then net:nextDay(); count("trouble: a new day")
		else
			local x = any(net.places)
			for who in x.people do who.risk = math.huge end
			for _, who in people do if who.old == x or who.had and who.had.job == x.job then who.risk = math.huge end end
			net:crash(x); count("trouble: a server died")
		end
	end
	for _, e in net.errors do fault({ name = "server" }, e) end
	net.errors = {}
end
-- Calm again: everyone comes back and has a save that is kept.
net.slow, net.fail, net.refuse, net.early = 0.1, nil, nil, false
for _, who in people do net:quit(who) end
net:run(90)
for _, who in people do
	net:enter(who)
	net:till(70, function() return net:data(who).loaded(who.p) end)
	check(who)
	if not net:data(who).safe(who.p) then fault(who, "still not kept in calm weather") end
	if who.had and not net:save(who) then fault(who, "no save at the end") end
end
local warned = {}
for _, w in net.warnings do local k = string.gsub(string.sub(w, 1, 90), "%d+", "#"); warned[k] = (warned[k] or 0) + 1 end
local names = {}
for k in done do table.insert(names, k) end
table.sort(names)
for i, k in names do names[i] = k .. " " .. done[k] end
print(table.concat(names, ", "))
if process.args[4] then for k, n in warned do print("warned", n, k) end end
for _, who in people do local d = net:save(who); if d then print(who.name, d.fights, d.essence, #d.elements) end end
print(string.format("crowd %d: %d people, %d minutes, %d servers, %d faults (%.0f s)", seed, many, minutes, net.opened, #faults, os.clock() - clock))
if #faults > 0 then process.exit(1) end
