--!nocheck
-- The lobby as a place: how many parts each device draws, that everything stands where a player can get
-- to it, the battle spots, and the words.
local fs = require("@lune/fs")
local C = require("../lib/check")
local R = require("./roblox")
local Layout = require("../../src/shared/lobby/Layout")
local Modes = require("../../src/shared/content/Modes")
local Words = require("../../src/shared/content/Strings/Lobby")

-- Parts per detail level, moving parts and lights. A weak phone draws level 1.
local MOST = { 1900, 2500, 2600 }
local count = {}
for detail = 1, 3 do
	local w = R.new()
	local Kit = w.load("client/lobby/world/Kit")
	local k = Kit.new("Lobby", detail)
	k.folder.Parent = w.workspace
	w.load("client/lobby/world/Plaza").build(k)
	for e in Layout.Temples do w.load("client/lobby/world/Temples").build(k, e, true) end
	count[detail] = k.count
	local lights, floating = 0, 0
	for _, p in k.folder:GetDescendants() do
		if p.ClassName == "PointLight" then lights += 1 end
		if p:IsA("BasePart") and not p.Anchored then floating += 1 end
	end
	C.that("level " .. detail .. ": parts within budget", k.count <= MOST[detail], k.count .. " of " .. MOST[detail] .. ", " .. #k.moves .. " moving, " .. lights .. " lights")
	C.that("level " .. detail .. ": nothing falls", floating == 0)
	C.that("level " .. detail .. ": no warnings", #w.warnings == 0, w.warnings[1])
	-- Every sign the client writes on has its part.
	local missing = {}
	local want = { "Times", "Sign_battle", "Sign_story", "Sign_guardian", "Sign_market", "Sign_mirror", "Sign_limited", "Sign_vip" }
	for e in Layout.Temples do table.insert(want, "Sign_temple_" .. e); table.insert(want, "Sign_altar_" .. e) end
	for _, p in Layout.Pads do table.insert(want, "Pad_" .. p.id) end
	for _, n in want do if not k.folder:FindFirstChild(n, true) then table.insert(missing, n) end end
	C.that("level " .. detail .. ": every sign has a place", #missing == 0, table.concat(missing, ", "))
	-- Dropping from level 3 to 1 while playing leaves no more than a level 1 lobby would have.
	if detail == 3 then
		Kit.lower(k, 1)
		local left = 0
		for _, p in k.folder:GetDescendants() do if p:IsA("BasePart") then left += 1 end end
		C.that("a phone that gets slow ends up with the light lobby", left <= count[1] + 40, left .. " against " .. count[1])
	end
end

-- Walking: stations do not cover each other's centres, and the pads do not overlap.
local bad = {}
for i, a in Layout.Stations do for j, b in Layout.Stations do
	if i < j and math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) < math.max(a.radius, b.radius) then table.insert(bad, a.id .. " and " .. b.id) end
end end
C.that("no two stations on one spot", #bad == 0, table.concat(bad, "; "))
bad = {}
for _, p in Layout.Pads do
	for sx = -1, 1, 2 do for sz = -1, 1, 2 do
		local x, z = Layout.at(Layout.Ways.battle, p.side + sx * (p.wide / 2 - 0.1), p.out + sz * (p.deep / 2 - 0.1))
		local at = Layout.padAt(x, z)
		if at ~= p then table.insert(bad, p.id) end
	end end
	if p.id ~= "quick" and p.id ~= "pc" and not Modes.ById[p.id] then table.insert(bad, p.id .. " is no mode") end
end
C.that("every corner of every battle spot belongs to it", #bad == 0, table.concat(bad, ", "))
local most = 0
for _, s in Layout.Stations do most = math.max(most, math.sqrt(s.x ^ 2 + s.z ^ 2)) end
C.that("the furthest station is 10 seconds from the Bell", most / 22 <= 10, string.format("%.1f s", most / 22))

-- Standing on a spot: what the queue is told.
local w = R.new()
local said = {}
w.fake["server/lobby/queue/Queue"] = {}
w.fake["server/common/Data"] = {}
local Spots = w.load("server/lobby/Spots")
local full = false
local queue = { stand = function(_, id, side) table.insert(said, id .. side); return not full end, step = function() table.insert(said, "off") end }
local V3 = w.env.Vector3
local function on(id, sideways)
	for _, p in Layout.Pads do if p.id == id then local x, z = Layout.at(Layout.Ways.battle, p.side + (sideways or 0), p.out); return V3.new(x, 3, z) end end
end
local function heard() local s = table.concat(said, " "); table.clear(said); return s end
local me, away = {}, V3.new(0, 3, 0)
Spots.look(me, on("duel", -3), 0, queue)
Spots.look(me, on("duel", -3), 0.2, queue)
C.that("stepping on a spot says so once, with the side", heard() == "duel1")
Spots.look(me, away, 0.4, queue)
C.that("a hop over the edge keeps the place", heard() == "")
Spots.look(me, on("duel", -3), 0.6, queue); Spots.look(me, away, 0.8, queue); Spots.look(me, away, 1.4, queue)
C.that("walking away gives it up", heard() == "off")
Spots.look(me, on("2v2", 3), 2, queue); Spots.look(me, on("2v2", -3), 2.2, queue)
C.that("crossing the line changes sides", heard() == "2v22 off 2v21")
Spots.look(me, on("pc"), 3, queue); Spots.look(me, on("pc"), 4, queue)
C.that("the PC spot holds no place", heard() == "off")
full = true
Spots.look(me, on("duel", 3), 5, queue); Spots.look(me, on("duel", 3), 5.2, queue)
full = false
Spots.look(me, on("duel", 3), 5.4, queue); Spots.look(me, on("duel", 3), 5.6, queue)
C.that("a full spot is asked again until there is room", heard() == "duel2 duel2 duel2")
Spots.look(me, nil, 6, queue); Spots.look(me, nil, 7, queue)
C.that("losing the body gives the place up", heard() == "off")

-- Words: every key the code names exists, and every word is used.
local used, code = {}, {}
local function read(path)
	for _, f in fs.readDir(path) do
		local at = path .. "/" .. f
		if fs.isDir(at) then if f ~= "queue" then read(at) end else table.insert(code, fs.readFile(at)) end
	end
end
read("src/client/lobby"); read("src/server/lobby")
bad = {}
for _, text in code do
	for key in string.gmatch(text, 'lobby%.([%w_]+)"') do used[key] = true end
	for key in string.gmatch(text, 'say%("([%w_]+)"') do used[key] = true end
	-- A key chosen earlier: say(if x then "a" else "b"), say(key)
	for key in string.gmatch(text, '"([%w_]+)"') do if Words[key] then used[key] = true end end
	for start in string.gmatch(text, 'say%("([%w_]+_)" %.%.') do for key in Words do if string.sub(key, 1, #start) == start then used[key] = true end end end
	for start in string.gmatch(text, '"([%w_]+_)" %.%.') do for key in Words do if string.sub(key, 1, #start) == start then used[key] = true end end end
end
for key in used do if not Words[key] and string.sub(key, -1) ~= "_" then table.insert(bad, key) end end
C.that("every word the lobby asks for exists", #bad == 0, table.concat(bad, ", "))
bad = {}
for key in Words do if not used[key] then table.insert(bad, key) end end
C.that("no word is left over", #bad == 0, table.concat(bad, ", "))
C.done()
