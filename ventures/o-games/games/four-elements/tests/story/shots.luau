--!nocheck
-- Plays a chapter in the pretend Roblox and keeps moments of it for tests/story/shots.mjs: every part with its
-- colour, the camera, and what is written on the screen. Shapes only, no materials, sounds or particles.
--   lune run tests/story/shots.luau <folder> <width> <height> Ash1 [skill 3 to 6]
--   THREE=<folder with npm three>/node_modules/three node tests/story/shots.mjs <folder>
local fs, process, serde, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local Place, Play, screen = require("./place"), require("./world"), require("../match/screen")
local folder, wide, high, id = process.args[1], tonumber(process.args[2]), tonumber(process.args[3]), process.args[4]
local V3 = roblox.Vector3
local wanted: { [string]: number } = {} -- moment -> seconds until its picture
local taken: { [string]: boolean } = {}
local s
local function want(name, wait) if not taken[name] and not wanted[name] then wanted[name] = wait end end
s = Play.open({
	chapter = id, element = "Fire", table = if id == "Trial" then require("./trial") else nil, screen = roblox.Vector2.new(wide, high),
	save = function(d) if id ~= "Prologue" then d.story.done.Prologue = 1; d.story.temples = { "Water", "Earth" } end end,
	watch = function(kind, info)
		if kind == "chapter" then want("title", 1)
		elseif kind == "telegraph" then want("mark-" .. info.shape.kind, info.delay * 0.7)
		elseif kind == "step" then want("step" .. info.n, 3); want("later" .. info.n, 7)
		elseif kind == "bossbar" and info.phase > 1 then want("phase" .. info.phase, 1)
		elseif kind == "lesson" then want("lesson-" .. info.step, 0.5)
		elseif kind == "end" then want("result", 3) end
	end,
})
Play.drive(s, 1, tonumber(process.args[5]) or 6)
local function shoot(name)
	local w = s.w
	local list = {}
	Place.shapes(list, w.workspace)
	local root = w.me.Character.HumanoidRootPart
	local cam = w.workspace.CurrentCamera
	local cf = cam.CFrame
	if cam.CameraType == roblox.Enum.CameraType.Custom then
		local at = root.Position
		cf = roblox.CFrame.lookAt(at - root.CFrame.LookVector * 16 + V3.new(0, 7, 0), at + V3.new(0, 2, 0))
	end
	local chapter = s.now and s.now.chapter
	local ground = nil
	if chapter and chapter.ground then
		ground = {}
		for z = 1, 30 do for x = 1, 30 do table.insert(ground, chapter.ground(x, z)) end end
	end
	fs.writeFile(folder .. "/" .. id .. "-" .. name .. ".json", serde.encode("json", { parts = list, camera = { cf:GetComponents() }, ground = ground, wide = wide, high = high, html = screen(w, wide, high) }))
end
local from = os.clock()
while os.clock() - from < 50 and not taken.result and #s.w.errors == 0 do
	s.w.run(0.1)
	for name, left in table.clone(wanted) do
		wanted[name] = left - 0.1
		if left <= 0 then wanted[name] = nil; taken[name] = true; shoot(name) end
	end
end
print(s.w.errors[1] or "ok", s.now.n)
process.exit(0)
