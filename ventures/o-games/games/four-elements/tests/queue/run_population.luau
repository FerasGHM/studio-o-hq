--!strict
-- A whole evening of players: every start within 25 s, set counts, skill gaps, and the use of Roblox's
-- shared memory against its allowance (1000 + 120 per player per minute, create.roblox.com/docs, Dec 2026).
-- Who plays what, and for how long, as in sim/queues.py.
local C = require("../lib/check")
local World = require("./world")

local function evening(online: number, minutes: number, seed: number): any
	local w = World.new(seed)
	local r = w.rng
	local all, busiest = {}, 0
	local out = { waits = {}, late = 0, wrong = 0, mixed = 0, gaps = {}, bots = 0, seats = 0, lost = 0 }
	for i = 1, math.max(1, math.ceil(online / 25)) do w:lobby() end
	local function bell(): number return math.clamp(3.5 + 1.5 * (r:NextNumber() + r:NextNumber() + r:NextNumber() + r:NextNumber() - 2) * 1.73, 1, 8) end
	local counted = {}
	w.arrived = function(p, id)
		if not p.from then return end
		local wait = w.t - p.from
		table.insert(out.waits, wait)
		if wait > 25 then out.late += 1 end
		local t = w.tickets[id]
		if counted[id] or t.mode == "brawl" then return end
		counted[id] = true
		out.wrong += #World.problems(t, all)
		local low, high = 9, 0
		for _, s in t.seats do
			out.seats += 1
			if s.botLevel then out.bots += 1 else low = math.min(low, all[s.userId].skill); high = math.max(high, all[s.userId].skill) end
		end
		table.insert(out.gaps, high - low)
	end
	for i = 1, online do
		local p = w:player({ sets = r:NextInteger(1, 2), skill = bell(), quick = if r:NextNumber() < 0.1 then 5 else 50 })
		all[p.UserId] = p
		w:at(r:NextNumber(0, 150), function()
			while true do
				w:enter(p, w.lobbies[r:NextInteger(1, #w.lobbies)])
				w:wait(r:NextNumber(5, 60))
				local x = r:NextNumber()
				local mode = if x < 0.35 then "duel" elseif x < 0.55 then "2v2" elseif x < 0.7 then "3v3" else "brawl"
				p.from = w.t
				p.server = nil
				p.lobby.desk:play(p, mode)
				while p.lobby do w:wait(1); if w.t - p.from > 60 then out.lost += 1; break end end
				if p.lobby then continue end
				w:wait(if mode == "brawl" then 480 else r:NextNumber(90, 180))
			end
		end)
	end
	for _ = 1, minutes do
		w.units = 0
		w:run(60)
		busiest = math.max(busiest, w.units)
	end
	table.sort(out.waits); table.sort(out.gaps)
	return out, busiest
end
for _, case in { { 4, 60 }, { 30, 40 }, { 150, 25 }, { 800, 14 } } do
	local online, minutes = case[1], case[2]
	local o, units = evening(online, minutes, online)
	local n = #o.waits
	local allowed = 1000 + 120 * online
	C.that(online .. " players: always a match within 25 s, never a wrong one", o.late == 0 and o.lost == 0 and o.wrong == 0 and n > online,
		string.format("%d starts, middle wait %.1f s, longest %.1f s, %d%% of seats are bots", n, o.waits[n // 2 + 1], o.waits[n], 100 * o.bots / math.max(1, o.seats)))
	C.that(online .. " players: shared memory use stays under half the allowance", units < allowed / 2, string.format("%d of %d in the busiest minute", units, allowed))
	if online >= 150 then C.that(online .. " players: matches are close", o.gaps[math.floor(#o.gaps * 0.9)] <= 2.5, string.format("skill gap: middle %.1f, one in ten over %.1f", o.gaps[#o.gaps // 2], o.gaps[math.floor(#o.gaps * 0.9)])) end
end
C.done()
