--!strict
-- Faces that fight. Roblox heads can move their eyes and mouth; the plain head also gets
-- small eyebrows and teeth, because without them it can only look calm.
local RunService = game:GetService("RunService")
local Anim = require(script.Parent.Anim)
local Face = {}
local PLAIN = "123480233606534" -- the mesh of Roblox's default head: it has no brows of its own
type Look = { brow: number, tilt: number, teeth: number, set: { [string]: number } }
local function look(brow: number, tilt: number, teeth: number, set: { [string]: number }): Look return { brow = brow, tilt = tilt, teeth = teeth, set = set } end
-- brow: height; tilt: inner end down (+) or up (-).
local LOOK = {
	fierce = look(0.41, 0.4, 0, { BrowLowerer = 1, Corrugator = 0.7, LipPresser = 0.5, LipCornerDown = 0.35, NoseWrinkler = 0.3, EyeClosed = 0.18 }),
	grit = look(0.39, 0.5, 1, { BrowLowerer = 1, Corrugator = 1, NoseWrinkler = 1, LipStretcher = 1, UpperLipRaiser = 0.8, LowerLipDepressor = 0.9, JawDrop = 0.1, EyeClosed = 0.28 }),
	roar = look(0.41, 0.55, 0, { BrowLowerer = 1, Corrugator = 1, NoseWrinkler = 1, JawDrop = 0.75, LipStretcher = 0.7, UpperLipRaiser = 0.7, LowerLipDepressor = 0.8 }),
	pain = look(0.4, -0.3, 0, { EyeClosed = 1, Corrugator = 1, InnerBrowRaiser = 0.6, NoseWrinkler = 0.8, JawDrop = 0.55, LipStretcher = 0.8, LowerLipDepressor = 0.6 }),
	dread = look(0.47, -0.35, 0, { EyeUpperLidRaiser = 1, InnerBrowRaiser = 1, OuterBrowRaiser = 0.8, JawDrop = 0.35, LipStretcher = 0.4 }),
	out = look(0.42, -0.1, 0, { EyeClosed = 0.95, JawDrop = 0.25, LipCornerDown = 0.4 }),
}
local HURT = { hurtR = true, hurtL = true, gut = true, launch = true, fly = true, broken = true, Limp = true, GustFold = true }
local SCREAM = { GustPalm = true, FireDoom = true, FireAscend = true, WaterPull = true, EarthSlam = true, EarthPunchR = true, EarthPunchL = true, AirKick = true, AirDive = true, Skybreaker = true, Mountainfall = true, Colossus = true }
local BOTH = { "BrowLowerer", "NoseWrinkler", "LipStretcher", "UpperLipRaiser", "LowerLipDepressor", "LipCornerDown", "LipCornerPuller", "EyeClosed", "InnerBrowRaiser", "OuterBrowRaiser", "EyeUpperLidRaiser" }
local ONE = { "Corrugator", "LipPresser", "JawDrop" }

type One = { head: BasePart?, controls: any, bits: { BasePart }, welds: { Weld }, brow: number, tilt: number, teeth: number, now: { [string]: number } }
local all: { [Model]: One } = {}
local function bit(o: One, head: BasePart, size: Vector3, color: Color3)
	local p = Instance.new("Part")
	p.Size, p.Color, p.Material = size, color, Enum.Material.SmoothPlastic
	p.CanCollide, p.CanQuery, p.CanTouch, p.Massless, p.CastShadow = false, false, false, true, false
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.Parent = head, p, p
	p.Parent = head
	table.insert(o.bits, p)
	table.insert(o.welds, w)
end
local function dress(model: Model, o: One)
	for _, b in o.bits do b:Destroy() end
	o.bits, o.welds = {}, {}
	local head = model:FindFirstChild("Head") :: BasePart?
	o.head = head
	o.controls = head and head:FindFirstChildOfClass("FaceControls")
	if head and head:IsA("MeshPart") and string.find(head.MeshId, PLAIN, 1, true) then
		local s = head.Size.Y / 1.18
		for _ = 1, 2 do bit(o, head, Vector3.new(0.27, 0.07, 0.07) * s, Color3.fromRGB(44, 30, 28)) end
		bit(o, head, Vector3.new(0.34, 0.085, 0.03) * s, Color3.fromRGB(244, 240, 232))
	end
end
function Face.attach(model: Model)
	Face.detach(model)
	local o: One = { bits = {}, welds = {}, brow = 0.42, tilt = 0.3, teeth = 0, now = {} }
	all[model] = o
	dress(model, o)
end
function Face.detach(model: Model)
	local o = all[model]
	all[model] = nil
	if o then for _, b in o.bits do b:Destroy() end end
end
local function moodOf(model: Model): Look
	local name, p = Anim.doing(model)
	if not name then return LOOK.fierce end
	if HURT[name] then return LOOK.pain end
	if name == "lie" then return LOOK.out end
	if name == "Dread" then return LOOK.dread end
	if name == "win" or name == "parry" or name == "land" or name == "rise" then return LOOK.fierce end
	if SCREAM[name] then return if p > 0.8 then LOOK.roar else LOOK.grit end
	if p < 1 then return LOOK.grit end
	return if p < 2 and not string.find(name, "Strike[123]") then LOOK.roar elseif p < 2 then LOOK.grit else LOOK.fierce
end
RunService:BindToRenderStep("Faces", Enum.RenderPriority.Character.Value + 5, function(dt)
	for model, o in all do
		if not model.Parent then all[model] = nil; continue end
		if not o.head or not o.head:IsDescendantOf(model) then dress(model, o) end
		local want = moodOf(model)
		local k = math.min(1, dt * 22)
		local c = o.controls
		if c then
			for _, n in BOTH do
				local v = (o.now[n] or 0) + ((want.set[n] or 0) - (o.now[n] or 0)) * k
				o.now[n], c["Left" .. n], c["Right" .. n] = v, v, v
			end
			for _, n in ONE do
				local v = (o.now[n] or 0) + ((want.set[n] or 0) - (o.now[n] or 0)) * k
				o.now[n], c[n] = v, v
			end
		end
		local head = o.head
		if head and #o.bits == 3 then
			local s = head.Size.Y / 1.18
			o.brow += (want.brow - o.brow) * k
			o.tilt += (want.tilt - o.tilt) * k
			o.teeth = want.teeth
			for i, side in { -1, 1 } do
				o.welds[i].C0 = CFrame.new(Vector3.new(side * 0.17, o.brow, -0.57) * s) * CFrame.Angles(0, -side * 0.12, side * o.tilt)
			end
			o.welds[3].C0 = CFrame.new(Vector3.new(0, -0.32, -0.59) * s)
			o.bits[3].Transparency = 1 - o.teeth
			for _, b in o.bits do b.LocalTransparencyModifier = head.LocalTransparencyModifier end
		end
	end
end)
return Face
