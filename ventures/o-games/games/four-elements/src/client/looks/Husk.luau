--!strict
-- A copy of a body as it stands now, clothes and all, held by hand: turned to stone, blown away, taken apart.
--   local h = Husk.of(model); h.set(CFrame of the root); h.coat(color, material, clear?); h.clear(0 to 1); h.stop()
local Husk = {}
export type Bit = { p: BasePart, at: CFrame, clear: number }
export type Husk = { model: Model, home: CFrame, bits: { Bit }, set: (CFrame) -> (), coat: (Color3, Enum.Material, number?, Bit?) -> (), clear: (number) -> (), stop: () -> () }

function Husk.of(model: Model, parent: Instance): Husk?
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return nil end
	local was = model.Archivable
	model.Archivable = true
	local copy = model:Clone()
	model.Archivable = was
	if not copy then return nil end
	copy.Name = "Husk"
	-- Where each part stands now; a copy's joints would forget the pose, so they go.
	local home = root.CFrame
	local places: { [string]: { CFrame } } = {}
	local function key(p: Instance): string return p.Name .. "/" .. (if p.Parent then p.Parent.Name else "") end
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			local k = if p.Parent == model then p.Name .. "/Husk" else key(p)
			places[k] = places[k] or {}
			table.insert(places[k], p.CFrame)
		end
	end
	local bits: { Bit } = {}
	for _, d in copy:GetDescendants() do
		if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("AnimationConstraint") or d:IsA("Constraint") or d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Light") or d:IsA("Highlight") or d:IsA("BillboardGui") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("Humanoid") then
			d.EvaluateStateMachine, d.RequiresNeck, d.DisplayDistanceType = false, false, Enum.HumanoidDisplayDistanceType.None
		elseif d:IsA("BasePart") then
			local list = places[key(d)]
			local cf = list and table.remove(list, 1)
			d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch, d.LocalTransparencyModifier = true, false, false, false, 0
			if cf then d.CFrame = cf end
			if d.Name == "HumanoidRootPart" then d.Transparency = 1 end
			if d.Transparency < 1 then table.insert(bits, { p = d, at = home:ToObjectSpace(d.CFrame), clear = d.Transparency }) end
		elseif d:IsA("Decal") then
			(d :: any).LocalTransparencyModifier = 0
		end
	end
	copy.Parent = parent
	return {
		model = copy, home = home, bits = bits,
		set = function(cf) for _, b in bits do b.p.CFrame = cf * b.at end end,
		coat = function(color, material, clear, only)
			for _, b in if only then { only } else bits do
				for _, d in b.p:GetChildren() do if d:IsA("Decal") or d:IsA("SurfaceAppearance") then d:Destroy() elseif d:IsA("SpecialMesh") then d.TextureId = "" end end
				if b.p:IsA("MeshPart") then b.p.TextureID = "" end
				b.p.Color, b.p.Material = color, material
				if clear then b.clear = clear; b.p.Transparency = clear end
			end
			if not only then for _, d in copy:GetChildren() do if d:IsA("Clothing") or d:IsA("ShirtGraphic") then d:Destroy() end end end
		end,
		clear = function(k)
			for _, b in bits do
				b.p.Transparency = b.clear + (1 - b.clear) * k
				for _, d in b.p:GetChildren() do if d:IsA("Decal") then d.Transparency = k end end
			end
		end,
		stop = function() copy:Destroy() end,
	}
end
return Husk
