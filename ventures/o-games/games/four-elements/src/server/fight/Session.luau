--!strict
-- Hosts one fight between any number of fighters in any teams: copies character positions into the
-- rules, steps them, and sends the results out. Bots are ordinary characters driven by Brain.
-- Used by the Match and Story places. Owner: match (stream 4). Rounds, points and pay are not here.
--   local s = Session.new(origin, onEnd, options?)     onEnd(session, winningTeam)  0 = nobody
--   s:add({ player or brain, model, name }, team, kit, at?)   before or during the fight; returns the fighter
--   s:start()  s:step(dt) each frame  s:remove(id)  s:finish(team) ends it now
--   s:again()  a new round with the same fighters on clean ground
-- A fighter's id is its place in `entries` and is never used twice in one round.
-- An entry whose model has no Humanoid (a Guardian) or that has no model is moved by its owner through
-- the hook, by setting fighter.x, y and z.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Arena = require(Shared.rules.Arena)
local Fight = require(Shared.rules.Fight)
local Map = require(Shared.rules.Map)
local Net = require(Shared.api.Net)
local Types = require(Shared.api.Types)
local Push = require(Shared.body.Push)
local Snap = require(Shared.body.Snap)
local Guard = require(script.Parent.Parent.common.Guard)

local Session = {}
Session.__index = Session
local STEP = 1 / 60
local WALK = 22
local PAST = 0.15 -- how far back a player's hit may look, seconds
local LOST = 40 -- studs between a body and where the rules can follow it; beyond that it is put back
local SETTLE = 0.7 -- seconds a player's machine has to hear where its body was put

export type Entry = {
	player: Player?, brain: any?, model: Model?, name: string,
	team: number?, kit: Types.Kit?, gone: boolean?, level: number?,
	info: { [string]: any }?, -- extra fields for this player's "start" message
	active: number?, -- when the player last did something (os.clock)
	safeUntil: number?, -- fight time until which a respawned fighter cannot be hurt
	put: number?, -- fight time at which the server last placed this body
	grouped: boolean?, root: BasePart?, hum: Humanoid?, x: number?, z: number?, past: { { number } }?,
}
export type Hook = { before: ((any, any, { any }, number) -> ())?, after: ((any, any, { any }, number) -> ())?, result: ((any, any) -> number?)? }
export type Options = {
	grid: number?, ground: ((number, number) -> string)?, -- cells per side, and what each cell is made of
	wind: { x: number, z: number }?, -- bends projectiles, studs a second every second
	edge: number?, -- distance from the middle to the walls
	hook: Hook?, -- called around every fixed step; hook:result(fight) replaces the rules' own answer
	open: boolean?, -- never ends by itself
	ring: boolean?, -- Brawl: everyone starts on a ring, heals slowly, and gets the escape back when a third player joins in
	seconds: number?, -- length; onTime runs when it is used up
	onTime: ((any) -> ())?,
	onEvents: ((any, { any }) -> ())?, -- the fight events of one frame, before they are sent
	info: { [string]: any }?, -- extra fields for the client's "start" message
	countdown: number?,
}

function Session.new(origin: Vector3, onEnd: (any, number) -> (), options: Options?)
	local o: Options = options or {}
	local rng = Random.new()
	local grid = o.grid or Map.SIZE
	local self = setmetatable({
		origin = origin, onEnd = onEnd, options = o, grid = grid, rng = rng,
		arena = Arena.new(grid, grid, o.ground or Map.baseAt), fight = nil :: any,
		entries = {} :: { Entry }, inputs = {} :: { [number]: any }, walls = {} :: { [number]: BasePart },
		acc = 0, snap = 0, ground = 0, countdown = o.countdown or 3, ready = false, over = false, said = {} :: { any },
		taught = 0, lesson = nil :: any, practice = false, onLearned = nil :: any,
	}, Session)
	self:renew()
	return self
end
function Session.renew(self: any)
	local rng = self.rng
	self.fight = Fight.new(self.arena, function() return rng:NextNumber() end)
	self.fight.brawl = self.options.ring == true
	if self.options.edge then self.fight.edge = self.options.edge end
	self.fight.past = function(attacker: number, target: number) return self:past(attacker, target) end
end

---------------------------------------------------------------- Fighters
-- Brawl: how far from the middle fighters start and come back. Few of them stand closer, so they
-- find each other at once: 28 studs for two, 42 for four, 57 from seven on.
function Session.reach(self: any): number
	local n = 0
	for _, e in self.entries do if not e.gone then n += 1 end end
	return math.min(self.grid * 0.95, 14 + 7 * math.max(2, n))
end
-- Two teams face each other in rows; more teams than that stand in a ring.
local function place(self: any, id: number, team: number): Vector3
	if self.options.ring or team > 2 then
		local a = id * 2.39996 -- the golden angle spreads any number of fighters evenly
		local r = if self.options.ring then self:reach() else self.grid * 1.13
		return Vector3.new(math.cos(a) * r, 4, math.sin(a) * r)
	end
	local row = -1
	for i = 1, id do if self.entries[i].team == team and not self.entries[i].gone then row += 1 end end
	return Vector3.new(if team == 1 then -16 else 16, 4, if row == 0 then 0 else 8 * math.ceil(row / 2) * (if row % 2 == 1 then 1 else -1))
end
-- Puts a body somewhere, looking at the middle of the arena, and tells the rules.
function Session.put(self: any, id: number, at: Vector3)
	local e, f = self.entries[id], self.fight.fighters[id]
	local look = Vector3.new(0, at.Y, if self.options.ring or (e.team or 1) > 2 then 0 else at.Z)
	f.x, f.z = at.X, at.Z
	f.fx, f.fz = if at.X > 0 then -1 else 1, 0
	e.x, e.z, e.past = at.X, at.Z, nil
	if e.player then
		e.put = self.fight.time
		Guard.placed(e.player, at.X, at.Z)
	end
	if e.model and e.hum then
		e.model:PivotTo(CFrame.lookAt(self.origin + at, self.origin + look))
		if e.root then e.root.AssemblyLinearVelocity = Vector3.zero end
	end
end

function Session.add(self: any, entry: Entry, team: number, kit: Types.Kit, at: Vector3?): any
	local f = self.fight:add(team, kit)
	local id = f.id
	entry.team, entry.kit, entry.gone, entry.active = team, kit, false, os.clock()
	if entry.model then
		entry.hum = entry.model:FindFirstChildOfClass("Humanoid")
		entry.root = entry.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		entry.model:SetAttribute("FighterId", id)
	end
	self.entries[id] = entry
	self.inputs[id] = { moveX = 0, moveZ = 0, faceX = 0, faceZ = 1 }
	self:put(id, at or place(self, id, team))
	if self.ready then
		self:body(id)
		self:crowd()
		for i, e in self.entries do
			if not e.player or e.gone then continue end
			if i == id then self:greet(id) else Net.Match:FireClient(e.player, "seat", self:card(id)) end
		end
	end
	return f
end
-- Takes a fighter out for good. The body of a bot goes with it.
function Session.remove(self: any, id: number)
	local e, f = self.entries[id], self.fight.fighters[id]
	if not e or e.gone then return end
	e.gone, f.gone = true, true
	f.hp, f.state, f.move = 0, "dead", nil
	self.inputs[id] = nil
	if e.model then
		Push.detach(e.model)
		if not e.player then e.model:Destroy() end
	end
	self:crowd()
	self:send(Net.Match, "gone", { id = id })
end
-- Someone else plays on in the same seat, with the same health and the same skills.
function Session.replace(self: any, id: number, entry: Entry)
	local old = self.entries[id]
	local f = self.fight.fighters[id]
	entry.team, entry.kit, entry.gone, entry.active = old.team, old.kit, false, os.clock()
	if entry.model then
		entry.hum = entry.model:FindFirstChildOfClass("Humanoid")
		entry.root = entry.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		entry.model:SetAttribute("FighterId", id)
	end
	if old.model then
		Push.detach(old.model)
		if not old.player then old.model:Destroy() end
	end
	self.entries[id] = entry
	self.inputs[id] = { moveX = 0, moveZ = 0, faceX = f.fx, faceZ = f.fz }
	self:put(id, Vector3.new(f.x, 4, f.z))
	if not self.ready then return end
	self:body(id)
	self:crowd()
	self:send(Net.Match, "seat", self:card(id))
end
-- Stands a fallen fighter up again somewhere else, safe for `safe` seconds.
function Session.respawn(self: any, id: number, at: Vector3, safe: number)
	self.fight:respawn(id, at.X, at.Z)
	self.fight.fighters[id].invuln = safe
	self.entries[id].safeUntil = self.fight.time + safe
	self:put(id, at)
end

-- The entry a player fights in, and its fighter id.
function Session.entryOf(self: any, player: Player): (Entry?, number)
	for i, e in self.entries do if e.player == player and not e.gone then return e, i end end
	return nil, 0
end
function Session.players(self: any): { Player }
	local out = {}
	for _, e in self.entries do if e.player and not e.gone and e.player.Parent then table.insert(out, e.player) end end
	return out
end
function Session.send(self: any, remote: any, ...)
	for _, p in self:players() do remote:FireClient(p, ...) end
end
-- The living enemy nearest to a fighter; when none is left, the nearest fallen one.
function Session.foe(self: any, id: number): number?
	local me = self.fight.fighters[id]
	local best, near = nil, math.huge
	for _, o in self.fight.fighters do
		if o.team ~= me.team and not o.gone then
			local d = (o.x - me.x) ^ 2 + (o.z - me.z) ^ 2 + (if o.state == "dead" then 1e6 else 0)
			if d < near then best, near = o.id, d end
		end
	end
	return best
end

---------------------------------------------------------------- Start and rounds
-- What the other clients need to know about one fighter.
function Session.card(self: any, id: number): { [string]: any }
	local e, f = self.entries[id], self.fight.fighters[id]
	return { id = id, team = e.team, name = e.name, model = e.model, bot = e.player == nil, level = e.level, kit = e.kit, elements = { f.element }, maxHp = f.maxHp, userId = if e.player then e.player.UserId else nil }
end
function Session.greet(self: any, id: number)
	local list = {}
	for i, e in self.entries do if not e.gone then list[tostring(i)] = self:card(i) end end -- string keys: a remote cuts a list at its first gap
	local info = { you = id, fighters = list, origin = self.origin, countdown = math.max(0, math.ceil(self.countdown)), wind = self.options.wind, grid = self.grid, seconds = self.options.seconds }
	for _, more in { self.options.info or {}, self.entries[id].info or {} } do for k, v in more do info[k] = v end end
	Net.Match:FireClient(self.entries[id].player, "start", info)
	local b = self:cells(function(c) return c.fire > 0 or c.steam > 0 or c.dust > 0 or c.mud > 0 or c.wall > 0 or (c.wet > 0 and c.base ~= "Pool") or c.fuel < 1 and (c.base == "Grass" or c.base == "Wood") end)
	if b then Net.Ground:FireClient(self.entries[id].player, b) end
end
function Session.body(self: any, id: number)
	local e = self.entries[id]
	if not e.model or not e.hum then return end
	if not e.grouped then e.grouped = true; Push.group(e.model) end
	if not e.player then Push.attach(e.model, nil) end
end
-- Bots keep their distance from everybody; players' own machines do the same for them.
function Session.crowd(self: any)
	local models = {}
	for _, e in self.entries do if e.model and e.hum and not e.gone then table.insert(models, e.model) end end
	for _, e in self.entries do if e.model and e.hum and not e.player and not e.gone then Push.crowd(e.model, models) end end
end
function Session.start(self: any)
	self.ready, self.said = true, {}
	for i, e in self.entries do if not e.gone then self:body(i) end end
	self:crowd()
	-- Only now it is known how many stand in the ring.
	if self.options.ring then for i, e in self.entries do if not e.gone then self:put(i, place(self, i, e.team)) end end end
	for i, e in self.entries do
		if e.player and not e.gone then e.active = os.clock(); self:greet(i) end
	end
end
-- The same fighters, a clean arena, full bars.
function Session.again(self: any)
	local stay = {}
	for _, e in self.entries do
		if e.gone then continue end
		if e.model and not e.player then Push.detach(e.model) end
		table.insert(stay, e)
	end
	for i in self.walls do self:wallAt(i, false) end
	local arena = self.arena
	self.arena = Arena.new(self.grid, self.grid, self.options.ground or Map.baseAt)
	-- Every cell that had changed is told again, so the floor on each screen becomes clean too.
	for i, c in arena.cells do
		local d = self.arena.cells[i]
		if c.fire ~= d.fire or c.wet ~= d.wet or c.mud ~= d.mud or c.steam ~= d.steam or c.dust ~= d.dust or c.fuel ~= d.fuel or c.wall ~= d.wall then self.arena.dirty[i] = true end
	end
	self.entries, self.inputs = {}, {}
	self.acc, self.snap, self.ground = 0, 0, 1
	self.countdown, self.ready, self.over, self.taught = self.options.countdown or 3, false, false, 0
	self:renew()
	for _, e in stay do
		e.safeUntil = nil
		self:add(e, e.team, e.kit)
	end
	self:start()
end

---------------------------------------------------------------- What players send
function Session.press(self: any, player: Player, kind: any, value: any)
	local e, i = self:entryOf(player)
	if not e then return end
	e.active = os.clock()
	local q = self.inputs[i]
	if kind == "strike" or kind == "dash" or kind == "ult" then q[kind] = true
	elseif kind == "guard" then q.guard = value == true
	elseif kind == "skill" and (value == 1 or value == 2 or value == 3) then q.skill = value
	elseif kind == "skip" and self.lesson then self:teach(self.lesson:skip(self.fight))
	elseif kind == "swap" and (value == 1 or value == 2) then q.swap = value end
end
function Session.steer(self: any, player: Player, mx: number, mz: number, fx: number, fz: number)
	local e, i = self:entryOf(player)
	if not e then return end
	local q = self.inputs[i]
	if mx ~= 0 or mz ~= 0 then e.active = os.clock() end
	q.moveX, q.moveZ, q.faceX, q.faceZ = mx, mz, fx, fz
end
-- Seconds since a player last touched the controls.
function Session.idle(self: any, id: number): number
	local e = self.entries[id]
	return if e and e.player and not e.gone then os.clock() - (e.active or os.clock()) else 0
end
-- One lesson at a time, always for the first fighter.
function Session.teach(self: any, said: any)
	if not said then return end
	Net.Match:FireClient(self.entries[1].player, "lesson", said)
	if said.step == "end" then
		if self.onLearned then self.onLearned(self.lesson.kind) end
		self.lesson = nil
	end
end

---------------------------------------------------------------- Bodies and rules
-- Raised walls need a real body on the server, or bots would walk through them.
function Session.wallAt(self: any, i: number, up: boolean)
	local part = self.walls[i]
	if up and not part then
		local x, z = self.arena:centre(i)
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.CastShadow = "WallBody", true, 1, false
		p.Size, p.Position = Vector3.new(4.3, 10, 4.3), self.origin + Vector3.new(x, 5, z)
		p.Parent = workspace
		self.walls[i] = p
	elseif part and not up then
		part:Destroy()
		self.walls[i] = nil
	end
end
function Session.clean(self: any)
	for i in self.walls do self:wallAt(i, false) end
end

-- Copies where the bodies are into the rules. A player's body is moved by their own machine, so the
-- rules follow it no faster than it can really move (Guard), and one that is far off is put back.
function Session.pull(self: any, dt: number)
	local fight = self.fight
	local now = fight.time
	local far = fight.edge + 12
	for i, e in self.entries do
		local root, hum = e.root, e.hum
		local f = fight.fighters[i]
		if e.gone or not root or not hum or not root.Parent then continue end
		local p = root.Position - self.origin
		local x, z = p.X, p.Z
		f.y = math.max(0, p.Y - 3)
		f.grounded = hum.FloorMaterial ~= Enum.Material.Air or p.Y < 3.4
		local lost = false
		if e.player then
			-- Just put somewhere: until their machine has heard of it, the old place still arrives.
			local late = now - (e.put or -1) < SETTLE and (x - e.x) ^ 2 + (z - e.z) ^ 2 > 144
			if late then x, z = e.x, e.z
			else
				x, z = Guard.moved(e.player, x, z, f.grounded, WALK * fight:speed(f), dt)
				lost = Guard.gap(e.player) > LOST
			end
		end
		if lost or math.max(math.abs(p.X), math.abs(p.Z)) > far or p.Y < -12 then
			local k = fight.edge - 4
			self:put(i, Vector3.new(math.clamp(x, -k, k), 4, math.clamp(z, -k, k)))
			continue
		end
		e.x, e.z = x, z
		f.x, f.z = x, z
		local past = e.past or {}
		e.past = past
		table.insert(past, { now, f.x, f.y, f.z })
		while past[1][1] < now - PAST - 0.05 do table.remove(past, 1) end
	end
end
-- Where a target stood when a player pressed the button: their screen is behind by their connection.
function Session.past(self: any, attacker: number, target: number): (number?, number?, number?)
	local a, o = self.entries[attacker], self.entries[target]
	if not a or not a.player or not o or not o.past or not o.past[1] then return nil end
	local want = self.fight.time - math.min(PAST, a.player:GetNetworkPing())
	for n = #o.past, 1, -1 do
		local h = o.past[n]
		if h[1] <= want then return h[2], h[3], h[4] end
	end
	return o.past[1][2], o.past[1][3], o.past[1][4]
end

-- Six bytes per cell: index (2), fire and fuel, wet and mud, steam and dust, wall.
local function q4(v: number): number return math.clamp(math.floor(v * 15 + 0.5), 0, 15) end
function Session.cells(self: any, which: (any) -> boolean, list: { [number]: boolean }?): buffer?
	local pick = {}
	if list then for i in list do table.insert(pick, i) end
	else for i, c in self.arena.cells do if which(c) then table.insert(pick, i) end end end
	if #pick == 0 then return nil end
	local b = buffer.create(#pick * 6)
	for n, i in pick do
		local c, at = self.arena.cells[i], (n - 1) * 6
		buffer.writeu16(b, at, i)
		buffer.writeu8(b, at + 2, q4(c.fire) * 16 + q4(math.min(1, c.fuel)))
		buffer.writeu8(b, at + 3, q4(c.wet) * 16 + q4(c.mud))
		buffer.writeu8(b, at + 4, q4(c.steam) * 16 + q4(c.dust))
		buffer.writeu8(b, at + 5, math.clamp(math.ceil(c.wall), 0, 255))
	end
	return b
end

function Session.walk(self: any, i: number, e: Entry)
	local f, hum, root = self.fight.fighters[i], e.hum, e.root
	if not hum or not root or not root.Parent then return end
	hum.WalkSpeed = WALK * self.fight:speed(f)
	if e.player then return end
	local model = e.model :: Model
	Push.gravity(model, self.fight:gravity(f))
	local foe = e.brain and e.brain.foe and self.entries[e.brain.foe]
	Push.aim(model, if foe then foe.model else nil)
	local q = self.inputs[i]
	if not Push.active(model) then hum:Move(Vector3.new(q.moveX, 0, q.moveZ)) end
	if f.state == "idle" or f.state == "guard" or f.state == "startup" then
		root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + Vector3.new(f.fx, 0, f.fz)), 0.35)
	end
end

function Session.finish(self: any, winner: number)
	if self.over then return end
	self.over = true
	for _, e in self.entries do if e.hum and not e.gone then e.hum.WalkSpeed = 0; if not e.player then e.hum:Move(Vector3.zero) end end end
	self.onEnd(self, winner)
end

function Session.step(self: any, dt: number)
	if self.over or not self.ready then return end -- the clock waits for every fighter to load
	if self.countdown > 0 then
		self.countdown -= dt
		for _, e in self.entries do if e.hum and not e.gone then e.hum.WalkSpeed = 0 end end
		return
	end
	local fight, hook, options = self.fight, self.options.hook, self.options
	self.acc = math.min(self.acc + dt, 0.1)
	self:pull(dt)
	local batch: { any } = self.said
	self.said = {}
	local winner: number? = nil
	while self.acc >= STEP and not winner do
		self.acc -= STEP
		for i, e in self.entries do
			if e.brain and not e.gone and fight.fighters[i].state ~= "dead" then self.inputs[i] = e.brain:input(fight, fight.fighters[i], nil, STEP) end
		end
		if hook and hook.before then hook:before(fight, self.inputs, STEP) end
		local ev = fight:step(STEP, self.inputs)
		if hook and hook.after then hook:after(fight, ev, STEP) end
		if self.lesson then
			self.taught += STEP -- the round's clock stands still during a lesson
			self:teach(self.lesson:step(fight, ev, self.inputs[1], STEP))
		end
		for _, q in self.inputs do q.strike, q.dash, q.ult, q.skill, q.swap = nil, nil, nil, nil, nil end
		if options.wind then
			for _, s in fight.shots do
				local speed = s.move.shape.speed or 80
				local x, z = s.dx + options.wind.x * STEP / speed, s.dz + options.wind.z * STEP / speed
				local l = math.sqrt(x * x + z * z)
				s.dx, s.dz = x / l, z / l
			end
		end
		if hook and hook.result then winner = hook:result(fight) elseif not options.open then winner = fight:result() end
		for _, e in ev do
			local entry = self.entries[e.id]
			if e.type == "impulse" and entry and entry.player then Guard.push(entry.player, e.x, e.y, e.z)
			elseif e.type == "impulse" and entry and entry.model and entry.hum then
				local by = e.from and self.entries[e.from]
				Push.hit(entry.model, e.x, e.y, e.z, by and (by.model or entry.model), e.pull)
			end
			if e.type == "ko" and winner then e.last = true end
			table.insert(batch, e)
		end
	end
	for i, e in self.entries do if not e.gone then self:walk(i, e) end end
	if #batch > 0 then
		if options.onEvents then options.onEvents(self, batch) end
		-- Only the owner of a body needs its velocities.
		for i, e in self.entries do
			if not e.player or e.gone then continue end
			local mine = {}
			for _, x in batch do if x.type ~= "impulse" or x.id == i then table.insert(mine, x) end end
			if #mine > 0 then Net.Events:FireClient(e.player, mine, fight.time) end
		end
	end
	self.snap += dt
	if self.snap >= 1 / 20 then
		self.snap = 0
		local safe = {}
		for i, e in self.entries do if e.safeUntil and e.safeUntil > fight.time then safe[i] = true end end
		local extra = { clock = if options.seconds then math.max(0, options.seconds + self.taught - fight.time) else nil, safe = safe, gravity = function(f) return fight:gravity(f) end }
		for i, e in self.entries do if e.player and not e.gone then Net.Snapshot:FireClient(e.player, Snap.pack(fight, i, extra)) end end
	end
	self.ground += dt
	if self.ground >= 0.1 and next(self.arena.dirty) then
		self.ground = 0
		for i in self.arena.dirty do self:wallAt(i, self.arena.cells[i].wall > 0) end
		local b = self:cells(function() return true end, self.arena.dirty)
		table.clear(self.arena.dirty)
		if b then self:send(Net.Ground, b) end
	end
	if winner then self:finish(winner)
	elseif options.seconds and fight.time >= options.seconds + self.taught and options.onTime then options.onTime(self) end
end
return Session
