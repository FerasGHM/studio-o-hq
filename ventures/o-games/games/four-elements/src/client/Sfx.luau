--!strict
-- Every sound in the game. Each clip is { asset, start, peak }: where in the file the
-- useful part begins, and how loud it measured in Studio, so clips recorded at very
-- different levels play evenly. Assets and creators are listed in CREDITS.md.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Sfx = {}

type Clip = { number }
type Sound = { clips: { Clip }, level: number, pitch: number?, long: number? } -- long: seconds before it fades
local function one(level: number, pitch: number?, long: number?, ...: Clip): Sound
	return { clips = { ... }, level = level, pitch = pitch, long = long }
end

local SOUND: { [string]: Sound } = {
	-- Bodies
	swing = one(80, 1, 0.4, { 9120709195, 0.27, 150 }, { 9120709477, 0.17, 154 }, { 9120708091, 0.34, 140 }),
	heavy = one(150, 0.85, 0.5, { 9126229255, 0.06, 459 }, { 9126229488, 0.06, 425 }),
	punch = one(210, 1, 0.4, { 9113568338, 0, 350 }, { 9113568795, 0, 343 }, { 9113573987, 0, 336 }, { 9113573976, 0, 331 }, { 9113565281, 0, 297 }),
	slam = one(300, 0.8, 0.6, { 9113568426, 0, 413 }),
	thump = one(170, 1, 1.1, { 9125401226, 0, 316 }),
	block = one(150, 0.9, 0.3, { 9120917605, 0, 165 }, { 9120917813, 0, 161 }),
	parry = one(210, 1.25, 1.4, { 9113132724, 0, 237 }),
	shatter = one(260, 0.9, 0.9, { 9114857473, 0.36, 404 }),
	dash = one(130, 1, 0.4, { 9120742716, 0.1, 350 }),
	swap = one(120, 1.15, 0.6, { 9125959352, 0.08, 242 }),
	fall = one(220, 1, 0.7, { 9113470178, 0.07, 442 }),
	-- Elements: the breath of a strike, and the weight of a move landing
	FireSwing = one(75, 1.15, 0.5, { 9114463209, 0.3, 198 }, { 9114462930, 0.35, 165 }, { 9114463208, 0.4, 174 }),
	WaterSwing = one(75, 1.3, 0.45, { 9119477468, 0.08, 158 }, { 9119478543, 0.05, 128 }),
	EarthSwing = one(90, 0.8, 0.4, { 9118598469, 0, 384 }, { 9118598279, 0, 251 }),
	AirSwing = one(85, 1.3, 0.4, { 9126229488, 0.06, 425 }, { 9126229255, 0.06, 459 }),
	FireHeavy = one(210, 0.95, 0.9, { 9125616715, 0.05, 211 }),
	WaterHeavy = one(190, 1, 1.3, { 9119482201, 0.05, 211 }, { 9119478389, 0.1, 209 }),
	EarthHeavy = one(260, 0.9, 1.1, { 9118612665, 0.06, 565 }, { 9118613208, 0.06, 562 }, { 9118614058, 0.08, 535 }),
	AirHeavy = one(200, 1.1, 0.9, { 9125577695, 0.16, 270 }, { 9125577719, 0.27, 331 }),
	-- Ultimates: the gathering, then the release
	FireGather = one(170, 0.9, 1.1, { 9114428742, 0.1, 423 }),
	WaterGather = one(150, 0.9, 1.4, { 9120610525, 0.3, 184 }),
	EarthGather = one(200, 0.9, 1.4, { 9112775165, 0, 314 }),
	AirGather = one(150, 1.2, 1.2, { 9120697823, 0.5, 237 }),
	FireUlt = one(330, 0.9, 2.2, { 9120769331, 0.24, 783 }),
	WaterUlt = one(260, 0.8, 2.4, { 9119476512, 0.25, 196 }),
	EarthUlt = one(330, 0.75, 2.2, { 9118615018, 0.12, 589 }),
	AirUlt = one(260, 0.75, 1.8, { 9125577419, 0.18, 221 }),
	-- Arena
	steam = one(110, 1, 0.9, { 9119623306, 0.02, 331 }),
	wall = one(200, 0.85, 1.2, { 9118614058, 0.08, 535 }),
	crumble = one(160, 1, 1.4, { 9114220835, 0.08, 263 }),
	-- Round and menus
	count = one(170, 1, 1, { 9125513939, 0, 587 }),
	fight = one(200, 1, 2.6, { 9125585526, 0, 238 }),
	ko = one(280, 0.8, 4, { 9125585925, 0, 409 }),
	click = one(90, 1, 0.4, { 15675059323, 0, 285 }),
}

-- One point for each spot a sound comes from. Fights happen within the arena, so
-- sounds stay near full strength across it and only place left from right.
local group = Instance.new("SoundGroup")
group.Name, group.Parent = "Effects", SoundService
local last: { [string]: number } = {}

function Sfx.play(name: string, at: Vector3?, pitch: number?, level: number?)
	local def = SOUND[name]
	if not def then return end
	-- Never twice within a blink: stacked copies only sound like distortion.
	local now = os.clock()
	if now - (last[name] or 0) < 0.035 then return end
	last[name] = now
	local clip = def.clips[math.random(#def.clips)]
	local s = Instance.new("Sound")
	s.SoundId, s.SoundGroup = "rbxassetid://" .. clip[1], group
	-- Levels were measured at volume 0.5.
	s.Volume = math.min(2, 0.5 * def.level / clip[3] * (level or 1) * (0.92 + math.random() * 0.16))
	s.PlaybackSpeed = (def.pitch or 1) * (pitch or 1) * (0.95 + math.random() * 0.1)
	s.TimePosition = clip[2]
	s.RollOffMinDistance, s.RollOffMaxDistance = 40, 260
	local keep: Instance = s
	if at then
		local p = Instance.new("Attachment")
		p.WorldPosition = at
		p.Parent = workspace.Terrain
		keep = p
		s.Parent = p
	else
		s.Parent = SoundService
	end
	s:Play()
	local long = def.long or 1
	task.delay(long, function()
		if s.Parent then TweenService:Create(s, TweenInfo.new(0.25), { Volume = 0 }):Play() end
	end)
	Debris:AddItem(keep, long + 0.4)
end

-- Roblox forgets a clip once no Sound holds it, and fetching it again takes 0.4
-- seconds. One silent copy of each stays loaded, so every hit is heard on time.
function Sfx.load()
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "LoadedSounds", SoundService
	for _, def in SOUND do
		for _, clip in def.clips do
			local s = Instance.new("Sound")
			s.SoundId = "rbxassetid://" .. clip[1]
			s.Parent = folder
		end
	end
	ContentProvider:PreloadAsync(folder:GetChildren())
end
Sfx.SOUND = SOUND
return Sfx
