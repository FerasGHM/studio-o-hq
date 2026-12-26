--!strict
-- TEMPORARY. A Match server opened without a ticket: the whole game played from a simple home screen
-- (client/match/Menu), several battles side by side in one server. It is how the modes are tried in
-- Studio and in the private test game until the lobby sends players here.
local Shared = game:GetService("ReplicatedStorage").Shared
local Lesson = require(Shared.rules.Lesson)
local Brain = require(Shared.rules.Brain)
local Modes = require(Shared.content.Modes)
local Profile = require(Shared.economy.Profile)
local Server = script.Parent.Parent
local Actions = require(Server.common.Actions)
local Data = require(Server.common.Data)
local World = require(Server.fight.World)
local Battle = require(script.Parent.Battle)
local Bots = require(script.Parent.Bots)
local Room = require(script.Parent.Room)
local Practice = {}
local SLOTS = 8

function Practice.start(): { [string]: any }
	local rng = Random.new()
	local slots: { [number]: any } = {}
	local worlds: { [string]: Vector3 } = {}
	local battleOf: { [Player]: any } = {}
	local waiting: Player? = nil

	local function close(slot: number, battle: any)
		battle:close()
		for p, b in battleOf do if b == battle then battleOf[p] = nil end end
		if slots[slot] == battle then slots[slot] = nil end
	end
	local function begin(modeId: string, players: { Player }, level: number?, arenaId: string?, lesson: ((any, any) -> ())?): boolean
		local mode = Modes.ById[modeId]
		local slot = 0
		for i = 1, SLOTS do if not slots[i] then slot = i; break end end
		local first = Data.get(players[1])
		if slot == 0 or not first then return false end
		local arena = Room.arena(arenaId, modeId, rng)
		local key = slot .. "/" .. arena.grid
		if not worlds[key] then
			local _, origin = World.build(slot, arena.grid)
			worlds[key] = origin
		end
		local count = #Profile.kit(first).sets
		local botLevel = level or Bots.level(first.fights)
		local seats: { any } = {}
		if modeId == "brawl" then
			for i, p in players do table.insert(seats, { team = i, player = p, kit = Profile.kit(Data.get(p) :: any), name = p.DisplayName }) end
		else
			local n = 0
			for place = 1, mode.size do
				for team = 1, 2 do
					n += 1
					local p = players[n]
					if p then
						table.insert(seats, { team = team, player = p, kit = Profile.kit(Data.get(p) :: any), name = p.DisplayName })
					else
						table.insert(seats, { team = team, kit = Bots.kit(botLevel, count, rng), name = "", level = botLevel })
					end
				end
			end
		end
		local battle: any
		battle = Battle.new({
			mode = mode, arena = arena, origin = worlds[key], source = if modeId == "pc" then "pc" else "pad", seats = seats, setCount = count, level = botLevel, lesson = lesson,
			onOver = function() task.delay(3.5, close, slot, battle) end,
			onAway = function(p) battleOf[p] = nil end,
		})
		slots[slot] = battle
		for _, p in players do battleOf[p] = battle end
		task.spawn(function()
			local good, err = pcall(battle.open, battle)
			if not good then
				warn("battle failed to start:", err)
				close(slot, battle)
			end
		end)
		return true
	end

	Actions.on("pc", function(p, level, arena)
		local d = Data.get(p)
		if battleOf[p] or not d then return false end
		if waiting == p then waiting = nil end
		-- The first fights teach: the opponent stands and waits until the lesson is done.
		local due = Lesson.due(d)
		local lesson = if due then function(session, brain)
			if due == "fight" then brain.p = Brain.Gentle; session.practice = true end
			brain.drill = "stand"
			session.lesson = Lesson.new(due, 1, brain)
			session.onLearned = function(kind) Data.change(p, function(x) x.learned[kind] = true end) end
		end else nil
		return begin("pc", { p }, if due and level > 0 then 1 else level, arena, if level > 0 then lesson else nil)
	end)
	-- Two players of this server who both ask for a Duel meet; every other mode fills with Trainees at once.
	Actions.on("play", function(p, mode)
		if battleOf[p] or not Data.get(p) then return false end
		if mode ~= "duel" then
			if waiting == p then waiting = nil end
			if mode == "brawl" then
				for _, b in slots do if b.mode.id == "brawl" and b:join(p) then battleOf[p] = b; return true end end
			end
			return begin(mode, { p })
		end
		local other = waiting
		if other and other ~= p and other.Parent and not battleOf[other] then
			waiting = nil
			return begin("duel", { other, p })
		end
		waiting = p
		return "waiting"
	end)
	Actions.on("cancel", function(p) if waiting == p then waiting = nil end; return true end)
	local function leave(p: Player)
		if waiting == p then waiting = nil end
		local b = battleOf[p]
		battleOf[p] = nil
		if not b then return end
		b:leave(p)
		if #b:humans() == 0 and #b.waiting == 0 then
			for slot, x in slots do if x == b then close(slot, b) end end
		end
	end
	Actions.on("home", function(p) leave(p); return true end)

	return {
		battleOf = function(p: Player): any return battleOf[p] end,
		step = function(dt: number)
			for slot, b in slots do
				local good, err = pcall(b.step, b, dt)
				if not good then warn("battle error:", err); close(slot, b) end
			end
		end,
		joined = function() end,
		leaving = leave,
		all = battleOf,
	}
end
return Practice
