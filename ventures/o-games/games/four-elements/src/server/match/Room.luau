--!strict
-- A server opened with a ticket: it runs the one match the ticket describes, then sends everybody home.
-- An open Brawl instead takes anyone who arrives, for as long as somebody is there.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Arenas = require(Shared.content.Arenas)
local Modes = require(Shared.content.Modes)
local Profile = require(Shared.economy.Profile)
local Types = require(Shared.api.Types)
local Brain = require(Shared.rules.Brain)
local Lesson = require(Shared.rules.Lesson)
local Server = script.Parent.Parent
local Actions = require(Server.common.Actions)
local Analytics = require(Server.common.Analytics)
local Data = require(Server.common.Data)
local Travel = require(Server.common.Travel)
local World = require(Server.fight.World)
local Battle = require(script.Parent.Battle)
local Bots = require(script.Parent.Bots)
local Room = {}
Room.WAIT = 20 -- seconds for everyone to arrive; after that a Trainee takes the seat
Room.HOME = 25 -- seconds the result stays before everyone is sent back

function Room.arena(id: string?, mode: string, rng: Random): any
	local fit = {}
	for _, a in Arenas do
		if a.id == id and table.find(a.modes, mode) then return a end
		if a.ready and table.find(a.modes, mode) then table.insert(fit, a) end
	end
	return fit[rng:NextInteger(1, #fit)]
end

-- A new player's very first battle, alone against a Trainee, teaches: the opponent stands and waits until the
-- lesson is done or skipped. Nothing in every other battle.
function Room.lesson(mode: string, seats: { any }): ((any, any) -> ())?
	local p = seats[1] and seats[1].player
	local d = p and Data.get(p)
	if not d or mode ~= "duel" and mode ~= "pc" or #seats ~= 2 or seats[2].player or seats[2].level == 0 then return nil end
	if Lesson.due(d) ~= "fight" then return nil end
	return function(session, brain)
		brain.p, brain.drill, session.practice = Brain.Gentle, "stand", true
		session.lesson = Lesson.new("fight", 1, brain)
		session.onLearned = function(kind) if p.Parent then Data.change(p, function(x) x.learned[kind] = true end) end end
	end
end

function Room.start(ticket: Types.Ticket): { [string]: any }
	local rng = Random.new()
	local mode = Modes.ById[ticket.mode] or Modes.ById.duel
	local brawl = mode.id == "brawl"
	local arena = Room.arena(ticket.arena, mode.id, rng)
	local _, origin = World.build(1, arena.grid)
	local battle: any = nil
	local here: { [Player]: boolean } = {}
	local opened, since = false, os.clock()
	local home: { [Player]: boolean } = {}

	local function sendHome(list: { Player })
		local go = {}
		for _, p in list do if p.Parent and not home[p] then home[p] = true; table.insert(go, p) end end
		if #go > 0 and not Travel.home(go) then for _, p in go do home[p] = nil end end
	end
	-- Who sits where, once everyone is here or the wait is over.
	local function open()
		if opened then return end
		opened = true
		local seats: { any } = {}
		local level, n = 0, 0
		for _, s in ticket.seats do
			local p = if s.userId then Players:GetPlayerByUserId(s.userId) else nil
			local d = p and Data.get(p)
			if p and d and here[p] then
				table.insert(seats, { team = s.team, player = p, kit = Profile.kit(d), name = p.DisplayName, party = s.party })
				level += Bots.level(d.fights); n += 1
			elseif not brawl or not s.userId then
				local l = s.botLevel or 2
				table.insert(seats, { team = s.team, kit = s.kit or Bots.kit(l, ticket.setCount or 1, rng), name = s.name or "", level = l, userId = s.userId })
			end
		end
		if n == 0 and not brawl then return end -- nobody came; Roblox closes an empty server
		battle = Battle.new({
			mode = mode, arena = arena, origin = origin, source = ticket.source, seats = seats, setCount = ticket.setCount, level = if n > 0 then math.floor(level / n + 0.5) else nil,
			home = Room.HOME, least = if ticket.source == "pad" then Modes.Brawl.padBots else Modes.Brawl.bots, -- friends on a battle spot asked for a small Brawl
			lesson = Room.lesson(mode.id, seats),
			onOver = function(b) task.delay(Room.HOME, function() sendHome(b:humans()); sendHome(Players:GetPlayers()) end) end,
			onAway = function(p) sendHome({ p }) end,
		})
		battle:open()
		for _, s in seats do
			local d = s.player and Data.get(s.player)
			if d and d.fights == 0 then Analytics.log(s.player, "first_battle") end
		end
		for p in here do if not battle:has(p) then task.spawn(Room.late, battle, p, sendHome) end end
	end
	local function full(): boolean
		for _, s in ticket.seats do
			if s.userId then
				local p = Players:GetPlayerByUserId(s.userId)
				if not p or not here[p] then return false end
			end
		end
		return true
	end

	Actions.on("home", function(p)
		if battle then
			local running = battle.state ~= "over" and battle:seat(p) ~= nil
			battle:leave(p)
			-- Nobody shall fight round a body whose player is on the way home.
			if running and p.Character then p.Character:Destroy() end
		end
		sendHome({ p })
		return true
	end)
	if brawl and ticket.setCount then
		Travel.open(ticket)
		task.spawn(function() while task.wait(10) do if next(here) then Travel.open(ticket) end end end)
	end
	task.spawn(function()
		while not opened do
			task.wait(0.5)
			if next(here) == nil then since = os.clock() end -- the wait starts with the first arrival
			if next(here) ~= nil and (full() or os.clock() - since > Room.WAIT) then open() end
		end
	end)

	return {
		battleOf = function(p: Player): any return if battle and battle:has(p) then battle else nil end,
		step = function(dt: number) if battle then battle:step(dt) end end,
		joined = function(p: Player)
			here[p] = true
			if battle then Room.late(battle, p, sendHome) end
			if brawl and ticket.setCount then Travel.open(ticket) end
		end,
		leaving = function(p: Player)
			here[p] = nil
			if battle then battle:leave(p) end
			if brawl and ticket.setCount then
				local left = 0
				for _, o in Players:GetPlayers() do if o ~= p then left += 1 end end
				if left == 0 then Travel.shut() else Travel.open(ticket) end
			end
		end,
	}
end
-- Someone who came after the start: a free place in Brawl, or their own seat from the next round.
function Room.late(battle: any, p: Player, sendHome: ({ Player }) -> ())
	if battle.mode.id == "brawl" then
		if not battle:join(p) then sendHome({ p }) end
		return
	end
	for _, s in battle.seats do
		if s.userId == p.UserId and battle:back(s, p) then return end
	end
	sendHome({ p })
end
return Room
