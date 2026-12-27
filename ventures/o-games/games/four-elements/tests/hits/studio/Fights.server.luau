--!nocheck
-- Studio only: the players fight by themselves. Random fights one after the other, forever; what the
-- hands of each player do is decided here and pressed on their own machine. README.md says how to run it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Server = game:GetService("ServerScriptService").Server
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.api.Net)
local Brain = require(Shared.rules.Brain)
local Skills = require(Shared.content.Skills)
local Arenas = require(Shared.content.Arenas)
local Guard = require(Server.common.Guard)
local Session = require(Server.fight.Session)
local Bodies = require(Server.fight.Bodies)
local World = require(Server.fight.World)

local SECONDS = 40
-- Kind, how many fighters: missing players are bots.
local ROUNDS = { { "duel", 2 }, { "2v2", 4 }, { "brawl", 6 }, { "3v3", 6 }, { "duel", 2 }, { "brawl", 12 } }
local rng = Random.new(workspace:GetAttribute("Seed") or 1)
local function one(list) return list[rng:NextInteger(1, #list)] end
local function roll() return rng:NextNumber() end

local remote = Instance.new("RemoteEvent")
remote.Name = "Hits"
remote.Parent = ReplicatedStorage
local session, brains, hands = nil, {}, {}
Guard.on("Press", function(p, kind, value) if session then session:press(p, kind, value) end end)
Guard.on("Steer", function(p, a, b, c, d) if session then session:steer(p, a, b, c, d) end end)
-- What each player's machine found, one line each, for the output window.
remote.OnServerEvent:Connect(function(p, round, lines) for _, line in lines do print(string.format("HITS round %d %s | %s", round, p.Name, line)) end end)

local function set()
	local ids = {}
	while #ids < 3 do local id = one(Skills.List).id; if not table.find(ids, id) then table.insert(ids, id) end end
	return { skills = ids, ult = one(Skills.Ultimates).id, lead = Skills.ById[ids[1]].element, name = "" }
end
-- The client judges what the rules decided, so each hit tells it the push that came with it.
local function explain(fight)
	local step = fight.step
	fight.step = function(self, dt, inputs)
		local was = {}
		for i, f in self.fighters do was[i] = f.y > 2 or not f.grounded end
		local list = step(self, dt, inputs)
		local push = {}
		for _, e in list do
			if e.type == "impulse" then push[e.id] = e
			elseif e.type == "hit" or e.type == "cineend" or e.type == "splat" then
				local v, a, f = push[e.id], self.fighters[e.from], self.fighters[e.id]
				e.v = if v then { x = v.x, y = v.y, z = v.z } else nil
				e.up = was[e.id]
				e.near = if a then math.sqrt((a.x - f.x) ^ 2 + (a.z - f.z) ^ 2) else nil
			end
		end
		return list
	end
end

local worlds = {}
local function fight(round)
	local kind, n = table.unpack(ROUNDS[(round - 1) % #ROUNDS + 1])
	local ring = kind == "brawl"
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.UserId < b.UserId end)
	local first = if n < #list then round else 1 -- in a duel everyone gets a turn
	local arena = nil
	for _, a in Arenas do if a.ready and table.find(a.modes, kind) then arena = if arena and roll() < 0.5 then arena else a end end
	if not worlds[arena.grid] then local _, origin = World.build(1, arena.grid); worlds[arena.grid] = origin end
	local seats, left = {}, n
	for i = 1, n do
		local p = if i <= math.min(n, #list) then list[(first + i - 2) % #list + 1] else nil
		local kit = { sets = { set(), set() } }
		seats[i] = { player = p, kit = kit }
		task.spawn(function()
			seats[i].model = if p then Bodies.player(p) else Bodies.bot(kit.sets[1].lead, "Bot" .. i, rng)
			left -= 1
		end)
	end
	while left > 0 do task.wait() end
	local now = Session.new(worlds[arena.grid], function() end, { countdown = 0, grid = arena.grid, ground = arena.ground, wind = arena.wind, ring = ring, open = true, info = { mode = kind, arena = arena.id, round = round } })
	explain(now.fight)
	brains, hands = {}, {}
	for i, x in seats do
		local brain = Brain.new(rng:NextInteger(1, 8), roll, one({ "balanced", "rusher", "turtle", "sniper", "striker" }))
		now:add({ player = x.player, brain = if x.player then nil else brain, model = x.model, name = if x.player then x.player.Name else "Bot" .. i }, if ring then i else (i - 1) % 2 + 1, x.kit)
		if x.player then brains[i] = brain; hands[i] = { wild = roll() < 0.35, next = 0 } end
	end
	for _, f in now.fight.fighters do f.ult = roll() * 100 end
	session = now
	now:start()
	print(string.format("HITS round %d begins: %s with %d fighters in %s", round, kind, n, arena.id))
	local back, from = {}, os.clock()
	while os.clock() - from < SECONDS do
		task.wait(0.1)
		for i, f in now.fight.fighters do
			if f.state ~= "dead" then back[i] = nil; continue end
			back[i] = back[i] or os.clock()
			if os.clock() - back[i] > 2.6 then
				local a = roll() * 6.28
				now:respawn(i, Vector3.new(math.cos(a) * 24, 4, math.sin(a) * 24), 1)
				f.ult = roll() * 100
			end
		end
	end
	remote:FireAllClients("judge", round)
	task.wait(1.5)
	session, now.over = nil, true
	now:clean()
	for _, x in seats do if not x.player and x.model then x.model:Destroy() end end
	task.wait(2)
end

RunService.Heartbeat:Connect(function(dt)
	if not session then return end
	local good, err = pcall(session.step, session, dt)
	if not good then warn("HITS server error:", err) end
	for i, brain in brains do
		local e, f, h = session.entries[i], session.fight.fighters[i], hands[i]
		if not e or not e.player or not e.player.Parent then continue end
		local q = brain:input(session.fight, f, nil, dt)
		local acts = {}
		if h.wild then -- a child: everything, all the time
			h.next -= dt
			if h.next <= 0 then
				h.next = 0.08 + roll() * 0.25
				local r = roll()
				if r < 0.45 then acts.strike = true elseif r < 0.7 then acts.skill = rng:NextInteger(1, 3) elseif r < 0.78 then acts.dash = true
				elseif r < 0.83 then acts.ult = true elseif r < 0.88 then acts.swap = rng:NextInteger(1, 2) elseif r < 0.95 then acts.jump = true end
			end
		else
			for _, k in { "swap", "dash", "ult", "skill", "strike" } do if q[k] then acts[k] = q[k] end end
			if (q.guard == true) ~= (h.guard == true) then h.guard = q.guard == true; acts.guard = h.guard end
			if roll() < 0.3 * dt then acts.jump = true end
		end
		h.wait = (h.wait or 0) - dt
		if next(acts) or h.wait <= 0 then h.wait = 0.05; remote:FireClient(e.player, "hands", { x = q.moveX, z = q.moveZ, acts = acts }) end
	end
end)

local want, from = workspace:GetAttribute("Players") or 3, os.clock()
while #Players:GetPlayers() < want and (os.clock() - from < 30 or #Players:GetPlayers() == 0) do task.wait(0.5) end
task.wait(3) -- the clients load
for round = 1, math.huge do
	local good, err = pcall(fight, round)
	if not good then warn("HITS round failed:", err); session = nil; task.wait(2) end
end
