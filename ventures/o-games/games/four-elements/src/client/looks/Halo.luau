--!strict
-- The elements a player owns, as small orbs that always circle just above the head: in the lobby and in fights,
-- with nothing to wear or buy. They stay under the name and the health bar, and too small and steady for a move.
--   Halo.show(list)      list = { [body] = "Fire,Water" }: exactly these bodies have them from now on
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Palette = require(Client.fx.Palette)
local Props = require(script.Parent.Props)
local Halo = {}
local ORB, RING, UP, TURN = 0.4, 1.15, 0.95, 1.3 -- orb, radius of the circle, height above the head's middle, radians a second
local NEAR, FULL, FAR = 45, 8, 110 -- within NEAR the closest FULL bodies have living orbs, the others plain balls; none beyond FAR
local PLAIN = { Fire = Enum.Material.Neon, Water = Enum.Material.Neon, Earth = Enum.Material.Slate, Air = Enum.Material.Neon }
type On = { names: string, live: boolean, orbs: { Props.Thing }, since: number }
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Halo", workspace
local on: { [Model]: On } = {}
local want: { [Model]: string } = {}

local function plain(e: string): Props.Thing
	local o = Props.thing()
	o.add(Vector3.one * ORB * 0.8, CFrame.identity, if e == "Earth" then Color3.fromRGB(132, 108, 80) else Palette.of(e).ink[if e == "Air" then 1 else 3], PLAIN[e], Enum.PartType.Ball, if e == "Air" then 0.3 else 0)
	return o
end
local function off(model: Model)
	local o = on[model]
	if not o then return end
	for _, x in o.orbs do x.stop() end
	on[model] = nil
end
local function choose()
	local cam = workspace.CurrentCamera
	local list: { { m: Model, far: number } } = {}
	for m in want do
		local root = m.Parent and m:FindFirstChild("HumanoidRootPart") :: BasePart?
		local far = if root then (root.Position - cam.CFrame.Position).Magnitude else math.huge
		if far < FAR then table.insert(list, { m = m, far = far }) end
	end
	table.sort(list, function(a, b) return a.far < b.far end)
	local keep: { [Model]: boolean } = {}
	for i, x in list do
		keep[x.m] = true
		local o = on[x.m]
		local live = i <= FULL and x.far < (if o and o.live then NEAR + 8 else NEAR) -- not back and forth at the border
		if o and o.names == want[x.m] and o.live == live then continue end
		local since = if o and o.names == want[x.m] then o.since else os.clock()
		off(x.m)
		local orbs = {}
		for _, e in string.split(want[x.m], ",") do
			if not PLAIN[e] then continue end
			local o_ = if live then Props.orb(e, ORB) else plain(e)
			for _, p in o_.parts do p.Parent = folder end
			table.insert(orbs, o_)
		end
		on[x.m] = { names = want[x.m], live = live, orbs = orbs, since = since }
	end
	for m in on do if not keep[m] then off(m) end end
end
function Halo.show(list: { [Model]: string })
	want = list
	choose()
end
Halo.on = on
RunService.PreRender:Connect(function()
	for m, o in on do
		local head = m:FindFirstChild("Head") :: BasePart?
		if not head or not m.Parent then off(m); continue end
		local at = head.Position + Vector3.new(0, UP, 0)
		local t = os.clock() - o.since
		-- Whoever is hidden for a moment (coming back, a finisher) hides these too.
		local k = if head.LocalTransparencyModifier > 0.9 then 0 else math.min(1, t * 2)
		local r = if #o.orbs == 1 then RING * 0.7 else RING
		for i, x in o.orbs do
			local a = os.clock() * TURN + (i - 1) / #o.orbs * math.pi * 2
			x.set(CFrame.new(at + Vector3.new(math.cos(a) * r, math.sin(a * 2) * 0.08, math.sin(a) * r)) * CFrame.Angles(0, a, 0), k)
		end
	end
end)
return Halo
