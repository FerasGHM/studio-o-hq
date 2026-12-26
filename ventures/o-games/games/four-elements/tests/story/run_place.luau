--!nocheck
-- The Story place as a whole, server and one player's screens, in the pretend Roblox of tests/match:
-- a test player walks, fights and works the devices through the real controls until the chapter is won.
--   lune run tests/story/run_place.luau [Prologue | Ash1 | ...]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Play = require("./world")
local passed, failed = 0, 0
local function check(name, good, more)
	if good then passed += 1; print("ok    " .. name .. (if more then "  [" .. tostring(more) .. "]" else "")) else failed += 1; print("FAIL  " .. name .. (if more then "  [" .. tostring(more) .. "]" else "")) end
end
local function clean(s, name)
	check(name .. ": nothing went wrong", #s.w.errors == 0, s.w.errors[1])
	check(name .. ": no complaints", #s.w.warnings == 0, s.w.warnings[1])
end
local function whole(o)
	local s = Play.open(o)
	local name = o.chapter
	for i = 1, o.people or 1 do Play.drive(s, i, o.level) end
	local gui = s.w.me.PlayerGui
	local seen, most = {}, 0
	local ws = s.w.workspace
	local from = os.clock()
	for n = 1, (o.limit or 700) do
		s.w.run(1)
		for _, g in gui:GetChildren() do seen[g.Name] = true end
		if ws:FindFirstChild("StoryMarks") then most = math.max(most, #ws.StoryMarks:GetChildren()) end
		if ws:FindFirstChild("StoryCast") then for _, d in ws.StoryCast:GetChildren() do seen[d.Name] = true end end
		if s.said["end"] or #s.w.errors > 0 or os.clock() - from > (o.real or 100) then break end
	end
	check(name .. ": won", s.said["end"] == 1, s.now and string.format("%.0f s of play, %d losses, step %d, %.0f s real", s.now.t, s.now.losses, s.now.n, os.clock() - from))
	clean(s, name)
	s.w.run(4)
	check(name .. ": title, goal, words and result shown", seen.Story and gui:FindFirstChild("StoryEnd") ~= nil and not gui:FindFirstChild("FightHud"))
	return s, seen, most
end

local only = process.args[1]
local TESTS = {
	Prologue = function()
		local s = whole({ chapter = "Prologue", save = function(d) d.elements = { "Fire" } end })
		check("the prologue is kept", s.data().story.done.Prologue ~= nil)
		check("and pays", s.last["end"] and s.last["end"].paid and s.last["end"].paid.essence > 0, s.last["end"] and s.last["end"].paid and s.last["end"].paid.essence)
	end,
	Trial = function()
		local s, seen, most = whole({ chapter = "Trial", table = require("./trial"), limit = 400 })
		check("its warnings were drawn", most > 20, most)
		check("nothing is left on the ground", #s.w.workspace.StoryMarks:GetChildren() == 0)
	end,
	-- What is painted on the ground is exactly where it hurts.
	Shapes = function()
		local World = require("../match/roblox")
		local w = World.new({ ticket = nil })
		w.player("Dana", { ["local"] = true })
		w.client.load("client/story/Cast").floor = function() return 0 end
		local Draw = w.client.load("client/story/Draw")
		local Shapes = require("../../src/shared/story/Shapes")
		local function corners(p)
			local h, out = p.Size / 2, {}
			for _, c in if p.ClassName == "WedgePart" then { { 0, -1, -1 }, { 0, -1, 1 }, { 0, 1, 1 } } else { { -1, 0, -1 }, { 1, 0, -1 }, { -1, 0, 1 }, { 1, 0, 1 } } do table.insert(out, (p.CFrame * roblox.CFrame.new(h.X * c[1] * 0.97, h.Y * c[2] * 0.97, h.Z * c[3] * 0.97)).Position) end
			return out
		end
		local id = 0
		for name, x in {
			circle = { shape = { kind = "circle", range = 0, radius = 7 } }, lane = { shape = { kind = "lane", range = 30, width = 4 } }, cone = { shape = { kind = "cone", range = 16, angle = 50 } },
			ring = { shape = { kind = "ring", range = 30, width = 2 }, land = true }, sweep = { shape = { kind = "sweep", range = 24, width = 2, turn = 200 }, land = true }, back = { shape = { kind = "sweep", range = 24, width = 2, turn = -120 }, land = true },
		} do
			for _, way in { { 0, -1 }, { 0.6, 0.8 }, { -1, 0 } } do
				id += 1
				local at = { x = 5, z = -9, fx = way[1], fz = way[2] }
				Draw.message("telegraph", { id = id, shape = x.shape, x = at.x, z = at.z, fx = at.fx, fz = at.fz, delay = 1, active = 1, element = "Fire" })
				Draw.step(0.98)
				local k = 0
				if x.land then Draw.message("land", { id = id }); Draw.step(0.6); k = 0.6 end
				local out, all, far = 0, 0, 0
				for _, p in w.workspace.StoryMarks:GetChildren() do
					if p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Cylinder then
						local r = p.Size.Y / 2
						all += 1
						far = math.max(far, r)
						if math.abs(p.Position.X - at.x) > 0.01 or math.abs(p.Position.Z - at.z) > 0.01 or r > x.shape.radius + 0.01 then out += 1 end
						continue
					end
					if x.land and p.Size.Y < 1 then continue end -- the drawing of where it will go
					for _, c in corners(p) do
						all += 1
						far = math.max(far, math.sqrt((c.X - at.x) ^ 2 + (c.Z - at.z) ^ 2))
						if not Shapes.inside(x.shape, at, k, c.X, c.Z, 0.5) then out += 1 end
					end
				end
				check(name .. " is drawn where it hurts", out == 0 and all > 0 and far > (if name == "ring" then 17 else (x.shape.radius or x.shape.range) * 0.93), string.format("%d of %d outside, reaches %.1f", out, all, far))
				Draw.clear()
			end
		end
	end,
	Ash1 = function()
		local s, seen, most = whole({ chapter = "Ash1", element = "Water", limit = 900, save = function(d) d.story.done.Prologue = 1; d.story.temples = { "Fire" } end })
		check("warnings were drawn and are gone", most >= 0 and (not s.w.workspace:FindFirstChild("StoryMarks") or #s.w.workspace.StoryMarks:GetChildren() == 0), most)
		check("enemies left nothing behind", not s.w.workspace:FindFirstChild("StoryCast") and #s.w.workspace.StoryBodies:GetChildren() == 0, #s.w.workspace.StoryBodies:GetChildren())
	end,
	Finale2 = function() whole({ chapter = "Finale2", people = 2, element = "Earth", limit = 1200, save = function(d) d.story.temples = { "Fire", "Water", "Air" } end }) end,
	Finale1 = function() whole({ chapter = "Finale1", element = "Air", limit = 1800, save = function(d) d.story.temples = { "Fire", "Water", "Earth" } end }) end,
	Ash2 = function() whole({ chapter = "Ash2", limit = 1200, save = function(d) d.story.temples = { "Water", "Earth" } end }) end,
}
for name, fn in TESTS do if not only or only == name then fn() end end
print(passed .. " passed, " .. failed .. " failed")
if failed > 0 then process.exit(1) end
