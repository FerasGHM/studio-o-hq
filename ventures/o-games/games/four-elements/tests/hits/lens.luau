--!nocheck
-- What stands right in front of the camera: how much of the picture is filled by a body so close to the
-- lens that nothing can be made out, and whether a face that a shot is made for can be seen at all.
-- Works from the joints alone, so it is the same in Studio and in the pretend Roblox.
--   Lens.look(cf, fov, models, face?) -> share of the picture 0 to 1, whose body, face hidden by whom?
local Lens = {}
local NEAR = 3 -- studs from the lens
local V = Vector3 or require("@lune/roblox").Vector3
-- joint, part it carries, the part it hangs on, pivot, middle of the part at rest, half its size
local BODY = {
	{ "Root", "LowerTorso", nil, V.new(0, -1, 0), V.new(0, -0.8, 0), V.new(1, 0.2, 0.5) },
	{ "Waist", "UpperTorso", "LowerTorso", V.new(0, -0.6, 0), V.new(0, 0.2, 0), V.new(1, 0.8, 0.5) },
	{ "Neck", "Head", "UpperTorso", V.new(0, 1, 0), V.new(0, 1.6, 0), V.new(0.6, 0.6, 0.6) },
}
for side, x in { Right = 1, Left = -1 } do
	for _, b in {
		{ "Shoulder", "UpperArm", "UpperTorso", V.new(x, 0.8, 0), V.new(1.5 * x, 0.4, 0), V.new(0.5, 0.6, 0.5) },
		{ "Elbow", "LowerArm", side .. "UpperArm", V.new(1.5 * x, 0, 0), V.new(1.5 * x, -0.4, 0), V.new(0.5, 0.5, 0.5) },
		{ "Wrist", "Hand", side .. "LowerArm", V.new(1.5 * x, -0.85, 0), V.new(1.5 * x, -1, 0), V.new(0.5, 0.15, 0.5) },
		{ "Hip", "UpperLeg", "LowerTorso", V.new(0.5 * x, -1, 0), V.new(0.5 * x, -1.5, 0), V.new(0.5, 0.6, 0.5) },
		{ "Knee", "LowerLeg", side .. "UpperLeg", V.new(0.5 * x, -2, 0), V.new(0.5 * x, -2.5, 0), V.new(0.5, 0.6, 0.5) },
	} do
		b[1], b[2] = side .. b[1], side .. b[2]
		table.insert(BODY, b)
	end
end
-- Where each part of a body stands in its pose: part.cf * mid is its middle.
local function boxes(model, out, who, short)
	local root = model.HumanoidRootPart.CFrame
	local still = (root - root.Position) * (root - root.Position):Inverse()
	local at = {} -- how each part has moved from its rest
	for n, b in BODY do
		if short and n > 3 then break end -- the spine and the head only
		local part = model:FindFirstChild(b[2])
		local joint = part and part:FindFirstChild(b[1])
		if not joint or not joint.Transform then continue end
		local hung = if b[3] then at[b[3]] else root
		if not hung then continue end
		at[b[2]] = hung * (joint.Transform + b[4]) * (still - b[4]) -- turned about its pivot
		table.insert(out, { cf = at[b[2]], mid = b[5], half = b[6], who = who, part = b[2] })
	end
end
Lens.boxes = boxes
-- Studs along `way` from `from` until it enters the box, or nil.
local function enters(box, from, way)
	local o, d = box.cf:PointToObjectSpace(from) - box.mid, box.cf:VectorToObjectSpace(way)
	local a, b = -math.huge, math.huge
	for _, k in { "X", "Y", "Z" } do
		local h = box.half[k]
		if math.abs(d[k]) < 1e-6 then if math.abs(o[k]) > h then return nil end; continue end
		local p, q = (-h - o[k]) / d[k], (h - o[k]) / d[k]
		if p > q then p, q = q, p end
		a, b = math.max(a, p), math.min(b, q)
	end
	return if a <= b and b > 0 then math.max(a, 0) else nil
end
function Lens.look(cf, fov, models, face)
	local list = {}
	for i, m in models do
		if (m.HumanoidRootPart.Position - cf.Position).Magnitude < 14 and m.UpperTorso.LocalTransparencyModifier < 1 then boxes(m, list, i) end
	end
	local th = math.tan(math.rad(fov) / 2)
	local full, by = 0, {}
	for x = -4, 4 do
		for y = -2, 2 do
			local way = cf:VectorToWorldSpace(V.new(x / 4.5 * th * 16 / 9, y / 2.5 * th, -1).Unit)
			local best, who = NEAR, nil
			for _, b in list do local t = enters(b, cf.Position, way); if t and t < best then best, who = t, b.who end end
			if who then full += 1; by[who] = (by[who] or 0) + 1 end
		end
	end
	local most, whose = 0, nil
	for i, n in by do if n > most then most, whose = n, i end end
	local hidden
	if face then
		local head
		for _, b in list do if b.who == face and b.part == "Head" then head = b end end
		if head then
			local to = head.cf * head.mid - cf.Position
			for _, b in list do
				if b == head then continue end
				local t = enters(b, cf.Position, to.Unit)
				if t and t < to.Magnitude - 0.6 then hidden = b.who end
			end
		end
	end
	return full / 45, whose, hidden
end
return Lens
