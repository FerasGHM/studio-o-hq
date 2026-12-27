--!nocheck
-- Writes what is on the screen as numbers, one file per screen, for drawing it without Roblox Studio.
--   lune run tests/lobby/pictures/screens <folder> [width] [height]
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local R = require("../roblox")
local rbx = require("@lune/roblox")
local Stand = require("../../shop/stand")
local World = require("../world")
local Saves = require("../saves")
local out, W, H = process.args[1], tonumber(process.args[2] or "1280"), tonumber(process.args[3] or "720")
fs.writeDir(out)

local function plain(v)
	local t = typeof(v)
	if t == "UDim2" then return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
	elseif t == "UDim" then return { v.Scale, v.Offset }
	elseif t == "Vector2" then return { v.X, v.Y }
	elseif t == "Color3" then return { math.round(v.R * 255), math.round(v.G * 255), math.round(v.B * 255) }
	elseif t == "ColorSequence" then
		local l = {}
		for _, k in v.Keypoints do table.insert(l, { k.Time, math.round(k.Value.R * 255), math.round(k.Value.G * 255), math.round(k.Value.B * 255) }) end
		return l
	elseif t == "EnumItem" then return v.Name
	elseif type(v) == "number" or type(v) == "string" or type(v) == "boolean" then return v end
	return nil
end
local function tree(o)
	local n = { c = o.ClassName, p = {}, k = {} }
	for k, v in o.__props do n.p[k] = plain(v) end
	-- A body in a picture: its parts as flat shapes, the farthest first.
	if o.ClassName == "ViewportFrame" and o.CurrentCamera then
		local cam = o.CurrentCamera.CFrame
		n.v = {}
		for _, p in o:GetDescendants() do
			if not p:IsA("BasePart") or not p.Size or p.Transparency == 1 then continue end
			local s = { z = -cam:PointToObjectSpace(p.CFrame.Position).Z, color = plain(p.Color) or { 200, 190, 180 }, at = {} }
			for _, x in { -0.5, 0.5 } do for _, y in { -0.5, 0.5 } do for _, z in { -0.5, 0.5 } do
				local q = cam:PointToObjectSpace(p.CFrame:PointToWorldSpace(rbx.Vector3.new(p.Size.X * x, p.Size.Y * y, p.Size.Z * z)))
				local k = 1 / (-q.Z * math.tan(math.rad(o.CurrentCamera.FieldOfView / 2)))
				table.insert(s.at, { q.X * k, -q.Y * k })
			end end end
			table.insert(n.v, s)
		end
		return n
	end
	for _, c in o:GetChildren() do table.insert(n.k, tree(c)) end
	return n
end
local function write(w, name)
	local guis = {}
	for _, g in w.gui:GetChildren() do if g.ClassName == "ScreenGui" and g.Enabled then table.insert(guis, tree(g)) end end
	fs.writeFile(out .. "/" .. name .. ".json", serde.encode("json", { w = W, h = H, guis = guis }))
	for _, x in w.warnings do print("WARN", name, x) end
end
local function new(save)
	local w = World.new(R, { touch = true, view = require("@lune/roblox").Vector2.new(W, H), save = save })
	w.start(); w.pass(3)
	return w
end

local w = new(nil)
w.tap("Go_Fire"); w.pass(0.5); write(w, "choice-walk")
w.tap("Choose"); w.pass(0.5); w.tap("Backdraft"); w.pass(0.3); write(w, "choice-skills")
w.tap("EmberRush"); w.pass(0.2); w.tap("Next"); w.pass(0.5); write(w, "choice-ultimate")
w = new(Saves.new); write(w, "guide-offer")
w = new(function(p) Saves.middle(p); p.learned["pick:Fire"] = true end); w.tap("Backdraft"); w.pass(0.2); write(w, "pick")
local t = World.new(R, { touch = true, view = require("@lune/roblox").Vector2.new(W, H), save = Saves.new, testing = true })
t.start(); t.pass(3); t.load("client/lobby/Home").hush(); t.pass(4); write(t, "test-button")
t.tap("Powers"); t.pass(0.3); t.tap("Set2"); t.pass(0.2); t.tap("Place2"); t.pass(0.2); t.tap("Tab_Water"); t.pass(0.2); write(t, "test-sets")
-- The shop's pictures show the player's own body, so it needs all its limbs here.
local whole = t.make("Model", "Whole")
local root = t.make("Part", "HumanoidRootPart")
root.CFrame, root.Size, root.Transparency, root.Parent = rbx.CFrame.new(0, 4, 0), rbx.Vector3.new(2, 2, 1), 1, whole
Stand.limbs(t.env.Instance.new, whole)
t.make("Humanoid").Parent = whole
whole.Parent = t.workspace
t.player.Character = whole
for _, name in { "featured", "looks", "emotes", "essence" } do
	t.load("shared/api/Bus").fire("open", "shop", name); t.pass(1.5); write(t, "shop-" .. name)
	for _, s in t.gui.Panel:GetDescendants() do if s.ClassName == "ScrollingFrame" and name ~= "featured" then for _, x in s:GetChildren() do if x.Position then x.Position -= rbx.UDim2.fromOffset(0, 390) end end; write(t, "shop-" .. name .. "2") end end
end
t.load("client/lobby/Panel").close()
t.tap("Menu"); t.tap("Door_how"); t.tap("Practice"); t.pass(2); write(t, "guide-first")
t.load("client/common/Coach").skip(); t.pass(0.3); write(t, "guide-end")
t.load("client/lobby/Home").hush(); t.load("client/lobby/School").start("short"); t.pass(2); write(t, "guide-ultimate")
w = new(Saves.middle)
w.pass(5); write(w, "home")
for _, name in { "menu", "more", "play", "versus", "sets", "skills", "story", "guardians", "quests", "profile", "settings", "party", "emotes" } do
	w.load("shared/api/Bus").fire("open", name); w.pass(0.3); write(w, name)
	if name == "profile" then w.tap("Tab_looks"); w.pass(0.2); write(w, "profile-looks") end
	if name == "skills" then w.tap("Tab_Air"); w.pass(0.2); write(w, "skills-new-element") end
end
w.load("client/lobby/Panel").close(); w.load("shared/api/Bus").fire("open", "book")
for i, page in w.load("shared/lobby/Book").pages() do w.tap("Topic_" .. page.id); w.pass(0.2); write(w, "book" .. i) end
w.load("client/lobby/Panel").close()
w.remotes.Queue.OnClientEvent:Fire("pad", { on = true, pad = "duel2", mode = "duel", places = 1, sides = { { "1" }, {} }, sets = {}, count = 1, most = 2, need = 1, starter = 1, offer = true }); w.pass(0.5); write(w, "battle-spot")
