--!nocheck
-- The lobby as a place: how many parts each device draws, that everything stands where a player can get
-- to it, the battle spots, and the words.
local fs = require("@lune/fs")
local C = require("../lib/check")
local R = require("./roblox")
local Flags = require("../../src/shared/content/Flags")
Flags.modes.story, Flags.modes.guardian = false, false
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
	local want = { "Sign_stage", "Sign_show1", "Sign_show2", "Sign_show3", "Sign_show4" }
	for e in Layout.Temples do table.insert(want, "Sign_temple_" .. e); table.insert(want, "Sign_altar_" .. e) end
	for _, p in Layout.Pads do table.insert(want, "Pad_" .. p.id) end
	for _, g in Layout.Groups do table.insert(want, "Board_" .. g.mode) end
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
	if not Modes.ById[p.mode] then table.insert(bad, p.id .. " is no mode") end
end
C.that("every corner of every battle spot belongs to it", #bad == 0, table.concat(bad, ", "))
-- Every battle pad lies in open ground: nothing of the lobby stands on it or over it, and nothing solid stands
-- between it and a player who has just arrived. The boards and the stage are seen from there too, side by side.
-- Checked on what is really built.
do
	local w = R.new()
	local k = w.load("client/lobby/world/Kit").new("Lobby", 3)
	k.folder.Parent = w.workspace
	w.load("client/lobby/world/Plaza").build(k)
	for e in Layout.Temples do w.load("client/lobby/world/Temples").build(k, e, true) end
	local V3 = w.env.Vector3
	-- Is the point inside this part, with some room round it?
	local function inside(p, at, room)
		local q, half = p.CFrame:PointToObjectSpace(at), p.Size / 2
		return math.abs(q.X) < half.X + room and math.abs(q.Y) < half.Y + room and math.abs(q.Z) < half.Z + room
	end
	local parts = {}
	for _, p in k.folder:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 and p.Position.Y + p.Size.Magnitude / 2 > 1.3 then table.insert(parts, p) end end
	-- The first thing in the way, or nil.
	local function clear(points, room, solid)
		for _, at in points do for _, p in parts do
			if (not solid or p.CanCollide) and (p.Position - at).Magnitude < p.Size.Magnitude / 2 + room + 1 and inside(p, at, room) then return string.format("%s %s at %.0f, %.0f, %.0f", p.ClassName, tostring(p.Material), at.X, at.Y, at.Z) end
		end end
		return nil
	end
	local WAY = Layout.Ways.battle
	local EYE = V3.new(0, 9.4, 94) -- the camera of a player who has just arrived
	local over, hidden, close, shops = {}, {}, {}, {}
	local function line(to) local out = {}; for i = 0, 57 do table.insert(out, EYE:Lerp(to, i / 60)) end; return out end
	for _, p in Layout.Pads do
		local column = {}
		for s = -4, 4 do for o = -4, 4 do for y = 2, 18, 2 do
			local x, z = Layout.at(WAY, p.side + s / 4 * (p.wide / 2 - 0.4), p.out + o / 4 * (p.deep / 2 - 0.4))
			table.insert(column, V3.new(x, y, z))
		end end end
		local what = clear(column, 0.05, false)
		if what then table.insert(over, p.id .. " (" .. what .. ")") end
		what = clear(line(V3.new(p.x, 1.3, p.z)), 0.05, true)
		if what then table.insert(hidden, p.id .. " (" .. what .. ")") end
		for _, q in Layout.Pads do
			if p ~= q and math.abs(p.side - q.side) < (p.wide + q.wide) / 2 + 1.8 and math.abs(p.out - q.out) < (p.deep + q.deep) / 2 + 1.8 then table.insert(close, p.id .. " and " .. q.id) end
		end
if (V3.new(p.x, 0, p.z) - V3.new(0, 0, Layout.STAGE.z)).Magnitude < Layout.STAGE.wide + 3 + p.wide / 2 then table.insert(shops, p.id) end
	end
	C.that("nothing stands on or over a battle spot", #over == 0, table.concat(over, "; "))
	C.that("every battle spot is in plain sight on arrival", #hidden == 0, table.concat(hidden, "; "))
	C.that("there is room to walk between the battle spots", #close == 0, table.concat(close, "; "))
	C.that("no battle spot reaches the stage", #shops == 0, table.concat(shops, "; "))
	-- The boards: each seen whole on a phone's screen, none behind another.
	local boards, behind = {}, {}
	for _, g in Layout.Groups do
		local p = k.folder:FindFirstChild("Board_" .. g.mode)
		local a, z = math.huge, -math.huge
		for s = -1, 1, 2 do local d = p.Position + V3.new(s * p.Size.X / 2, 0, 0) - EYE; local at = math.deg(math.atan2(d.X, -d.Z)); a, z = math.min(a, at), math.max(z, at) end
		if a < -55 or z > 55 then table.insert(behind, g.mode .. " off the screen") end
		for _, q in boards do if a < q[2] and z > q[1] then table.insert(behind, g.mode .. " and " .. q[3]) end end
		table.insert(boards, { a, z, g.mode })
	end
	-- The iPhone 16 in Studio, 852 by 393: the camera settles 8 studs behind the player, the column of buttons starts
	-- 73 from the left and is 156 wide at 393/600 of its size. Every arrival spot, with 15 to spare.
	local edge, last = {}, 73 + 156 * 393 / 600 + 15
	for id = 0, 11 do
		local x, z = Layout.arrive(id)
		for _, g in Layout.Groups do
			local p = k.folder:FindFirstChild("Board_" .. g.mode)
			for s = -1, 1, 2 do
				local at = 426 + (p.Position.X + s * p.Size.X / 2 - x) / (z + 8 - p.Position.Z) * 196.5 / math.tan(math.rad(35))
				if at < last or at > 852 - 73 then table.insert(edge, string.format("%s at %.0f from spot %d", g.mode, at, id)) end
			end
		end
	end
	C.that("on a phone no button covers a board, from any arrival spot", #edge == 0, table.concat(edge, "; "))
	C.that("the four boards stand side by side in the first picture", #boards == 4 and #behind == 0, table.concat(behind, "; "))
	local lost = {}
	for i = 1, 4 do
		local what = clear(line(w.load("client/lobby/world/Plaza").stand(i).Position + V3.new(0, 3, 0)), 0.05, false)
		if what then table.insert(lost, i .. " (" .. what .. ")") end
	end
	C.that("everything on the stage is seen on arrival", #lost == 0, table.concat(lost, "; "))
	C.that("the first version has no Story Gate and no Guardian Gate", k.folder:FindFirstChild("Sign_story") == nil and k.folder:FindFirstChild("Sign_guardian") == nil)
	local n = {}
	for _, p in Layout.Pads do n[p.mode] = (n[p.mode] or 0) + 1 end
	C.that("more than one spot for every way to fight", n.duel >= 4 and n["2v2"] >= 2 and n["3v3"] >= 2 and n.brawl >= 2)
end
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
Spots.look(me, away, 3, queue); Spots.look(me, away, 4, queue); heard()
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
