--!nocheck
-- The Story place as a whole, server and one player's screens, in the pretend Roblox of tests/match:
-- a test player walks, fights and works the devices through the real controls until the chapter is won.
--   lune run tests/story/run_place.luau [Prologue | Ash1 | ...]
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Play = require("./world")
local Pupil = require("./pupil")
local passed, failed = 0, 0
local function check(name, good, more)
	if good then passed += 1; print("ok    " .. name .. (if more then "  [" .. tostring(more) .. "]" else "")) else failed += 1; print("FAIL  " .. name .. (if more then "  [" .. tostring(more) .. "]" else "")) end
end
local V3 = roblox.Vector3

-- Joins the learning test player to somebody's controls. i = which person.
local function drive(s, i, level)
	local p = s.people[i]
	local brain = Pupil.new(level or 6, function() return math.random() end)
	local host = { bosses = {} }
	local down = false
	local function press(kind, value) s.w.says(p, "Press", kind, value) end
	brain.host = host
	s.w.each(function(dt)
		local stage = s.now
		if not stage or stage.over or not p.Character then return end
		host.stage, host.fight = stage, stage.fight
		host.half = if stage.chapter.ground then (stage.chapter.reach or 52) + 4 else nil
		local f = stage.players[i]
		if not f then return end
		local hum = p.Character.Humanoid
		if f.state == "dead" then hum:Move(V3.zero); return end
		local out = brain:input(stage.fight, f, nil, dt)
		local x, z = out.moveX, out.moveZ
		if stage.step.ride then -- sideways and up become the stick's two directions
			local _, dx, dz = require("../../src/shared/story/Course").point(stage.step.route, stage.riders[f.id].s)
			local a, b = out.steer or 0, out.climb or 0
			x, z = -dz * a + dx * b, dx * a + dz * b
		end
		local go = V3.new(x, 0, z)
		hum:Move(if go.Magnitude > 1 then go.Unit else go)
		if i ~= 1 then s.w.says(p, "Steer", math.clamp(x, -1, 1), math.clamp(z, -1, 1), out.faceX, out.faceZ) end
		if i == 1 or true then
			if out.faceX and (out.faceX ~= 0 or out.faceZ ~= 0) then local r = p.Character.HumanoidRootPart; r.CFrame = roblox.CFrame.lookAt(r.Position, r.Position + V3.new(out.faceX, 0, out.faceZ)) end
		end
		if out.jump and hum.FloorMaterial ~= roblox.Enum.Material.Air then hum:ChangeState(roblox.Enum.HumanoidStateType.Jumping) end
		if (out.guard == true) ~= down then down = out.guard == true; press("guard", down) end
		if out.strike then press("strike", true) end
		if out.dash then press("dash", true) end
		if out.skill then press("skill", out.skill) end
		if out.ult then press("ult", true) end
		if out.swap then press("swap", if type(out.swap) == "number" then out.swap else 1) end
	end)
end
local function count(root, name)
	local n = 0
	for _, d in root:GetDescendants() do if d.Name == name then n += 1 end end
	return n
end
local function clean(s, name)
	check(name .. ": nothing went wrong", #s.w.errors == 0, s.w.errors[1])
	check(name .. ": no complaints", #s.w.warnings == 0, s.w.warnings[1])
end
local function whole(o)
	local s = Play.open(o)
	local name = o.chapter
	for i = 1, o.people or 1 do drive(s, i, o.level) end
	local gui = s.w.me.PlayerGui
	local seen, most = {}, 0
	local ws = s.w.workspace
	local from = os.clock()
	for n = 1, (o.limit or 700) do
		s.w.run(1)
		for _, g in gui:GetChildren() do seen[g.Name] = true end
		if ws:FindFirstChild("StoryMarks") then most = math.max(most, #ws.StoryMarks:GetChildren()) end
		if ws:FindFirstChild("StoryCast") then for _, d in ws.StoryCast:GetChildren() do seen[d.Name] = true end end
		if s.said["end"] or #s.w.errors > 0 then break end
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
}
for name, fn in TESTS do if not only or only == name then fn() end end
print(passed .. " passed, " .. failed .. " failed")
if failed > 0 then process.exit(1) end
