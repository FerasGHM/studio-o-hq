--!strict
-- A picture for every skill and ultimate, drawn from a few lines and circles so that no image has to
-- be uploaded. The colour comes from the element, the shape from what the move does.
--   Icon.draw(parent, "Quake", color)   fills a square parent; returns the holder
local Icon = {}
-- On a 24 by 24 sheet. l = joined lines: width, x1, y1, x2, y2 ...   o = circle: x, y, radius, width
-- d = filled dot: x, y, radius   c = half circle: x, y, radius, width, turn (0 opens to the left)
local SHAPES: { [string]: { { any } } } = {
	EmberRush = { { "l", 2.6, 11, 5, 18, 12, 11, 19 }, { "l", 2.6, 4, 8, 8, 12, 4, 16 } },
	FlareBurst = { { "d", 5, 12, 2.6 }, { "l", 2.4, 10, 12, 21, 12 }, { "l", 2.4, 9.4, 9, 18, 4 }, { "l", 2.4, 9.4, 15, 18, 20 } },
	Backdraft = { { "l", 2.2, 4, 5, 20, 5, 20, 12, 12, 21, 4, 12, 4, 5 }, { "l", 2.2, 8.5, 13, 12, 8.5, 15.5, 13 } },
	CinderKick = { { "l", 2.6, 4, 20, 18, 6 }, { "l", 2.6, 10, 5, 19, 5, 19, 14 }, { "l", 2.2, 12, 20, 19, 20 } },
	CometDrive = { { "d", 17, 12, 4.4 }, { "l", 2.2, 3, 7, 11, 9 }, { "l", 2.2, 2, 12, 10, 12 }, { "l", 2.2, 3, 17, 11, 15 } },
	TideWhip = { { "l", 2.4, 2, 14, 6, 9, 11, 14, 16, 9, 20, 12 }, { "l", 2.4, 20, 12, 18, 17, 14, 17 } },
	Geyser = { { "l", 2.8, 12, 21, 12, 5 }, { "l", 2.2, 7, 21, 7, 12, 3, 8 }, { "l", 2.2, 17, 21, 17, 12, 21, 8 }, { "d", 12, 3, 1.6 } },
	TideShell = { { "o", 12, 12, 9, 2.4 }, { "c", 12, 12, 5, 2, 225 } },
	Slipstream = { { "l", 2.2, 2, 8, 6, 5, 10, 8, 14, 5 }, { "l", 2.2, 2, 16, 6, 13, 10, 16, 14, 13 }, { "l", 2.6, 16, 6, 21, 11, 16, 16 } },
	Undertow = { { "l", 2.6, 3, 7, 6, 14, 12, 17, 18, 14, 20, 9 }, { "l", 2.6, 15.5, 9.5, 20, 8, 22, 12.5 }, { "l", 2, 4, 21, 20, 21 } },
	StoneShot = { { "l", 2.4, 12, 7, 17, 5, 21, 10, 19, 17, 13, 17, 10, 12, 12, 7 }, { "l", 2, 2, 9, 7, 9 }, { "l", 2, 3, 15, 8, 15 } },
	Pillar = { { "l", 2.4, 8, 21, 8, 8, 16, 8, 16, 21 }, { "l", 2.4, 5, 8, 12, 2.6, 19, 8 }, { "l", 2, 3, 21, 21, 21 } },
	Bulwark = { { "l", 2.2, 3, 5, 21, 5, 21, 19, 3, 19, 3, 5 }, { "l", 2, 3, 12, 21, 12 }, { "l", 2, 12, 5, 12, 12 }, { "l", 2, 8, 12, 8, 19 }, { "l", 2, 16, 12, 16, 19 } },
	Quake = { { "l", 2.6, 12, 2.6, 12, 11 }, { "l", 2.6, 8, 8, 12, 12, 16, 8 }, { "l", 2.4, 2, 17, 6, 20, 10, 16, 14, 20, 18, 16, 22, 19 } },
	FaultLine = { { "l", 2.8, 3, 19, 9, 15, 10, 10, 15, 9, 21, 3 }, { "l", 2, 9, 15, 14, 19 }, { "l", 2, 15, 9, 20, 12 } },
	GustPalm = { { "l", 2.3, 3, 9, 14, 9, 17, 7, 15, 4 }, { "l", 2.3, 2, 13, 20, 13 }, { "l", 2.3, 5, 17, 16, 17, 18, 19, 16, 21 } },
	Skystep = { { "l", 2.6, 3, 20, 8, 20, 8, 15, 13, 15, 13, 10, 18, 10 }, { "l", 2.4, 18, 10, 18, 3 }, { "l", 2.4, 14.4, 6, 18, 2.6, 21.6, 6 } },
	Deflect = { { "l", 2.8, 19, 4, 19, 20 }, { "l", 2.3, 3, 5, 15, 12, 4, 18 }, { "l", 2.3, 9, 19, 4, 18, 5, 13 } },
	Crescent = { { "c", 9, 12, 9.4, 4, 180 }, { "l", 2, 3, 12, 9, 12 } },
	Downburst = { { "l", 2.8, 5, 3, 12, 9, 19, 3 }, { "l", 2.8, 5, 10, 12, 16, 19, 10 }, { "l", 2.4, 3, 21, 21, 21 } },
	Inferno = { { "l", 2.4, 12, 2, 18, 9, 19, 15, 15, 21, 9, 21, 5, 15, 7, 10, 10, 12, 12, 2 }, { "l", 2, 12, 20, 12, 15 } },
	Sunfall = { { "o", 12, 12, 5, 2.4 }, { "l", 2.2, 12, 1.6, 12, 4.4 }, { "l", 2.2, 12, 19.6, 12, 22.4 }, { "l", 2.2, 1.6, 12, 4.4, 12 }, { "l", 2.2, 19.6, 12, 22.4, 12 }, { "l", 2.2, 4.6, 4.6, 6.6, 6.6 }, { "l", 2.2, 17.4, 17.4, 19.4, 19.4 }, { "l", 2.2, 4.6, 19.4, 6.6, 17.4 }, { "l", 2.2, 17.4, 6.6, 19.4, 4.6 } },
	Firebird = { { "l", 2.6, 2, 6, 8, 9, 12, 15, 16, 9, 22, 6 }, { "l", 2.2, 5, 13, 12, 20, 19, 13 }, { "d", 12, 7, 2 } },
	GreatWave = { { "l", 2.6, 2, 19, 6, 18, 9, 11, 14, 6, 19, 8, 18, 12 }, { "l", 2.2, 9, 20, 22, 20 }, { "l", 2.2, 13, 16, 21, 16 } },
	Abyss = { { "o", 12, 12, 9.4, 2 }, { "o", 12, 12, 5.6, 2 }, { "d", 12, 12, 2 } },
	Leviathan = { { "l", 2.8, 3, 20, 8, 20, 11, 15, 8, 10, 11, 5, 17, 5 }, { "d", 18, 6, 2.8 }, { "l", 2, 15, 13, 21, 13 }, { "l", 2, 14, 18, 21, 18 } },
	Upheaval = { { "l", 2.4, 2, 20, 6, 10, 9, 17, 12, 3, 15, 17, 18, 10, 22, 20 }, { "l", 2, 2, 21, 22, 21 } },
	Mountainfall = { { "l", 2.6, 3, 4, 21, 4, 16, 9, 12, 16, 8, 9, 3, 4 }, { "l", 2.2, 3, 21, 21, 21 }, { "l", 2, 4, 13, 4, 17 }, { "l", 2, 20, 13, 20, 17 } },
	Colossus = { { "l", 2.4, 5, 9, 5, 18, 9, 21, 16, 21, 19, 17, 19, 8, 5, 8 }, { "l", 2, 9.6, 8, 9.6, 13 }, { "l", 2, 14.4, 8, 14.4, 13 }, { "l", 2.4, 5, 4, 19, 4 } },
	Tempest = { { "l", 2.6, 3, 4, 21, 4 }, { "l", 2.6, 5, 8.6, 19, 8.6 }, { "l", 2.6, 8, 13, 17, 13 }, { "l", 2.6, 9, 17.4, 14, 17.4 }, { "l", 2.6, 11, 21.4, 12, 21.4 } },
	Skybreaker = { { "l", 2.8, 12, 21, 12, 4 }, { "l", 2.8, 6, 9, 12, 3, 18, 9 }, { "l", 2.2, 2, 14, 8, 14 }, { "l", 2.2, 16, 14, 22, 14 } },
	StormEye = { { "l", 2.2, 1.6, 12, 7, 6.6, 12, 5, 17, 6.6, 22.4, 12, 17, 17.4, 12, 19, 7, 17.4, 1.6, 12 }, { "o", 12, 12, 3.4, 2.2 } },
	Bot = { { "l", 2.2, 4, 8, 20, 8, 20, 20, 4, 20, 4, 8 }, { "d", 9, 13, 1.7 }, { "d", 15, 13, 1.7 }, { "l", 2, 12, 8, 12, 4 }, { "d", 12, 3, 1.6 } },
}
Icon.SHAPES = SHAPES

local function put(parent: Instance, x: number, y: number, w: number, h: number, turn: number, color: Color3, z: number): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint, f.BorderSizePixel = Vector2.new(0.5, 0.5), 0
	f.Position, f.Size, f.Rotation = UDim2.fromScale(x / 24, y / 24), UDim2.fromScale(w / 24, h / 24), turn
	f.BackgroundColor3, f.BackgroundTransparency, f.ZIndex = color, 0, z
	local round = Instance.new("UICorner")
	round.CornerRadius, round.Parent = UDim.new(0.5, 0), f
	f.Parent = parent
	return f
end
-- `px` = drawn size on the screen before any UIScale, needed for the thickness of circles.
function Icon.draw(parent: Instance, id: string, color: Color3, px: number, z: number?): Frame
	local host = Instance.new("Frame")
	host.Name, host.BackgroundTransparency, host.Size, host.BorderSizePixel, host.ZIndex = "Icon", 1, UDim2.fromScale(1, 1), 0, z or 1
	host.Parent = parent
	for _, s in SHAPES[id] or {} do
		local kind = s[1]
		if kind == "l" then
			local w = s[2]
			for i = 3, #s - 3, 2 do
				local x1, y1, x2, y2 = s[i], s[i + 1], s[i + 2], s[i + 3]
				local dx, dy = x2 - x1, y2 - y1
				put(host, (x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + w, w, math.deg(math.atan2(dy, dx)), color, z or 1)
			end
		elseif kind == "d" then
			put(host, s[2], s[3], s[4] * 2, s[4] * 2, 0, color, z or 1)
		else
			local f = put(host, s[2], s[3], s[4] * 2, s[4] * 2, 0, color, z or 1)
			f.BackgroundTransparency = 1
			local line = Instance.new("UIStroke")
			line.Color, line.Thickness = color, s[5] * px / 24
			if kind == "c" then
				local g = Instance.new("UIGradient")
				g.Rotation = s[6]
				g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.49, 0), NumberSequenceKeypoint.new(0.51, 1), NumberSequenceKeypoint.new(1, 1) })
				g.Parent = line
			end
			line.Parent = f
		end
	end
	return host
end
function Icon.clear(parent: Instance)
	local old = parent:FindFirstChild("Icon")
	if old then old:Destroy() end
end
return Icon
