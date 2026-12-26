--!strict
-- The lesson inside a new player's first fight, and the short one when a second
-- element unlocks. It watches the real fight and decides when a step is done.
local Moves = require("./Moves")
local Lesson = {}
Lesson.__index = Lesson

Lesson.Steps = {
	fight = { "move", "strike", "guard", "dash", "skill", "react" },
	swap = { "swap" },
}
Lesson.WALK = 14 -- studs to walk
Lesson.COMBO = 3 -- hits in a row
local FLOOR = 45 -- nobody can be knocked out during a lesson
local GAP = 0.9 -- a breath between steps, so each success is seen
-- What the reaction step puts under the opponent, and what counts as answering it.
local GROUND: { [string]: { lay: string?, want: { string } } } = {
	Fire = { want = { "Ignite" } },
	Water = { lay = "Fire", want = { "Douse" } },
	Earth = { lay = "Water", want = { "Mud" } },
	Air = { lay = "Fire", want = { "Fan", "Spread" } },
}

-- Which lesson this player still needs, if any. d = the player's save.
function Lesson.due(d: any): string?
	local learned = d.learned or {}
	if d.fights == 0 and not learned.fight then return "fight" end
	if #d.sets > 1 and not learned.swap then return "swap" end
	return nil
end

function Lesson.new(kind: string, me: number, brain: any)
	return setmetatable({ kind = kind, me = me, brain = brain, steps = Lesson.Steps[kind], at = 0, got = 0, wait = 1, over = false, skipped = false, lay = 0, x = nil :: number?, z = nil :: number? }, Lesson)
end
export type Lesson = typeof(Lesson.new("fight", 1, nil))

local function slot(f: any): number return if f.loadout[f.element][2] then 2 else 1 end

-- Fresh fuel, flames or water around one spot, so the reaction is always possible.
local function prepare(fight: any, me: any, px: number, pz: number)
	local a, lay = fight.arena, GROUND[me.element].lay
	for dz = -8, 8, 4 do
		for dx = -8, 8, 4 do
			local i = a:indexAt(px + dx, pz + dz)
			local c = i and a.cells[i]
			if c and c.base ~= "Pool" and c.base ~= "Stone" and c.wall == 0 then
				c.fire, c.wet, c.mud, c.steam, c.dust, c.fuel = 0, 0, 0, 0, 0, 1
				if lay == "Water" then c.wet = 1 end
				a.dirty[i] = true
			end
		end
	end
	if lay == "Fire" then a:apply("Fire", px, pz, 7, 1) end
end

local function message(self: Lesson, fight: any): any
	local step = self.steps[self.at]
	local me = fight.fighters[self.me]
	local need = if step == "strike" then Lesson.COMBO else 1
	local k = if step == "skill" then 1 elseif step == "react" then slot(me) else nil
	return { step = step, n = self.at, of = #self.steps, got = math.min(self.got, need), need = need, element = me.element, slot = k, skill = if k then Moves.ById[me.loadout[me.element][k]].name else nil, other = me.elements[2] }
end

local function finish(self: Lesson, fight: any): any
	self.over = true
	self.brain.drill = nil
	if self.kind == "fight" then
		-- The rest is a real fight against a gentle opponent, fresh and a little shorter.
		local me, foe = fight.fighters[self.me], fight.fighters[3 - self.me]
		if me.state ~= "dead" and foe.state ~= "dead" then me.hp, foe.hp = 120, math.min(foe.hp, 70) end
		for i, c in fight.arena.cells do if c.fire > 0 then c.fire = 0; fight.arena.dirty[i] = true end end
	end
	return { step = "end", skipped = self.skipped }
end

function Lesson.skip(self: Lesson, fight: any): any
	if self.over then return nil end
	self.skipped = true
	return finish(self, fight)
end

-- Call once per fight step with that step's events. Returns a message for the player's screen, or nil.
function Lesson.step(self: Lesson, fight: any, events: { any }, input: any, dt: number): any
	if self.over then return nil end
	local me, foe = fight.fighters[self.me], fight.fighters[3 - self.me]
	for _, f in { me, foe } do if f.state ~= "dead" then f.hp = math.max(f.hp, FLOOR) end end
	if self.wait > 0 then
		self.wait -= dt
		if self.wait > 0 then return nil end
		self.at += 1
		self.got = 0
		local step = self.steps[self.at]
		if not step then return finish(self, fight) end
		self.brain.drill = if step == "guard" then "jab" else "stand"
		self.lay = 0
		self.x, self.z = me.x, me.z
		me.energy = 100
		if step == "dash" then me.dashCd = 0 end
		if step == "skill" or step == "react" then table.clear(me.cds) end
		return message(self, fight)
	end
	local step, before, done = self.steps[self.at], self.got, false
	if step == "move" then
		-- Only walking counts, not being pushed.
		if math.abs(input.moveX) + math.abs(input.moveZ) > 0.1 then
			self.got += math.min(1, math.sqrt((me.x - self.x :: number) ^ 2 + (me.z - self.z :: number) ^ 2))
		end
		self.x, self.z = me.x, me.z
		if self.got < Lesson.WALK then return nil end
		done = true
	elseif step == "react" then
		self.lay -= dt
		if self.lay <= 0 and me.state == "idle" then
			self.lay = 7
			-- Under the opponent, and where the skill lands when they stand close.
			local reach = Moves.ById[me.loadout[me.element][slot(me)]].shape.range
			prepare(fight, me, me.x + me.fx * reach, me.z + me.fz * reach)
			prepare(fight, me, foe.x, foe.z)
			table.clear(me.cds)
			me.energy = 100
		end
	end
	for _, e in events do
		if step == "strike" and e.type == "hit" and e.from == self.me then
			self.got = math.max(self.got, e.combo)
			done = done or self.got >= Lesson.COMBO
		elseif step == "guard" and (e.type == "blocked" or e.type == "perfect") and e.id == self.me then done = true
		elseif step == "dash" and (e.type == "dash" or e.type == "escape") and e.id == self.me then done = true
		elseif step == "swap" and e.type == "swap" and e.id == self.me then done = true
		elseif step == "skill" and e.type == "move" and e.id == self.me and Moves.ById[e.move] then done = true
		elseif step == "react" and e.type == "reaction" and e.id == self.me then
			for _, name in GROUND[me.element].want do if e.counts[name] then done = true end end
		end
	end
	if done then
		self.wait = GAP
		self.brain.drill = "stand"
		return { step = "done", n = self.at, of = #self.steps }
	end
	return if self.got ~= before then message(self, fight) else nil
end

return Lesson
