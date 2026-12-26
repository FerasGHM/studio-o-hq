--!nocheck
-- Pictures of the looks as a sheet:  lune run tests/shop/look.luau dances out.json Bow Flex ...
--                                    THREE=... node tests/shop/look.mjs out.json out.png
local process, rbx = require("@lune/process"), require("@lune/roblox")
local Stand = require("./stand")
local V3, CF = rbx.Vector3, rbx.CFrame
local what, file = process.args[1], process.args[2]
local names = {}
for i = 3, #process.args do table.insert(names, process.args[i]) end
local list = {}
local function eyeOf(cf, back, up, side) return (cf * CF.new(side or -2.2, up or 4.2, -(back or 9.5))).Position end
if what == "dances" then
	for _, name in names do
		local s = Stand.new()
		local at = CF.new(0, 0, 0)
		local m = s.body("Me", at)
		s.w.workspace.CurrentCamera.CFrame = CF.new(0, 5, -12)
		local Play, Dances = s.w.load("client/looks/Play"), s.w.load("client/looks/Dances")
		local d = Dances[name]
		assert(d, name)
		Play.start(m, name, "Fire")
		-- One picture a little after each key, at most six.
		local times = {}
		for _, k in d.keys do table.insert(times, k.t) end
		while #times > 6 do table.remove(times, #times // 2 + 1) end
		for i, t in times do
			s.pass(math.max(1 / 30, t - (times[i - 1] or 0)))
			table.insert(list, { name .. " " .. string.format("%.1f", t), s.picture(eyeOf(at, 10.5), V3.new(0, 2.9, 0)) })
		end
		for _ = #times + 1, 6 do table.insert(list, { "", s.picture(eyeOf(at, 200), V3.new(0, 500, 0)) }) end
		for _, x in s.w.warnings do print(name, x) end
	end
	Stand.new().sheet(file, list, 6, 250, 270)
elseif what == "trails" then
	-- Walking past from right to left, and one quick step at the end.
	for _, name in names do
		local s = Stand.new()
		local m = s.body("Me", CF.new(9, 0, 0) * CF.Angles(0, math.pi / 2, 0))
		s.w.workspace.CurrentCamera.CFrame = CF.new(0, 5, -12)
		local t = s.w.load("client/looks/Trails").put(m, name)
		local speed = 16
		s.move = function(dt)
			local r = m.HumanoidRootPart
			r.CFrame += V3.new(-speed * dt, 0, 0)
			r.AssemblyLinearVelocity = V3.new(-speed, 0, 0)
			t.step(true, dt)
		end
		s.pass(0.9)
		table.insert(list, { name, s.picture(V3.new(0, 4.6, -11.5), V3.new(-1.5, 2.2, 0)) })
		for _, x in s.w.warnings do print(name, x) end
	end
	Stand.new().sheet(file, list, 4, 420, 260)
elseif what == "auras" then
	for _, name in names do
		local s = Stand.new()
		local m = s.body("Me", CF.new())
		s.w.workspace.CurrentCamera.CFrame = CF.new(0, 5, -12)
		local a = s.w.load("client/looks/Auras").put(m, name, "Water")
		local t = 0
		s.move = function(dt) t += dt; a.step(t, dt) end
		for _, v in { { 1.6, -2, 1 }, { 1.3, -7.5, 1 }, { 1.2, 0, -1 } } do
			s.pass(v[1])
			table.insert(list, { name, s.picture(V3.new(v[2], 4.4, -10 * v[3]), V3.new(0, 3.2, 0)) })
		end
		for _, x in s.w.warnings do print(name, x) end
	end
	Stand.new().sheet(file, list, 3, 380, 330)
elseif what == "finishers" then
	for _, name in names do
		local s = Stand.new()
		local w = s.w
		local a, b = s.body("Winner", CF.new(0, 0, 4)), s.body("Loser", CF.new(0, 0, -2) * CF.Angles(0, math.pi, 0), rbx.Color3.fromRGB(150, 70, 80))
		local cam = w.workspace.CurrentCamera
		cam.CFrame = CF.new(14, 5, 0)
		local F, D = w.load("client/looks/Finishers"), w.load("client/fx/Director")
		assert(F.play(name, a, b, 0), name)
		s.move = function(dt)
			local at = b.HumanoidRootPart.Position
			cam.CFrame = D.frame(cam.CFrame, { me = a.HumanoidRootPart.Position, foe = at, dir = V3.new(0, 0, -1), side = V3.new(1, 0, 0), gap = 6, origin = V3.zero }, dt)
		end
		for i, step in { 0.75, 0.4, 0.4, 0.4, 0.4, 0.35 } do
			s.pass(step)
			table.insert(list, { name .. " " .. i, s.picture(cam.CFrame.Position, (cam.CFrame * CF.new(0, 0, -10)).Position) })
		end
		for _, x in w.warnings do print(name, x) end
	end
	Stand.new().sheet(file, list, 6, 330, 230)
elseif what == "themes" then
	-- One row for each: the same three moves, a moment after they land. "Fire" by itself is the standard look.
	local MOVES = { Fire = { "FlareBurst", "CinderKick", "CometDrive" }, Water = { "Geyser", "TideWhip", "Undertow" }, Earth = { "Pillar", "StoneShot", "Quake" }, Air = { "GustPalm", "Crescent", "Downburst" } }
	for _, name in names do
		local element = name
		for _, l in Stand.new().w.load("shared/content/Looks").List do if l.id == name then element = string.match(l.place, ":(%w+)$") end end
		for _, move in MOVES[element] do
			local s = Stand.new()
			local w = s.w
			local m = s.body("Me", CF.new(0, 0, 4))
			w.workspace.CurrentCamera.CFrame = CF.lookAt(V3.new(17, 7, 4), V3.new(0, 3, -4))
			local P, Epic = w.load("client/fx/Palette"), w.load("client/fx/Epic")
			w.load("client/fx/Looks")
			if name ~= element then P.wear(m, element, w.load("client/looks/Themes").All[name]) end
			local root = m.HumanoidRootPart
			P.with(m, element, function()
				local cf = CF.lookAt(root.Position, root.Position + V3.new(0, 0, -1))
				if not Epic.contact(move, false, { cf = cf, foot = cf - V3.new(0, 3, 0), model = m, root = root, element = element }) then w.load("client/fx/MoveFx").contact(move, false, root) end
				w.load("client/fx/Grand").motes(cf * CF.new(0, 0.5, -3), element, 14, 20, 60, 1.1) -- as Show does when a move lands
			end)
			for _, t in { 0.2, 0.25 } do
				s.pass(t)
				table.insert(list, { name .. " " .. move, s.picture(V3.new(17, 7, 4), V3.new(0, 3, -4)) })
			end
			for _, x in w.warnings do print(name, x) end
		end
	end
	Stand.new().sheet(file, list, 6, 330, 230)
end
