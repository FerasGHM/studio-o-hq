--!nocheck
-- One random fight from a seed: who fights, with what, over which connections. The same seed always
-- gives the same fight.   Fight.play(seed, { seconds?, people?, kind? }) -> Judge's result, description
local Screens = require("./screens")
local Judge = require("./judge")
local Fight = {}

local KINDS = { "duel", "duel", "duel", "duel", "pc", "pc", "2v2", "3v3", "brawl4", "brawl8", "brawl12" }
-- One way, in seconds: next door, usual, far, bad.
local LAGS = { { 0.015, 0.002 }, { 0.04, 0.01 }, { 0.07, 0.015 }, { 0.12, 0.03 }, { 0.2, 0.06 } }

function Fight.play(seed, o)
	o = o or {}
	local x = (seed * 48271 + 12345) % 2147483646 + 1
	local function roll() x = x * 48271 % 2147483647; return x / 2147483647 end
	for _ = 1, 3 do roll() end
	local function one(list) return list[1 + math.floor(roll() * #list)] end
	local kind = o.kind or one(KINDS)
	local n = ({ duel = 2, pc = 2, ["2v2"] = 4, ["3v3"] = 6, brawl4 = 4, brawl8 = 8, brawl12 = 12 })[kind]
	local people = if kind == "pc" then 1 elseif n <= 4 then n else 3
	local ring = string.sub(kind, 1, 5) == "brawl"

	local World = require("../match/roblox")
	local W = World.new({})
	local Skills, Brain, Moves = W.server.load("shared/content/Skills"), nil, W.server.load("shared/rules/Moves")
	local function set()
		local ids = {}
		while #ids < 3 do local id = one(Skills.List).id; if not table.find(ids, id) then table.insert(ids, id) end end
		return { skills = ids, ult = one(Skills.Ultimates).id, lead = Skills.ById[ids[1]].element, name = "" }
	end
	local seats, hands = {}, {}
	for i = 1, n do
		local lag = one(LAGS)
		seats[i] = { team = if ring then i else (i - 1) % 2 + 1, kit = { sets = { set(), set() } }, lag = lag[1] * (0.8 + 0.4 * roll()), jitter = lag[2], player = i <= people }
		hands[i] = { level = 1 + math.floor(roll() * 8), style = one({ "balanced", "rusher", "turtle", "sniper", "striker" }), masher = roll() < 0.3, jumper = roll() * 0.5 }
	end
	-- Bots get their brain from the server's own copy of the rules; made below, because it needs that copy.
	local slots = {}
	for i, h in hands do slots[i] = { input = function(self, ...) return self.real:input(...) end }; if not seats[i].player then seats[i].brain = slots[i] end end
	local s = Screens.new({ seed = seed, seats = seats, ring = ring, grid = if ring then 60 else 30, mode = if ring then "brawl" else kind })
	Brain = s.server.server.load("shared/rules/Brain")
	for i, h in hands do slots[i].real = Brain.new(h.level, roll, h.style) end
	local fight = s.session.fight
	for _, f in fight.fighters do f.ult = roll() * 100 end

	-- Players: a bot decides what to do, their own keyboard and connection do it.
	local back = {}
	s.each = function(dt)
		for i, seat in s.seats do
			local f = fight.fighters[i]
			if f.state == "dead" then
				back[i] = (back[i] or 2.6) - dt
				if back[i] <= 0 then
					back[i] = nil
					local a = roll() * 6.28
					s.session:respawn(i, s.server.roblox.Vector3.new(math.cos(a) * 24, 4, math.sin(a) * 24), 1)
					f.ult = roll() * 100
				end
			end
			if not seat.world then continue end
			local h = hands[i]
			local q = slots[i]:input(fight, f, nil, dt)
			seat.move(q.moveX, q.moveZ)
			if h.masher then -- a child: everything, all the time
				h.wait = (h.wait or 0) - dt
				if h.wait <= 0 then
					h.wait = 0.08 + roll() * 0.25
					local r = roll()
					if r < 0.45 then seat.press("strike", true) elseif r < 0.7 then seat.press("skill", 1 + math.floor(roll() * 3)) elseif r < 0.78 then seat.press("dash", true)
					elseif r < 0.83 then seat.press("ult", true) elseif r < 0.88 then seat.press("swap", 1 + math.floor(roll() * 2)) elseif r < 0.95 then seat.press("jump")
					else seat.press("guard", true); seat.world.task.delay(0.3, function() seat.press("guard", false) end) end
				end
				continue
			end
			for _, k in { "swap", "dash", "ult", "skill", "strike" } do if q[k] then seat.press(k, q[k]) end end
			if (q.guard == true) ~= (h.guard == true) then h.guard = q.guard == true; seat.press("guard", h.guard) end
			if roll() < h.jumper * dt then seat.press("jump") end
		end
	end
	local j = Judge.new(s)
	if o.probe then o.probe(s) end
	s.run(o.seconds or 30)
	return j.verdict(), kind, s
end
return Fight
