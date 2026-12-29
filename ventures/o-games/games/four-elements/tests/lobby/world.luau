--!nocheck
-- One player's whole lobby client on the stand-in for Roblox, with a small server behind it that uses the
-- real save rules. Effects are left out; the fight rules, the screens and the scenery are the real files.
local Economy = require("../../src/shared/economy/Economy")
local Profile = require("../../src/shared/economy/Profile")
local Picks = require("../../src/shared/story/Picks")
local Testing = require("../../src/shared/content/Testing")
local World = {}

local JOINTS = { "UpperTorso", "LowerTorso", "Head", "RightUpperArm", "LeftUpperArm", "RightHand", "LeftHand" }
local function quietly() return setmetatable({}, { __index = function() return function() end end }) end

function World.new(R, o)
	o = o or {}
	local w = R.new({ touch = o.touch, view = o.view })
	w.called = {}
	if o.touch then w.game:GetService("UserInputService").PreferredInput = w.env.Enum.PreferredInput.Touch end
	-- Effects: only what the lobby asks them.
	w.fake["client/fx/Sfx"] = quietly()
	w.hits = 0
	local show = quietly()
	show.event = function(e) if e.type == "hit" or e.type == "beat" then w.hits += 1 end end
	w.fake["client/fx/Show"] = show
	w.onStage = {}
	w.fake["client/looks/Showcase"] = { put = function(item) table.insert(w.onStage, item.id); return function() end end }
	w.fake["client/fx/Cine"] = { active = function() return false end }
	w.quality = { level = o.detail or 2, calm = false, at = function(n) return (o.detail or 2) >= n end, n = function(n) return n end }
	w.fake["client/fx/Quality"] = w.quality
	-- Bodies move the way the rules push them, without real physics.
	w.fake["shared/body/Push"] = {
		attach = function() end, detach = function() end, active = function() return false end, group = function() end, aim = function() end,
		hit = function(m, x, _, z) local r = m.HumanoidRootPart; r.CFrame = r.CFrame + w.env.Vector3.new(x, 0, z) * 0.05 end,
	}
	local CF, V3 = w.env.CFrame, w.env.Vector3
	local function rig(name)
		local m = w.make("Model", name)
		local root = w.make("Part", "HumanoidRootPart")
		root.CFrame, root.Parent = CF.new(0, 4, 0), m
		m.PrimaryPart = root
		for _, j in JOINTS do local p = w.make("Part", j); p.CFrame, p.Size, p.Parent = root.CFrame, V3.new(1, 1, 1), m end
		local hum = w.make("Humanoid")
		w.make("Animator").Parent = hum
		hum.Parent = m
		return m
	end
	local rigs = w.make("Folder", "Rigs")
	rigs.Parent = w.game:GetService("ReplicatedStorage")
	rig("Body").Parent = rigs
	w.body = rig("Tester")
	w.body.Parent = w.workspace
	w.player.Character = w.body
	local floor = w.make("Part", "Floor")
	floor.Parent = w.workspace

	-- The server's side of the requests.
	w.save = nil
	Testing.open = o.testing == true
	if o.save then w.save = Profile.new("Fire"); if type(o.save) == "function" then o.save(w.save) end end
	local function view()
		local d = if w.save then Profile.view(Profile.copy(w.save)) else nil
		if d then d.botLevel = o.botLevel or Economy.botLevel(w.save) end
		return { data = d, unsaved = false }
	end
	w.answers = {
		hello = view,
		choose = function(e, picks, ult) w.save = w.save or Profile.new(e, picks, ult); return view() end,
		buy = function(item) -- as server/common/Saves does
			local kind, id = Economy.split(item)
			local good, why = Economy.buy(w.save, item, 1000)
			if good and kind == "element" then Picks.offer(w.save, id) end
			local v = view()
			if not good then v.why = why end
			return v
		end,
		setSave = function(slot, set) Economy.saveSet(w.save, slot, set); return view() end,
		test = function(on) Profile.test(w.save, on); return view() end,
		startOver = function() w.startedOver = (w.startedOver or 0) + 1; return true end,
		testSave = function(slot, set) Profile.testSave(w.save, slot, set); return view() end,
		setting = function(k, v) w.save.settings[k] = v; return true end,
		claim = function(e, two) if not Picks.claim(w.save, e, two) then return false end w.remotes.Profile.OnClientEvent:Fire(view()) return true end, -- as the server does: true, and the save by itself
		wear = view, play = function() return true end, pc = function() return true end, cancel = function() return true end, pad = function() return true end,
		party = function() return true end, chapter = function() return false end, guardian = function() return true end, times = function() return false end, emote = function() return true end,
	}
	w.invoke = function(name, ...)
		w.called[name] = (w.called[name] or 0) + 1
		w.last = { name, ... }
		return w.answers[name] and w.answers[name](...) or false
	end
	-- Which of the switched-off modes this test has on.
	for m, on in o.modes or {} do w.load("shared/content/Flags").modes[m] = on end
	function w.start()
		w.world = w.load("client/lobby/World")
		w.trial = w.load("client/lobby/Trial")
		w.run(w.load("client/lobby/Lobby").start)
	end
	-- Anything on the screen by its name.
	function w.find(name) return w.gui:FindFirstChild(name, true) end
	function w.seen(b)
		while b and b ~= w.gui do
			if b.Visible == false or b.Enabled == false then return false end
			b = b.Parent
		end
		return b ~= nil
	end
	function w.tap(name)
		local b = w.find(name)
		assert(b, "nothing called " .. name .. " to tap")
		assert(w.seen(b), name .. " is hidden")
		b.Activated:Fire()
	end
	return w
end
return World
