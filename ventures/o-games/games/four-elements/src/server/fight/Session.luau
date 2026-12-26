--!strict
-- Hosts one fight between any number of fighters in any teams: copies character positions into the
-- rules, steps them, and sends the results out. Bots are ordinary characters driven by Brain.
-- Used by the Match and Story places. Owner: match (stream 4).
--   local s = Session.new(origin, onEnd)       onEnd(session, winningTeam)  0 = nobody
--   s:add({ player or brain, model, name }, team, kit)   then s:start(), then s:step(dt) each frame
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Arena = require(Shared.rules.Arena)
local Brain = require(Shared.rules.Brain)
local Fight = require(Shared.rules.Fight)
local Map = require(Shared.rules.Map)
local Net = require(Shared.api.Net)
local Types = require(Shared.api.Types)
local Push = require(Shared.body.Push)
local OldKit = require(script.Parent.OldKit)

local Session = {}
Session.__index = Session
local STEP = 1 / 60

export type Entry = { player: Player?, brain: any?, model: Model, name: string, team: number?, kit: Types.Kit?, left: boolean? }

function Session.new(origin: Vector3, onEnd: (any, number) -> ())
	local rng = Random.new()
	local arena = Arena.new(Map.SIZE, Map.SIZE, Map.baseAt)
	return setmetatable({
		origin = origin, arena = arena, fight = Fight.new(arena, function() return rng:NextNumber() end),
		entries = {} :: { Entry }, inputs = {} :: { [number]: any }, walls = {} :: { [number]: BasePart }, acc = 0, snap = 0, ground = 0, countdown = 3, ready = false, over = false, onEnd = onEnd, rng = rng, lesson = nil :: any, practice = false, onLearned = nil :: any,
	}, Session)
end

function Session.add(self: any, entry: Entry, team: number, kit: Types.Kit)
	local f = self.fight:add(team, OldKit.from(kit))
	entry.team, entry.kit = team, kit
	table.insert(self.entries, entry)
	self.inputs[f.id] = { moveX = 0, moveZ = 0, faceX = 0, faceZ = 1 }
	-- Two teams face each other in rows; more teams than that stand in a ring.
	local at
	if team <= 2 then
		local row = -1
		for _, e in self.entries do if e.team == team then row += 1 end end
		at = Vector3.new(if team == 1 then -16 else 16, 4, if row == 0 then 0 else 8 * math.ceil(row / 2) * (if row % 2 == 1 then 1 else -1))
	else
		local a = team * 2.39996 -- the golden angle spreads any number of fighters evenly
		at = Vector3.new(math.cos(a) * 34, 4, math.sin(a) * 34)
	end
	entry.model:PivotTo(CFrame.lookAt(self.origin + at, self.origin + Vector3.new(0, 4, if team <= 2 then at.Z else 0)))
	entry.model:SetAttribute("FighterId", f.id)
	return f
end

-- The nearest living enemy of a fighter; when none is left, the nearest fallen one.
function Session.foe(self: any, id: number): number?
	local me = self.fight.fighters[id]
	local best, near = nil, math.huge
	for _, o in self.fight.fighters do
		if o.team ~= me.team then
			local d = (o.x - me.x) ^ 2 + (o.z - me.z) ^ 2 + (if o.state == "dead" then 1e6 else 0)
			if d < near then best, near = o.id, d end
		end
	end
	return best
end
-- The entry a player fights in, and its fighter id.
function Session.entryOf(self: any, player: Player): (Entry?, number)
	for i, e in self.entries do if e.player == player then return e, i end end
	return nil, 0
end

function Session.players(self: any): { Player }
	local out = {}
	for _, e in self.entries do if e.player and e.player.Parent then table.insert(out, e.player) end end
	return out
end

function Session.send(self: any, remote: any, ...)
	for _, p in self:players() do remote:FireClient(p, ...) end
end

function Session.start(self: any)
	self.ready = true
	for i, e in self.entries do
		Push.group(e.model)
		if e.brain then
			local foe = self:foe(i)
			Push.attach(e.model, if foe then self.entries[foe].model else nil)
		end
	end
	local info = {}
	for i, e in self.entries do table.insert(info, { id = i, team = e.team, name = e.name, model = e.model, bot = e.brain ~= nil, kit = e.kit, elements = self.fight.fighters[i].elements, loadout = self.fight.fighters[i].loadout, ults = self.fight.fighters[i].ults }) end
	for i, e in self.entries do
		if e.player then Net.Match:FireClient(e.player, "start", { you = i, fighters = info, origin = self.origin, countdown = self.countdown }) end
	end
end

local ELEMENTS = { Fire = true, Water = true, Earth = true, Air = true }
function Session.press(self: any, player: Player, kind: any, value: any)
	for i, e in self.entries do
		if e.player == player then
			local q = self.inputs[i]
			if kind == "strike" or kind == "dash" or kind == "ult" then q[kind] = true
			elseif kind == "guard" then q.guard = value == true
			elseif kind == "skill" and (value == 1 or value == 2 or value == 3) then q.skill = value
			elseif kind == "skip" and self.lesson then self:teach(self.lesson:skip(self.fight))
			elseif kind == "swap" and type(value) == "string" and ELEMENTS[value] then q.swap = value end
		end
	end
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
local function finite(n: any): boolean return type(n) == "number" and n == n and math.abs(n) <= 1.5 end
function Session.steer(self: any, player: Player, mx: any, mz: any, fx: any, fz: any)
	if not (finite(mx) and finite(mz) and finite(fx) and finite(fz)) then return end
	for i, e in self.entries do
		if e.player == player then
			local q = self.inputs[i]
			q.moveX, q.moveZ, q.faceX, q.faceZ = mx, mz, fx, fz
		end
	end
end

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

function Session.pull(self: any)
	for i, e in self.entries do
		local root = e.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		local hum = e.model:FindFirstChildOfClass("Humanoid")
		local f = self.fight.fighters[i]
		if root and hum then
			local p = root.Position - self.origin
			f.x, f.z, f.y = p.X, p.Z, math.max(0, p.Y - 3)
			f.grounded = hum.FloorMaterial ~= Enum.Material.Air or p.Y < 3.4
		end
	end
end

function Session.shove(self: any, e: any)
	local entry = self.entries[e.id]
	if entry.player then return end -- the owning client applies its own velocity
	local root = entry.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	Push.hit(entry.model, e.x, e.y, e.z)
end

function Session.step(self: any, dt: number)
	if self.over or not self.ready then return end -- the clock waits for both fighters to load
	if self.countdown > 0 then
		self.countdown -= dt
		return
	end
	self.acc = math.min(self.acc + dt, 0.1)
	self:pull()
	local batch: { any } = {}
	while self.acc >= STEP do
		self.acc -= STEP
		for i, e in self.entries do
			local foe = if e.brain then self:foe(i) else nil
			if foe then self.inputs[i] = e.brain:input(self.fight, self.fight.fighters[i], self.fight.fighters[foe], STEP) end
		end
		local ev = self.fight:step(STEP, self.inputs)
		if self.lesson then self:teach(self.lesson:step(self.fight, ev, self.inputs[1], STEP)) end
		for _, q in self.inputs do q.strike, q.dash, q.ult, q.skill, q.swap = nil, nil, nil, nil, nil end
		for _, e in ev do
			if e.type == "impulse" then self:shove(e) end
			table.insert(batch, e)
		end
	end
	for i, e in self.entries do
		local f = self.fight.fighters[i]
		local hum = e.model:FindFirstChildOfClass("Humanoid")
		local root = e.model:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hum and root then
			hum.WalkSpeed = 22 * self.fight:speed(f)
			if e.brain then
				local foe = self:foe(i)
				if foe then Push.aim(e.model, self.entries[foe].model) end
				local q = self.inputs[i]
				if not Push.active(e.model) then hum:Move(Vector3.new(q.moveX, 0, q.moveZ)) end
				if f.state == "idle" or f.state == "guard" or f.state == "startup" then
					root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, root.Position + Vector3.new(f.fx, 0, f.fz)), 0.35)
				end
			end
		end
	end
	if #batch > 0 then self:send(Net.Events, batch) end
	self.snap += dt
	if self.snap >= 1 / 20 then
		self.snap = 0
		local s = {}
		for i, f in self.fight.fighters do
			s[i] = { hp = f.hp, energy = f.energy, guard = f.guard, ult = f.ult, element = f.element, state = f.state, cds = f.cds, dash = f.dashCd, escape = f.escapeCd, combo = f.comboHits, burn = f.burnT > 0 }
		end
		self:send(Net.Snapshot, s)
	end
	self.ground += dt
	if self.ground >= 0.1 and next(self.arena.dirty) then
		self.ground = 0
		-- Six bytes per changed cell: index (2), fire, wet/mud, steam/dust, wall.
		local n = 0
		for _ in self.arena.dirty do n += 1 end
		local b = buffer.create(n * 6)
		local at = 0
		local function q4(v: number): number return math.clamp(math.floor(v * 15 + 0.5), 0, 15) end
		for i in self.arena.dirty do
			local c = self.arena.cells[i]
			self:wallAt(i, c.wall > 0)
			buffer.writeu16(b, at, i)
			buffer.writeu8(b, at + 2, q4(c.fire) * 16 + q4(math.min(1, c.fuel)))
			buffer.writeu8(b, at + 3, q4(c.wet) * 16 + q4(c.mud))
			buffer.writeu8(b, at + 4, q4(c.steam) * 16 + q4(c.dust))
			buffer.writeu8(b, at + 5, math.clamp(math.ceil(c.wall), 0, 255))
			at += 6
		end
		table.clear(self.arena.dirty)
		self:send(Net.Ground, b)
	end
	local winner = self.fight:result()
	if winner then
		self.over = true
		self.onEnd(self, winner)
	end
end

local NAMES = { "Ash", "Marlow", "Tarn", "Wren", "Sorrel", "Flint", "Isla", "Juno", "Koa", "Brisk" }
local TINT = { Fire = Color3.fromRGB(196, 62, 40), Water = Color3.fromRGB(40, 104, 178), Earth = Color3.fromRGB(110, 118, 58), Air = Color3.fromRGB(72, 158, 164) }
-- Headband and sash in the element's colour, so a bot reads as a trained fighter.
local function dress(m: Model, tint: Color3)
	local function piece(on: string, size: Vector3, at: CFrame, color: Color3)
		local limb = m:FindFirstChild(on) :: BasePart?
		if not limb then return end
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material = size, color, Enum.Material.Fabric
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		p.CFrame = limb.CFrame * at
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = limb, p, p
		p.Parent = m
	end
	local bright, dark = tint:Lerp(Color3.new(1, 1, 1), 0.25), tint:Lerp(Color3.new(), 0.6)
	piece("Head", Vector3.new(1.28, 0.26, 1.28), CFrame.new(0, 0.26, 0), dark)
	piece("Head", Vector3.new(0.2, 0.9, 0.08), CFrame.new(0.16, -0.05, 0.7) * CFrame.Angles(0.35, 0, 0.2), dark)
	piece("Head", Vector3.new(0.2, 0.7, 0.08), CFrame.new(-0.12, 0.02, 0.7) * CFrame.Angles(0.45, 0, -0.25), dark)
	piece("LowerTorso", Vector3.new(2.08, 0.36, 1.08), CFrame.new(0, 0.12, 0), bright)
	piece("LowerTorso", Vector3.new(0.4, 1.1, 0.1), CFrame.new(0.4, -0.45, -0.58), bright)
end
function Session.makeBot(level: number, elements: { string }, rng: Random): (Model, string)
	local d = Instance.new("HumanoidDescription")
	local skins = { Color3.fromRGB(241, 194, 158), Color3.fromRGB(198, 134, 94), Color3.fromRGB(141, 85, 54), Color3.fromRGB(92, 56, 40) }
	local skin = skins[rng:NextInteger(1, #skins)]
	d.HeadColor, d.LeftArmColor, d.RightArmColor = skin, skin, skin
	local tint = TINT[elements[1]]
	d.TorsoColor = tint
	d.LeftLegColor, d.RightLegColor = tint:Lerp(Color3.new(), 0.55), tint:Lerp(Color3.new(), 0.55)
	local m = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
	dress(m, tint)
	local name = NAMES[rng:NextInteger(1, #NAMES)]
	m.Name = name
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.BreakJointsOnDeath = false
	m.Parent = workspace
	local root = m:WaitForChild("HumanoidRootPart") :: BasePart
	root:SetNetworkOwner(nil)
	return m, name .. " · " .. Brain.Levels[level].name
end

return Session
