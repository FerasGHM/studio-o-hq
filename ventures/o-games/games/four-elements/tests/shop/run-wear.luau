--!nocheck
-- Who wears what, and when: the server says it, the lobby shows it, a fight shows only what belongs there, and
-- the shop's try-on stage leaves everything as it was. Pretend Roblox: tests/shop/stand.luau.
local C = require("../lib/check")
local Stand = require("./stand")
local rbx = require("@lune/roblox")
local V3, CF = rbx.Vector3, rbx.CFrame

-- A place with players in it: names -> bodies. The first one is this device's.
local function place(names, settings)
	local s = Stand.new()
	local w = s.w
	w.warnings = {}
	local save = { settings = settings or {}, elements = { "Water" }, looks = { worn = {}, owned = { Flex = true }, emotes = { "Wave", "Flex", "Sit" }, numbers = {} }, passes = {} }
	w.fake["client/common/Save"] = { data = function() return save end, call = function(...) s.asked = { ... } return true end }
	local Players = w.game:GetService("Players")
	local people = {}
	for i, name in names do
		local p = if i == 1 then w.player else w.make("Player", name)
		p.UserId, p.DisplayName = i, name
		if i > 1 then p.Parent = Players end
		p.Character = s.body(name, CF.new(i * 6, 0, 0))
		people[i] = p
	end
	w.workspace.CurrentCamera.CFrame = CF.new(0, 6, 16)
	return s, w, people, save
end
local function wears(w, id, worn) w.remotes.Looks.OnClientEvent:Fire(id, worn) end
local function inkOf(w, model, e) return w.load("client/fx/Palette").of(e, model) end

---------------------------------------------------------------- The lobby
do
	local s, w, p = place({ "Ann", "Ben" })
	local Looks = w.load("client/looks/Looks")
	Looks.start(true)
	wears(w, 2, { ["theme:Fire"] = "SolarFlare", trail = "Petals", aura = "FrostStagAura", title = "Founder", vip = "on" })
	wears(w, 1, { ["theme:Fire"] = "NoSuchTheme", trail = "NoSuchTrail" })
	s.pass(1)
	local ben = p[2].Character
	C.that("a theme sent by the server is worn", Looks.theme(ben, "Fire") == "SolarFlare" and inkOf(w, ben, "Fire") ~= inkOf(w, p[1].Character, "Fire"))
	C.that("a title and VIP stand over the head", ben.Head:FindFirstChild("Tag") ~= nil and ben.Head.Tag:FindFirstChild("Crown") ~= nil and not p[1].Character.Head:FindFirstChild("Tag"))
	local function flying() for _, d in ben.HumanoidRootPart:GetDescendants() do if d.ClassName == "ParticleEmitter" and d.Enabled and string.find(d.Texture, "Square") then return true end end return false end
	local before = flying()
	ben.HumanoidRootPart.AssemblyLinearVelocity = V3.new(16, 0, 0)
	s.pass(0.5)
	C.that("the trail shows while walking", not before and flying())
	ben.HumanoidRootPart.AssemblyLinearVelocity = V3.zero
	s.pass(0.5)
	C.that("and rests when its owner does", not flying())
	w.remotes.Lobby.OnClientEvent:Fire("emote", { userId = 2, id = "Flex" })
	s.pass(0.3)
	C.that("everyone sees an emote", w.load("client/looks/Play").now(ben))
	wears(w, 2, { vip = "off" })
	s.pass(3)
	C.that("what is taken off goes", Looks.theme(ben, "Fire") == nil and not ben.Head:FindFirstChild("Tag") and #w.load("client/looks/Props").folder:GetChildren() == 0, #w.load("client/looks/Props").folder:GetChildren())
	local new = s.body("BenAgain", CF.new(3, 0, 3))
	wears(w, 2, { ["theme:Air"] = "RoseWind" })
	p[2].Character = new
	p[2].CharacterAdded:Fire(new)
	C.that("a new body is dressed again", Looks.theme(new, "Air") == "RoseWind")
	C.that("nothing goes wrong in the lobby", #w.warnings == 0, w.warnings[1])
end

---------------------------------------------------------------- The elements over every head
do
	local s, w, p = place({ "Ann", "Ben" })
	local Looks, Halo = w.load("client/looks/Looks"), w.load("client/looks/Halo")
	Looks.start(true)
	wears(w, 1, { elements = "Water" })
	wears(w, 2, { elements = "Fire,Water,Earth,Air", title = "Founder" })
	s.pass(1.5)
	local ann, ben = p[1].Character, p[2].Character
	local function count(m) return if Halo.on[m] then #Halo.on[m].orbs else 0 end
	C.that("one orb for each element owned", count(ann) == 1 and count(ben) == 4, count(ann) .. " " .. count(ben))
	local low, high, wide, seen = 99, -99, 0, {}
	for _ = 1, 40 do
		s.pass(0.1)
		for i, o in Halo.on[ben].orbs do
			local at = o.parts[1].CFrame.Position - ben.Head.CFrame.Position
			low, high, wide = math.min(low, at.Y), math.max(high, at.Y), math.max(wide, V3.new(at.X, 0, at.Z).Magnitude)
			seen[i] = (seen[i] or V3.zero) + at
		end
	end
	C.that("they circle just above the head, under the name", low > 0.7 and high < 1.15 and wide < 1.4, string.format("%.2f %.2f %.2f", low, high, wide))
	wears(w, 1, { elements = "Water,Fire" })
	s.pass(0.5)
	C.that("a new element joins at once", count(ann) == 2)
	ben.Head.LocalTransparencyModifier = 1
	s.pass(0.1)
	C.that("a hidden body hides them", Halo.on[ben].orbs[1].parts[1].Size.Magnitude < 0.03)
	ben.Head.LocalTransparencyModifier = 0
	w.workspace.CurrentCamera.CFrame = CF.new(0, 6, 80)
	s.pass(0.5)
	local calm = true
	for _, o in Halo.on[ben].orbs do for _, x in o.parts do if x:FindFirstChildOfClass("ParticleEmitter") then calm = false end end end
	C.that("far away they are plain balls", calm and count(ben) == 4)
	w.workspace.CurrentCamera.CFrame = CF.new(0, 6, 300)
	s.pass(0.5)
	C.that("and farther still there are none", next(Halo.on) == nil)
	w.workspace.CurrentCamera.CFrame = CF.new(0, 6, 16)
	s.pass(0.5)
	ben.Parent = nil
	s.pass(2)
	C.that("who leaves takes them along", count(ben) == 0 and count(ann) == 2 and #w.warnings == 0, w.warnings[1])
end
---------------------------------------------------------------- The lobby's show stage
do
	local s, w = place({ "Ann" })
	local Rules, Showcase = w.load("shared/content/Market"), w.load("client/looks/Showcase")
	local stage = w.make("Folder", "Stage")
	stage.Parent = w.workspace
	local kids = #w.workspace:GetDescendants()
	local empty, wide, wrong = {}, {}, {}
	for _, i in Rules.Items do
		if not Rules.drawn(i) or not (i.look or i.id == "vip") then continue end
		local cf = CF.new(0, 2, 0) * CF.Angles(0, 1, 0)
		local stop = Showcase.put(i, cf, stage)
		s.pass(0.2)
		local m = stage:FindFirstChildOfClass("Model")
		if not m then table.insert(empty, i.id) else
			for _ = 1, 25 do
				s.pass(0.1)
				local at = cf:PointToObjectSpace(m.HumanoidRootPart.CFrame.Position)
				if V3.new(at.X, 0, at.Z).Magnitude > 3.2 or math.abs(at.Y - 3) > 0.2 then table.insert(wide, i.id); break end
			end
		end
		stop()
		s.pass(2.5)
		if #w.warnings > 0 then table.insert(wrong, i.id .. ": " .. w.warnings[1]); table.clear(w.warnings) end
	end
	C.that("every item can stand on a pedestal", #empty == 0, table.concat(empty, " "))
	C.that("and stays on it", #wide == 0, table.concat(wide, " "))
	C.that("without an error", #wrong == 0, wrong[1])
	C.that("and leaves nothing behind", #w.workspace:GetDescendants() <= kids + 2, #w.workspace:GetDescendants() - kids)
	local stop = Showcase.put(Rules.ById.vip, CF.new(), stage)
	s.pass(0.3)
	w.workspace.CurrentCamera.CFrame = CF.new(0, 6, 300)
	s.pass(0.3)
	C.that("far away nothing is drawn", stage:FindFirstChildOfClass("Model") == nil)
	stop()
end

---------------------------------------------------------------- A match
local function fight(settings, mode, wins, more)
	local s, w, p, save = place({ "Ann", "Ben", "Cleo" }, settings)
	local Looks = w.load("client/looks/Looks")
	Looks.start()
	wears(w, 1, { ["theme:Water"] = "Glacier", finisher = "Statue", pose = "ArmsCrossed", trail = "GoldKoi", aura = "Harmony", title = "Founder" })
	wears(w, 2, { ["theme:Fire"] = "DragonLantern", finisher = "Bubble" })
	wears(w, 3, { ["theme:Air"] = "Thunderhead" })
	local info = { you = 1, mode = mode, wins = wins, rounds = 3, origin = V3.zero, fighters = {
		{ id = 1, team = 1, userId = 1, name = "Ann", model = p[1].Character, elements = { "Water" } },
		{ id = 2, team = 2, userId = 2, name = "Ben", model = p[2].Character, elements = { "Fire" } },
		{ id = 3, team = 1, userId = 3, name = "Cleo", model = p[3].Character, elements = { "Air" } },
		{ id = 4, team = 2, name = "Trainee", model = s.body("Trainee", CF.new(0, 0, -8)), elements = { "Earth" } },
	} }
	for k, v in more or {} do info[k] = v end
	local Bus = w.load("shared/api/Bus")
	Bus.fire("fight", "start", info)
	return s, w, p, info, Looks, w.load("client/fx/Show"), Bus
end
do
	local s, w, p, info, Looks, Show, Bus = fight({}, "2v2", { 2, 0 })
	local ann, ben = p[1].Character, p[2].Character
	s.pass(0.5)
	C.that("themes are worn by both sides", Looks.theme(ann, "Water") == "Glacier" and Looks.theme(ben, "Fire") == "DragonLantern")
	local Props = w.load("client/looks/Props").folder
	C.that("no aura, title or companion in a fight", #Props:GetChildren() == 0 and not ann.Head:FindFirstChild("Tag"))
	Show.dashed(ann)
	s.pass(0.2)
	local out = #Props:GetChildren()
	s.pass(3)
	C.that("a trail shows behind a dash, and only then", out > 0 and #Props:GetChildren() == 0, out .. " " .. #Props:GetChildren())
	C.that("a round that does not win the match has no finisher", not Show.finisher({ id = 1, from = 2, last = true }, ben, ann, 0))
	C.that("nor does falling by one's own hand", not Show.finisher({ id = 1, from = 1, last = true }, ann, ann, 0))
	C.that("the blow that wins it does", Show.finisher({ id = 2, from = 1, last = true }, ann, ben, 0) == true)
	s.pass(2.6)
	C.that("the loser's body is taken over", ben.Head.LocalTransparencyModifier == 1)
	Bus.fire("fight", "end", { won = true, wins = { 3, 0 } })
	local results = w.make("ScreenGui", "Results")
	results.Parent = w.gui
	s.pass(1)
	local cam = w.workspace.CurrentCamera
	local seen = cam.CFrame:PointToObjectSpace(ann.HumanoidRootPart.Position)
	C.that("the winner poses beside the results", w.load("client/looks/Play").now(ann) and seen.Z < -8 and seen.X < -4, tostring(seen))
	C.that("with aura and title", #Props:GetChildren() > 0 and ann.Head:FindFirstChild("Tag") ~= nil)
	-- Emotes beside the results.
	local Play, lobby = w.load("client/looks/Play"), w.remotes.Lobby.OnClientEvent
	local function inView(m) local p = cam.CFrame:PointToObjectSpace(m.HumanoidRootPart.Position); return p.Z < -8 and p.Z > -15 and p.X < -4 and p.X > -12 end
	local bar = results:FindFirstChild("Emotes")
	C.that("the wheel's emotes stand beside the results, without sitting down", bar ~= nil and bar.List:FindFirstChild("Emote_Flex") ~= nil and bar.List:FindFirstChild("Emote_Wave") ~= nil and not bar.List:FindFirstChild("Emote_Sit"))
	bar.Open.Activated:Fire()
	bar.List.Emote_Flex.Activated:Fire()
	C.that("one tap asks the server, and closes the list", s.asked[1] == "emote" and s.asked[2] == "Flex" and not bar.List.Visible)
	lobby:Fire("emote", { userId = 2, id = "Flex" })
	s.pass(0.5)
	C.that("the loser's body comes back for an emote and takes the stage", ben.Head.LocalTransparencyModifier == 0 and Play.now(ben) and not Play.now(ann) and inView(ben))
	s.pass(4.5)
	C.that("then the winner stands there again", Play.now(ann) and not Play.now(ben) and inView(ann))
	local played
	local animator = ann.Humanoid:FindFirstChildOfClass("Animator") or w.make("Animator")
	animator.Parent = ann.Humanoid
	animator.LoadAnimation = function(_, a) return { Play = function() played = a.AnimationId end, Stop = function() end } end
	lobby:Fire("emote", { userId = 1, id = "Wave" })
	s.pass(0.5)
	C.that("the free ones are Roblox's own", played == "rbxassetid://507770239" and inView(ann) and not Play.now(ann), tostring(played))
	lobby:Fire("emote", { userId = 3, id = "Spin" })
	s.pass(0.5)
	p[3].Character.Parent = nil
	s.pass(0.5)
	C.that("someone who leaves in the middle gives the stage back", Play.now(ann) and inView(ann))
	p[3].Character.Parent = w.workspace
	results:Destroy()
	s.pass(4)
	C.that("and all of it goes with the results", not w.load("client/looks/Play").now(ann) and not ann.Head:FindFirstChild("Tag") and cam.CameraType.Name == "Custom")
	lobby:Fire("emote", { userId = 1, id = "Flex" })
	s.pass(0.3)
	C.that("nor is there an emote once the results are gone", not Play.now(ann))
	Bus.fire("fight", "start", info)
	s.pass(0.5)
	lobby:Fire("emote", { userId = 1, id = "Flex" })
	C.that("nor in a fight", not Play.now(ann))
	s.pass(2)
	C.that("the next fight finds every body whole", ben.Head.LocalTransparencyModifier == 0 and #Props:GetChildren() == 0, #Props:GetChildren())
	C.that("nothing goes wrong in a fight", #w.warnings == 0, w.warnings[1])
end
do
	local _, _, p, _, Looks = fight({ standardLooks = true }, "2v2", { 0, 0 })
	C.that("standard looks: opponents show the usual effects, your side its own", Looks.theme(p[2].Character, "Fire") == nil and Looks.theme(p[1].Character, "Water") == "Glacier" and Looks.theme(p[3].Character, "Air") == "Thunderhead")
	local _, _, q, _, _, Show = fight({}, "brawl", { 0, 0 })
	C.that("Brawl has no finishers", not Show.finisher({ id = 2, from = 1, last = true }, q[1].Character, q[2].Character, 0))
	local _, _, r, _, _, Story = fight({}, nil, nil)
	C.that("nor has the story", not Story.finisher({ id = 2, from = 1, last = true }, r[1].Character, r[2].Character, 0))
end
do -- time ran out and the other side won; nobody struck last
	local s, w, p, _, _, _, Bus = fight({}, "duel", { 0, 2 })
	Bus.fire("fight", "end", { won = false, wins = { 0, 3 } })
	w.make("ScreenGui", "Results").Parent = w.gui
	s.pass(1)
	local at = w.workspace.CurrentCamera.CFrame:PointToObjectSpace(p[2].Character.HumanoidRootPart.Position)
	C.that("without a last blow the winning side still stands there", at.Z < -8 and at.X < -4 and at.X > -12, tostring(at))
	C.that("nothing goes wrong then", #w.warnings == 0, w.warnings[1])
end

do -- the fight buttons make room for a finisher, and only for that
	for _, wins in { { 2, 0 }, { 0, 0 } } do
		local s, w, _, info, _, Show = fight({}, "duel", wins)
		local Hud, watching = w.load("client/common/Hud"), false
		Hud.watching = function(on) watching = on end
		Hud.banner = function() end
		Show.open(info)
		Show.event({ type = "ko", id = 2, from = 1, last = true })
		s.pass(0.5)
		C.that(if wins[1] == 2 then "the fight buttons are put away for a finisher" else "but stay between rounds", watching == (wins[1] == 2) and #w.warnings == 0, w.warnings[1])
	end
end
do -- Brawl: the podium
	local s, w, p, _, _, _, Bus = fight({}, "brawl", { 0, 0 })
	Bus.fire("fight", "end", { top = { 2, 1, 4 }, rows = {}, wins = { 0, 0 } })
	local results = w.make("ScreenGui", "Results")
	results.Parent = w.gui
	s.pass(0.5)
	local Play, lobby = w.load("client/looks/Play"), w.remotes.Lobby.OnClientEvent
	C.that("on the podium there is an emote button too", results:FindFirstChild("Emotes") ~= nil)
	lobby:Fire("emote", { userId = 1, id = "Flex" })
	lobby:Fire("emote", { userId = 3, id = "Flex" })
	s.pass(0.5)
	C.that("those on it play theirs, those beside it are not in the picture", Play.now(p[1].Character) and not Play.now(p[3].Character))
	s.pass(5)
	C.that("and pose again afterwards", Play.now(p[1].Character) and #w.warnings == 0, w.warnings[1])
end

---------------------------------------------------------------- The try-on stage
do
	local s, w, p = place({ "Ann" })
	local Rules, Tryon = w.load("shared/content/Market"), w.load("client/looks/Tryon")
	local cam = w.workspace.CurrentCamera
	cam.CameraType = rbx.Enum.CameraType.Custom
	local home = w.make("ScreenGui", "Home")
	home.Enabled, home.Parent = true, w.gui
	local items = {}
	for _, i in Rules.Items do if Tryon.can(i) then table.insert(items, i) end end
	local was, closed = cam.CFrame, 0
	local parts = #w.workspace:GetDescendants()
	Tryon.open(items, 1, function(i) return i.name, nil end, function() closed += 1 end)
	C.that("the lobby's buttons step aside", home.Enabled == false and p[1].Character.HumanoidRootPart.Anchored == true)
	local empty, wrong, far = {}, {}, 0
	local rest_ = w.steps.Tryon
	w.steps.Tryon = function(dt) rest_(dt); far = math.max(far, (cam.CFrame.Position * V3.new(1, 0, 1)).Magnitude) end
	for n, i in items do
		s.pass(if n % 6 == 0 or i.look and i.look.place == "finisher" then 4 else 1.4)
		local bodies = 0
		for _, m in w.workspace.Tryon:GetChildren() do if m.ClassName == "Model" then bodies += 1 end end
		local bar = w.gui.Tryon.Bar
		if bodies == 0 or bar.Go.Text ~= i.name or bar.Look.Text ~= i.name then table.insert(empty, i.id) end
		if #w.warnings > 0 then table.insert(wrong, i.id .. " " .. w.warnings[1]); w.warnings = {} end
		bar.Next.Activated:Fire()
	end
	C.that("every look on sale can be tried on (" .. #items .. ")", #empty == 0, table.concat(empty, " "))
	C.that("the camera never goes behind the stage's wall", far < Tryon.WALL - 1 and far > 20, far)
	C.that("without an error", #wrong == 0, wrong[1])
	-- The test version's third answer: a price beside the button, or alone.
	Tryon.open(items, 9, function(i) return "Wear", (if i.id == "vip" then nil else function() end), "249", function() Tryon.tell("paying " .. i.id) end end, function() end)
	local bar = w.gui.Tryon.Bar
	local both = bar.Buy.Visible and bar.Go.Visible
	bar.Buy.Activated:Fire()
	local told, asked = bar.Says.Text, "paying " .. items[9].id
	while bar.Look.Text ~= "VIP" do bar.Next.Activated:Fire() end
	C.that("a price stands beside the wear button and does its own thing", both and told == asked, told)
	C.that("alone where there is nothing to wear", bar.Buy.Visible and not bar.Go.Visible)
	Tryon.close()
	s.pass(6)
	C.that("afterwards everything is as it was", closed == 1 and cam.CFrame == was and home.Enabled and not p[1].Character.HumanoidRootPart.Anchored and not w.gui:FindFirstChild("Tryon") and not w.workspace:FindFirstChild("Tryon"))
	local rest = #w.workspace:GetDescendants() - parts
	C.that("and nothing is left behind", rest <= 2, rest)
end
C.done()
