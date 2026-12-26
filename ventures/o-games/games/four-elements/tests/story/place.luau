--!strict
-- Builds a chapter's map without Roblox Studio and checks it.
--   local bad, kit = Place.check(chapter)       problems, and the built map
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local Course = require("../../src/shared/story/Course")
local Place = {}
local HOME = "places/story/maps/"
local env: any = {
	Instance = roblox.Instance, Vector3 = roblox.Vector3, Vector2 = roblox.Vector2, CFrame = roblox.CFrame, Color3 = roblox.Color3, Enum = roblox.Enum, UDim2 = roblox.UDim2, UDim = roblox.UDim,
	NumberRange = roblox.NumberRange, NumberSequence = roblox.NumberSequence, NumberSequenceKeypoint = roblox.NumberSequenceKeypoint, ColorSequence = roblox.ColorSequence, ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
}
-- Just enough of the game for `require(ReplicatedStorage.Shared.x.Y)`: a path that ends at a file.
local function at(path: string): any return setmetatable({ path = path }, { __index = function(_, k) return at(path .. "/" .. k) end }) end
env.game = { GetService = function(_, _name) return at("src"):: any end } :: any
env.require = function(m: any) return require("../../" .. string.gsub(string.gsub(m.path, "Shared", "shared"), "^src/src", "src")) end :: any
local function load(path: string): any
	return luau.load(fs.readFile(HOME .. path .. ".luau"), { debugName = path, environment = env :: any, injectGlobals = true })()
end
function Place.build(chapter: any, element: string?): any
	return load("common/Kit").build(chapter, roblox.Vector3.new(0, 0, 0), load(chapter.map), element)
end
-- Is the point inside a part someone would bump into?
local function inside(p: any, x: number, y: number, z: number): boolean
	local v = p.CFrame:PointToObjectSpace(roblox.Vector3.new(x, y, z))
	return math.abs(v.X) < p.Size.X / 2 + 1 and math.abs(v.Y) < p.Size.Y / 2 and math.abs(v.Z) < p.Size.Z / 2 + 1
end
function Place.check(chapter: any, element: string?): ({ string }, any)
	local bad = {}
	local ok, k = pcall(Place.build, chapter, element)
	if not ok then return { chapter.id .. ": the map does not build: " .. tostring(k) }, nil end
	local walls = {}
	for _, p in k.model:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and p.Parent.Name ~= "Solids" then table.insert(walls, p) end
	end
	local function free(what: string, x: number, y: number, z: number)
		for _, p in walls do if inside(p, x, y + 3, z) then table.insert(bad, string.format("%s: %s at %d, %d, %d is inside a %s", chapter.id, what, x, y, z, p.Material.Name)); return end end
	end
	local course = Course.new(chapter.solids or {}, if chapter.ground then function() return 0 end else nil)
	for _, s in chapter.start do free("the start", s.x, s.y or course:floor(s.x, s.z, 0, 1e3) or 0, s.z) end
	for n, st in chapter.steps do
		local at = "step " .. n
		for _, s in st.spots or {} do free(at .. " safe spot", s.x, s.y, s.z) end
		for _, s in st.at or {} do free(at .. " start", s.x, s.y or course:floor(s.x, s.z, 0, 1e3) or 0, s.z) end
		for _, s in st.spawns or {} do free(at .. " spawn", s.x, s.y or course:floor(s.x, s.z, 0, 1e3) or 0, s.z) end
		if st.reach then free(at .. " goal", st.reach.x, st.reach.y or 0, st.reach.z) end
		if st.route and not st.ride then
			for s = 0, Course.length(st.route), 3 do
				local p = Course.point(st.route, s)
				free(at .. " route", p.x, p.y, p.z)
			end
		end
	end
	return bad, k
end

function Place.shapes(list: { any }, model: any, by: any?)
	for _, p in model:GetDescendants() do
		if not p:IsA("BasePart") or p.ClassName == "Terrain" or p.Transparency >= 1 then continue end
		local shape = if p.ClassName == "WedgePart" then "Wedge" elseif p.ClassName == "Part" and p.Shape then p.Shape.Name else "Block"
		local cf = if by then by * p.CFrame else p.CFrame
		table.insert(list, { shape = shape, size = { p.Size.X, p.Size.Y, p.Size.Z }, cf = { cf:GetComponents() }, color = { p.Color.R, p.Color.G, p.Color.B }, clear = p.Transparency, neon = p.Material ~= nil and p.Material.Name == "Neon" })
	end
end
function Place.save(id: string, what: any)
	if not fs.isDir("build") then fs.writeDir("build") end
	if not fs.isDir("build/places") then fs.writeDir("build/places") end
	fs.writeFile("build/places/" .. id .. ".json", serde.encode("json", what))
end
-- Builds a creature with the game's own code and puts it in a pose.
function Place.creature(body: any, pose: string, seconds: number?): any
	env.workspace = { BulkMoveTo = function(_, parts, cfs) for i, p in parts do p.CFrame = cfs[i] end end }
	env.Enum = setmetatable({ BulkMoveMode = { FireCFrameChanged = 0 } }, { __index = function(_, k) return (roblox.Enum :: any)[k] end })
	env.Vector3, env.CFrame = setmetatable({ zero = roblox.Vector3.new() }, { __index = roblox.Vector3 }) :: any, setmetatable({ identity = roblox.CFrame.new() }, { __index = roblox.CFrame }) :: any
	local Creature = luau.load(fs.readFile("src/client/story/Creature.luau"), { debugName = "Creature", environment = env :: any, injectGlobals = true })()
	local c = Creature.new(body, roblox.Instance.new("Folder"))
	c.t = 0
	c:pose({ pose }, 0.1)
	for _ = 1, math.floor((seconds or 1) * 30) do c:step(roblox.CFrame.new(), 1 / 30) end
	return c
end

return Place
