--!strict
-- Instant response. A press reaches the server and comes back a tenth of a second
-- later, so your own swing starts at once whenever the server is going to agree, and
-- its answer is then swallowed. The server still decides every hit. Pure logic, no
-- Roblox APIs: tests/run.luau plays it against the real rules with added delay.
local Fight = require("./Fight")
local Moves = require("./Moves")
local K = Fight.K

local Guess = {}
Guess.__index = Guess

type Play = { [string]: any }
local HELD = { stun = true, knocked = true, down = true, dead = true, held = true, cine = true }

function Guess.new(id: number, kit: Fight.Kit)
	return setmetatable({
		id = id, sets = kit.sets, set = 1, element = kit.sets[1].lead,
		state = "wait", energy = 0, ult = 0, cds = {} :: { [string]: number }, dash = 0, seen = -1,
		busy = 0, chain = 0, chainUntil = 0, swapped = -9, dashed = -9,
		cur = nil :: Play?, landed = false, opensAt = 0,
		want = nil :: { kind: string, value: any, t: number }?,
		pending = {} :: { Play }, swallow = false,
	}, Guess)
end
export type Guess = typeof(Guess.new(1, { sets = {} }))

-- old: taken before the last thing that happened to you, so what it says you are doing is out of date.
function Guess.snapshot(self: Guess, s: any, now: number, old: boolean?)
	if old then s.state = self.state end
	self.state, self.energy, self.ult, self.cds, self.dash, self.seen = s.state, s.energy, s.ult, s.cds, s.dash, now
	if not self.pending[1] then self.set, self.element = s.set, s.element end
end

local function begin(self: Guess, e: Play, now: number)
	local strike = Moves.ById[e.move] == nil
	if not strike and not Moves.ById[e.move].ultimate then self.element = e.element end -- strikes follow the last skill
	self.cur, self.landed = e, false
	self.opensAt = now + e.startup + e.active
	self.busy = self.opensAt + e.recovery
	self.chain = if strike then tonumber(string.sub(e.move, -1)) or 1 else 0
	self.chainUntil = if strike and self.chain < 4 then self.busy + K.CHAIN_WINDOW else 0
end

local function stop(self: Guess, state: string)
	self.state, self.cur, self.want, self.busy, self.chainUntil = state, nil, nil, 0, 0
	table.clear(self.pending)
end

local function swap(self: Guess, e: Play, now: number)
	self.set, self.element, self.swapped = e.set, e.element, now
	if e.cancel then self.busy, self.cur, self.chain, self.chainUntil = 0, nil, 0, 0 end
end

-- Stunned, thrown, lying, held or out: nothing you press can start.
function Guess.held(self: Guess): boolean return HELD[self.state] == true end

-- True when this event was already shown and must not play twice.
function Guess.event(self: Guess, e: Play, now: number): boolean
	if e.from == self.id and (e.type == "hit" or e.type == "blocked" or e.type == "guardbreak") then self.landed = true end
	if e.from == self.id and e.type == "perfect" and self.cur and self.cur.type == "move" then stop(self, "stun") end
	if e.from == self.id and e.type == "cine" then stop(self, "cine")
	elseif e.from == self.id and e.type == "cineend" then self.state = "idle" end
	if e.id ~= self.id then return false end
	if e.type == "impulse" then
		local swallow = self.swallow
		self.swallow = false
		return swallow
	elseif e.type == "move" or e.type == "dash" or e.type == "swap" then
		for n, p in self.pending do
			if p.type == e.type and p.move == e.move and p.element == e.element and p.set == e.set then
				for _ = 1, n do table.remove(self.pending, 1) end
				self.swallow = e.type == "dash"
				return true
			end
		end
		table.clear(self.pending)
		if e.type == "move" then begin(self, e, now) elseif e.type == "swap" then swap(self, e, now) else self.busy, self.cur = now + K.DASH_TIME, nil end
	elseif e.type == "hit" then stop(self, if e.down then "knocked" else "stun")
	elseif e.type == "cine" then stop(self, "held")
	elseif e.type == "cineend" then stop(self, "knocked")
	elseif e.type == "chase" then
		stop(self, "dash")
		self.busy, self.dashed, self.swallow = now + K.DASH_TIME, now, false
		self.chain, self.chainUntil = 1, now + K.CHAIN_WINDOW + K.CHASE_TIME
	elseif e.type == "defend" then
		if e.kind ~= "deflect" then stop(self, "idle") end -- a counter or a shell is over once it has been struck
	elseif e.type == "guardbreak" then stop(self, "stun")
	elseif e.type == "down" or e.type == "ko" then stop(self, "down")
	elseif e.type == "escape" then stop(self, "idle"); self.busy = now + K.DASH_TIME
	elseif e.type == "rise" then self.state = "idle" end
	return false
end

function Guess.press(self: Guess, kind: string, value: any, now: number)
	if kind ~= "guard" and kind ~= "jump" then self.want = { kind = kind, value = value, t = now } end
end

local function moveEvent(self: Guess, m: Moves.Move, grounded: boolean): Play
	return { type = "move", id = self.id, move = m.id, name = m.name, element = m.element, startup = m.startup, active = m.active, recovery = m.recovery, air = not grounded }
end

-- Call every frame. Returns the event to play now, if a press can go ahead.
function Guess.step(self: Guess, now: number, grounded: boolean, x: number, z: number): Play?
	local w = self.want
	if not w then return nil end
	if now - w.t > K.BUFFER then self.want = nil; return nil end
	if now - self.seen > 0.4 or HELD[self.state] then return nil end
	local free = now >= self.busy
	-- Only a landed hit lets a skill or a swap cut the recovery short.
	local cancel = self.landed and self.cur ~= nil and now >= self.opensAt and not free
	local e: Play? = nil
	if w.kind == "swap" then
		local to = self.sets[w.value]
		if to and w.value ~= self.set and now - self.swapped > K.SWAP_CD and (free or cancel) and self.energy >= (if cancel then K.SWAP_CANCEL_COST else K.SWAP_COST) then
			e = { type = "swap", id = self.id, element = to.lead, set = w.value, cancel = cancel }
		end
	elseif w.kind == "strike" and free then
		local n = if now < self.chainUntil and self.chain < 4 then self.chain + 1 else 1
		e = moveEvent(self, Moves.resolve(Moves.Strikes[self.element][n], not grounded), grounded)
	elseif w.kind == "skill" then
		local id = self.sets[self.set].skills[w.value]
		local base = id and Moves.ById[id]
		if base and not self.cds[id] and self.energy >= base.energy and (free or (cancel and self.chain > 0)) then e = moveEvent(self, Moves.resolve(base, not grounded), grounded) end
	elseif w.kind == "ult" and free and grounded and self.ult >= K.ULT_MAX then
		local m = Moves.ById[self.sets[self.set].ult]
		if m then e = moveEvent(self, m, grounded) end
	elseif w.kind == "dash" and free and self.dash <= 0 and now - self.dashed > K.DASH_CD then
		e = { type = "dash", id = self.id, x = x, z = z, element = self.element }
	end
	if not e then return nil end
	self.want = nil
	e.at = now
	table.insert(self.pending, e)
	if e.type == "move" then
		begin(self, e, now)
		if self.cds[e.move] == nil and Moves.ById[e.move] then self.cds[e.move] = Moves.ById[e.move].cooldown end
	elseif e.type == "swap" then
		swap(self, e, now)
	else
		self.busy, self.cur, self.dashed = now + K.DASH_TIME, nil, now
	end
	return e
end

-- The server never answered: it disagreed. True once, so the caller can stop the swing.
function Guess.refused(self: Guess, now: number, patience: number): boolean
	local p = self.pending[1]
	if not p or now - p.at < patience then return false end
	table.clear(self.pending)
	self.busy, self.cur, self.chainUntil = 0, nil, 0
	return true
end
return Guess
