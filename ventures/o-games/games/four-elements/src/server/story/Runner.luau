--!strict
-- Plays one story chapter in this server: waits for the party, builds the place, joins the chapter's rules
-- (shared/story/Stage) to the fight (Room), keeps checkpoints, pays at the end, sends everyone home.
-- Owner: story framework (stream 9).
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Types = require(Shared.api.Types)
local Profile = require(Shared.economy.Profile)
local Temples = require(Shared.economy.Temples)
local Book = require(Shared.story.Book)
local Picks = require(Shared.story.Picks)
local Stage = require(Shared.story.Stage)
local Server = script.Parent.Parent
local Actions = require(Server.common.Actions)
local Analytics = require(Server.common.Analytics)
local Data = require(Server.common.Data)
local Guard = require(Server.common.Guard)
local Travel = require(Server.common.Travel)
local Bodies = require(Server.fight.Bodies)
local Rigs = require(script.Parent.Rigs)
local Room = require(script.Parent.Room)
local Runner = {}
Runner.WAIT = 25 -- seconds for the second player to arrive
Runner.HOME = 90 -- seconds the result stays before everyone is sent back
Runner.AHEAD, Runner.BEHIND = 4, 14 -- studs a rider's own screen may be ahead of or behind the server

-- The place: the map module's parts, and a floor where the chapter has arena ground.
local function build(chapter: any, origin: Vector3, element: string): Model
	local maps = ServerStorage.Maps
	local Kit = require(maps.common.Kit) :: any
	local at: any = maps
	for _, name in string.split(chapter.map, "/") do at = at and at:FindFirstChild(name) end
	if not at then warn("no map", chapter.map) end
	local k = Kit.build(chapter, origin, if at then require(at) :: any else nil, element)
	if chapter.ground then
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.Transparency, p.CastShadow = "Ground", true, 1, false
		p.Size, p.Position = Vector3.new(140, 6, 140), origin - Vector3.new(0, 3, 0)
		p.Parent = k.model
	end
	k.model.Parent = workspace
	return k.model
end

-- One chapter from the moment everyone is here. o: chapter, players = { Player }, over(won)
function Runner.play(o: any): any
	local chapter = o.chapter
	local first = Data.get(o.players[1]) :: Types.Profile
	local from, phase = Book.from(first, chapter.id)
	local rank = #first.story.temples + 1
	local origin = Vector3.zero
	local members: { any } = {}
	local waiting = #o.players
	for _, p in o.players do
		task.spawn(function()
			local d, model = Data.get(p), nil
			local good, err = pcall(function() model = Bodies.player(p) end)
			if not good then warn("no character for", p.UserId, err) end
			if d and model and p.Parent then table.insert(members, { player = p, model = model, kit = Profile.kit(d), name = p.DisplayName }) end
			waiting -= 1
		end)
	end
	Rigs.build(Rigs.of(chapter), o.players[1])
	local place = build(chapter, origin, first.start)
	local since = os.clock()
	while waiting > 0 and os.clock() - since < 15 do task.wait(0.05) end
	for i = #members, 1, -1 do if not members[i].player.Parent then table.remove(members, i) end end -- gone while the place loaded
	if #members == 0 then place:Destroy(); return nil end

	local stage: any = nil
	local paid: { [Player]: boolean } = {}
	local kept = "" -- the checkpoint already saved
	local began = os.clock()
	local clocks: { [number]: number } = {} -- how far each rider should be by now

	-- What a player did, for the reward rules.
	local function effort(f: any, won: boolean): any
		local sets, used = 0, {}
		for _ in f.setsHit or {} do sets += 1 end
		for _, s in f.sets do for _, id in s.skills do table.insert(used, id) end; if s.ult and s.ult ~= "" then table.insert(used, s.ult) end end
		return { cleared = won, stats = table.clone(f.stats), landed = table.clone(f.landedBy), setsLanded = sets, used = used, seconds = os.clock() - began }
	end
	local function pay(room: any, f: any, won: boolean): any
		local p: Player = room.members[f.id].player
		if paid[p] or not Data.get(p) then return nil end
		paid[p] = true
		local before = table.clone((Data.get(p) :: any).elements)
		local slots = (Data.get(p) :: any).slots
		local had = { ults = table.clone((Data.get(p) :: any).ults), looks = table.clone((Data.get(p) :: any).looks.owned) }
		local got = Data.chapter(p, chapter, effort(f, won))
		local won2: any = nil
		Data.change(p, function(d)
			if won then d.story.checkpoint = nil end
			for _, e in d.elements do if not table.find(before, e) then won2 = e; Picks.offer(d, e) end end
		end)
		local d = Data.get(p) :: Types.Profile
		local open = Temples.open(d)
		local new = {} -- ultimates and looks, to be named on the result
		for id in d.ults do if not had.ults[id] then table.insert(new, id) end end
		for id in d.looks.owned do if not had.looks[id] then table.insert(new, id) end end
		return { items = new, paid = got, element = won2, slot = d.slots > slots, next = if won and open[1] and Book.ById[open[1]] then open[1] else nil }
	end
	-- Everything a player would lose by leaving now: the step and phase to start from next time.
	local function keep(room: any)
		local at = stage.checkpoint
		local part = stage.phase
		if stage.n == at then
			local low: number? = nil
			for _, b in stage.bosses do if b.f.state ~= "dead" then low = math.min(low or 99, b.phase) end end
			if stage.rival and stage.rival.f.state ~= "dead" then low = stage.rival.phase end
			part = low or part
		end
		local key = at * 10 + math.clamp(part, 1, 9)
		if tostring(key) == kept then return end
		kept = tostring(key)
		for _, f in room.players do
			local p: Player = room.members[f.id].player
			if f.gone or not Data.get(p) or not Book.may(Data.get(p) :: any, chapter.id) then continue end
			Data.change(p, function(d) d.story.checkpoint = { chapter = chapter.id, phase = key } end)
			Data.saveSoon(p)
		end
	end

	local room: any = nil
	local ending = false
	local function finish(won: boolean)
		if ending then return end
		ending = true
		for _, f in room.players do
			if f.gone then continue end
			local r = pay(room, f, won)
			local p = room.members[f.id].player
			Analytics.log(p, "chapter_clear", { chapter = chapter.id, seconds = math.floor(os.clock() - began), tries = stage.losses + 1 })
			local info: any = { won = won, chapter = chapter.id, time = stage.t, losses = stage.losses }
			for k, v in r or {} do info[k] = v end
			room:flush()
			Net.Story:FireClient(p, "end", info)
			Data.saveSoon(p)
		end
		o.over(won)
	end

	room = Room.new({
		origin = origin, players = members, ground = chapter.ground, edge = if chapter.ground then (chapter.reach or 52) + 4 else math.huge,
		half = if chapter.ground then (chapter.reach or 52) + 4 else nil,
		info = { chapter = chapter.id, element = first.start },
		hook = {
			start = function(r)
				local fight = r.fight
				local world = {
					fight = fight, rng = fight.rng,
					spawn = function(s) return r:spawn(s) end,
					remove = function(id) r:remove(id) end,
					place = function(id, x, y, z)
						local fx, fz = nil, nil
						local st = stage and stage.step
						if st and st.route then local _, dx, dz = Stage.way(st.route, x, y, z); fx, fz = dx, dz end
						clocks[id] = nil
						r:place(id, x, y, z, fx, fz)
						-- Ends the throw or dash they were in: their own device would carry it on from here, back into the water.
						if r.members[id] then table.insert(fight.waiting, { type = "impulse", id = id, x = 0, y = 0, z = 0, set = true }) end
					end,
					say = function(kind, info) if kind ~= "end" then r:say(kind, info) end end,
				}
				r:say("chapter", { id = chapter.id, rank = rank, players = #r.players })
				r.carries = chapter.solids ~= nil
				for _, st in chapter.steps do if st.wind or st.lifts or st.ride or st.boss and #st.boss.phases > 0 then r.carries = true end end
				stage = Stage.new(chapter, world, r.players, { rank = rank, from = from, phase = phase, mine = r.members[1].kit })
				r.stage = stage
				for _, f in r.players do Analytics.log(r.members[f.id].player, "chapter_start", { chapter = chapter.id }) end
			end,
			before = function(r, inputs, dt)
				stage:before(r.fight, inputs, dt)
				local ride = stage.step.ride
				if not ride then return end
				for _, f in r.players do
					local b = stage.riders[f.id]
					if f.gone or f.state == "dead" or not b then continue end
					local clock = (clocks[f.id] or b.s) + ride.speed * dt
					clocks[f.id] = clock
					local s, side, up = r:along(f.id, stage.step.route)
					b.now = math.max(b.s, math.clamp(s, clock - Runner.BEHIND, clock + Runner.AHEAD))
					b.side = math.clamp(side, -ride.half, ride.half)
					if ride.up then b.up = math.clamp(up, -ride.up, ride.up) else b.hop = math.max(0, up) end
				end
			end,
			after = function(r, events, dt)
				stage:after(r.fight, events, dt)
				if stage.over then finish(stage.over == "won") end
			end,
		},
	})
	room:start()

	local tick = 0
	return {
		room = room,
		step = function(dt: number)
			-- On a ride the player's own machine carries the body along the track.
			if stage and stage.step.ride then
				for id, m in room.members do
					local root = m.model:FindFirstChild("HumanoidRootPart")
					if root and not room.fight.fighters[id].gone then Guard.placed(m.player, root.Position.X - origin.X, root.Position.Z - origin.Z) end
				end
			end
			room:step(dt)
			tick -= dt
			if tick <= 0 and stage and not ending then tick = 1; keep(room) end
		end,
		press = function(p: Player, kind: any, value: any)
			if kind == "skip" then
				if stage and room:idOf(p) == 1 then stage:skip() end
			else room.session:press(p, kind, value) end
		end,
		steer = function(p: Player, ...) room.session:steer(p, ...) end,
		has = function(p: Player): boolean return room:idOf(p) ~= nil end,
		leave = function(p: Player)
			local id = room:idOf(p)
			local f = id and room.fight.fighters[id]
			if not f or f.gone then return end
			if not ending then
				pay(room, f, false)
				Analytics.log(p, "chapter_fail", { chapter = chapter.id, seconds = math.floor(os.clock() - began), tries = stage.losses + 1 })
			end
			room:leave(p)
			if room:here() == 0 then room:stop() end
		end,
	}
end

-- A server opened with a story ticket.
function Runner.start(ticket: Types.Ticket): any
	local chapter = Book.ById[ticket.mode]
	assert(chapter, "no chapter " .. ticket.mode)
	local here: { [Player]: boolean } = {}
	local home: { [Player]: boolean } = {}
	local run: any, opened = nil, false
	local since = os.clock()
	local function sendHome(list: { Player })
		local go = {}
		for _, p in list do if p.Parent and not home[p] and not Travel.moving(p) then home[p] = true; table.insert(go, p) end end
		if #go > 0 and not Travel.home(go) then for _, p in go do home[p] = nil end end
	end
	local function full(): boolean
		for _, s in ticket.seats do
			local p = if s.userId then Players:GetPlayerByUserId(s.userId) else nil
			if s.userId and not (p and here[p]) then return false end
		end
		return true
	end
	Actions.on("home", function(p)
		if run then run.leave(p) end
		sendHome({ p })
		return true
	end)
	task.spawn(function()
		while not opened do
			task.wait(0.25)
			if next(here) == nil then since = os.clock(); continue end
			if not full() and os.clock() - since < Runner.WAIT then continue end
			opened = true
			local list = {}
			for _, s in ticket.seats do
				local p = if s.userId then Players:GetPlayerByUserId(s.userId) else nil
				if p and here[p] and Data.get(p) then table.insert(list, p) end
			end
			if #list > 0 then
				run = Runner.play({ chapter = chapter, players = list, over = function() task.delay(Runner.HOME, function() sendHome(Players:GetPlayers()) end) end })
				for _, p in list do if run and not here[p] then run.leave(p) end end
			end
			if not run then sendHome(Players:GetPlayers()) end
		end
	end)
	return {
		inFight = function(p: Player): boolean return run ~= nil and run.has(p) and not run.room.over end,
		step = function(dt: number) if run and not run.room.over then run.step(dt) end end,
		press = function(p: Player, kind: any, value: any) if run and run.has(p) then run.press(p, kind, value) end end,
		steer = function(p: Player, ...) if run and run.has(p) then run.steer(p, ...) end end,
		joined = function(p: Player)
			here[p] = true
			if opened and not (run and run.has(p)) then sendHome({ p }) end -- too late for this attempt
		end,
		leaving = function(p: Player)
			here[p] = nil
			if run then run.leave(p) end
		end,
	}
end
return Runner
