--!strict
-- The chapter runner, with one small chapter of each kind played by bot players.
local C = require("../lib/check")
local Host = require("./host")
local Course = require("../../src/shared/story/Course")
local Foes = require("../../src/shared/story/Foes")

local function chapter(more: any): any
	local c: any = { id = "Test", temple = "Fire", index = 1, kind = "fight", name = "x", map = "x", lines = {}, goal = {}, reward = { essence = 0, items = {} }, start = { { x = 0, z = 14 }, { x = 5, z = 14 } }, ground = function() return "Grass" end }
	for k, v in more do c[k] = v end
	return c
end
-- Plays until it is won or the time is up.
local function play(c: any, opts: any, limit: number): any
	local h = Host.chapter(c, opts)
	h:run(limit, function() return h.stage.over ~= nil end)
	return h
end

-- Fights: every kind of enemy alone, then waves
for kind in Foes.KINDS do
	local wet = kind == "Eel"
	local c = chapter({ ground = function(x, z) return if wet and (x + z) % 3 == 0 then "Pool" else "Grass" end, steps = { { waves = { { { kind = kind, count = 2, level = 1 } } } } } })
	local h = play(c, { seed = 4, level = 4.5, memory = {} }, 240)
	C.that("two of the " .. kind .. " can be beaten", h.stage.over == "won", string.format("%.0f s, %d losses, damage taken %.0f", h.t, h.stage.losses, (function() local n = 0 for _, f in h.fight.fighters do if f.team == 2 then n += f.stats.damage end end return n end)()))
end
do
	-- Eels come up only where it is wet: one dry player, pools on the far side.
	local c = chapter({ ground = function(x) return if x > 22 then "Pool" else "Stone" end, steps = { { waves = { { { kind = "Eel", count = 2 } } } } } })
	local dry, n = true, 0
	local h = Host.chapter(c, { seed = 2, watch = function(kind, info, host)
		if kind == "telegraph" then n += 1; if (host.fight.arena:at(info.x, info.z) :: any).base ~= "Pool" then dry = false end end
	end })
	h.brains[h.players[1].id] = nil
	h:run(40, function() return false end)
	C.that("eels stay in the wet", dry and n > 2, n)
end
do
	local c = chapter({ steps = {
		{ objective = "x", waves = { { { kind = "Brawler", count = 3 } }, { { kind = "Brawler", count = 2 }, { kind = "Thrower", count = 2 } } } },
		{ checkpoint = true, time = 40, stream = { of = { { kind = "Hound" } }, alive = 2, every = 3 }, hazards = { untilHealth = 0, rest = 1, attacks = { { id = "Rock", aim = "target", hit = { kind = "circle", range = 0, radius = 5 }, delay = 1, opening = 0, damage = 15 } } } },
	} })
	for name, level in { beginner = 3, average = 4.5, good = 6 } do
		local h = play(c, { seed = 2, level = level, memory = {} }, 900)
		C.that("waves, then holding out: " .. name, h.stage.over == "won", string.format("%.0f s, %d losses", h.t, h.stage.losses))
	end
	local h = play(c, { seed = 2, players = 2, memory = {} }, 900)
	C.that("two players together", h.stage.over == "won", string.format("%.0f s", h.t))
end

-- Losing: three knock-outs, then back to the checkpoint; one against a boss, back at the phase
do
	local c = chapter({ steps = { { time = 1 }, { checkpoint = true, hint = "story.hint", solved = function() return false end } } })
	local h = Host.chapter(c, { seed = 1 })
	local me = h.players[1]
	h:run(3, function() return false end)
	local function fall() me.hp, me.state = 0, "dead"; h:run(h.t + 3.3, function() return me.state ~= "dead" end) end
	fall(); fall()
	C.that("a knock-out returns you while you have some left", me.state ~= "dead" and h.stage.losses == 0 and h.stage.lives == 1, h.stage.lives)
	fall()
	C.that("the third restarts at the checkpoint", h.stage.losses == 1 and h.stage.n == 2 and h.stage.lives == 3, h.stage.lives)
	for _ = 1, 6 do fall() end
	C.that("three losses at one place bring one hint", h.log.hint == 1 and h.stage.losses == 3, h.stage.losses)
	local again = 0
	local two = play(chapter({ steps = { { boss = { id = "B", name = "B", element = "Fire", health = 260, size = 3, phases = { { untilHealth = 0.5, hint = "x", attacks = { { id = "A", hit = { kind = "circle", range = 0, radius = 6 }, delay = 1, opening = 2, damage = 10 } } }, { untilHealth = 0, hint = "x", attacks = { { id = "Z", hit = { kind = "all", range = 99 }, delay = 1, opening = 1, damage = 200, guard = "no" } } } } } } } }), { seed = 3, level = 1, watch = function(kind, info) if kind == "bossbar" and info.phase == 2 then again += 1 end end }, 90)
	C.that("a lost boss fight resumes at the phase reached", two.stage.losses >= 1 and again >= 1, two.stage.losses)
end

-- A run: gaps, a moving and a crumbling ledge, fire behind, embers above
do
	local solids: { any } = {
		{ x = 0, y = 30, z = 0, w = 14, d = 14 }, { x = 0, y = 32, z = 17, w = 8, d = 8 }, { x = 0, y = 33, z = 31, w = 8, d = 8, crumble = 0.8 }, { x = -3, y = 34, z = 44, w = 8, d = 8, move = { x = 6, time = 4 } },
		{ x = 0, y = 34, z = 58, w = 10, d = 10 }, { x = 0, y = 36, z = 71, w = 8, d = 8, crumble = 0.8 }, { x = 0, y = 36, z = 86, w = 14, d = 14 },
	}
	local route = { { x = 0, y = 30, z = 0 }, { x = 0, y = 32, z = 17 }, { x = 0, y = 33, z = 31 }, { x = 0, y = 34, z = 44 }, { x = 0, y = 34, z = 58 }, { x = 0, y = 36, z = 71 }, { x = 0, y = 36, z = 86 } }
	local c = chapter({ kind = "run", solids = solids, start = { { x = 0, y = 30, z = 0 } }, bottom = 10, steps = { { route = route, spots = { { x = 0, y = 34, z = 58 } }, reach = { x = 0, y = 36, z = 86, r = 5 }, chase = { speed = 5, lead = 30 }, hazards = { untilHealth = 0, rest = 1.5, attacks = { { id = "Ember", aim = "target", hit = { kind = "circle", range = 0, radius = 3 }, delay = 1.1, opening = 0, damage = 8 } } } } } })
	C.that("a route knows its length and where you are", math.abs(Course.along(route, 0, 36, 86) - Course.length(route)) < 0.01)
	c.ground = nil
	for name, level in { beginner = 3, average = 4.5, good = 6 } do
		local h = play(c, { seed = 5, level = level, memory = {} }, 300)
		C.that("a run: " .. name, h.stage.over == "won", string.format("%.0f s, %d losses, %d spots", h.t, h.stage.losses, h.log.safe or 0))
	end
	local idle = Host.chapter(c, { seed = 5 })
	idle.brains[idle.players[1].id] = nil
	idle:run(12, function() return false end)
	C.that("what follows catches whoever stands still, and never traps them", idle.players[1].hp < 120 and idle.players[1].hp > 0, idle.players[1].hp)
end

-- A puzzle: levers in order, a carried flame, a plate that holds a door
do
	local ids = { "a", "b", "c" }
	local c = chapter({ kind = "puzzle", devices = {
		{ id = "a", kind = "lever", x = -20, z = 0 }, { id = "b", kind = "lever", x = 20, z = 0 }, { id = "c", kind = "lever", x = 0, z = -25 },
		{ id = "fire", kind = "brazier", x = -25, z = 20, on = true, gives = "flame" }, { id = "kiln", kind = "brazier", x = 25, z = -20, takes = "flame", opens = "door" },
		{ id = "plate", kind = "plate", x = 10, z = 20, by = "stand" },
	}, solids = { { id = "door", x = 0, y = 0.5, z = -40, w = 10, d = 6 } }, steps = {
		{ order = ids, solve = function(s) for _, id in ids do if not s:on(id) then return { x = s.byId[id].x, z = s.byId[id].z, act = "strike" } end end return nil end },
		{ all = { "kiln", "plate" }, stream = { of = { { kind = "Brawler" } }, alive = 1, every = 8 }, solve = function(s, me)
			local d = if not s:on("kiln") then (if s.carry[me.id] then s.byId.kiln else s.byId.fire) else s.byId.plate
			return { x = d.x, z = d.z, act = if d.id == "plate" or d.id == "kiln" then "stand" else "strike" }
		end },
	} })
	for name, level in { beginner = 3, average = 4.5, good = 6 } do
		local h = play(c, { seed = 6, level = level, memory = {} }, 300)
		C.that("a puzzle: " .. name, h.stage.over == "won", string.format("%.0f s, door %s", h.t, tostring(h.stage.course.on.door)))
	end
	local h = Host.chapter(c, { seed = 1 })
	local s = h.stage
	s:use(s.byId.a, h.players[1]); s:use(s.byId.c, h.players[1])
	C.that("the wrong order puts everything out", not s:on("a") and not s:on("c") and h.log.wrong == 1)
end

-- A ride
do
	local route = { { x = 0, y = 40, z = 0 }, { x = 0, y = 30, z = 200 }, { x = 150, y = 20, z = 300 } }
	local obstacles: { any } = {}
	for i = 1, 14 do table.insert(obstacles, { s = i * 25, kind = ({ "beam", "gap", "rock" })[i % 3 + 1], from = if i % 3 == 2 then -6 else nil, to = if i % 3 == 2 then 0 else nil }) end
	local c = chapter({ kind = "run", start = { { x = 0, y = 40, z = 0 } }, solids = {}, steps = { { route = route, ride = { speed = 26, half = 6, obstacles = obstacles, damage = 12 } } } })
	c.ground = nil
	local h = play(c, { seed = 8, level = 6, memory = {} }, 200)
	C.that("a ride is steered, jumped and ducked", h.stage.over == "won" and h.players[1].hp > 30, string.format("%.0f s, %d bumps of 14", h.t, h.log.bump or 0))
	local s = Host.chapter(c, { seed = 8 })
	s.brains[s.players[1].id] = nil
	s:run(14, function() return s.stage.losses > 0 end)
	C.that("doing nothing on a ride hurts", (s.log.bump or 0) >= 8, s.log.bump)
end
C.done()
