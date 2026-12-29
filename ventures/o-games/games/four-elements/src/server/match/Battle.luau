--!strict
-- One battle from the first countdown to the pay: rounds for two teams, 8-minute scoring rounds for
-- Brawl, and the still dummy. It owns a Session and decides who sits in it.
--   local b = Battle.new({ mode, arena, origin, source, seats, onOver })
--   b:open()  waits for the bodies, then starts     b:step(dt) each frame
--   b:join(player)  Brawl only: true when there was a free place
--   b:leave(player)  they quit or their connection dropped     b:close()
-- States: open -> fight <-> pause (between rounds) -> over.  Brawl: fight <-> podium, for ever.
local Shared = game:GetService("ReplicatedStorage").Shared
local Brain = require(Shared.rules.Brain)
local Fight = require(Shared.rules.Fight)
local Modes = require(Shared.content.Modes)
local Net = require(Shared.api.Net)
local Profile = require(Shared.economy.Profile)
local Types = require(Shared.api.Types)
local Server = script.Parent.Parent
local Config = require(Server.common.Config)
local Data = require(Server.common.Data)
local Bodies = require(Server.fight.Bodies)
local Session = require(Server.fight.Session)
local Bots = require(script.Parent.Bots)
local Score = require(script.Parent.Score)
local Standing = require(Server.common.Travel.Standing)
local Tally = require(script.Parent.Tally)

local Battle = {}
Battle.__index = Battle
Battle.PAUSE, Battle.PODIUM = 3.4, 10 -- seconds between rounds, and at the podium
Battle.AWAY = 30 -- seconds without touching the controls before a player is taken out

-- A seat is a place in the battle. Whoever plays it can change (a Trainee takes over); its team cannot.
export type Seat = {
	team: number, player: Player?, kit: Types.Kit, name: string, level: number?, party: number?,
	id: number?, friend: boolean?, standing: number?, late: Player?, joined: number?, model: Model?,
	paid: boolean?, fresh: any?, -- fresh: the entry made for this seat
	gone: number?, -- user id of the player who left it: still an opponent when the others are paid
}
export type Spec = {
	mode: any, arena: any, origin: Vector3, source: string, seats: { Seat }, setCount: number?, level: number?, -- level: of the Trainees that fill a Brawl
	least: number?, -- Brawl: Trainees join while there are fewer fighters than this
	lesson: ((any, any) -> ())?, -- called with the session and the first bot's brain before the start
	home: number?, -- seconds until the server sends everyone back, shown on the result
	onOver: ((any) -> ())?, -- the match is decided and paid (never for Brawl)
	onAway: ((Player) -> ())?, -- a player did nothing for 30 s
}

function Battle.new(spec: Spec)
	return setmetatable({
		spec = spec, mode = spec.mode, seats = spec.seats, state = "open", rng = Random.new(),
		wins = { 0, 0 }, damage = { 0, 0 }, round = 1, session = nil :: any, tally = Tally.new(), board = nil :: any,
		falls = {} :: { [number]: number }, waiting = {} :: { Player }, wait = 0, names = {} :: { [string]: boolean }, checked = 0, closed = false,
		dummy = spec.mode.id == "pc" and spec.seats[2] ~= nil and spec.seats[2].level == 0,
	}, Battle)
end
local STILL = { input = function() return { moveX = 0, moveZ = 0, faceX = 0, faceZ = 0 } end } -- the dummy

---------------------------------------------------------------- Seats and bodies
local function kitOf(p: Player): Types.Kit?
	local d = Data.get(p)
	return if d then Profile.kit(d) else nil
end
function Battle.seat(self: any, p: Player): Seat?
	for _, s in self.seats do if s.player == p then return s end end
	return nil
end
function Battle.humans(self: any): { Player }
	local out = {}
	for _, s in self.seats do if s.player then table.insert(out, s.player) end end
	return out
end
-- Everyone who takes part or waits to.
function Battle.has(self: any, p: Player): boolean return self:seat(p) ~= nil or table.find(self.waiting, p) ~= nil end

local function brainFor(self: any, level: number): any
	if level == 0 then return setmetatable({}, { __index = STILL }) end
	local rng = self.rng
	return Brain.new(math.clamp(level, 1, #Brain.Levels), function() return rng:NextNumber() end)
end
-- Makes the body for a seat. A player whose character does not load loses the seat, and s.fresh stays empty.
local function embody(self: any, s: Seat)
	local p = s.player
	if p then
		local good, model = pcall(Bodies.player, p)
		if s.player ~= p then return end -- left meanwhile
		if good and model then s.fresh = { player = p, model = model, name = s.name } else s.player, s.gone = nil, p.UserId end
		return
	end
	s.level = s.level or 2
	if s.name == "" or self.names[s.name] == nil then s.name = if s.name ~= "" then s.name else Bots.name(self.names, self.rng); self.names[s.name] = true end
	s.fresh = { brain = brainFor(self, s.level :: number), model = Bodies.bot(s.kit.sets[1].lead, s.name, self.rng), name = s.name, level = s.level }
end
-- All at once, because each one waits for Roblox. Nobody waits for the body of a player who has left.
local function embodyAll(self: any, seats: { Seat })
	local loading: { [Seat]: Player | boolean } = {}
	for _, s in seats do
		loading[s] = s.player or true
		task.spawn(function()
			local good, err = pcall(embody, self, s)
			if not good then warn("no body for", s.name, err) end
			loading[s] = nil
		end)
	end
	local function waiting(): boolean
		for s, who in loading do if who == true or s.player == who then return true end end
		return false
	end
	local from = os.clock()
	while waiting() and os.clock() - from < 20 do task.wait() end
end
-- Friends in the same party are paid a little more. Asking Roblox takes a moment, so it runs beside the fight.
local function friends(self: any)
	for _, s in self.seats do
		for _, o in self.seats do
			if s ~= o and s.player and o.player and s.party and s.party == o.party and not s.friend then
				local a, b = s.player, o.player
				task.spawn(function()
					local good, yes = pcall(function() return a:IsFriendsWithAsync(b.UserId) end)
					if good and yes then s.friend = true end
				end)
			end
		end
	end
end
local function standing(self: any, s: Seat): number
	if s.standing then return s.standing end
	local d = s.player and Data.get(s.player)
	s.standing = if d then Standing.of(d, self.mode.id) else (s.level or 1)
	return s.standing :: number
end

---------------------------------------------------------------- Opening
function Battle.open(self: any): boolean
	local spec, mode = self.spec, self.mode
	local brawl = mode.id == "brawl"
	if brawl then self:fill() end
	embodyAll(self, self.seats)
	-- A Trainee replaces whoever left meanwhile. Each one takes a moment, so look again until every seat is taken.
	local again = true
	while again and not self.closed do
		again = false
		for _, s in self.seats do
			local empty = if s.player then not s.player.Parent else s.fresh == nil or s.fresh.player ~= nil
			if empty then again = true; self:turnToBot(s); break end
		end
	end
	if self.closed then self:sweep(); return false end
	local info = { mode = mode.id, arena = spec.arena.id, round = 1, rounds = mode.rounds, wins = self.wins, dummy = self.dummy, source = spec.source }
	self.session = Session.new(spec.origin, function(_, winner) self:ended(winner) end, {
		grid = spec.arena.grid, ground = spec.arena.ground, wind = spec.arena.wind, open = brawl or self.dummy, ring = brawl,
		seconds = if self.dummy then nil else mode.seconds, info = info,
		onTime = function(s) if brawl then s:finish(0) else s:finish(Score.timeout(s.fight.fighters)) end end,
		onEvents = function(_, batch) self:watch(batch) end,
	})
	self.info = info
	if brawl then
		self.board = Score.board(Modes.Brawl)
	end
	for _, s in self.seats do
		-- Three bars only in a player's very first fight.
		local d = s.player and Data.get(s.player)
		if d and s.fresh and d.fights == 0 then s.fresh.info = { simple = true } end
		self:sit(s)
	end
	if spec.lesson then spec.lesson(self.session, self.session.entries[2].brain) end
	friends(self)
	for _, s in self.seats do standing(self, s) end
	self.state = "fight"
	self.session:start()
	if brawl then
		self:tell()
		task.spawn(function() self:admit(); self:fill() end) -- people came or went while the arena was loading
	end
	return true
end
-- Puts a seat's body into the running session.
function Battle.sit(self: any, s: Seat)
	local e = s.fresh
	if not e then return end
	s.fresh, s.model = nil, e.model
	local brawl = self.mode.id == "brawl"
	-- In Brawl everybody is a team of their own, numbered by the seat so it never repeats.
	if brawl then self.lastTeam = (self.lastTeam or 0) + 1; s.team = self.lastTeam end
	local f = self.session:add(e, s.team, s.kit, if brawl and self.state == "fight" then self:spot() else nil)
	s.id, s.joined = f.id, self.session.fight.time
	if self.board then self.board:join(f.id, s.name) end
end
-- A Trainee takes the seat over, mid-fight if need be, with the same health and skills.
function Battle.turnToBot(self: any, s: Seat)
	if s.player then s.gone = s.player.UserId end
	s.player, s.level, s.friend, s.standing = nil, s.level or 3, nil, nil
	s.name = Bots.name(self.names, self.rng)
	embody(self, s)
	if self.session and s.id and s.fresh then
		local e = s.fresh
		s.fresh, s.model = nil, e.model
		if self.closed or self.state == "over" then e.model:Destroy() else self.session:replace(s.id, e) end
	end
end
-- Brawl: bots keep the arena at `least` fighters until players arrive.
function Battle.fill(self: any)
	local all, bots = #self.seats, 0
	for _, s in self.seats do if not s.player then bots += 1 end end
	local people = all - bots
	for _ = 1, (self.spec.least or Modes.Brawl.bots) - all do
		if people == 0 then break end -- nobody to fight for
		local level = self.spec.level or 2
		local s: Seat = { team = 0, kit = Bots.kit(level, self.spec.setCount or 1, self.rng), name = "", level = level }
		table.insert(self.seats, s)
		if self.session then
			embody(self, s)
			if self.closed or self.state ~= "fight" then if s.fresh then s.fresh.model:Destroy(); s.fresh = nil end; table.remove(self.seats, table.find(self.seats, s)) else self:sit(s) end
		end
	end
end

---------------------------------------------------------------- Players come and go
-- The corner of the ring farthest from everyone alive.
function Battle.spot(self: any): Vector3
	local r = self.session:reach()
	local best, most = Vector3.new(r, 4, 0), -1
	for i = 0, 11 do
		local at = Vector3.new(math.cos(i * math.pi / 6) * r, 4, math.sin(i * math.pi / 6) * r)
		local near = math.huge
		for _, f in self.session.fight.fighters do
			if f.state ~= "dead" and not f.gone then near = math.min(near, (f.x - at.X) ^ 2 + (f.z - at.Z) ^ 2) end
		end
		near += self.rng:NextNumber() * 100
		if near > most then best, most = at, near end
	end
	return best
end
function Battle.join(self: any, p: Player): boolean
	if self.mode.id ~= "brawl" or self.closed or self:has(p) then return false end
	if #self:humans() + #self.waiting >= self.mode.teams then return false end
	local kit = kitOf(p)
	if not kit then return false end
	table.insert(self.waiting, p)
	if self.state == "fight" then task.spawn(self.admit, self) end
	return true
end
-- Seats the players who are waiting. A Trainee makes room when there are enough people without it.
function Battle.admit(self: any)
	while self.waiting[1] and self.state == "fight" do
		local p = self.waiting[1]
		local kit = kitOf(p)
		local s: Seat = { team = 0, player = p, kit = kit or Bots.kit(1, 1, self.rng), name = p.DisplayName }
		table.remove(self.waiting, 1)
		if not kit or not p.Parent then continue end
		if #self.seats >= (self.spec.least or Modes.Brawl.bots) then
			for i, o in self.seats do
				if not o.player then self:unseat(o); break end
			end
		end
		table.insert(self.seats, s)
		embody(self, s)
		if self.closed or not p.Parent or s.player ~= p then self:unseat(s); continue end
		if self.state ~= "fight" then table.remove(self.seats, table.find(self.seats, s)); table.insert(self.waiting, p); s.fresh = nil; return end
		self:sit(s)
		standing(self, s)
		self:tell()
	end
end
function Battle.unseat(self: any, s: Seat)
	local i = table.find(self.seats, s)
	if i then table.remove(self.seats, i) end
	if s.fresh and not s.fresh.player then s.fresh.model:Destroy() end
	s.fresh, s.player = nil, nil
	self.names[s.name] = nil
	if s.id then
		if self.board then self.board:leave(s.id) end
		self.falls[s.id] = nil
		if self.session then self.session:remove(s.id) end
	end
end

-- Quitting a Duel or a Teams match is a loss without pay. Brawl is open: leaving pays what was earned so far.
function Battle.leave(self: any, p: Player)
	local w = table.find(self.waiting, p)
	if w then table.remove(self.waiting, w) end
	local s = self:seat(p)
	if not s then return end
	if self.mode.id == "brawl" then
		-- What was earned in this round so far is paid; at the podium it has been paid already.
		local f = self.state == "fight" and s.id and self.session.fight.fighters[s.id]
		if f then
			self.tally:close(p, f, self.session.fight.time - (s.joined or 0))
			self:pay(s, 0, true)
			self.tally:drop(p)
		end
		self:unseat(s)
		if #self:humans() > 0 and self.state == "fight" then
			task.spawn(function() self:fill(); self:tell() end) -- again once the Trainee stands there
		end
		self:tell()
		return
	end
	if self.state == "over" or self.dummy then s.player = nil; if self.dummy then self:close() end; return end
	self:pay(s, 0, true)
	if #self:humans() <= 1 then s.player = nil; self:close(); return end
	if not self.session then
		s.player, s.gone = nil, p.UserId -- still loading: open() puts a Trainee here
	elseif self.mode.size == 1 then
		-- The other one wins at once.
		s.player, s.gone = nil, p.UserId
		self:decide(3 - s.team, "left")
	else
		task.spawn(self.turnToBot, self, s)
	end
end
-- A player who arrived after a Trainee took their place gets it back when the next round starts.
function Battle.back(self: any, s: Seat, p: Player): boolean
	if s.player or self.state == "over" or self.closed then return false end
	s.late = p
	return true
end

---------------------------------------------------------------- During the fight
function Battle.watch(self: any, batch: { any })
	local fight = self.session.fight
	for _, e in batch do
		if (e.type == "hit" or e.type == "beat") and e.from and e.from ~= e.id then
			self.tally:hit(self:key(e.from), fight.time)
			if self.board then self.board:hit(e.id, e.from, fight.time) end
		elseif e.type == "ko" and self.board then
			self.falls[e.id] = fight.time + Modes.Brawl.respawn
			local gains = self.board:ko(e.id, e.from, fight.time)
			self:tell({ fallen = e.id, by = e.from, gains = gains, back = Modes.Brawl.respawn })
		end
	end
end
-- What a seat's tally is kept under: the player, so a Trainee's work is never paid to them.
function Battle.key(self: any, id: number): any
	for _, s in self.seats do if s.id == id then return s.player or s end end
	return id
end
-- Sends the standings to everybody in a Brawl.
function Battle.tell(self: any, news: { [string]: any }?)
	if not self.board or not self.session then return end
	local m = news or {}
	m.rows = {}
	for i, r in self.board:ranking() do m.rows[i] = { id = r.id, name = r.name, points = r.points, kos = r.kos, streak = r.streak } end
	self.session:send(Net.Match, "score", m)
end

function Battle.step(self: any, dt: number)
	if self.closed or not self.session then return end
	self.session:step(dt)
	local fight = self.session.fight
	if self.state == "fight" then
		if self.dummy then
			-- Nobody is ever knocked out here: a combo takes half a bar at most, and bars refill between combos.
			for _, f in fight.fighters do if f.comboHits == 0 and f.state ~= "dead" then f.hp = Fight.K.HP end end
		end
		for id, at in self.falls do
			if fight.time >= at then
				self.falls[id] = nil
				local f = fight.fighters[id]
				if f and not f.gone and f.state == "dead" then self.session:respawn(id, self:spot(), Modes.Brawl.safe) end
			end
		end
		self.checked += dt
		if self.checked >= 1 then self.checked = 0; self:away() end
	elseif self.state == "pause" or self.state == "podium" then
		self.wait -= dt
		if self.wait <= 0 then
			self.state = "between" -- bodies may take a moment
			task.spawn(self.next, self)
		end
	end
end
-- A player who does nothing for 30 s is taken out. Someone knocked out for the round is only watching.
function Battle.away(self: any)
	if self.dummy or self.session.countdown > 0 then return end
	for _, s in self.seats do
		local f = s.id and self.session.fight.fighters[s.id]
		if s.player and f then
			-- Nor is a new player who takes their time over the lesson.
			if f.state == "dead" or self.session.lesson then self.session.entries[s.id].active = os.clock()
			elseif self.session:idle(s.id) > Battle.AWAY then
				local p = s.player
				self:leave(p)
				Net.Match:FireClient(p, "away")
				if self.spec.onAway then self.spec.onAway(p) end
				return
			end
		end
	end
end

---------------------------------------------------------------- Ends
local function closeRound(self: any)
	local fight = self.session.fight
	for _, s in self.seats do
		local f = s.id and fight.fighters[s.id]
		if f and not f.gone then
			self.tally:close(s.player or s, f, fight.time - (if self.board then s.joined or 0 else 0))
			if self.damage[s.team] and not self.board then self.damage[s.team] += f.stats.damage or 0 end
		end
	end
end
function Battle.ended(self: any, winner: number)
	if self.state ~= "fight" then return end
	closeRound(self)
	if self.board then return self:podium() end
	local timeUp = self.session.fight:result() == nil
	local over = Score.round(self.wins, winner, self.mode.rounds, self.damage)
	local final = over ~= nil
	self.session:send(Net.Match, "round", { n = self.round, winner = winner, wins = table.clone(self.wins), time = timeUp, final = final })
	if over then self:decide(over, if timeUp then "time" else "ko") else self.state, self.wait = "pause", Battle.PAUSE end
end
function Battle.decide(self: any, winner: number, why: string)
	if self.state == "over" then return end
	if why == "left" and self.state == "fight" then closeRound(self) end
	self.state = "over"
	self.session.over = true
	for _, s in self.seats do if s.player then self:pay(s, winner, false, why) end end
	if self.spec.onOver then self.spec.onOver(self) end
end
-- The next round, or the next Brawl. Late players take their seats back first.
function Battle.next(self: any)
	if self.closed then return end
	local fresh = {}
	for _, s in self.seats do
		local p = s.late
		if p and p.Parent and not s.player then
			local kit = kitOf(p)
			if kit then
				s.player, s.kit, s.name, s.standing = p, kit, p.DisplayName, nil
				table.insert(fresh, s)
			end
		end
		s.late = nil
	end
	if #fresh > 0 then
		embodyAll(self, fresh)
		for _, s in fresh do
			if s.fresh and s.id then self.session.ready = false; self.session:replace(s.id, s.fresh); self.session.entries[s.id].kit = s.kit; s.fresh, s.standing = nil, nil
			elseif not self.names[s.name] then self:turnToBot(s) end -- it did not load
		end
	end
	if self.closed or self.state == "over" then return end
	self.round += 1
	self.info.round, self.info.wins = self.round, self.wins
	table.clear(self.falls)
	if self.board then
		self.tally = Tally.new()
		self.board = Score.board(Modes.Brawl)
		self:unpedestal()
		Config.settle() -- a Brawl never empties, so changed fight numbers take effect here
	end
	self.state = "fight"
	self.session:again()
	-- Rounds number the fighters afresh.
	for id, e in self.session.entries do
		for _, s in self.seats do
			if s.model == e.model or (s.player and e.player == s.player) then
				s.id, s.joined, s.model = id, 0, e.model
				if self.board then self.board:join(id, s.name) end
			end
		end
	end
	if self.board then self:tell(); self:fill(); self:admit() end
end

---------------------------------------------------------------- Brawl's podium
local STEP = { { x = 0, y = 5 }, { x = -7, y = 3.4 }, { x = 7, y = 2 } }
function Battle.podium(self: any)
	self.state, self.wait = "podium", Battle.PODIUM
	local rows = self.board:ranking()
	local top, stands = {}, {}
	for i = 1, math.min(3, #rows) do
		local e = self.session.entries[rows[i].id]
		local at = STEP[i]
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Material = "Pedestal", true, Enum.Material.Limestone
		p.Color = ({ Color3.fromRGB(230, 184, 88), Color3.fromRGB(196, 200, 210), Color3.fromRGB(190, 134, 92) })[i]
		p.Size, p.Position = Vector3.new(6, at.y, 6), self.spec.origin + Vector3.new(at.x, at.y / 2, 0)
		p.Parent = workspace
		table.insert(stands, p)
		if e and e.model then
			local feet = self.spec.origin + Vector3.new(at.x, at.y + 3, 0)
			e.model:PivotTo(CFrame.lookAt(feet, feet + Vector3.new(0, 0, 1)))
			if e.root then e.root.AssemblyLinearVelocity = Vector3.zero end
		end
		top[i] = rows[i].id
	end
	self.stands = stands
	-- The rest stand clear of it, facing it.
	local n = 0
	for id, e in self.session.entries do
		if not e.gone and not table.find(top, id) then
			n += 1
			self.session:put(id, Vector3.new((n - 4.5) * 5, 4, -16))
		end
	end
	local short = {}
	for i, r in rows do short[i] = { id = r.id, name = r.name, points = r.points, kos = r.kos, assists = r.assists, deaths = r.deaths } end
	for _, s in self.seats do
		if s.player then self:pay(s, rows[1].id, false, "time", short, top) end
	end
end
function Battle.unpedestal(self: any)
	for _, p in self.stands or {} do p:Destroy() end
	self.stands = nil
end

---------------------------------------------------------------- Pay
function Battle.pay(self: any, s: Seat, winner: number, left: boolean, why: string?, rows: { any }?, top: { number }?)
	local p = s.player :: Player
	local line = self.tally:of(p)
	local place = 0
	if rows then for i, r in rows do if r.id == s.id then place = i end end end
	local won = if rows then place == 1 else winner == s.team
	local result: Types.Result = {
		mode = self.mode.id, source = self.spec.source, won = won, left = left, seconds = line.seconds, rivals = {}, friend = s.friend == true,
		kos = line.stats.kos or 0, hitMinutes = Tally.count(line.minutes), stats = line.stats, landed = line.landed, setsLanded = Tally.count(line.sets), used = {},
		partial = if rows and (s.joined or 0) > 5 then true else nil,
		draw = if not left and not rows and winner == 0 then true else nil, place = if rows and place > 0 then place else nil,
	}
	-- A minute begun just before leaving is not paid, or coming back again and again would pay the most.
	if left and self.board then result.hitMinutes = math.min(result.hitMinutes, line.seconds // 60) end
	for _, o in self.seats do
		if o.team ~= s.team then
			local id = if o.player then o.player.UserId else o.gone
			if id then table.insert(result.rivals, id) elseif self.mode.id == "pc" then result.botLevel = o.level end
		end
	end
	for _, set in s.kit.sets do
		for _, id in set.skills do table.insert(result.used, id) end
		if set.ult ~= "" then table.insert(result.used, set.ult) end
	end
	local paid = { essence = 0, lines = {}, quests = {}, fights = 0 } :: Types.Paid
	if not self.dummy then
		local mine, theirs, a, b = 0, 0, 0, 0
		for _, o in self.seats do
			if o.team == s.team then mine += standing(self, o); a += 1 else theirs += standing(self, o); b += 1 end
		end
		Data.change(p, function(d)
			Standing.ended(d, {
				mode = self.mode.id, source = self.spec.source, mine = mine / math.max(1, a), theirs = theirs / math.max(1, b), left = left, now = os.time(),
				score = if left then 0 elseif rows then (if #rows > 1 then (#rows - place) / (#rows - 1) else 1) elseif winner == 0 then 0.5 elseif won then 1 else 0,
			})
		end)
		paid = Data.finish(p, result)
	end
	if left then return end
	Net.Match:FireClient(p, "end", {
		won = won, draw = not rows and winner == 0, mode = self.mode.id, why = why, wins = table.clone(self.wins), team = s.team, place = place, rows = rows, top = top,
		paid = paid, stats = line.stats, seconds = line.seconds, wait = if rows then Battle.PODIUM else nil, home = self.spec.home,
	})
end

---------------------------------------------------------------- Closing
-- Bots and walls go; players' characters stay with them.
function Battle.sweep(self: any)
	for _, s in self.seats do if s.fresh and not s.fresh.player then s.fresh.model:Destroy() end end
	self:unpedestal()
	if not self.session then return end
	self.session.over = true
	self.session:clean()
	for _, e in self.session.entries do if not e.player and e.model and not e.gone then e.model:Destroy() end end
end
function Battle.close(self: any)
	if self.closed then return end
	self.closed, self.state = true, "over"
	self:sweep()
end
return Battle
