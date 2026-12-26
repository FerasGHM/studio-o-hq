--!nocheck
-- Films the story without anybody at the controls. Only film.project.json contains this; the game does not.
-- Workspace attributes, set before pressing Play:
--   Chapter = "Air4"   Step = 2   Phase = 1   where it starts
--   Element = "Fire"   the player's own element        Seed = 1   another take of the same moment
-- The test player (tests/story/pupil) decides here what to do; the player's own screen does it (client/Film).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Profile = require(Shared.economy.Profile)
local Stage = require(Shared.story.Stage)
local Course = require(Shared.story.Course)
local Data = require(script.Parent.Parent.common.Data)
local Pupil = require(script.Parent.pupil)
local lead = 0.1 -- seconds between deciding something here and seeing the body do it; measured below

local line = Instance.new("RemoteEvent")
line.Name = "Film"
line.Parent = ReplicatedStorage
local function setting(name: string, other: any): any
	local v = workspace:GetAttribute(name)
	return if v == nil then other else v
end

-- A save that starts at the wanted moment.
local load = Data.load
Data.load = function(p)
	load(p)
	local d = Profile.new(setting("Element", "Fire"))
	d.story.checkpoint = { chapter = setting("Chapter", "Prologue"), phase = setting("Step", 1) * 10 + setting("Phase", 1) }
	if not Data.create(p, d) then Data.change(p, function(now) now.story.checkpoint = d.story.checkpoint end) end
end

local stage: any = nil
local new = Stage.new
Stage.new = function(...)
	stage = new(...)
	return stage
end

-- Stage.new forgets the wanted boss phase in any step but the first; reported to the story framework.
local begin = Stage.begin
Stage.begin = function(self, n, again)
	if self.step == nil then self.checkpoint = n end
	return begin(self, n, again)
end

local random = Random.new(setting("Seed", 1))
-- It has met every attack often: a film shows a player who knows the game.
local pupil = Pupil.new(7, function() return random:NextNumber() end, setmetatable({}, { __index = function() return 20 end }))
local host: any = { bosses = {} }
pupil.host, pupil.care = host, 1.6
local seen: { [Player]: any } = {} -- where the player's own screen has the body
line.OnServerEvent:Connect(function(p, at: Vector3, speed: Vector3, grounded: boolean, stamp: number?)
	if stamp then lead += (math.clamp(os.clock() - stamp, 0, 0.4) - lead) * 0.05 end
	seen[p] = { at = at + (if grounded then speed * Vector3.new(1, 0, 1) else speed) * lead, grounded = grounded, t = os.clock() }
end)

local leap: any = nil -- a jump keeps its direction until the body is well in the air
local said, told = "", 0
RunService.Heartbeat:Connect(function(dt: number)
	local p = Players:GetPlayers()[1]
	if not p or not stage or stage.over then return end
	local f = stage.players[1]
	if not f then return end
	-- What it plans happens a moment later: ledges are judged by where they will be then.
	host.stage, host.fight = setmetatable({ t = stage.t + lead }, { __index = stage }), stage.fight
	host.half = if stage.chapter.ground then (stage.chapter.reach or 52) + 4 else nil
	if f.state == "dead" then line:FireClient(p, nil); return end
	local mine = seen[p]
	local me: any = f
	if mine and os.clock() - mine.t < 0.5 then
		me = setmetatable({ x = mine.at.X, z = mine.at.Z, y = if mine.grounded then f.y - 0.6 else mine.at.Y, grounded = mine.grounded }, { __index = f })
	end
	local out = pupil:input(stage.fight, me, nil, dt)
	local x, z = out.moveX, out.moveZ
	if out.jump then leap = { x = x, z = z, t = os.clock() } end
	if leap and os.clock() - leap.t < 0.35 then x, z = leap.x, leap.z else leap = nil end
	local st = stage.step
	local _, wayX, wayZ = nil, nil, nil
	if st.ride then -- sideways and up become the stick's two directions
		_, wayX, wayZ = Course.point(st.route, stage.riders[f.id].s)
		local a, b = out.steer or 0, out.climb or 0
		x, z = -wayZ * a + wayX * b, wayX * a + wayZ * b
	end
	line:FireClient(p, {
		t = os.clock(),
		x = x, z = z, fx = out.faceX, fz = out.faceZ, ride = st.ride ~= nil, jump = out.jump == true, guard = out.guard == true,
		strike = out.strike == true, dash = out.dash == true, skill = out.skill, ult = out.ult == true,
		swap = if out.swap then (if type(out.swap) == "number" then out.swap else 1) else nil,
	})
	-- For whoever films: what is happening, in the output window.
	told -= dt
	local boss = stage.bosses[1]
	local now = `{stage.chapter.id} step {stage.n} of {#stage.chapter.steps}{if boss then ` boss phase {boss.phase}` else ""}, lost {stage.losses}`
	if now ~= said or told <= 0 then
		said, told = now, setting("Every", 5)
		print(`[film] {now}, health {math.floor(f.hp)}, lag {math.floor(lead * 1000)} ms, at {math.floor(f.x)} {math.floor(f.y)} {math.floor(f.z)}`)
	end
end)
