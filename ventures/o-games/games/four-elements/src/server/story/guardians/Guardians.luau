--!strict
-- Runs Guardian Fights in the Story place: waits for the party, builds the arena, joins the Guardian and the
-- team's rules (Stage) to the fight (story/Room), and ends it (Finish). Owner: Guardian Fights (stream 10).
local Players = game:GetService("Players")
local Maps = game:GetService("ServerStorage").Maps
local Shared = game:GetService("ReplicatedStorage").Shared
local Build = require(Shared.content.Guardians.Build)
local Levels = require(Shared.content.Guardians.Levels)
local Scaling = require(Shared.content.Guardians.Scaling)
local Types = require(Shared.api.Types)
local Profile = require(Shared.economy.Profile)
local Foes = require(Shared.story.Foes)
local Pattern = require(Shared.story.Pattern)
local Server = script.Parent.Parent.Parent
local Actions = require(Server.common.Actions)
local Analytics = require(Server.common.Analytics)
local Data = require(Server.common.Data)
local Travel = require(Server.common.Travel)
local Bodies = require(Server.fight.Bodies)
local Room = require(script.Parent.Parent.Room)
local Finish = require(script.Parent.Finish)
local Gate = require(script.Parent.gate.Gate)
local Stage = require(script.Parent.Stage)
local Kit = require(Maps.common.Kit)
local ARENAS = {
	EmberFox = require(Maps.guardians.EmberFox), FrostStag = require(Maps.guardians.FrostStag),
	SandWyrm = require(Maps.guardians.SandWyrm), ThunderRoc = require(Maps.guardians.ThunderRoc),
} :: { [string]: any }
local Guardians = {}
Guardians.WAIT = 25 -- seconds for the rest of the party to arrive
Guardians.HOME = 90 -- seconds the result stays before everyone is sent back
local LIB = { Scaling = Scaling, Build = Build, Pattern = Pattern }
local EDGE = 56

local function build(place: any): Model
	local k = Kit.build(place, Vector3.zero, ARENAS[place.id])
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CastShadow = "Ground", true, 1, false
	p.Size, p.Position = Vector3.new(140, 6, 140), Vector3.new(0, -3, 0)
	p.Parent = k.model
	k.model.Parent = workspace
	return k.model
end

-- One fight, from the moment everyone is here. over() runs once, when it is decided.
function Guardians.play(guardian: string, level: string, team: { Player }, over: () -> ()): any
	local place = Build.place(guardian)
	local ready: { any } = {}
	local waiting = #team
	for n, p in team do
		task.spawn(function()
			local d, model = Data.get(p), nil
			local good, err = pcall(function() model = Bodies.player(p) end)
			if not good then warn("no character for", p.UserId, err) end
			if d and model and p.Parent then table.insert(ready, { player = p, model = model, kit = Profile.kit(d), name = p.DisplayName, n = n }) end
			waiting -= 1
		end)
	end
	local model = build(place)
	local since = os.clock()
	while waiting > 0 and os.clock() - since < 15 do task.wait(0.05) end
	local members = table.clone(ready) -- whoever is ready later is too late
	for i = #members, 1, -1 do if not members[i].player.Parent then table.remove(members, i) end end -- gone while the arena loaded
	if #members == 0 then model:Destroy(); return nil end
	table.sort(members, function(a, b) return a.n < b.n end)

	local size = #members
	local seats: { Finish.Seat } = {}
	local stage: any = nil
	local ending = false
	local room: any
	room = Room.new({
		origin = Vector3.zero, players = members, ground = place.ground, edge = EDGE, half = EDGE,
		info = { guardian = guardian, level = level, element = place.temple },
		hook = {
			start = function(r)
				local ids = {}
				for n, f in r.players do
					ids[n] = f.id
					seats[n] = { player = members[n].player, id = f.id, kit = members[n].kit }
					r:place(f.id, place.start[n].x, 0, place.start[n].z)
				end
				local boss = r:spawn({ what = "boss", name = "guardians." .. guardian, team = 2, kit = Foes.kit("Brawler", place.temple), at = place.boss, body = guardian, element = place.temple, solid = true })
				stage = Stage.new(LIB, { fight = r.fight, rng = r.fight.rng, id = boss.id, team = ids, level = level, guardian = guardian })
				r:say("guardian", { guardian = guardian, level = level, players = size, hint = stage.boss.def.phases[1].hint })
				r:say("bossbar", { id = boss.id, name = "guardians." .. guardian, body = guardian, phases = #stage.boss.def.phases, phase = 1, i = 1, of = 1 })
				Finish.start(guardian, level, seats)
			end,
			after = function(r, events, dt)
				for _, m in stage:step(events, dt) do
					if m.kind ~= "end" then r:say(m.kind, m.info); continue end
					if ending then continue end
					ending = true
					r:flush()
					Finish.done(guardian, level, stage, seats, size)
					over()
				end
			end,
		},
	})
	room:start()
	return {
		room = room, stage = stage,
		has = function(p: Player): boolean return room:idOf(p) ~= nil end,
		leave = function(p: Player)
			local id = room:idOf(p)
			local f = id and room.fight.fighters[id]
			if not f or f.gone then return end
			if not ending then
				Analytics.log(p, "guardian_fail", { guardian = guardian, level = level, players = size, seconds = stage.run.time })
				stage.run:leave(id)
			end
			room:leave(p)
			if room:here() == 0 then room:stop() end
		end,
	}
end

-- A server opened with a Guardian ticket. The same table as story/Runner.start.
function Guardians.run(ticket: Types.Ticket): any
	local guardian, level = Levels.parse(ticket.mode)
	assert(guardian and level, "no Guardian Fight " .. ticket.mode)
	local here: { [Player]: boolean } = {}
	local home: { [Player]: boolean } = {}
	local run: any, opened = nil, false
	local since = os.clock()
	local function sendHome(list: { Player })
		local go = {}
		for _, p in list do if p.Parent and not home[p] and not Travel.moving(p) then home[p] = true; table.insert(go, p) end end
		if #go > 0 and not Travel.home(go) then for _, p in go do home[p] = nil end end
	end
	local function party(): ({ Player }, boolean) -- who is here, and whether that is everyone
		local list, all = {}, true
		for _, s in ticket.seats do
			local p = if s.userId then Players:GetPlayerByUserId(s.userId) else nil
			if p and here[p] and Data.get(p) then table.insert(list, p) elseif s.userId then all = false end
		end
		return list, all
	end
	Actions.on("home", function(p)
		if run then run.leave(p) end
		sendHome({ p })
		return true
	end)
	-- "Fight again" takes everyone in this server along.
	Gate.start(function() return Players:GetPlayers() end)
	task.spawn(function()
		while not opened do
			task.wait(0.25)
			if next(here) == nil then since = os.clock(); continue end
			local list, all = party()
			if not all and os.clock() - since < Guardians.WAIT then continue end
			opened = true
			if #list > 0 then
				run = Guardians.play(guardian, level, list, function() task.delay(Guardians.HOME, function() sendHome(Players:GetPlayers()) end) end)
				for _, p in list do if run and not here[p] then run.leave(p) end end
			end
			if not run then sendHome(Players:GetPlayers()) end
		end
	end)
	return {
		inFight = function(p: Player): boolean return run ~= nil and run.has(p) and not run.room.over end,
		step = function(dt: number) if run and not run.room.over then run.room:step(dt) end end,
		press = function(p: Player, kind: any, value: any) if run and run.has(p) then run.room.session:press(p, kind, value) end end,
		steer = function(p: Player, ...) if run and run.has(p) then run.room.session:steer(p, ...) end end,
		joined = function(p: Player)
			here[p] = true
			if opened and not (run and run.has(p)) then sendHome({ p }) end -- too late for this fight
		end,
		leaving = function(p: Player)
			here[p] = nil
			if run then run.leave(p) end
		end,
	}
end
return Guardians
