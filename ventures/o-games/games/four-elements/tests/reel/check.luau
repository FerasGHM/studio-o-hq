--!nocheck
-- Runs the takes on the pretend Roblox: lune run tests/reel/check.luau [beginning of a take's name]
-- Says which moves landed, how often each fighter is inside the upright picture, and every error.
local process = require("@lune/process")
local World = require("../match/roblox")
local R = require("@lune/roblox")
local only = process.args[1] or ""
local w = World.new({ seed = 3, screen = R.Vector2.new(1080, 1920), studio = true })
w.workspace:SetAttribute("Only", only)
local lines = {}
for _, side in { w.server, w.client } do side.env.print = function(...) table.insert(lines, table.concat({ ... }, " ")) end end
w.player("P1", { id = 101, ["local"] = true })
local cam = w.workspace.CurrentCamera
local takes = {}
w.each(function()
	local pink = w.me.PlayerGui:FindFirstChild("ReelMark")
	if not pink then return end
	local m = {}
	for _, x in w.workspace:GetChildren() do if x.ClassName == "Model" and x:GetAttribute("FighterId") then m[x:GetAttribute("FighterId")] = x.HumanoidRootPart end end
	if m[1] and m[2] and w.session and w.session.live then
		local id = w.takeId
		takes[id] = takes[id] or { n = 0, a = 0, b = 0, size = 0 }
		local t = takes[id]
		t.n += 1
		local tan = math.tan(math.rad(cam.FieldOfView) / 2)
		for k, root in { a = m[1], b = m[2] } do
			local p = cam.CFrame:PointToObjectSpace(root.Position)
			local z = -p.Z
			if z > 0.5 and math.abs(p.X / z) < tan * 9 / 16 and math.abs(p.Y / z) < tan then t[k] += 1; t.size += 5.5 / z / tan / 2 / 2 end
		end
	end
end)
local make = w.server.load("server/fight/Session")
local new = make.new
make.new = function(a, b, o) w.session = new(a, b, o); w.takeId = o.info.reel; return w.session end
w.boot("reel/server/Reel.server", "reel/client/Reel.client")
w.run(900, function() return w.workspace:GetAttribute("ReelDone") end)
for _, l in lines do
	for row in string.gmatch(l, "[^\n]+") do
		if string.find(row, "|move|") or string.find(row, "|cine|") or string.find(row, "|ko|") or string.find(row, "ALL DONE") or string.find(row, "|chase|") or string.find(row, "|cut") then
			if not string.find(row, "brawl") then print(row) end
		end
	end
end
for id, t in takes do print(string.format("%-24s %5d frames, hero in picture %3d%%, opponent %3d%%, height of a body %2d%%", id, t.n, t.a / t.n * 100, t.b / t.n * 100, t.size / math.max(1, t.a + t.b) * 100)) end
for _, e in w.errors do print("ERROR " .. string.sub(e, 1, 700)) end
for i, e in w.warnings do if i < 12 then print("WARNING " .. string.sub(e, 1, 400)) end end
