--!nocheck
-- Ultimates between other fighters, on the screen of somebody who only looks on: every scene plays on the
-- two bodies, two at once, and nothing of it touches the onlooker's camera, sky, time or picture.
--   lune run tests/match/run_aside.luau
local C = require("../lib/check")
local Room = require("./room")
local Moves = require("../../src/shared/rules/Moves")
local that = C.that
local w = Room.open({ mode = "brawl", arena = "PlazaRing", people = 1, bots = 5, sets = 1, seed = 5, still = { true } })
local Session = w.server.load("server/fight/Session")
local session
local new = Session.new
Session.new = function(...) session = new(...); return session end
local L = w.client.load
local Show, Cine, Director, Anim = L("client/fx/Show"), L("client/fx/Cine"), L("client/fx/Director"), L("client/fx/Anim")
local Quality, Tempo, Grand = L("client/fx/Quality"), L("client/fx/Tempo"), L("client/fx/Grand")
local match
local open = Show.open
Show.open = function(info, ...) match = info; return open(info, ...) end
w.run(20, function() return session and session.ready and match end)
-- The Trainees stand still: only the events below reach the screen.
session.countdown = 0
Session.idle = function() return 0 end -- or the onlooker is sent home for doing nothing
for id, e in session.entries do
	if e.brain then e.brain.input = function() return { moveX = 0, moveZ = 0, faceX = 0, faceZ = 1 } end end
end
w.run(2)
local me = match.you
local others = {}
for id in match.fighters do if id ~= me then table.insert(others, id) end end
table.sort(others)
that("six fighters are in the fight", #others == 5, #others + 1)
-- Close enough to each other for a scene, on two sides of the onlooker.
local V, CF = w.roblox.Vector3.new, w.roblox.CFrame
for i, id in others do
	local at = session.origin + V(if i <= 2 then -16 else 16, 3.1, i * 6)
	match.fighters[id].model.HumanoidRootPart.CFrame = CF.new(at)
end

local offsets, watched = {}, { slow = 0, camera = 0, bars = 0, mood = 0, shake = 0 }
local offset = Anim.offset
Anim.offset = function(m, by) offsets[m] = math.max(offsets[m] or 0, by.Magnitude); return offset(m, by) end
local gui = w.people[1].PlayerGui
local cam = w.client.env.workspace.CurrentCamera
local world, most, stood = w.client.env.workspace, 0, nil
local steady = false -- only while a scene runs: before and after it the camera follows bodies that are pushed
local function look()
	if steady and stood and (cam.CFrame.Position - stood.Position).Magnitude + (cam.CFrame.LookVector - stood.LookVector).Magnitude > 0.02 then watched.shake += 1 end
	stood = cam.CFrame
	most = math.max(most, #world:GetDescendants())
	if Tempo.rate ~= 1 then watched.slow += 1 end
	if Director.busy() then watched.camera += 1 end
	local hud, bars = gui:FindFirstChild("FightHud"), gui:FindFirstChild("CineBars")
	if (hud and not hud.Enabled) or (bars and #bars:GetChildren() > 2) then watched.bars += 1 end
	for _, name in { "Dim", "Veil" } do if cam:FindFirstChild(name) then watched.mood += 1 end end
end
local function scene(id, from, to)
	local m = Moves.ById[id]
	Show.event({ type = "cine", id = to, from = from, move = id, element = m.element, time = 2.5, beats = { 0.6, 1.3, 2.1 } })
end
local function run(seconds, fn)
	for _ = 1, math.ceil(seconds * 30) do w.run(1 / 30); look(); if fn then fn() end end
end
local function during(id, from, to)
	local m = Moves.ById[id]
	for n = 1, 3 do
		run(if n == 1 then 0.6 else 0.7)
		Show.event({ type = "beat", id = to, from = from, move = id, n = n, of = 3, damage = 9, combo = n })
	end
	run(0.4)
	steady = false
	Show.event({ type = "cineend", id = to, from = from, move = id })
end

local ults = {}
for id, m in Moves.ById do if m.ultimate then table.insert(ults, id) end end
table.sort(ults)
that("every ultimate has its own film", #ults == 12, #ults)
local a, b, c, d = others[1], others[2], others[3], others[4]
local drawn = {}
for _, level in { 3, 1 } do
	Quality.level = level
	run(4) -- the last effects go out
	most = 0
	run(0.1)
	local empty = most
	for i, id in ults do
		table.clear(offsets)
		local second = ults[i % #ults + 1]
		steady = true
		scene(id, a, b)
		scene(second, c, d)
		w.run(1 / 30)
		if not (Cine.holds(a) and Cine.holds(b) and Cine.holds(c) and Cine.holds(d)) or Cine.active() then that(id .. ": both scenes run", false, "level " .. level) end
		during(id, a, b)
		if Cine.holds(a) or not Cine.holds(c) then that(id .. ": only the scene that ended is over", false, "level " .. level) end
		Show.event({ type = "cineend", id = d, from = c, move = second })
		run(2)
		local victim = offsets[match.fighters[b].model] or 0
		that(id .. " at level " .. level .. ": the body is thrown about, and lies where it belongs afterwards", victim > 2 and not Cine.holds(c), string.format("%.0f studs", victim))
	end
	drawn[level] = most - empty
end
Quality.level = 3
that("the weakest phones draw the bodies and next to nothing else", drawn[1] < drawn[3] / 5, drawn[1] .. " things instead of " .. drawn[3])
for name, n in watched do that("the onlooker's own " .. name .. " is left alone", n == 0, n) end

-- The onlooker is caught by a third fighter while two others are in a scene, and then in a scene of its own.
scene("Inferno", a, b)
run(0.5)
scene("Skybreaker", others[5], me)
run(0.3)
that("your own scene runs beside another", Cine.active() and Cine.holds(me) and Cine.holds(a))
that("and has the camera", Director.busy())
Show.event({ type = "cineend", id = b, from = a, move = "Inferno" })
that("the other one's end does not end yours", Cine.active() and not Cine.holds(a))
Show.event({ type = "cineend", id = me, from = others[5], move = "Skybreaker" })
run(1.5)
that("the camera comes home", not Cine.active() and not Director.busy())
-- Somebody leaves in the middle of a scene.
scene("Upheaval", a, b)
run(0.4)
Show.leave(a)
that("a fighter who leaves ends only their scene", not Cine.holds(b))
run(3)
that("no errors, no warnings", #w.errors == 0 and #w.warnings == 0, w.errors[1] or w.warnings[1])
C.done()
