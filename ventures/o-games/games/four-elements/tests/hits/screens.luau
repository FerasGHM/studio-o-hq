--!nocheck
-- One fight on several machines at once. tests/match/roblox.luau is one pretend Roblox in which server
-- and client share the bodies, so nothing ever arrives late there. Here the server and every player have
-- a pretend Roblox of their own: each machine moves its own body, and everything else (bodies, messages,
-- snapshots) reaches the others only after the time their connections take. The code that runs is the
-- game's own: server/fight/Session on one side, client/common/FightClient with fx on the other.
--   local s = Screens.new({ seed, seats = { { team, kit, lag?, jitter?, player?, brain? } }, grid?, ring? })
--       player = false: a bot, moved by the server through `brain`
--   s.seats[i]   .id .player .world (its screen) .press(kind, value) .move(x, z)
--   s.each = fn(dt)          before every frame: the hands of the players
--   s.watch = { fired = fn(seat, events), drawn = fn(seat), stepped = fn(fight, events), before = fn(fight), put = fn(id) }
--   s.step()                 one frame everywhere
local World = require("../match/roblox")
local Lens = require("./lens")
local Screens = {}
local FRAME = 1 / 60
local BUFFER = 0.06 -- a body that another machine moves is shown this much later still, so that it moves evenly
Screens.EDGE = 58 -- how far from the middle the walls of a 30-cell arena let a body go

local function edge(x, z, far)
	x, z = math.clamp(x, -far, far), math.clamp(z, -far, far)
	local over = (math.abs(x) + math.abs(z)) * 0.7071 - far
	if over > 0 then x -= math.sign(x) * over * 0.7071; z -= math.sign(z) * over * 0.7071 end
	return x, z
end

function Screens.new(o)
	local s = { seats = {}, t = 0, watch = {}, each = nil, errors = {} }
	local dice = o.seed * 7919 % 2147483646 + 1
	local function roll() dice = dice * 48271 % 2147483647; return dice / 2147483647 end
	s.roll = roll
	local sw = World.new({ seed = o.seed })
	s.server = sw
	sw.booted = true
	local V3, CF = sw.roblox.Vector3, sw.roblox.CFrame
	local Material = sw.roblox.Enum.Material
	local Session = sw.server.load("server/fight/Session")
	local Bodies = sw.server.load("server/fight/Bodies")
	local far = (o.grid or 30) * 2 - 2
	local made = 0

	---------------------------------------------------------------- The server and its bodies
	local session = Session.new(V3.zero, function() end, { countdown = 0, grid = o.grid, ring = o.ring, open = true, info = { mode = o.mode or "duel" } })
	s.session = session
	local put = session.put
	function session:put(id, at)
		put(session, id, at)
		local seat = s.seats[id]
		if seat and seat.world and seat.root then
			local cf = session.entries[id].root.CFrame
			seat.world.task.delay(seat.lag, function() seat.root.CFrame = cf; seat.root.AssemblyLinearVelocity = V3.zero end)
			if s.watch.put then s.watch.put(id) end
		end
	end
	local function wallAt(x, z)
		local a = session.arena
		local i = a:indexAt(x, z)
		return i ~= nil and a.cells[i] ~= nil and a.cells[i].wall > 0
	end
	-- What keeps a body in: the arena's walls and the raised ones.
	local function hold(seat, root)
		local cf = root.CFrame
		local x, z = edge(cf.X, cf.Z, far)
		local was = seat.at or cf.Position
		if wallAt(x, z) and not wallAt(was.X, was.Z) then -- slides along it, as a body does
			if not wallAt(x, was.Z) then z = was.Z elseif not wallAt(was.X, z) then x = was.X else x, z = was.X, was.Z end
		end
		if x ~= cf.X or z ~= cf.Z then seat.stopped = s.t; root.CFrame = cf + V3.new(x - cf.X, 0, z - cf.Z) end
		seat.at = root.Position
	end

	for i, x in o.seats do
		local seat = { id = i, team = x.team, kit = x.kit, lag = x.lag or 0.05, jitter = x.jitter or 0, brain = x.brain, past = {}, queue = 0 }
		s.seats[i] = seat
		if x.player ~= false then
			seat.player = sw.player("P" .. i, { id = 100 + i })
			sw.raw(seat.player).own.GetNetworkPing = function() return seat.lag end
		end
		sw.task.spawn(function()
			seat.model = if seat.player then Bodies.player(seat.player) else Bodies.bot(x.kit.sets[1].lead, "Bot" .. i, sw.server.env.Random.new(i))
			made += 1
		end)
	end
	sw.run(1, function() return made == #o.seats end)
	for i, seat in s.seats do
		session:add({ player = seat.player, brain = if seat.player then nil else seat.brain, model = seat.model, name = "F" .. i }, seat.team, seat.kit)
		seat.body = seat.model.HumanoidRootPart
		seat.hum = seat.model.Humanoid
	end

	---------------------------------------------------------------- Bodies between machines
	-- Where a body was `ago` seconds before now, as its own machine had it.
	local function where(seat, ago)
		local past = seat.past
		local at = s.t - ago
		for n = #past, 1, -1 do
			local a = past[n]
			if a.t <= at then
				local b = past[n + 1]
				if not b then return a.cf, a.v end
				local k = (at - a.t) / (b.t - a.t)
				if (b.cf.Position - a.cf.Position).Magnitude > 12 then k = math.floor(k) end -- put elsewhere, not moved
				return a.cf:Lerp(b.cf, k), a.v
			end
		end
		return past[1].cf, past[1].v
	end
	local function place(w, root, hum, cf, v)
		root.CFrame = cf
		root.AssemblyLinearVelocity = v
		w.raw(hum).props.FloorMaterial = if cf.Y <= 3.05 and v.Y <= 0.1 then Material.Plastic else Material.Air
	end
	sw.services.RunService.PostSimulation:Connect(function()
		for _, seat in s.seats do
			if seat.world and seat.past[1] then place(sw, seat.body, seat.hum, where(seat, seat.lag + BUFFER))
			elseif not seat.world then hold(seat, seat.body) end
		end
	end)
	sw.services.RunService.Heartbeat:Connect(function(dt)
		local ok, err = pcall(session.step, session, dt)
		if not ok then table.insert(s.errors, "server: " .. tostring(err)) end
	end)
	-- Every step of the rules, before anything is sent.
	local own = session.fight.step
	session.fight.step = function(self, dt, inputs)
		if s.watch.before then s.watch.before(self) end
		local ev = own(self, dt, inputs)
		if s.watch.stepped then s.watch.stepped(self, ev) end
		return ev
	end

	---------------------------------------------------------------- Each player's machine
	for i, seat in s.seats do
		if not seat.player then continue end
		local w = World.new({ seed = o.seed * 31 + i, screen = o.screen })
		seat.world = w
		w.player("P" .. i, { id = 100 + i, ["local"] = true })
		w.server.load("shared/api/Net")
		seat.models = {}
		local n = 0
		for j in s.seats do
			w.task.spawn(function()
				if j == i then w.me:LoadCharacterWithHumanoidDescriptionAsync(w.make("HumanoidDescription")); seat.models[j] = w.me.Character
				else
					seat.models[j] = w.services.Players:CreateHumanoidModelFromDescriptionAsync(w.make("HumanoidDescription"))
					seat.models[j].Parent = w.workspace
				end
				n += 1
			end)
		end
		w.booted = true
		w.run(1, function() return n == #s.seats end)
		seat.root, seat.localHum = seat.models[i].HumanoidRootPart, seat.models[i].Humanoid
		seat.root.CFrame = seat.body.CFrame
		local floor = w.raw(w.workspace).own
		floor.Raycast = function(_, from, way)
			if way.Y <= -4 then -- the floor is at height 0, whatever the ray starts from
				local k = from.Y / -way.Y
				if k < 0 or k > 1 then return nil end
				return { Instance = w.workspace.Terrain, Material = Material.Grass, Position = from + way * k, Normal = V3.new(0, 1, 0), Distance = way.Magnitude * k }
			end
			local d, long = way.Unit, way.Magnitude
			local inside = wallAt(from.X, from.Z) -- a ray does not meet the part it starts in
			for k = 0, long, 0.5 do
				local p = from + d * k
				local x, z = edge(p.X, p.Z, far + 1)
				local wall = wallAt(p.X, p.Z)
				if not wall then inside = false end
				if x ~= p.X or z ~= p.Z or wall and not inside then return { Instance = w.workspace.Terrain, Material = Material.Rock, Position = p, Normal = -d, Distance = k } end
			end
			return nil
		end
		local Client = w.client.load("client/common/FightClient")
		seat.client, seat.Anim, seat.Director = Client, w.client.load("client/fx/Anim"), w.client.load("client/fx/Director")
		seat.Acts = w.client.load("client/fx/Acts")
		seat.Show, seat.Camera = w.client.load("client/fx/Show"), w.client.load("client/fx/Camera")
		seat.Director.reach = far + 16
		Client.ground = function() return nil end
		w.task.spawn(function() Client.start(function() end) end)
		-- What this player sends reaches the server after their connection's time.
		local remotes = w.services.ReplicatedStorage.Remotes
		local there = sw.services.ReplicatedStorage.Remotes
		w.raw(remotes.Press).own.FireServer = function(_, kind, value) sw.task.delay(seat.lag + roll() * seat.jitter, function() session:press(seat.player, kind, value) end) end
		w.raw(remotes.Steer).own.FireServer = function(_, a, b, c, d) sw.task.delay(seat.lag + roll() * seat.jitter, function() session:steer(seat.player, a, b, c, d) end) end
		seat.remotes = remotes
		w.services.RunService.PostSimulation:Connect(function()
			hold(seat, seat.root)
			for j, other in s.seats do
				if j ~= i and other.past[1] then
					local cf, v = where(other, (if other.world then other.lag + BUFFER else 0) + seat.lag + BUFFER)
					place(w, seat.models[j].HumanoidRootPart, seat.models[j].Humanoid, cf, v)
				end
			end
			seat.localHum.WalkSpeed = seat.speed or 16
			-- Head, chest and limbs stand where the pose has them, as in Roblox: shots and effects ask for them.
			for _, m in seat.models do
				local list = {}
				Lens.boxes(m, list, nil, not seat.Director.busy())
				local back = m.HumanoidRootPart.CFrame:Inverse()
				for _, b in list do w.raw(m[b.part]).offset = back * b.cf * CF.new(b.mid) end
			end
		end)
		w.client.env.game:GetService("RunService"):BindToRenderStep("Watch", 1e6, function() if s.watch.drawn then s.watch.drawn(seat) end end)
		local E = w.roblox.Enum
		local uis = w.services.UserInputService
		local KEY = { dash = { "Q" }, ult = { "G" }, skill = { "E", "R", "C" }, swap = { "One", "Two" } }
		function seat.press(kind, value)
			if kind == "strike" then uis.InputBegan:Fire({ UserInputType = E.UserInputType.MouseButton1, KeyCode = E.KeyCode.World0 }, false)
			elseif kind == "guard" then uis[if value then "InputBegan" else "InputEnded"]:Fire({ UserInputType = E.UserInputType.Keyboard, KeyCode = E.KeyCode.F }, false)
			elseif kind == "jump" then -- as the jump button does; Roblox's own space bar does not ask for the state
				local info = Client.info()
				if info and (info.state == "idle" or info.state == nil) then seat.localHum:ChangeState(E.HumanoidStateType.Jumping) end
			else uis.InputBegan:Fire({ UserInputType = E.UserInputType.Keyboard, KeyCode = E.KeyCode[KEY[kind][if type(value) == "number" then value else 1]] }, false) end
		end
		function seat.move(x, z)
			local l = math.max(1, math.sqrt(x * x + z * z))
			seat.localHum:Move(V3.new(x / l, 0, z / l))
		end
	end

	---------------------------------------------------------------- What the server says, to one machine
	local function parcel(seat, v)
		if type(v) ~= "table" then return v end
		if typeof(v) == "Instance" or getmetatable(v) ~= nil then
			for j, x in s.seats do if x.model == v then return seat.models[j] end end
			return nil
		end
		local out = {}
		for k, x in v do out[k] = parcel(seat, x) end
		return out
	end
	sw.heard = function(p, name, ...)
		local seat
		for _, x in s.seats do if x.player == p then seat = x end end
		if not seat or not seat.world then return end
		local a = table.pack(...)
		for n = 1, a.n do a[n] = parcel(seat, a[n]) end
		local w = seat.world
		local after = seat.lag + roll() * seat.jitter
		if name ~= "Snapshot" then -- messages keep their order; a snapshot may overtake or be overtaken
			after = math.max(after, seat.queue - w.t)
			seat.queue = w.t + after
		end
		w.task.delay(after, function()
			if name == "Events" and s.watch.fired then s.watch.fired(seat, a[1]) end
			seat.remotes[name].OnClientEvent:Fire(table.unpack(a, 1, a.n))
		end)
	end

	function s.step()
		if s.each then s.each(FRAME) end
		sw.run(FRAME)
		s.t += FRAME
		for _, seat in s.seats do
			if seat.world then local speed = seat.hum.WalkSpeed; seat.world.task.delay(seat.lag, function() seat.speed = speed end) end
		end
		for _, seat in s.seats do if seat.world then seat.world.run(FRAME) end end
		for _, seat in s.seats do
			local root = if seat.world then seat.root else seat.body
			-- A picture of the body shifts it for an instant; that place is never sent.
			table.insert(seat.past, { t = s.t, cf = root.CFrame, v = root.AssemblyLinearVelocity })
			if #seat.past > 90 then table.remove(seat.past, 1) end
		end
	end
	function s.run(seconds, stop)
		local till = s.t + seconds
		while s.t < till do
			s.step()
			if stop and stop() then return true end
		end
		return stop == nil
	end
	function s.problems()
		local list = table.clone(s.errors)
		local seen = {}
		for _, w in { sw, table.unpack((function() local l = {}; for _, x in s.seats do if x.world then table.insert(l, x.world) end end; return l end)()) } do
			for _, e in w.errors do table.insert(list, string.sub(e, 1, 400)) end
			for _, e in w.warnings do table.insert(list, "warning: " .. string.sub(e, 1, 300)) end
		end
		local out = {}
		for _, e in list do if not seen[e] then seen[e] = true; table.insert(out, e) end end
		return out
	end
	session:start()
	return s
end
return Screens
