--!nocheck
-- What is said during a story fight never lies on a fight button, a health bar or the lesson's card, and both
-- fighters stand below it, on phones, tablets and desktops.
--   lune run tests/story/run_words.luau [camera]     camera: only the second half
local roblox = require("@lune/roblox")
local process = require("@lune/process")
local Play = require("./world")
local V2, V3 = roblox.Vector2, roblox.Vector3
local passed, failed = 0, 0
local function check(name, good, more)
	if good then passed += 1; print("ok    " .. name .. (if more then "  [" .. tostring(more) .. "]" else "")) else failed += 1; print("FAIL  " .. name .. (if more then "  [" .. tostring(more) .. "]" else "")) end
end
local NAMES = { "strike", "guard", "jump", "dash", "skill1", "skill2", "skill3", "ult", "Set1", "Set2" }
local function scale(o) local s = o:FindFirstChildOfClass("UIScale"); return if s then s.Scale else 1 end

-- The biggest an iPhone SE, a small Android, an iPhone 16 and a large phone leave free, a tablet and a desktop.
for _, size in if process.args[1] == "camera" then {} else { { 667, 375 }, { 640, 360 }, { 734, 372 }, { 814, 409 }, { 1024, 768 }, { 1280, 720 }, { 1920, 1080 } } do
	for _, sets in { 1, 2 } do
		for _, big in { 0, 1 } do
			local wide, high = size[1], size[2]
			local s
			s = Play.open({ chapter = "Prologue", screen = V2.new(wide, high), save = function(d)
				d.settings.controls = big
				if sets == 2 then
					d.slots = 2
					d.sets[2] = table.clone(d.sets[1])
				end
			end })
			local name = string.format("%dx%d, %d set%s%s", wide, high, sets, if sets > 1 then "s" else "", if big == 1 then ", big buttons" else "")
			s.w.run(4)
			if s.w.errors[1] or s.w.warnings[1] then print(s.w.errors[1], s.w.warnings[1]) end
			local gui = s.w.me.PlayerGui
			local Talk, Coach, Strings = s.w.client.load("client/story/Talk"), s.w.client.load("client/common/Coach"), {}
			for _, f in { "Story" } do
				for k, text in s.w.client.load("shared/content/Strings/" .. f) do if type(text) == "string" and k:match("^%u%w+%.") and #text > 8 then table.insert(Strings, { k, text }) end end
			end
			local pad = gui.FightHud.Pad
			local inner = pad:FindFirstChildOfClass("Frame")
			local k = scale(pad) * scale(inner)
			local buttons, has = {}, 0
			for _, n in NAMES do
				local b = inner:FindFirstChild(n)
				if b and b.Visible then
					has += 1
					local w, h = b.Size.X.Offset * k, b.Size.Y.Offset * k
					local x, y = wide + b.Position.X.Offset * k - w / 2, high + b.Position.Y.Offset * k - h / 2
					table.insert(buttons, { x, y, x + w, y + h, n })
				end
			end
			local wrong, lowest, said = {}, 0, 0
			for _, lesson in { false, true } do
				if lesson then Talk.message("lesson", { step = "escape", n = 6, of = 6, got = 0, need = 1 }) else Coach.close() end
				for _, line in Strings do
					if lesson and not line[1]:match("^Prologue%.[abc]$") then continue end -- what is said beside the only lesson
					Talk.clear()
					Talk.message("objective", { key = "story.Prologue.1" })
					if lesson then Talk.message("lesson", { step = "escape", n = 6, of = 6, got = 0, need = 1 }) end
					Talk.line({ key = "story." .. line[1], who = "mentor" })
					local story = gui:FindFirstChild("Story")
					local card, goal = story:FindFirstChild("Line"), story:FindFirstChild("Goal")
					said += 1
					local c = scale(card)
					local w = card.Size.X.Offset
					-- Words are broken as a screen would break them, with the letters a little wider than they are.
					local lines, at = 1, 0
					for word in line[2]:gmatch("%S+") do
						local long = #word * 10.6
						if at > 0 and at + 5 + long > w - 36 then lines += 1; at = 0 end
						at += long + (if at > 0 then 5 else 0)
					end
					local x, y = card.Position.X.Offset, card.Position.Y.Offset
					local box = { x, y, x + w * c, y + (36 + 23 * lines) * c }
					lowest = math.max(lowest, box[4])
					local others = table.clone(buttons)
					table.insert(others, { 0, 0, wide, 81, "bars" })
					if goal.Visible then table.insert(others, { goal.Position.X.Offset, goal.Position.Y.Offset, goal.Position.X.Offset + 330 * scale(goal), goal.Position.Y.Offset + 50, "goal" }) end
					local coach = gui:FindFirstChild("Coach")
					if coach then
						local f = coach:FindFirstChildOfClass("Frame")
						table.insert(others, { 24, 91, 24 + f.Size.X.Offset * scale(f), 91 + f.Size.Y.Offset * scale(f), "lesson" })
					end
					if not card.Visible then table.insert(wrong, line[1] .. " is not shown") end
					if box[1] < 0 or box[3] > wide then table.insert(wrong, line[1] .. " leaves the screen") end
					for _, o in others do if box[1] < o[3] and box[3] > o[1] and box[2] < o[4] and box[4] > o[2] then table.insert(wrong, line[1] .. (if lesson then " in a lesson" else "") .. " on " .. o[5]) end end
				end
			end
			check(name .. ": every line stands free", #wrong == 0 and has >= 7 and said > 300, if wrong[1] then #wrong .. ": " .. table.concat(wrong, ", ", 1, math.min(4, #wrong)) else string.format("%d lines, lowest at %.0f of %d", said, lowest, high))
			check(name .. ": nothing went wrong", #s.w.errors == 0, s.w.errors[1])
		end
	end
end
local allSeen, allHidden = 0, 0
-- How the bots fight differs from run to run, so a few moments may be hidden.
-- Both fighters are seen under the words and left of the buttons, in fights of every kind.
for _, id in { "Prologue", "Ash1", "Ash2", "Fire1", "Water1", "Earth1", "Air2", "Finale1" } do
	local wide, high = 734, 372
	local s = Play.open({ chapter = id, screen = V2.new(wide, high), save = function(d) if id ~= "Prologue" then d.story.done.Prologue = 1; d.story.temples = { "Water", "Earth" } end end })
	s.w.floorY = 0
	Play.drive(s, 1, 5)
	local gui, cam = s.w.me.PlayerGui, s.w.workspace.CurrentCamera
	local Cine, Camera, Director = s.w.client.load("client/fx/Cine"), s.w.client.load("client/fx/Camera"), s.w.client.load("client/fx/Director")
	local pair = nil -- the two bodies the fight's camera was last asked to show
	local fight = Camera.fight
	Camera.fight = function(me, foe, ...)
		pair = { me, foe }
		return fight(me, foe, ...)
	end
	local th = math.tan(math.rad(cam.FieldOfView) / 2)
	local up, calm, seen, hidden, worst = 0, 1, 0, 0, 0
	local from = os.clock()
	for _ = 1, 1500 do
		s.w.run(0.1)
		if s.said["end"] or os.clock() - from > 8 then break end
		local card = gui:FindFirstChild("Story") and gui.Story:FindFirstChild("Line")
		up = if card and card.Visible then up + 0.1 else 0
		local two = pair
		pair = nil
		calm = if Cine.active() or Director.busy() then 0 else calm + 0.1 -- a move's own shot frames what it wants to show, and then glides back
		if up < 1 or not two or calm < 1 then continue end
		seen += 1
		local free = true
		for _, root in two do
			local p = cam.CFrame:PointToObjectSpace(root.Position + V3.new(0, 1.5, 0))
			local low = card.Position.Y.Offset + 80 * scale(card)
			local y = high / 2 * (1 - p.Y / (-p.Z * th))
			if wide / 2 + p.X / (-p.Z * th) * high / 2 > 734 - 362 * 0.74 then free = false end -- behind the buttons
			if y < low then free = false; worst = math.max(worst, low - y) end
		end
		if not free then hidden += 1 end
	end
	allSeen += seen; allHidden += hidden
	-- One launch high into the air is a whole second in a short fight, so each chapter gets some room and all together little.
	check(id .. ": both fighters stand below the words", seen > 0 and hidden <= math.max(12, seen * 0.35), string.format("%d of %d moments hidden, by %.0f points at worst", hidden, seen, worst))
	check(id .. ": nothing went wrong", #s.w.errors == 0, s.w.errors[1])
end
check("in all the fights together the words are rarely in the way", allHidden <= allSeen * 0.08, string.format("%d of %d", allHidden, allSeen))
print(passed .. " passed, " .. failed .. " failed")
process.exit(if failed > 0 then 1 else 0)
