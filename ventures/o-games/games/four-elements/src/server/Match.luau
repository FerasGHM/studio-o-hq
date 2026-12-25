--!strict
-- Hosts one fight: copies character positions into the rules, steps them, and
-- sends the results out. Bots are ordinary characters driven by Brain.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage.Shared
local Arena = require(Shared.Arena)
local Brain = require(Shared.Brain)
local Fight = require(Shared.Fight)
local Net = require(Shared.Net)
local Lesson = require(Shared.Lesson)
local Map = require(Shared.Map)
local Push = require(Shared.Push)

local Match = {}
Match.__index = Match
local STEP = 1 / 60

export type Entry = { player: Player?, brain: any?, model: Model, name: string }

function Match.new(origin: Vector3, onEnd: (any, number) -> ())
	local rng = Random.new()
	local arena = Arena.new(Map.SIZE, Map.SIZE, Map.baseAt)
	return setmetatable({
		origin = origin, arena = arena, fight = Fight.new(arena, function() return rng:NextNumber() end),
		entries = {} :: { Entry }, inputs = {} :: { [number]: any }, walls = {} :: { [number]: BasePart }, acc = 0, snap = 0, ground = 0, countdown = 3, ready = false, over = false, onEnd = onEnd, rng = rng, lesson = nil :: any, practice = false, onLearned = nil :: any,
	}, Match)
end

function Match.add(self: any, entry: Entry, elements: { string }, loadout: any, ults: any, ultimate: boolean)
	local f = self.fight:add(#self.entries + 1, elements, loadout, ults)
	if not ultimate then f.ult = -1e6 end -- meter never fills until it is unlocked
	table.insert(self.entries, entry)
	self.inputs[f.id] = { moveX = 0, moveZ = 0, faceX = 0, faceZ = 1 }
	local side = if f.id == 1 then -1 else 1
	entry.model:PivotTo(CFrame.lookAt(self.origin + Vector3.new(side * 16, 4, 0), self.origin + Vector3.new(0, 4, 0)))
	entry.model:SetAttribute("FighterId", f.id)
	return f
end

function Match.players(self: any): { Player }
	local out = {}
	for _, e in self.entries do if e.player and e.player.Parent then table.insert(out, e.player) end end
	return out
end

function Match.send(self: any, remote: any, ...)
	for _, p in self:players() do remote:FireClient(p, ...) end
end

function Match.start(self: any)
	self.ready = true
	for i, e in self.entries do
		Push.group(e.model)
		if e.brain then Push.attach(e.model, self.entries[3 - i].model) end
	end
	local info = {}
	for i, e in self.entries do table.insert(info, { id = i, name = e.name, model = e.model, bot = e.brain ~= nil, elements = self.fight.fighters[i].elements, loadout = self.fight.fighters[i].loadout, ults = self.fight.fighters[i].ults }) end
	for i, e in self.entries do
		if e.player then Net.Match:FireClient(e.player, "start", { you = i, fighters = info, origin = self.origin, countdown = self.countdown }) end
	end
end

local ELEMENTS = { Fire = true, Water = true, Earth = true, Air = true }
function Match.press(self: any, player: Player, kind: any, value: any)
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
function Match.teach(self: any, said: any)
	if not said then return end
	Net.Match:FireClient(self.entries[1].player, "lesson", said)
	if said.step == "end" then
		if self.onLearned then self.onLearned(self.lesson.kind) end
		self.lesson = nil
	end
end
local function finite(n: any): boolean return type(n) == "number" and n == n and math.abs(n) <= 1.5 end
function Match.steer(self: any, player: Player, mx: any, mz: any, fx: any, fz: any)
	if not (finite(mx) and finite(mz) and finite(fx) and finite(fz)) then return end
	for i, e in self.entries do
		if e.player == player then
			local q = self.inputs[i]
			q.moveX, q.moveZ, q.faceX, q.faceZ = mx, mz, fx, fz
		end
	end
end

-- Raised walls need a real body on the server, or bots would walk through them.
function Match.wallAt(self: any, i: number, up: boolean)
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
function Match.clean(self: any)
	for i in self.walls do self:wallAt(i, false) end
end

function Match.pull(self: any)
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

function Match.shove(self: any, e: any)
	local entry = self.entries[e.id]
	if entry.player then return end -- the owning client applies its own velocity
	local root = entry.model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return end
	Push.hit(entry.model, e.x, e.y, e.z)
end

function Match.step(self: any, dt: number)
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
			if e.brain then
				local input = e.brain:input(self.fight, self.fight.fighters[i], self.fight.fighters[3 - i], STEP)
				self.inputs[i] = input
			end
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
function Match.makeBot(level: number, elements: { string }, rng: Random): (Model, string)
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

return Match
