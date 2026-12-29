--!nocheck
-- Every look on the list is really drawn: it starts, shows something, and leaves nothing behind. Themes only
-- repaint. Who wears what, and when, follows the server and the fight. Pretend Roblox: tests/shop/stand.luau.
local C = require("../lib/check")
local Stand = require("./stand")
local rbx = require("@lune/roblox")
local V3, CF = rbx.Vector3, rbx.CFrame
local List = require("../../src/shared/content/Looks")
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }
local function of(kind) local out = {}; for _, l in List.List do if string.match(l.place, "^%w+") == kind then table.insert(out, l) end end return out end
local function join(t) return table.concat(t, " ") end

---------------------------------------------------------------- Each look by itself
do
	local s = Stand.new()
	local Looks = s.w.load("client/looks/Looks")
	local missing = {}
	for _, l in List.List do if l.ready ~= Looks.drawn(l) then table.insert(missing, l.id) end end
	C.that("every look that can be tried on or worn is drawn", #missing == 0, join(missing))
end
-- The shop's pictures: a drawing, or for poses and emotes the player's own body, whole and in the pose.
do
	local s = Stand.new()
	s.w.player.Character = s.body("Me", CF.new(40, 0, 7))
	local Picture, Rules = s.w.load("client/looks/Picture"), s.w.load("shared/content/Market")
	local none, broken = {}, {}
	for _, i in Rules.Items do
		if i.off then continue end
		local holder = s.w.make("Frame", i.id)
		holder.Parent = s.w.gui
		Picture.draw(holder, i, 100)
		s.pass(0.1)
		local shape, view = holder:FindFirstChild("Shape"), holder:FindFirstChild("Body")
		if shape and #shape:GetDescendants() < 2 or not shape and not view then table.insert(none, i.id) end
		if i.look and (i.look.place == "pose" or i.look.place == "emote") and not view then table.insert(none, i.id .. " has no body") end
		for _, p in if view then view:GetDescendants() else {} do
			if not p:IsA("BasePart") or p.Name == "HumanoidRootPart" then continue end
			local at = view.CurrentCamera.CFrame:PointToObjectSpace(p.CFrame.Position)
			local edge = -at.Z * math.tan(math.rad(20))
			if math.abs(at.Y) > edge or math.abs(at.X) > edge * 1.7 then table.insert(broken, i.id .. " " .. p.Name) end
		end
	end
	C.that("every item in the shop has a picture", #none == 0 and #s.w.warnings == 0, join(none) .. (s.w.warnings[1] or ""))
	C.that("bodies are whole and inside it", #broken == 0, join(broken))
end
-- What is left in the world after it is over.
local function count(s) local n = 0; for _, d in s.w.workspace:GetDescendants() do if d:IsA("BasePart") or d.ClassName == "ParticleEmitter" or d.ClassName == "Beam" or d.ClassName == "Trail" or d.ClassName == "Model" or d.ClassName == "BillboardGui" then n += 1 end end return n end
local bad, left, still = {}, {}, {}
local function trial(id, run)
	local s = Stand.new()
	s.w.workspace.CurrentCamera.CFrame = CF.new(0, 5, -14)
	local m = s.body("Me", CF.new())
	s.pass(0.1)
	local before = count(s)
	local most = run(s, m, before)
	if most <= before then table.insert(still, id) end
	if count(s) > before then table.insert(left, id .. " +" .. count(s) - before) end
	if #s.w.warnings > 0 then table.insert(bad, id .. ": " .. s.w.warnings[1]) end
end
local moved = {}
for _, kind in { "pose", "emote" } do
	for _, l in of(kind) do
		if l.from == "free" then continue end
		trial(l.id, function(s, m, before)
			local Play = s.w.load("client/looks/Play")
			local rest = {}
			for _, p in m:GetChildren() do if p:IsA("BasePart") then rest[p.Name] = p.CFrame end end
			Play.start(m, l.id, "Water")
			local far = 0
			for _ = 1, 6 do
				s.pass(0.4)
				for name, cf in rest do far = math.max(far, (m[name].Position - cf.Position).Magnitude) end
			end
			if far < 0.3 then table.insert(moved, l.id) end
			local n = count(s)
			Play.stop(m)
			s.pass(3)
			local off = 0
			for name, cf in rest do off = math.max(off, (m[name].Position - cf.Position).Magnitude) end
			if off > 0.01 then table.insert(left, l.id .. " keeps its pose") end
			return math.max(n, before + 1)
		end)
	end
end
C.that("every win pose and emote moves the body", #moved == 0, join(moved))
for _, l in of("trail") do
	trial(l.id, function(s, m)
		local t = s.w.load("client/looks/Trails").put(m, l.id)
		s.move = function(dt) m.HumanoidRootPart.CFrame += V3.new(-16 * dt, 0, 0); t.step(true, dt) end
		s.pass(1)
		local n = count(s)
		s.move = nil
		t.stop()
		s.pass(4)
		return n
	end)
end
for _, l in of("aura") do
	trial(l.id, function(s, m)
		local a, t = s.w.load("client/looks/Auras").put(m, l.id, "Fire"), 0
		s.move = function(dt) t += dt; a.step(t, dt) end
		s.pass(3)
		local n = count(s)
		s.move = nil
		a.stop()
		s.pass(4)
		return n
	end)
end
for _, l in of("title") do
	trial(l.id, function(s, m)
		local off = s.w.load("client/looks/Tags").put(m, "Somebody", l.id, true)
		local n = count(s)
		off()
		return n
	end)
end
local slow = {}
for _, l in of("finisher") do
	trial(l.id, function(s, m)
		local foe = s.body("Loser", CF.new(0, 0, -5))
		s.pass(0.1)
		local F = s.w.load("client/looks/Finishers")
		if not F.play(l.id, m, foe, 0) then table.insert(bad, l.id .. " did not play") end
		s.pass(1)
		local n = count(s)
		-- 2.6 seconds is what the fight screen waits before the results.
		if F.All[l.id].time > 2.3 then table.insert(slow, l.id) end
		s.pass(18)
		F.free()
		s.pass(1.5)
		if (foe.Head.LocalTransparencyModifier or 0) ~= 0 then table.insert(left, l.id .. " leaves the loser hidden") end
		foe:Destroy()
		return n
	end)
end
C.that("every finisher is over before the results", #slow == 0, join(slow))
C.that("nothing goes wrong while a look is drawn", #bad == 0, join(bad))
C.that("every look adds something to see", #still == 0, join(still))
C.that("and takes all of it away again", #left == 0, join(left))

---------------------------------------------------------------- Themes repaint and never reshape
local MOVES = { Fire = { "EmberRush", "FlareBurst", "CinderKick", "CometDrive" }, Water = { "TideWhip", "Geyser", "Slipstream", "Undertow" }, Earth = { "StoneShot", "Pillar", "Quake", "FaultLine" }, Air = { "GustPalm", "Skystep", "Crescent", "Downburst" } }
-- Everything one move creates, in order, without its colours: size, place, time.
local function film(element, id, theme)
	local s = Stand.new()
	local w = s.w
	local q = 77
	w.env.math = setmetatable({ random = function(a, b)
		q = q * 48271 % 2147483647
		local r = q / 2147483647
		return if b then a + math.floor(r * (b - a + 1)) elseif a then 1 + math.floor(r * a) else r
	end }, { __index = math })
	local m = s.body("Me", CF.new(0, 0, 4))
	w.workspace.CurrentCamera.CFrame = CF.lookAt(V3.new(24, 9, 4), V3.new(0, 3, -4))
	local P, Epic = w.load("client/fx/Palette"), w.load("client/fx/Epic")
	w.load("client/fx/Looks")
	if theme then P.wear(m, element, if theme == "empty" then {} else w.load("client/looks/Themes").All[theme]) end
	local root, parts, colors = m.HumanoidRootPart, {}, {}
	P.with(m, element, function()
		local cf = CF.lookAt(root.Position, root.Position + V3.new(0, 0, -1))
		if not Epic.contact(id, false, { cf = cf, foot = cf - V3.new(0, 3, 0), model = m, root = root, element = element }) then w.load("client/fx/MoveFx").contact(id, false, root) end
	end)
	for _ = 1, 5 do
		s.pass(0.12)
		for _, p in w.workspace:GetDescendants() do
			-- Wind is mostly ribbons: they show the theme as well as solid pieces do.
			if p:IsA("Beam") and p.Color then
				for _, x in p.Color.Keypoints do table.insert(colors, string.format("%.2f%.2f%.2f", x.Value.R, x.Value.G, x.Value.B)) end
				continue
			end
			if not p:IsA("BasePart") or not p.Size or (p.Transparency or 0) >= 1 or p:IsDescendantOf(m) then continue end
			local c = p.CFrame
			table.insert(parts, string.format("%s %.2f %.2f %.2f at %.1f %.1f %.1f", p.ClassName, p.Size.X, p.Size.Y, p.Size.Z, c.X, c.Y, c.Z))
			local k = p.Color or rbx.Color3.new()
			table.insert(colors, string.format("%.2f%.2f%.2f", k.R, k.G, k.B))
		end
	end
	table.sort(parts)
	return parts, table.concat(colors), w.warnings
end
local reshaped, same, wrong, changed = {}, {}, {}, {}
for _, e in ELEMENTS do
	for _, id in MOVES[e] do
		local plain, paint = film(e, id)
		local empty, emptyPaint = film(e, id, "empty")
		if join(plain) ~= join(empty) or paint ~= emptyPaint then table.insert(changed, id) end
		for _, l in of("theme") do
			if string.match(l.place, ":(%w+)$") ~= e then continue end
			local parts, colors, warnings = film(e, id, l.id)
			if table.concat(parts, "\n") ~= table.concat(plain, "\n") then table.insert(reshaped, l.id .. "/" .. id) end
			if colors == paint and paint ~= "" then table.insert(same, l.id .. "/" .. id) end
			if #warnings > 0 then table.insert(wrong, l.id .. "/" .. id .. " " .. warnings[1]) end
		end
	end
end
C.that("without a theme nothing changes", #changed == 0, join(changed))
C.that("a theme keeps every shape, size, place and moment", #reshaped == 0, join(reshaped))
C.that("a theme can be seen on every move", #same == 0, join(same))
C.that("and none of them fails", #wrong == 0, join(wrong))

do -- names of sounds, and prices that keep their promise: only the 399 and the limited ones bring new sounds
	local s = Stand.new()
	local Themes, Sfx = s.w.load("client/looks/Themes").All, require("@lune/fs").readFile("src/client/fx/Sfx.luau")
	local unknown, promise = {}, {}
	for _, l in of("theme") do
		local t = Themes[l.id]
		for from, to in t.swap or {} do for _, n in { from, to[1] } do if not string.find(Sfx, "\n\t" .. n .. " = ") then table.insert(unknown, l.id .. ":" .. n) end end end
		if (t.swap ~= nil) ~= (l.robux == 399) or not t.mote then table.insert(promise, l.id) end
	end
	C.that("themes only use sounds the game has", #unknown == 0, join(unknown))
	C.that("the dearer themes bring sounds, all bring particles", #promise == 0, join(promise))
end
C.done()
