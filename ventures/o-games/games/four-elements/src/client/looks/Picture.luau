--!strict
-- The picture on a shop card. Poses and emotes show the player's own body in the middle of it; everything else is a
-- few lines and circles (common/Icon) on the colours of the look, so no image has to be uploaded.
--   Picture.draw(holder, item, px)     fills `holder`; px = its smaller side
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Rules = require(Shared.content.Market)
local Client = script.Parent.Parent
local Icon = require(Client.common.Icon)
local Ui = require(Client.common.Ui)
local Anim = require(Client.fx.Anim)
local Dances = require(script.Parent.Dances)
local Themes = require(script.Parent.Themes)
local Picture = {}
local C = Color3.fromRGB
local WHITE = C(255, 255, 255)

-- Shapes in Icon's own way of writing, on a 24 by 24 sheet.
local SHAPES: { [string]: { { any } } } = {
	Crown = { { "l", 2.6, 3, 7, 6, 18, 18, 18, 21, 7, 16, 12, 12, 4, 8, 12, 3, 7 }, { "l", 2.4, 6, 21.4, 18, 21.4 } },
	Gem1 = { { "l", 2.6, 12, 5, 19, 12, 12, 19, 5, 12, 12, 5 }, { "d", 12, 12, 2 } },
	Gem2 = { { "l", 2.4, 8, 6, 14, 12, 8, 18, 2, 12, 8, 6 }, { "l", 2.4, 16, 6, 22, 12, 16, 18, 13.5, 15.5 } },
	Gem3 = { { "l", 2.2, 12, 2, 17, 7, 12, 12, 7, 7, 12, 2 }, { "l", 2.2, 6, 12, 11, 17, 6, 22, 1, 17, 6, 12 }, { "l", 2.2, 18, 12, 23, 17, 18, 22, 13, 17, 18, 12 } },
	Gem4 = { { "l", 2.4, 3, 10, 21, 10, 19, 21, 5, 21, 3, 10 }, { "l", 2.2, 8, 10, 12, 4, 16, 10 }, { "d", 12, 15.5, 2.4 } },
	Clock = { { "o", 12, 12, 9, 2.4 }, { "l", 2.4, 12, 7, 12, 12, 16, 14 } },
	Sun = { { "d", 12, 12, 4.6 }, { "l", 2.2, 12, 1.6, 12, 4 }, { "l", 2.2, 12, 20, 12, 22.4 }, { "l", 2.2, 1.6, 12, 4, 12 }, { "l", 2.2, 20, 12, 22.4, 12 }, { "l", 2.2, 4.6, 4.6, 6.2, 6.2 }, { "l", 2.2, 17.8, 17.8, 19.4, 19.4 }, { "l", 2.2, 4.6, 19.4, 6.2, 17.8 }, { "l", 2.2, 17.8, 6.2, 19.4, 4.6 } },
	Beam = { { "l", 2.6, 8, 2, 5, 20 }, { "l", 2.6, 16, 2, 19, 20 }, { "l", 2.4, 3, 21, 21, 21 }, { "d", 12, 14, 2.6 }, { "l", 2, 12, 4, 12, 9 } },
	Star = { { "l", 2.8, 12, 3, 12, 21 }, { "l", 2.8, 3, 12, 21, 12 }, { "l", 1.8, 7, 7, 17, 17 }, { "l", 1.8, 17, 7, 7, 17 } },
	Whirl = { { "l", 2.6, 3, 4, 21, 4 }, { "l", 2.6, 5, 9, 18, 9 }, { "l", 2.6, 8, 14, 16, 14 }, { "l", 2.6, 10, 19, 13, 19 } },
	Bubble = { { "o", 12, 12, 9, 2.2 }, { "d", 8.6, 8.6, 1.7 } },
	Wave = { { "l", 2.8, 2, 19, 6, 18, 9, 11, 14, 6, 19, 8, 18, 12 }, { "l", 2.4, 8, 20.6, 22, 20.6 } },
	Lantern = { { "l", 2.4, 7, 6, 17, 6, 19, 12, 17, 18, 7, 18, 5, 12, 7, 6 }, { "l", 2, 12, 2, 12, 6 }, { "l", 2, 12, 18, 12, 22 }, { "l", 1.8, 12, 9, 12, 15 } },
	Statue = { { "d", 12, 5, 2.8 }, { "l", 3.4, 12, 10, 12, 15 }, { "l", 2, 8, 10, 16, 10 }, { "l", 2.6, 6, 18.6, 18, 18.6 }, { "l", 2.6, 4, 21.6, 20, 21.6 } },
	Fireworks = { { "l", 2.2, 12, 12, 12, 3 }, { "l", 2.2, 12, 12, 20, 7 }, { "l", 2.2, 12, 12, 20, 16 }, { "l", 2.2, 12, 12, 4, 7 }, { "l", 2.2, 12, 12, 4, 16 }, { "l", 2.2, 12, 14, 12, 22 } },
	Flame = { { "l", 2.4, 12, 2, 18, 9, 19, 15, 15, 21, 9, 21, 5, 15, 7, 10, 10, 12, 12, 2 } },
	Drops = { { "l", 2.4, 9, 3, 13, 10, 11, 14, 7, 14, 5, 10, 9, 3 }, { "d", 17, 9, 2.2 }, { "d", 16, 18, 3 } },
	Stones = { { "l", 2.4, 5, 9, 11, 6, 14, 12, 8, 15, 5, 9 }, { "d", 18, 9, 2.2 }, { "d", 16, 18, 3 }, { "d", 6, 20, 1.8 } },
	Feather = { { "l", 2.4, 4, 21, 18, 5 }, { "l", 2, 9, 15, 9, 9, 18, 4, 17, 13, 10, 15 } },
	Petals = { { "d", 12, 6.4, 3.2 }, { "d", 17.4, 10.4, 3.2 }, { "d", 15.4, 16.8, 3.2 }, { "d", 8.6, 16.8, 3.2 }, { "d", 6.6, 10.4, 3.2 } },
	Bolt = { { "l", 2.8, 14, 2, 7, 13, 13, 13, 10, 22 } },
	Crystal = { { "l", 2.4, 12, 2, 18, 8, 15, 21, 9, 21, 6, 8, 12, 2 }, { "l", 1.8, 12, 3, 12, 20 } },
	Fish = { { "l", 2.4, 2, 7, 7, 12, 2, 17 }, { "l", 2.4, 7, 12, 13, 7, 20, 10, 22, 12, 20, 14, 13, 17, 7, 12 }, { "d", 18, 11.6, 1.3 } },
	Snow = { { "l", 2.2, 12, 2, 12, 22 }, { "l", 2.2, 3.4, 7, 20.6, 17 }, { "l", 2.2, 3.4, 17, 20.6, 7 }, { "l", 1.8, 9, 4, 12, 7, 15, 4 }, { "l", 1.8, 9, 20, 12, 17, 15, 20 } },
	Leaf = { { "l", 2.4, 5, 20, 5, 10, 12, 4, 20, 4, 20, 12, 14, 19, 5, 20 }, { "l", 2, 3, 22, 15, 9 } },
	Emote = { { "o", 12, 12, 9.4, 2.2 }, { "d", 8.6, 10, 1.5 }, { "d", 15.4, 10, 1.5 }, { "l", 2, 8, 15, 12, 17, 16, 15 } },
}
for k, v in SHAPES do Icon.SHAPES["Shop" .. k] = v end

local GOLD = { C(255, 220, 122), C(196, 120, 34) }
local FACE: { [string]: { any } } = { -- item -> shape, and two colours where the look has none of its own
	vip = { "Crown", GOLD }, essence500 = { "Gem1", GOLD }, essence1200 = { "Gem2", GOLD }, essence3000 = { "Gem3", GOLD }, essence7000 = { "Gem4", GOLD }, boost = { "Clock", GOLD },
	DragonLantern = { "Lantern" }, SolarFlare = { "Sun" }, SunriseFlame = { "Flame" }, KoiStream = { "Fish" }, Glacier = { "Snow" }, MorningTide = { "Wave" }, CrystalVein = { "Crystal" }, AutumnGarden = { "Leaf" }, GildedStone = { "Stones" }, CherryBlossom = { "Petals" }, Thunderhead = { "Bolt" }, RoseWind = { "Whirl" },
	WhirlwindLift = { "Whirl", { C(196, 240, 232), C(78, 146, 152) } }, Bubble = { "Bubble", { C(178, 224, 255), C(74, 120, 206) } }, WashedAway = { "Wave", { C(120, 204, 255), C(24, 84, 190) } }, LanternRise = { "Lantern", { C(255, 214, 128), C(196, 72, 44) } }, Statue = { "Statue", { C(196, 188, 176), C(96, 90, 88) } }, Fireworks = { "Fireworks", { C(150, 110, 230), C(46, 34, 104) } }, Sunbeam = { "Beam", { C(255, 240, 176), C(232, 150, 48) } },
	Embers = { "Flame", { C(255, 170, 80), C(176, 46, 26) } }, Droplets = { "Drops", { C(132, 214, 255), C(30, 98, 196) } }, Pebbles = { "Stones", { C(190, 170, 136), C(96, 82, 62) } }, Feathers = { "Feather", { C(236, 242, 250), C(134, 154, 188) } }, Petals = { "Petals", { C(255, 206, 222), C(214, 96, 142) } }, Sparks = { "Bolt", { C(255, 240, 150), C(104, 92, 214) } }, DawnSparks = { "Star", { C(255, 214, 180), C(222, 98, 134) } },
}

---------------------------------------------------------------- The player's body in a pose
local PIVOT: { [string]: string } = { Rt = "Root", W = "Waist", N = "Neck", RS = "RightShoulder", LS = "LeftShoulder" }
local master: Model? = nil
local from: Model? = nil
local function body(): Model?
	local own = Players.LocalPlayer.Character
	if not own then return nil end
	if master and from == own then return master:Clone() end
	local was = own.Archivable
	own.Archivable = true
	local m = own:Clone()
	own.Archivable = was
	for _, d in m:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Light") or d:IsA("ForceField") then d:Destroy()
		elseif d:IsA("BasePart") then d.Anchored, d.LocalTransparencyModifier = true, 0 end
	end
	master, from = m, own
	return m:Clone()
end
-- Nothing moves by itself inside a picture, so every part is put where its joint holds it.
local function bend(m: Model, id: string): BasePart?
	local root = m:FindFirstChild("HumanoidRootPart") :: BasePart?
	local d = Dances[id]
	if not root or not d then return nil end
	local loop = d.loop
	local now = if loop then (loop[1] + loop[2]) / 2 else (d.time or 2) * 0.4
	local pose = Anim.Tools.build(function(g, n) return Anim.Tools.at(d.keys, now, g, n) end, d.spin)
	local at: { [Instance]: CFrame } = {}
	for key, j in Anim.Tools.joints(m) do at[j] = pose[key] end
	local first = m:FindFirstChild(PIVOT.Rt, true)
	if first and pose.Rt then at[first] = CFrame.new(0, -(Anim.Tools :: any).sink(pose), 0) * pose.Rt end
	root.CFrame = CFrame.identity
	local left: { any } = {}
	for _, j in m:GetDescendants() do
		if j:IsA("JointInstance") and j.Part0 and j.Part1 then table.insert(left, { j.Part0, j.Part1, j.C0, j.C1, j })
		elseif j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then table.insert(left, { j.Attachment0.Parent, j.Attachment1.Parent, j.Attachment0.CFrame, j.Attachment1.CFrame, j }) end
	end
	local placed: { [any]: boolean } = { [root] = true }
	for _ = 1, 12 do
		local moved = false
		for _, x in left do
			local a, b = x[1], x[2]
			if placed[a] and not placed[b] then b.CFrame = a.CFrame * x[3] * (at[x[5]] or CFrame.identity) * x[4]:Inverse()
			elseif placed[b] and not placed[a] then a.CFrame = b.CFrame * x[4] * (at[x[5]] or CFrame.identity):Inverse() * x[3]:Inverse()
			else continue end
			placed[a], placed[b], moved = true, true, true
		end
		if not moved then break end
	end
	return root
end
local function portrait(holder: any, id: string): boolean
	local m = body()
	if not m then return false end
	if not bend(m, id) then m:Destroy(); return false end
	local view = Ui.make("ViewportFrame", holder, { Name = "Body", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = C(170, 170, 180), LightColor = WHITE, LightDirection = Vector3.new(0.4, -0.7, 0.8) })
	-- The camera looks at the middle of the pose, so sitting and jumping bodies are whole too.
	local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in m:GetChildren() do
		if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" then continue end
		low, high = low:Min(p.Position), high:Max(p.Position)
	end
	local mid = (low + high) / 2
	local cam = Ui.make("Camera", view, { FieldOfView = 40, CFrame = CFrame.lookAt(mid + Vector3.new(-3.2, 1.5, -9), mid) })
	view.CurrentCamera = cam
	m.Parent = view
	return true
end

---------------------------------------------------------------- Bodies come one a frame, so that opening a page never stutters
local queue: { () -> () } = {}
local running = false
local function later(fn: () -> ())
	table.insert(queue, fn)
	if running then return end
	running = true
	task.spawn(function()
		while #queue > 0 do
			RunService.Heartbeat:Wait()
			local go = table.remove(queue, 1)
			local good, err = pcall(go :: () -> ())
			if not good then warn("shop picture:", err) end
		end
		running = false
	end)
end
local function icon(holder: any, shape: string, px: number)
	local box = Ui.make("Frame", holder, { Name = "Shape", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(px * 0.62, px * 0.62) })
	Icon.draw(box, "Shop" .. shape, WHITE, px * 0.62)
end
function Picture.draw(holder: any, i: Rules.Item, px: number)
	local face = FACE[i.id]
	local theme = Themes.All[i.id]
	local tints = if theme then { theme.ink[3], theme.ink[4] } elseif face then face[2] else { C(96, 90, 128), C(46, 42, 66) }
	Ui.make("UIGradient", holder, { Color = ColorSequence.new(tints[1], tints[2]), Rotation = 60 })
	holder.BackgroundColor3 = WHITE
	if face then icon(holder, face[1], px); return end
	later(function()
		if not holder.Parent then return end
		if not portrait(holder, i.id) then icon(holder, "Emote", px) end
	end)
end
Picture.FACE = FACE -- tests/shop/run-looks: every look on sale has a picture
return Picture
