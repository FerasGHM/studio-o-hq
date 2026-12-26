--!strict
-- The team's side of a Guardian Fight: knock-outs, coming back, revives, the clock, and when it is lost.
-- Pure: no Roblox, and its numbers are handed in (content/Guardians/Scaling), so tests can run it.
-- The host calls knocked() and hit() as they happen and step() every frame, then does what the returned
-- events say. Owner: Guardian Fights (stream 10).
local Run = {}
Run.__index = Run

export type Rules = { players: number, health: number, player: number, knockouts: number, revives: number, groupAttacks: number, groupShare: number, seconds: number, returnSeconds: number, reviveSeconds: number, reviveHealth: number, reviveRange: number }
-- up | returning: comes back by themselves | out: needs a teammate | left: gone from the server
export type Mate = { state: string, left: number, t: number, by: number?, progress: number }
export type Place = { x: number, z: number, still: boolean } -- still: not attacking, dashing or stunned

-- The numbers for one level and team size. The size is fixed at the start, also when somebody leaves later.
function Run.rules(scaling: any, level: string, players: number): Rules
	local l = scaling[level]
	return {
		players = players, health = l.health[players], player = l.player[players], knockouts = l.knockouts[players], revives = l.revives[players],
		groupAttacks = l.groupAttacks[players], groupShare = l.groupShare[players], seconds = l.seconds,
		returnSeconds = scaling.ReturnSeconds, reviveSeconds = scaling.ReviveSeconds, reviveHealth = scaling.ReviveHealth, reviveRange = scaling.ReviveRange,
	}
end

function Run.new(rules: Rules, ids: { number })
	local team: { [number]: Mate } = {}
	for _, id in ids do team[id] = { state = "up", left = rules.knockouts, t = 0, progress = 0 } end
	return setmetatable({ rules = rules, team = team, revives = rules.revives, time = 0, result = nil :: string?, why = nil :: string? }, Run)
end
export type Run = typeof(Run.new(nil :: any, {}))

local function count(self: Run, state: string?): number
	local n = 0
	for _, m in self.team do if m.state ~= "left" and (state == nil or m.state == state) then n += 1 end end
	return n
end

function Run.knocked(self: Run, id: number)
	local m = self.team[id]
	if self.result or not m or m.state ~= "up" then return end
	m.left -= 1
	m.state, m.t, m.by, m.progress = if m.left > 0 then "returning" else "out", 0, nil, 0
end
-- Being hit breaks off a revive.
function Run.hit(self: Run, id: number)
	for _, m in self.team do if m.by == id then m.by, m.progress = nil, 0 end end
end
function Run.leave(self: Run, id: number)
	local m = self.team[id]
	if not m then return end
	Run.hit(self, id)
	m.state, m.by, m.progress = "left", nil, 0
end
function Run.won(self: Run)
	if not self.result then self.result = "won" end
end

local function beside(self: Run, at: { [number]: Place }, id: number, down: number): boolean
	local m, a, b = self.team[id], at[id], at[down]
	return m ~= nil and m.state == "up" and a ~= nil and b ~= nil and (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 <= self.rules.reviveRange ^ 2
end

-- Events: { type = "back", id, health } a player stands up again, by themselves or, with `by`, revived.
-- health is a share of the health they started the fight with.
function Run.step(self: Run, dt: number, at: { [number]: Place }): { any }
	local out = {}
	if self.result then return out end
	self.time += dt
	-- Everyone down at once loses the fight, also with knock-outs left. A player alone comes back until the last one.
	local here, up = count(self), count(self, "up")
	if here == 0 or up == 0 and not (here == 1 and count(self, "returning") == 1) then
		self.result, self.why = "lost", "team"
		return out
	end
	if self.time >= self.rules.seconds then
		self.result, self.why = "lost", "time"
		return out
	end
	local helping: { [number]: boolean } = {} -- one player revives one teammate at a time
	for _, m in self.team do if m.by then helping[m.by] = true end end
	for id, m in self.team do
		if m.state == "returning" then
			m.t += dt
			if m.t >= self.rules.returnSeconds then
				m.state, m.t = "up", 0
				table.insert(out, { type = "back", id = id, health = 1 })
			end
		elseif m.state == "out" then
			if m.by and not beside(self, at, m.by, id) then helping[m.by] = nil; m.by, m.progress = nil, 0 end
			if self.revives <= 0 then m.by, m.progress = nil, 0; continue end
			if not m.by then
				for other, place in at do
					if place.still and not helping[other] and beside(self, at, other, id) then m.by = other; helping[other] = true; break end
				end
			end
			if m.by and at[m.by].still then
				m.progress += dt / self.rules.reviveSeconds
				if m.progress >= 1 then
					self.revives -= 1
					table.insert(out, { type = "back", id = id, health = self.rules.reviveHealth, by = m.by })
					m.state, m.by, m.progress = "up", nil, 0
				end
			end
		end
	end
	return out
end

-- What the players' screens show.
function Run.view(self: Run): any
	local team = {}
	for id, m in self.team do team[tostring(id)] = { state = m.state, left = math.max(0, m.left), back = if m.state == "returning" then self.rules.returnSeconds - m.t else nil, by = m.by, progress = if m.by then m.progress else nil } end
	return { team = team, revives = self.revives, seconds = math.max(0, self.rules.seconds - self.time) }
end
return Run
