--!strict
-- One running story fight: a Session with any number of enemies that have no Roblox character. Chapters
-- (Runner) and Guardian Fights both stand on this. Owner: story framework (stream 9).
--   local room = Room.new({ origin, players = { { player, model, kit, name } }, ground?, edge?, info?, hook, stage?, delay? })
--   room.hook.start(room)                       optional: once, when the players' fighters exist
--   room.hook.before(room, inputs, dt)          optional: ahead of each fight step
--   room.hook.after(room, events, dt)           after it, with that step's events; add to the list if you like
--   room:spawn({ what, name, team, kit, at, brain?, body?, look?, solid? }) -> fighter     name: a Strings key
--   room:remove(id)   room:place(id, x, y, z)   room:say(kind, info)   Net.Story to everyone; room:tell(id, kind, info) to one
--   room:step(dt) each frame   room:leave(player)   room:stop()
-- Nothing here ends a fight; whoever made the room calls stop(). An enemy moves by shared/story/Walk, or is
-- `solid` (a boss: its pattern sets x, y and z). Screens find each one in workspace.StoryBodies by its id.
-- stage: floor, drift, lift, speed and course as in shared/story/Stage; nil = a flat arena.
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Fight = require(Shared.rules.Fight)
local Course = require(Shared.story.Course)
local Walk = require(Shared.story.Walk)
local Guard = require(script.Parent.Parent.common.Guard)
local Session = require(script.Parent.Parent.fight.Session)
local Room = {}
Room.__index = Room
Room.LIFT = 0.4 -- seconds between two allowances for being carried

export type Member = { player: Player, model: Model, kit: any, name: string }
export type Room = any

local folder: Folder? = nil
local function bodies(): Folder
	if not folder or not folder.Parent then
		local f = Instance.new("Folder")
		f.Name, f.Parent = "StoryBodies", workspace
		folder = f
	end
	return folder :: Folder
end

function Room.new(o: any): Room
	local self: any = setmetatable({
		origin = o.origin, hook = o.hook, stage = o.stage, half = o.half, delay = o.delay or 2.5,
		players = {} :: { any }, members = {} :: { [number]: Member }, vel = {} :: { [number]: Walk.Body }, parts = {} :: { [number]: BasePart }, looks = {} :: { [number]: any },
		fresh = {} :: { number }, said = {} :: { any }, carried = 0, carries = false, over = false, blind = false,
	}, Room)
	local info = o.info or {}
	info.countdown = 0 -- the screens show the title instead of numbers
	self.session = Session.new(o.origin, function() end, {
		grid = o.grid, ground = o.ground or function() return "Stone" end, edge = o.edge, open = true, countdown = self.delay, info = info,
		hook = {
			before = function(_, _, inputs, dt) self:before(inputs, dt) end,
			after = function(_, _, events, dt) self:after(events, dt) end,
			result = function() return nil end,
		},
	})
	self.fight = self.session.fight
	self.rng = self.fight.rng
	-- What the screens need to draw a fighter that has no character.
	local card = Session.card
	self.session.card = function(session: any, id: number)
		local c = card(session, id)
		if self.looks[id] then c.bot = nil end -- somebody from the story, not a Trainee
		for k, v in self.looks[id] or {} do c[k] = v end
		return c
	end
	-- The session puts a lost body back at arena height, looking at the middle. On ledges it goes back to the
	-- ground where the rules see it; and straight ahead of the middle there is no way to look.
	local put = Session.put
	self.session.put = function(session: any, id: number, at: Vector3)
		local x, y = if math.abs(at.X) < 0.01 then 0.01 else at.X, at.Y
		if not self.placing and self.stage then
			local feet = self.fight.fighters[id].y
			y = (self.stage:floor(x, at.Z, feet + 2) or feet) + 3
		end
		put(session, id, Vector3.new(x, y, at.Z))
	end
	self.fight.speed = function(fight: any, f: any): number
		local k = Fight.speed(fight, f)
		return if self.stage and self.stage.speed then k * self.stage:speed(f) else k
	end
	for _, m in o.players do
		local f = self.session:add({ player = m.player, model = m.model, name = m.name }, 1, m.kit, Vector3.new(0, 3, 0))
		self.members[f.id] = m
		table.insert(self.players, f)
	end
	return self
end
-- Everyone is in place: the hook's start, then the fight opens on every screen.
function Room.start(self: Room)
	if self.hook.start then self.hook.start(self) end
	self.session:start()
	table.clear(self.fresh) -- they were part of the opening message
	self:flush()
end

---------------------------------------------------------------- Fighters
local function nearest(self: Room, f: any): any
	local best, d0 = nil, math.huge
	for _, o in self.fight.fighters do
		if o.team ~= f.team and o.state ~= "dead" then
			local d = (o.x - f.x) ^ 2 + (o.z - f.z) ^ 2
			if d < d0 then best, d0 = o, d end
		end
	end
	return best
end
function Room.spawn(self: Room, s: any): any
	local session = self.session
	-- The card must carry the health its owner sets after this call, so it is sent after the step.
	local ready = session.ready
	session.ready = false
	local at = s.at
	local y = at.y or (if self.stage then self.stage:floor(at.x, at.z, 1e3) else 0) or 0
	local entry: any = { name = s.name, brain = nil }
	local f = session:add(entry, s.team, s.kit, Vector3.new(at.x, y + 3, at.z))
	session.ready = ready
	f.y, f.grounded, f.solid = y, true, s.solid == true or nil
	local toward = nearest(self, f)
	if toward then
		local dx, dz = toward.x - f.x, toward.z - f.z
		local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
		f.fx, f.fz = dx / d, dz / d
	end
	local function mind(b: any)
		entry.brain = { input = function(_: any, fight: any, me: any, _: any, dt: number): any return b:input(fight, me, nearest(self, me), dt) end }
	end
	if s.brain then mind(s.brain) end
	f.brainOf = mind
	self.vel[f.id] = Walk.new()
	self.looks[f.id] = { what = s.what, kind = s.kind, body = s.body, look = s.look, element = s.element }
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency = tostring(f.id), Vector3.new(2, 2, 1), 1
	p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
	self.parts[f.id] = p
	self:show(f)
	p.Parent = bodies()
	if ready then table.insert(self.fresh, f.id) end
	return f
end
function Room.remove(self: Room, id: number)
	local at = table.find(self.fresh, id)
	if at then table.remove(self.fresh, at) end
	self.session:remove(id)
	if self.parts[id] then self.parts[id]:Destroy() end
	self.parts[id], self.vel[id], self.looks[id] = nil, nil, nil
end
-- Feet at x, y, z, looking at (fx, fz) or along the way it stood.
function Room.place(self: Room, id: number, x: number, y: number, z: number, fx: number?, fz: number?)
	local f = self.fight.fighters[id]
	if self.members[id] then
		local ox, oz = fx or -x, fz or -z
		local d = math.sqrt(ox * ox + oz * oz)
		if d < 1 and not fx then ox, oz, d = 0, -1, 1 end
		self.placing = true
		self.session:put(id, Vector3.new(x, y + 3, z))
		self.placing = false
		f.fx, f.fz = ox / d, oz / d
		local at = self.origin + Vector3.new(x, y + 3, z)
		self.members[id].model:PivotTo(CFrame.lookAt(at, at + Vector3.new(ox, 0, oz)))
	else
		self.vel[id] = Walk.new()
	end
	f.x, f.y, f.z, f.grounded = x, y, z, true
	if self.parts[id] then self:show(f) end
end
function Room.show(self: Room, f: any)
	local at = self.origin + Vector3.new(f.x, f.y + 3, f.z)
	local cf = CFrame.lookAt(at, at + Vector3.new(f.fx, 0, if f.fx == 0 and f.fz == 0 then 1 else f.fz))
	local p = self.parts[f.id]
	if p.CFrame ~= cf then p.CFrame = cf end
end

---------------------------------------------------------------- Messages: kept until the cards they talk about are out
function Room.say(self: Room, kind: string, info: any) table.insert(self.said, { kind = kind, info = info }) end
function Room.tell(self: Room, id: number, kind: string, info: any)
	local m = self.members[id]
	if m and m.player.Parent then Net.Story:FireClient(m.player, kind, info) end
end
function Room.flush(self: Room)
	for _, id in self.fresh do self.session:send(Net.Match, "seat", self.session:card(id)) end
	table.clear(self.fresh)
	if not self.session.ready then return end
	for _, m in self.said do self.session:send(Net.Story, m.kind, m.info) end
	table.clear(self.said)
end

---------------------------------------------------------------- Each step
function Room.before(self: Room, inputs: any, dt: number)
	local stage = self.stage
	if stage and stage.course then
		-- Whether a player stands is judged from the chapter's own ledges: a server does not see it on
		-- a character that another machine moves.
		for _, f in self.players do
			if f.gone or f.state == "dead" then continue end
			local y, i = stage.course:floor(f.x, f.z, stage.t, f.y + 1)
			local room = if i and stage.course.solids[i].move then 2 else 0.8
			f.grounded = y ~= nil and f.y - y < room
		end
	end
	if self.hook.before then self.hook.before(self, inputs, dt) end
end
function Room.after(self: Room, events: { any }, dt: number)
	if self.over then return end
	self.hook.after(self, events, dt)
	for _, e in events do
		if e.type == "impulse" and self.vel[e.id] then Walk.push(self.vel[e.id], e.x, e.y, e.z) end
	end
	local inputs = self.session.inputs
	for id, v in self.vel do
		local f = self.fight.fighters[id]
		if not f.solid and f.state ~= "dead" then Walk.step(self, f, v, inputs[id], dt, true) end
	end
end
function Room.step(self: Room, dt: number)
	if self.over then return end
	-- Wind, updrafts and moving ledges carry a player's body, which the movement check must allow.
	self.carried -= dt
	if self.carries and self.carried <= 0 then
		self.carried = Room.LIFT
		for id, m in self.members do if not self.fight.fighters[id].gone then Guard.push(m.player, 40, 5, 0) end end
	end
	self.session:step(dt)
	self:flush()
	local now = self.fight.time
	for id in self.parts do
		local f, e = self.fight.fighters[id], self.session.entries[id]
		self:show(f)
		-- Where it was, so a hit is judged by what its player saw.
		local past = e.past or {}
		e.past = past
		table.insert(past, { now, f.x, f.y, f.z })
		while past[1][1] < now - 0.25 do table.remove(past, 1) end
	end
end
-- What a player's character says about its way along a ride: distance, sideways, height above the track.
function Room.along(self: Room, id: number, route: { Course.Point }): (number, number, number)
	local root = self.members[id].model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return 0, 0, 0 end
	local p = root.Position - self.origin
	local s = Course.along(route, p.X, p.Y - 3, p.Z)
	local at, dx, dz = Course.point(route, s)
	return s, (p.X - at.x) * -dz + (p.Z - at.z) * dx, p.Y - 3 - at.y
end
function Room.idOf(self: Room, p: Player): number?
	for id, m in self.members do if m.player == p then return id end end
	return nil
end
function Room.leave(self: Room, p: Player)
	local id = self:idOf(p)
	if id then self.session:remove(id) end
end
function Room.here(self: Room): number
	local n = 0
	for _, f in self.players do if not f.gone then n += 1 end end
	return n
end
function Room.stop(self: Room)
	if self.over then return end
	self.over = true
	for id in table.clone(self.parts) do self:remove(id) end
	self:flush()
	self.session.over = true
	self.session:clean()
end
return Room
