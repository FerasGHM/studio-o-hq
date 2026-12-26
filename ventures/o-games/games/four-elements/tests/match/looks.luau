--!nocheck
-- Plays until the interesting moments and writes each screen as a web page: lune run tests/match/looks.luau <folder> <width> <height>
local fs, process = require("@lune/fs"), require("@lune/process")
local Hands = require("./players")
local Room = require("./room")
local screen = require("./screen")
local roblox = require("@lune/roblox")
local folder, wide, high = process.args[1], tonumber(process.args[2]), tonumber(process.args[3])
local function shoot(w, name)
	if w.errors[1] then print(w.errors[1]) end
	fs.writeFile(folder .. "/" .. name .. "-" .. wide .. ".html", screen(w, wide, high))
end
local function start(o)
	o.screen = roblox.Vector2.new(wide, high)
	local w, P = Room.open(o)
	w.run(60, function() return Hands.last(w, P[1], "start") ~= nil end)
	return w, P
end
do
	local w, P = start({ mode = "duel", arena = "TidewatchPools", people = 2, sets = 2, seed = 4 })
	w.run(14)
	w.server.load("shared/api/Net").Toast:FireClient(P[1], "platform.modeOff")
	w.run(0.2)
	shoot(w, "duel")
	w.run(300, Room.over(w, P[1])); w.run(6)
	shoot(w, "result")
end
do -- the setting "Buttons in battle: Big"
	local w = start({ mode = "duel", arena = "TidewatchPools", people = 2, sets = 2, seed = 4, big = true })
	w.run(14)
	shoot(w, "big")
end
do
	local w, P = start({ mode = "3v3", arena = "SkyhavenGarden", people = 3, sets = 2, seed = 5 })
	w.run(16)
	shoot(w, "teams")
end
do
	local w, P = start({ mode = "brawl", arena = "TheCrossing", people = 8, sets = 2, seed = 6, frame = 1 / 30 })
	w.run(300, function() return w.stood and w.stood > 6 end)
	w.run(0.6)
	shoot(w, "brawl")
end
process.exit(0)
