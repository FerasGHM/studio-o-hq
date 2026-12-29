--!nocheck
-- The test controls of the Studio build (src/dev/Dev), used there to measure any move.
local C = require("../lib/check")
local Hands = require("./players")
local World = require("./roblox")
local w = World.new({ seed = 7, studio = true, dev = true })
Hands.listen(w)
local p = w.player("Dana", { ["local"] = true })
w.boot()
w.run(4)
local function dev(what, value)
	local out
	w.task.spawn(function() out = table.pack(w.services.ServerStorage.Dev:Invoke(what, value)) end)
	w.run(5, function() return out ~= nil end)
	return out and out[1]
end
C.that("everything can be unlocked", dev("max") == true)
w.asks(p, "pc", 1, "PlazaRing")
w.run(15, function() return Hands.last(w, p, "start") ~= nil end)
w.run(4)
dev("dummy", "stand")
for _, t in { { "Fire", "strike", 4 }, { "Water", "Geyser", 11 }, { "Earth", "ult", 5 }, { "Air", "Tempest", 5 }, { "Fire", "strike", 4, true } } do
	local said = dev("try", t)
	C.that("try " .. t[1] .. " " .. t[2] .. (if t[4] then " in the air" else ""), said ~= nil and tonumber(string.match(said, "dmg +([%d%.]+)")) > 0, said)
end
-- A guard points at the attacker, also after the dummy has looked the other way.
dev("place", { -40, 0 })
dev("spar", { 100, false })
w.run(0.5)
dev("dummy", "guard")
w.run(0.5)
local held = dev("try", { "Air", "GustPalm", 5 })
local got = held and tonumber(string.match(held, "dmg +([%d%.]+)"))
C.that("a guarding dummy blocks", got ~= nil and got < 3, held)
C.that("no errors, no warnings", #w.errors + #w.warnings == 0, w.errors[1] or w.warnings[1])
C.done()
