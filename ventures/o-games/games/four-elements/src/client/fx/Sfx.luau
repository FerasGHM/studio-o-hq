--!strict
-- Every sound in the game. Each clip is { asset, start, peak }: where in the file the
-- useful part begins, and how loud it measured in Studio, so clips recorded at very
-- different levels play evenly. Assets and creators are listed in CREDITS.md.
local ContentProvider = game:GetService("ContentProvider")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local Palette = require(script.Parent.Palette)
local Sfx = {}

type Clip = { number }
type Sound = { clips: { Clip }, level: number, pitch: number?, long: number?, with: string? } -- long: seconds before it fades; with: a second layer
local function one(level: number, pitch: number?, long: number?, ...: Clip): Sound
	return { clips = { ... }, level = level, pitch = pitch, long = long }
end

local function layer(name: string, s: Sound): Sound s.with = name; return s end

local SOUND: { [string]: Sound } = {
	-- Bodies
	swing = one(80, 1, 0.4, { 9120709195, 0.27, 150 }, { 9120709477, 0.17, 154 }, { 9120708091, 0.34, 140 }),
	heavy = one(150, 0.85, 0.5, { 9126229255, 0.06, 459 }, { 9126229488, 0.06, 425 }),
	punch = one(210, 1, 0.4, { 9113568338, 0, 350 }, { 9113568795, 0, 343 }, { 9113573987, 0, 336 }, { 9113573976, 0, 331 }, { 9113565281, 0, 297 }),
	slam = layer("thump", one(300, 0.8, 0.6, { 9113568426, 0, 413 })),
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
	jump = one(70, 1.2, 0.35, { 9120742729, 0.18, 180 }),
	land = one(80, 0.75, 0.3, { 9118598279, 0, 251 }, { 9113475290, 0, 90 }),
	-- Skills, at the moment they strike. Names match Moves.luau.
	EmberRush = one(200, 1.1, 0.7, { 9114428748, 1.15, 445 }),
	FlareBurst = one(230, 0.9, 1, { 9125616715, 0.05, 211 }),
	CinderKick = layer("FireSwing", one(190, 1, 0.8, { 9119166424, 0.18, 207 }, { 9119165650, 0.18, 220 })),
	SolarRing = layer("FireGather", one(270, 1, 1.2, { 9120769331, 0.24, 783 })),
	CometDrive = layer("EmberRush", one(280, 0.75, 1.3, { 9125616715, 0.05, 211 })),
	Firebomb = layer("heavy", one(130, 0.9, 0.6, { 9114463410, 0.4, 178 })),
	FirebombEnd = one(300, 1.35, 1.2, { 9120769331, 0.24, 783 }),
	TideWhip = layer("WaterSwing", one(200, 1, 0.5, { 9120660402, 0.54, 318 }, { 9120663217, 0.19, 256 })),
	Geyser = one(230, 1, 1.4, { 9120558177, 0.95, 270 }),
	Slipstream = one(190, 1.1, 0.7, { 9120310564, 0.1, 322 }, { 9120339361, 0.42, 260 }),
	Undertow = one(290, 0.85, 1.6, { 9114588063, 0.46, 580 }),
	FrostLance = layer("WaterSwing", one(200, 1.35, 0.7, { 9114857473, 0.36, 404 })),
	FrostLanceEnd = one(240, 1.2, 0.9, { 9114857473, 0.36, 404 }),
	Maelstrom = layer("WaterHeavy", one(260, 0.75, 1.5, { 9114588063, 0.46, 580 })),
	StoneShot = one(230, 1.1, 0.6, { 9118617342, 0.05, 840 }),
	StoneShotEnd = layer("EarthSwing", one(220, 1.1, 0.9, { 9118612665, 0.06, 565 })),
	Pillar = one(260, 0.8, 1.1, { 9118613208, 0.06, 562 }),
	Bulwark = one(220, 0.8, 1, { 9113807062, 1.0, 259 }),
	Quake = layer("EarthHeavy", one(300, 1, 1.6, { 9114222525, 2.1, 640 })),
	FaultLine = layer("Pillar", one(260, 0.85, 1.4, { 9114222525, 2.1, 640 })),
	BoulderCharge = layer("StoneShot", one(260, 0.7, 1.1, { 9118614058, 0.08, 535 })),
	GustPalm = one(210, 1.1, 0.8, { 9125577695, 0.16, 270 }),
	Cyclone = one(210, 1.2, 1.1, { 9125989548, 0.5, 185 }),
	Skystep = one(170, 1.4, 0.5, { 9126229488, 0.06, 425 }),
	Crescent = one(190, 1.2, 0.7, { 9119854246, 0.76, 218 }),
	Downburst = layer("AirHeavy", one(260, 0.7, 1.2, { 9125577419, 0.18, 221 })),
	Vacuum = one(220, 0.7, 1.1, { 9125989548, 0.5, 185 }),
	inhale = one(150, 2.1, 0.22, { 9120697823, 0.5, 237 }),
	crack = layer("snap", one(330, 1.15, 0.7, { 9113568426, 0, 413 })),
	snap = one(200, 1.5, 0.3, { 9118617342, 0.05, 840 }),
	rush = one(270, 0.8, 1.5, { 9125577695, 0.16, 270 }),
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
	win = one(190, 1, 3.4, { 9046415718, 0, 200 }),
	lose = one(170, 0.8, 4, { 1836741224, 0, 240 }),
	level = one(150, 1, 4.5, { 86328552401118, 0, 116 }),
	click = one(90, 1, 0.4, { 15675059323, 0, 285 }),
}

local effects, music = Instance.new("SoundGroup"), Instance.new("SoundGroup")
effects.Name, effects.Parent = "Effects", SoundService
music.Name, music.Parent = "Music", SoundService
local off = { music = false, sound = false }
local last: { [string]: number } = {}
local live: { { name: string, sound: Instance } } = {}
local VOICES = 18 -- a phone starts to crackle well above this

-- Returns what carries the sound, for one that travels.
function Sfx.play(name: string, at: Vector3?, pitch: number?, level: number?): Attachment?
	local theme = Palette.theme()
	local other = theme and theme.swap and theme.swap[name]
	if other then name, pitch = other[1], (pitch or 1) * (other[2] or 1) end
	local def = SOUND[name]
	if not def then return nil end
	-- Never twice within a blink: stacked copies only sound like distortion.
	local now = os.clock()
	if now - (last[name] or 0) < 0.035 then return nil end
	last[name] = now
	if off.sound then return nil end
	if def.with then Sfx.play(def.with, at, pitch, level) end
	local clip = def.clips[math.random(#def.clips)]
	local s = Instance.new("Sound")
	s.SoundId, s.SoundGroup = "rbxassetid://" .. clip[1], effects
	-- Levels were measured at volume 0.5.
	s.Volume = math.min(2, 0.5 * def.level / clip[3] * (level or 1) * (0.92 + math.random() * 0.16))
	s.PlaybackSpeed = (def.pitch or 1) * (pitch or 1) * (0.95 + math.random() * 0.1)
	s.TimePosition = clip[2]
	-- Near full strength across the arena, so distance only places a sound left or right.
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
	for n = #live, 1, -1 do if not live[n].sound.Parent then table.remove(live, n) end end
	if #live >= VOICES then (table.remove(live, 1) :: any).sound:Destroy() end
	table.insert(live, { name = name, sound = keep })
	local long = def.long or 1
	task.delay(long, function()
		if s.Parent then TweenService:Create(s, TweenInfo.new(0.25), { Volume = 0 }):Play() end
	end)
	Debris:AddItem(keep, long + 0.4)
	return if keep:IsA("Attachment") then keep else nil
end

-- Loops. Files differ a lot in loudness, so each has its own volume.
local LOOP: { [string]: { number } } = { -- asset, volume, start; then where it jumps back to and from, if not the whole file
	menu = { 9040306872, 0.13, 0, 33.05, 123.4 }, -- Dojo Moves
	-- Battle songs open quietly, so each starts on the beat where its drums come in.
	fight1 = { 81035874477631, 0.2, 12.55, 35.53, 148.59 }, -- Thunder over Kyoto
	fight2 = { 81644581161031, 0.2, 15.15, 17.72, 137.75 }, -- Storm of the Shogun
	fight3 = { 73343296335833, 0.2, 15.2, 25.01, 175.07 }, -- Awakening of the Warrior
	birds = { 9112832297, 1.5, 0 }, falls = { 9120549625, 1.1, 0 },
	fire = { 9112780212, 4, 0 }, steam = { 9119525650, 2.5, 0.4 },
}
local loops: { [string]: any } = {}
local function loop(name: string, group: SoundGroup, at: Vector3?): any
	local s: any = loops[name]
	if not s then
		s = Instance.new("Sound")
		s.Name, s.SoundId, s.SoundGroup = name, "rbxassetid://" .. LOOP[name][1], group
		s.Looped, s.Volume, s.TimePosition = true, 0, LOOP[name][3]
		if LOOP[name][4] then s.PlaybackRegionsEnabled, s.LoopRegion = true, NumberRange.new(LOOP[name][4], LOOP[name][5]) end
		if at then
			local p = Instance.new("Attachment")
			p.Name, p.Parent = "Loop", workspace.Terrain
			s.RollOffMinDistance, s.RollOffMaxDistance = 25, 220
			s.Parent = p
		else
			s.Parent = SoundService
		end
		loops[name] = s
	end
	if at then s.Parent.WorldPosition = at end
	return s
end
-- share: 0 silent, 1 full.
local function fade(name: string, s: any, share: number, time: number)
	if share > 0 and not s.IsPlaying then s:Resume() end
	TweenService:Create(s, TweenInfo.new(time), { Volume = LOOP[name][2] * share }):Play()
	if share == 0 then task.delay(time + 0.05, function() if s.Volume < 0.001 then s:Pause() end end) end
end

local SONGS = { "fight1", "fight2", "fight3" }
local song = math.random(#SONGS)
-- A new battle: another song than the last one. Its rounds share it.
function Sfx.battle() song = (song + math.random(#SONGS - 1) - 1) % #SONGS + 1 end
-- "menu", "fight" or nil for silence.
function Sfx.music(name: string?)
	if name == "fight" then name = SONGS[song] end
	for _, n in { "menu", table.unpack(SONGS) } do
		if n == name or loops[n] then
			local s = loop(n, music)
			if n == name and not s.IsPlaying then s.TimePosition = LOOP[n][3] end
			fade(n, s, if n == name then 1 else 0, if n == name then 0.8 else 1.6)
		end
	end
end
-- Music steps back so a big moment can be heard.
local ducked = 0
function Sfx.duck(time: number)
	ducked = math.max(ducked, os.clock() + time)
	TweenService:Create(music, TweenInfo.new(0.12), { Volume = if off.music then 0 else 0.3 }):Play()
	task.delay(time, function()
		if os.clock() >= ducked - 0.02 then TweenService:Create(music, TweenInfo.new(0.9), { Volume = if off.music then 0 else 1 }):Play() end
	end)
end
-- The place itself: birds all around, water where the waterfalls are.
function Sfx.ambience(falls: Vector3)
	fade("birds", loop("birds", effects), 1, 2)
	fade("falls", loop("falls", effects, falls), 1, 2)
end
-- Burning or steaming ground: one loop at the middle of it, louder as it spreads.
function Sfx.ground(name: string, middle: Vector3?, amount: number)
	if not middle and not loops[name] then return end
	local s = loop(name, effects, middle)
	fade(name, s, if middle then math.clamp(0.35 + amount / 24, 0, 1) else 0, 0.4)
end

function Sfx.set(kind: string, on: boolean)
	(off :: any)[kind] = not on
	local group = if kind == "music" then music else effects
	TweenService:Create(group, TweenInfo.new(0.2), { Volume = if on then 1 else 0 }):Play()
end

-- Roblox forgets a clip once no Sound holds it, and fetching it again takes 0.4
-- seconds. One silent copy of each stays loaded, so every hit is heard on time.
function Sfx.load()
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "LoadedSounds", SoundService
	local function hold(id: number)
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. id
		s.Parent = folder
	end
	for _, def in SOUND do for _, clip in def.clips do hold(clip[1]) end end
	for _, l in LOOP do hold(l[1]) end
	ContentProvider:PreloadAsync(folder:GetChildren())
end
Sfx.SOUND, Sfx.LOOP = SOUND, LOOP
return Sfx
