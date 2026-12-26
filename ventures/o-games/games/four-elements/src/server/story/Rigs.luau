--!strict
-- The people of the story who are not players: grey Hushed fighters, Ash, and the Hush that takes a player's
-- shape. Each is built once and kept in ReplicatedStorage.StoryRigs; the screens clone them (client/story/Cast).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rigs = {}
type Piece = { on: string, size: { number }, at: { number }, color: { number }, turn: { number }?, glow: boolean?, ball: boolean? }
type Look = { skin: { number }, torso: { number }, legs: { number }, pieces: { Piece } }

local GREY, DARK, PALE, EYE = { 126, 126, 134 }, { 66, 66, 74 }, { 176, 176, 186 }, { 190, 214, 255 }
local function eyes(color: { number }): { Piece }
	return { { on = "Head", size = { 0.24, 0.1, 0.06 }, at = { -0.24, 0.1, -0.6 }, color = color, glow = true }, { on = "Head", size = { 0.24, 0.1, 0.06 }, at = { 0.24, 0.1, -0.6 }, color = color, glow = true } }
end
local function hushed(torso: { number }, more: { Piece }): Look
	local list = eyes(EYE)
	for _, p in more do table.insert(list, p) end
	return { skin = GREY, torso = torso, legs = DARK, pieces = list }
end
-- Each kind has one shape to know it by from across an arena.
Rigs.LOOKS = {
	Hushed = hushed(DARK, { { on = "Head", size = { 1.36, 0.5, 1.36 }, at = { 0, 0.5, 0.05 }, color = DARK } }),
	Brawler = hushed(DARK, {
		{ on = "RightUpperArm", size = { 1.5, 0.6, 1.4 }, at = { 0.15, 0.5, 0 }, color = PALE, turn = { 0, 0, -14 } }, { on = "LeftUpperArm", size = { 1.5, 0.6, 1.4 }, at = { -0.15, 0.5, 0 }, color = PALE, turn = { 0, 0, 14 } },
		{ on = "RightHand", size = { 1.3, 0.9, 1.3 }, at = { 0, 0, 0 }, color = PALE }, { on = "LeftHand", size = { 1.3, 0.9, 1.3 }, at = { 0, 0, 0 }, color = PALE },
	}),
	Thrower = hushed(GREY, {
		{ on = "Head", size = { 2.6, 0.16, 2.6 }, at = { 0, 0.52, 0 }, color = PALE }, { on = "Head", size = { 1.5, 0.5, 1.5 }, at = { 0, 0.8, 0 }, color = PALE },
		{ on = "UpperTorso", size = { 0.8, 2, 0.6 }, at = { 0.3, 0.2, 0.75 }, color = DARK, turn = { 0, 0, 24 } },
	}),
	Warden = hushed(PALE, {
		{ on = "LeftLowerArm", size = { 0.35, 3.4, 2.6 }, at = { -0.7, -0.1, -0.2 }, color = PALE }, { on = "LeftLowerArm", size = { 0.2, 1.2, 1 }, at = { -0.95, -0.1, -0.2 }, color = DARK },
		{ on = "Head", size = { 1.4, 0.9, 1.4 }, at = { 0, 0.4, 0.06 }, color = PALE },
	}),
	Dancer = hushed(GREY, {
		{ on = "LowerTorso", size = { 0.5, 2.6, 0.12 }, at = { 0.6, -0.9, 0.6 }, color = PALE, turn = { 26, 0, 10 } }, { on = "LowerTorso", size = { 0.5, 2.2, 0.12 }, at = { -0.6, -0.8, 0.6 }, color = DARK, turn = { 32, 0, -12 } },
		{ on = "Head", size = { 0.3, 0.3, 2.4 }, at = { 0, 0.3, 1.4 }, color = PALE, turn = { -28, 0, 0 } },
	}),
	WindDancer = hushed(PALE, {
		{ on = "RightLowerArm", size = { 0.1, 2.2, 1.6 }, at = { 0.55, 0, 0.7 }, color = { 206, 226, 232 } }, { on = "LeftLowerArm", size = { 0.1, 2.2, 1.6 }, at = { -0.55, 0, 0.7 }, color = { 206, 226, 232 } },
		{ on = "LowerTorso", size = { 2.3, 0.4, 1.3 }, at = { 0, 0.1, 0 }, color = { 206, 226, 232 } },
	}),
	Ash = {
		skin = { 214, 190, 176 }, torso = { 44, 42, 50 }, legs = { 34, 32, 38 },
		pieces = {
			{ on = "Head", size = { 1.34, 0.62, 1.34 }, at = { 0, 0.44, 0.08 }, color = { 226, 224, 230 } }, { on = "Head", size = { 0.5, 0.5, 0.3 }, at = { 0.3, 0.42, -0.66 }, color = { 226, 224, 230 }, turn = { 0, 0, 24 } },
			{ on = "UpperTorso", size = { 1.5, 0.5, 1.3 }, at = { 0, 0.82, 0 }, color = { 176, 52, 38 } }, { on = "UpperTorso", size = { 0.5, 2.4, 0.14 }, at = { -0.5, -0.3, 0.76 }, color = { 176, 52, 38 }, turn = { 12, 0, 6 } },
			{ on = "LowerTorso", size = { 2.08, 0.3, 1.08 }, at = { 0, 0.14, 0 }, color = { 176, 52, 38 } }, { on = "RightLowerArm", size = { 1.1, 0.7, 1.1 }, at = { 0, -0.1, 0 }, color = { 92, 88, 98 } }, { on = "LeftLowerArm", size = { 1.1, 0.7, 1.1 }, at = { 0, -0.1, 0 }, color = { 92, 88, 98 } },
		},
	},
} :: { [string]: Look }

local function color(c: { number }): Color3 return Color3.fromRGB(c[1], c[2], c[3]) end
local function dress(m: Model, pieces: { Piece })
	for _, d in pieces do
		local limb = m:FindFirstChild(d.on) :: BasePart?
		if not limb then continue end
		local p = Instance.new("Part")
		p.Size, p.Color = Vector3.new(d.size[1], d.size[2], d.size[3]), color(d.color)
		p.Material = if d.glow then Enum.Material.Neon else Enum.Material.Fabric
		p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = false, false, false, true
		local t = d.turn or { 0, 0, 0 }
		p.CFrame = limb.CFrame * CFrame.new(d.at[1], d.at[2], d.at[3]) * CFrame.Angles(math.rad(t[1]), math.rad(t[2]), math.rad(t[3]))
		local w = Instance.new("WeldConstraint")
		w.Part0, w.Part1, w.Parent = limb, p, p
		p.Parent = m
	end
end
local function store(): Folder
	local f = ReplicatedStorage:FindFirstChild("StoryRigs") :: Folder?
	if not f then
		f = Instance.new("Folder");
		(f :: Folder).Name, (f :: Folder).Parent = "StoryRigs", ReplicatedStorage
	end
	return f :: Folder
end
local function keep(m: Model, name: string)
	m.Name = name
	local hum = m:FindFirstChildOfClass("Humanoid") :: Humanoid
	hum.DisplayDistanceType, hum.BreakJointsOnDeath, hum.RequiresNeck = Enum.HumanoidDisplayDistanceType.None, false, false
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then d.CanCollide, d.CanQuery, d.CanTouch = false, false, false
		elseif d:IsA("LuaSourceContainer") then d:Destroy() end -- its own scripts would fight with our poses
	end
	m.Parent = store()
end
-- Builds what a chapter needs. Waits for Roblox; a body that cannot be made is left out and the screens
-- use another. `like` = the player whose shape the Hush takes.
function Rigs.build(names: { string }, like: Player?)
	local left = 0
	for _, name in names do
		if store():FindFirstChild(name) then continue end
		left += 1
		task.spawn(function()
			local good, err = pcall(function()
				local look = Rigs.LOOKS[name]
				if look then
					local d = Instance.new("HumanoidDescription")
					local skin = color(look.skin)
					d.HeadColor, d.LeftArmColor, d.RightArmColor, d.TorsoColor = skin, skin, skin, color(look.torso)
					d.LeftLegColor, d.RightLegColor = color(look.legs), color(look.legs)
					local m = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
					dress(m, look.pieces)
					keep(m, name)
				elseif name == "Hush" and like then
					local d = Players:GetHumanoidDescriptionFromUserIdAsync(math.max(1, like.UserId))
					local m = Players:CreateHumanoidModelFromDescriptionAsync(d, Enum.HumanoidRigType.R15)
					-- The player's own shape with the colour gone.
					for _, p in m:GetDescendants() do
						if p:IsA("BasePart") then
							local v = p.Color.R * 0.3 + p.Color.G * 0.55 + p.Color.B * 0.15
							p.Color = Color3.new(v * 0.5 + 0.12, v * 0.5 + 0.12, v * 0.5 + 0.15)
							if p:IsA("MeshPart") then p.TextureID = "" end
						elseif p:IsA("Clothing") or p:IsA("ShirtGraphic") or p:IsA("SurfaceAppearance") then p:Destroy() end
					end
					dress(m, eyes({ 255, 255, 255 }))
					keep(m, name)
				end
			end)
			if not good then warn("no body for", name, err) end
			left -= 1
		end)
	end
	local t = os.clock()
	while left > 0 and os.clock() - t < 8 do task.wait(0.05) end
end
-- The bodies a chapter's people need.
function Rigs.of(chapter: any): { string }
	local seen, out = {}, {}
	local function add(name: string?)
		if name and not seen[name] and (Rigs.LOOKS[name] or name == "Hush") then seen[name] = true; table.insert(out, name) end
	end
	-- A chapter's own code may call any of the grey fighters.
	for _, name in { "Hushed", "Brawler", "Thrower", "Warden", "Dancer", "WindDancer" } do add(name) end
	for _, st in chapter.steps do
		for _, a in st.allies or {} do add(a.look) end
		if st.rival then add(st.rival.look) end
	end
	return out
end
return Rigs
