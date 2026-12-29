--!strict
-- The prologue, the Ash duels and the finale. Owner: story framework (stream 9). Source: plan/story.md.
-- They happen at the player's own temple or in the plaza, so nothing here depends on one element.
local Stage = require("../../story/Stage")
local Skills = require("../Skills")
local ELEMENTS = { "Fire", "Water", "Earth", "Air" }

local function basics(e: string): { string } return Skills.of("skill", e, "basic") end
local function set(e: string, a: number, b: number, ult: number): any
	return { skills = { basics(e)[a], basics(e)[b] }, ult = Skills.of("ult", e, "basic")[ult], lead = e, name = "" }
end
-- Ash was taught at the player's own temple.
local function home(stage: any): string return stage.mine.sets[1].lead end
local function other(e: string, n: number): string return ELEMENTS[(table.find(ELEMENTS, e) :: number + n - 1) % 4 + 1] end

local function plaza(x: number, z: number): string
	local d = math.sqrt((x - 15.5) ^ 2 + (z - 15.5) ^ 2)
	if d > 12.5 or d < 3 then return "Stone" end
	return if (x + z) % 9 < 2 then "Stone" else "Grass"
end
local function hall(x: number, z: number): string
	-- Mostly grass: the first lesson sets it alight.
	return if math.max(math.abs(x - 15.5), math.abs(z - 15.5)) > 11.5 then "Stone" else "Grass"
end
-- Lays one state over the whole floor: fuel for fire, wet ground, and so on.
local function floor(stage: any, fn: (any, number, number) -> ())
	local a = stage.fight.arena
	for i, c in a.cells do
		local x, z = a:centre(i)
		fn(c, x, z)
		a.dirty[i] = true
	end
end
local function near(x: number, z: number, list: { any }, r: number): boolean
	for _, p in list do if (x - p.x) ^ 2 + (z - p.z) ^ 2 < r * r then return true end end
	return false
end
local START = { { x = 0, z = 14 }, { x = 6, z = 14 } }
local GATE = { { x = -22, z = -30 }, { x = 0, z = -34 }, { x = 22, z = -30 } }
local SIDES = { { x = -34, z = 0 }, { x = 34, z = 0 }, { x = 0, z = -34 }, { x = 0, z = 34 } }

local function ash(stage: any): any
	local e = home(stage)
	return { sets = { set(e, 1, 2, 1) } }
end
local function ashTwo(stage: any): any
	local e = home(stage)
	return { sets = { set(e, 1, 2, 1), set(other(e, 1), 1, 2, 2) } }
end
-- Until `n`, a rival keeps to its first set: the switching comes as a surprise halfway.
local function oneSet(_stage: any, r: any) if r.phase == 1 then r.f.swapCd = 1 end end

local THUNDER: any = { untilHealth = 0, rest = 6, attacks = { { id = "Bolt", aim = "target", hit = { kind = "circle", range = 0, radius = 4.5 }, delay = 1.4, opening = 0, damage = 8, element = "Air", leave = { time = 3, dps = 3, element = "Air" } } } }
local HUSH: { any } = {
	{ untilHealth = 0, attacks = {} },
	{ untilHealth = 0, rest = 4, attacks = { { id = "GreyRing", aim = function(b) local r = b.stage.rival.f; return { { x = r.x, z = r.z } } end, hit = { kind = "ring", range = 40, width = 2.5 }, delay = 1, active = 1.3, opening = 0, damage = 14, jump = true, guard = "no", element = "Hush" } } },
	{ untilHealth = 0, rest = 3, attacks = { { id = "GreyRain", aim = "random", marks = 7, hit = { kind = "circle", range = 0, radius = 7 }, delay = 1.3, opening = 0, damage = 14, element = "Hush" }, { id = "GreyRing", aim = function(b) local r = b.stage.rival.f; return { { x = r.x, z = r.z } } end, hit = { kind = "ring", range = 40, width = 2.5 }, delay = 1, active = 1.3, opening = 0, damage = 14, jump = true, guard = "no", element = "Hush" } } },
	{ untilHealth = 0, rest = 3, attacks = { { id = "Silence", aim = function(b) local a = b.rng() * math.pi * 2; return { { x = 0, z = 0, shape = { kind = "all", range = 90, safe = { { x = math.cos(a) * 24, z = math.sin(a) * 24, radius = 10 }, { x = -math.cos(a) * 24, z = -math.sin(a) * 24, radius = 10 } } } } } end, hit = { kind = "all", range = 90 }, delay = 2.4, opening = 0, damage = 26, guard = "no", element = "Hush" }, { id = "GreyRain", aim = "random", marks = 9, hit = { kind = "circle", range = 0, radius = 7 }, delay = 1.2, opening = 0, damage = 14, element = "Hush" } } },
}
-- The order in which the Guardians answer: the player's own comes last.
local function guardianOf(stage: any, n: number): string
	local e = home(stage)
	return if n >= 4 then e else other(e, n)
end

return {
	{
		id = "Prologue", index = 1, kind = "fight", name = "story.Prologue.name", map = "common/Home", ground = hall, sky = "evening", start = START, goal = {}, lines = {},
		reward = { essence = 150, items = {} },
		steps = {
			{
				objective = "story.Prologue.1", say = { "story.Prologue.a", "story.Prologue.b" }, lesson = "fight", quiet = 5,
				rival = { name = "story.foe.Hushed", level = 1, hp = 120, power = 0.6, look = "Hushed", kit = function(stage) return { sets = { { skills = { basics(home(stage))[1] }, ult = "", lead = home(stage), name = "" } } } end },
				spawns = { { x = 0, z = -12 } },
				each = function(stage)
					-- The lesson done, the first ultimate is a gift, and it ends the fight.
					local me = stage.players[1]
					if not stage.lesson and not stage.data.gift then
						stage.data.gift = true
						me.ult = 100
						stage:line("story.Prologue.c")
						stage:say("objective", { key = "story.Prologue.2" })
					end
				end,
				after = { "story.Prologue.d", "story.Prologue.e" },
			},
		},
	},
	{
		id = "Ash1", index = 1, kind = "midboss", name = "story.Ash1.name", map = "common/Plaza", ground = plaza, sky = "dusk", start = START, goal = {}, lines = {},
		reward = { essence = 600, items = { "look:AshBow" } },
		steps = {
			{ objective = "story.Ash1.1", say = { "story.Ash1.a" }, spawns = GATE, waves = {
				{ { kind = "Brawler", count = 3 } }, { { kind = "Dancer", count = 2 }, { kind = "Thrower", count = 1 } },
			}, after = { { who = "ash", key = "story.Ash1.b" }, { who = "ash", key = "story.Ash1.c" } } },
			{
				objective = "story.Ash1.2", hint = "story.Ash1.hint", spawns = { { x = 0, z = -14 } },
				rival = { name = "story.ash", level = 3, hp = 240, power = 0.45, look = "Ash", kit = ashTwo, phases = 2, each = oneSet, turn = function(stage, r, n)
					if n == 2 then r.f.swapCd = 0; stage:line({ who = "ash", key = "story.Ash1.d" }) end
				end },
				after = { { who = "ash", key = "story.Ash1.e" }, "story.Ash1.f" },
			},
		},
	},
	{
		id = "Ash2", index = 2, kind = "midboss", name = "story.Ash2.name", map = "common/Plaza", ground = plaza, sky = "storm", start = START, goal = {}, lines = {},
		reward = { essence = 600, items = { "look:AshTrail" } },
		steps = {
			{ objective = "story.Ash2.1", say = { "story.Ash2.a" }, spawns = GATE, start = function(stage) floor(stage, function(c) if c.base ~= "Stone" then c.wet = 1 end end) end, waves = {
				{ { kind = "Warden", count = 1 }, { kind = "Thrower", count = 1 } }, { { kind = "Dancer", count = 2 }, { kind = "Brawler", count = 1 } },
			}, after = { { who = "ash", key = "story.Ash2.b" } } },
			{
				objective = "story.Ash2.2", hint = "story.Ash2.hint", spawns = { { x = 0, z = -14 } },
				rival = { name = "story.ash", level = 3, hp = 260, power = 0.45, look = "Ash", kit = ashTwo, phases = 2, turn = function(stage, _, n)
					if n == 2 then stage.nature.def.phases[1] = THUNDER; stage:line({ who = "ash", key = "story.Ash2.c" }) end
				end },
				-- The rain keeps the ground wet.
				each = function(stage) if stage.since % 4 < 1 / 60 then floor(stage, function(c) if c.base ~= "Stone" then c.wet = math.max(c.wet, 0.8); c.fire = 0 end end) end end,
				after = { { who = "ash", key = "story.Ash2.d" }, { who = "ash", key = "story.Ash2.e" }, "story.Ash2.f" },
			},
		},
	},
	{
		id = "Finale1", index = 3, kind = "fight", name = "story.Finale1.name", map = "common/Home", ground = hall, sky = "hush", start = START, goal = {}, lines = {},
		reward = { essence = 300, items = {} },
		steps = {
			-- Dry grass: one flame clears a wave, for either side.
			{ objective = "story.Finale1.1", say = { "story.Finale1.a" }, spawns = SIDES, start = function(stage) floor(stage, function(c) if c.base == "Grass" then c.fuel, c.wet, c.mud = 1.8, 0, 0 end end) end,
				waves = { { { kind = "Hound", count = 4 }, { kind = "Brawler", count = 1 } }, { { kind = "Wisp", count = 4 }, { kind = "Dancer", count = 1 } } } },
			-- Standing water: steam hides, wet ground turns to mud.
			{ objective = "story.Finale1.2", say = { "story.Finale1.b" }, checkpoint = true, spawns = SIDES,
				start = function(stage) floor(stage, function(c, x, z) c.fire = 0; if near(x, z, { { x = -22, z = 0 }, { x = 22, z = 0 }, { x = 0, z = -24 } }, 10) then c.wet = 1 end end) end,
				each = function(stage) if stage.since % 3 < 1 / 60 then floor(stage, function(c, x, z) if near(x, z, { { x = -22, z = 0 }, { x = 22, z = 0 }, { x = 0, z = -24 } }, 10) then c.wet = 1 end end) end end,
				waves = { { { kind = "Crab", count = 1 }, { kind = "Brawler", count = 1 } }, { { kind = "Eel", count = 2, at = { { x = -22, z = 0 }, { x = 22, z = 0 } } } } } },
			-- Falling stone and dust.
			{ objective = "story.Finale1.3", say = { "story.Finale1.c" }, checkpoint = true, spawns = SIDES,
				hazards = { untilHealth = 0, rest = 3, attacks = { { id = "Rock", aim = "target", follow = 0.7, hit = { kind = "circle", range = 0, radius = 5.5 }, delay = 1.2, opening = 0, damage = 12, element = "Earth", on = { land = function(b, m) b.fight.arena:apply("Earth", m.at.x, m.at.z, 6, 1) end } } } },
				waves = { { { kind = "Sentinel", count = 1 } }, { { kind = "Burrower", count = 2 } } } },
			-- A wind that turns.
			{ objective = "story.Finale1.4", say = { "story.Finale1.d" }, checkpoint = true, spawns = SIDES,
				wind = function(t) local a = math.floor(t / 12) * 1.9; return math.cos(a) * 6, math.sin(a) * 6 end,
				waves = { { { kind = "Hawk", count = 2 } }, { { kind = "WindDancer", count = 1 }, { kind = "Hawk", count = 1 } } },
				after = { { who = "ash", key = "story.Finale1.e" } } },
			{ objective = "story.Finale1.5", hint = "story.Finale1.hint", spawns = { { x = 0, z = -14 } },
				rival = { name = "story.ash", level = 3, hp = 250, power = 0.42, look = "Ash", kit = ashTwo, phases = 2, turn = function(stage, r, n)
					if n == 2 then r.brain.p = table.clone(r.brain.p); r.brain.p.rest = r.brain.p.rest * 0.6; stage:line({ who = "ash", key = "story.Finale1.f" }) end
				end },
				after = { "story.Finale1.g", { who = "ash", key = "story.Finale1.h" } } },
		},
	},
	{
		id = "Finale2", index = 4, kind = "guardian", name = "story.Finale2.name", map = "common/Roost", ground = hall, sky = "hush", start = START, goal = {}, lines = {},
		reward = { essence = 2000, items = {} },
		steps = {
			{
				objective = "story.Finale2.1", hint = "story.Finale2.hint", say = { "story.Finale2.a", { who = "ash", key = "story.Finale2.b" } }, spawns = { { x = 0, z = -16 } },
				allies = { { name = "story.ash", level = 4, hp = 120, look = "Ash", kit = ash } },
				rival = {
					name = "story.hush", level = 4, hp = 540, power = 0.4, look = "Hush", phases = 4, kit = function(stage) return stage.mine end,
					turn = function(stage, r, n)
						stage.nature.stage = stage
						stage.nature.def.phases[1] = HUSH[n]
						stage.nature.last, stage.nature.mode, stage.nature.t = 0, "rest", 0
						if n == 1 then return end
						-- An element's colour and sound come back, and its Guardian strikes once.
						local e = guardianOf(stage, n - 1)
						stage:say("colour", { element = e, n = n - 1 })
						stage:line({ who = "story.guardian." .. e, key = "story.Finale2." .. e })
						r.f.hp = math.max(1, r.f.hp - 30)
					end,
				},
				done = function(stage) stage:say("colour", { element = guardianOf(stage, 4), n = 4 }) end,
				after = { { who = "guardian", key = "story.Finale2.c" }, { who = "ash", key = "story.Finale2.d" }, "story.Finale2.e" },
			},
		},
	},
} :: { Stage.Chapter }
