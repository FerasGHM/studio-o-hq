--!nocheck
-- Watches a fight of screens.luau and compares what the rules decided with what each player's screen
-- showed. Every fault has a code, a cause key (what it has in common with others) and the moment.
-- `placed` = the test itself puts bodies in place; the second after that is not judged.
--   local j = Judge.new(s, placed?)   ... s.run(60) ...   j.verdict() -> { faults, counts }
local Expect = require("./expect")
local Lens = require("./lens")
local Judge = {}
local G = Expect.GRAVITY

local function flatten(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) end

function Judge.new(s, placed)
	local Moves = s.server.server.load("shared/rules/Moves")
	local j = { faults = {}, counts = {}, screens = {}, truth = {}, blows = {}, losses = {}, cover = {} }
	local function count(k, n) j.counts[k] = (j.counts[k] or 0) + (n or 1) end
	local function fault(code, key, t, detail) table.insert(j.faults, { code = code, key = key, t = t, detail = detail }) end
	local function moveOf(id, air)
		for _, chain in Moves.Strikes do for _, m in chain do if m.id == id then return Moves.resolve(m, air) end end end
		return Moves.ById[id] and Moves.resolve(Moves.ById[id], air)
	end

	---------------------------------------------------------------- Writing down
	for i, seat in s.seats do
		j.truth[i] = {} -- where the body really is, on the machine that moves it
		if seat.world then
			local scr = { frames = {}, events = {}, shots = {}, moves = {} }
			j.screens[i] = scr
			local Director, Show = seat.Director, seat.Show
			-- Every move has poses of its own for whoever it hits: learn their names.
			for name, act in seat.Acts and seat.Acts.All or {} do
				if act.foe then Expect.HURT[act.foe], Expect.OWN[act.foe] = true, true end
				for n = 2, act.way and #act.way or 0 do -- when it has let the body go half of its throw
					local a, b = act.way[n - 1], act.way[n]
					if a[2] < 0.5 and b[2] >= 0.5 then Expect.WAY[name] = a[1] + (b[1] - a[1]) * (0.5 - a[2]) / (b[2] - a[2]) end
				end
				if act.lies then Expect.OWN[name] = true end
				for _, tail in Expect.TAILS do if string.find(name, tail .. "$") or string.find(name, tail .. "Air$") then Expect.HURT[name], Expect.OWN[name] = true, true end end
			end
			-- Every special camera shot: what asked for it, and what it replaced.
			local asked = "?"
			for _, name in { "launch", "contact", "wide", "orbit", "whip", "finish", "coil", "face", "thrown" } do
				local fn = Director[name]
				Director[name] = function(...) asked, scr.face = name, if name == "face" then { ... } else nil; fn(...); asked = "?" end
			end
			local play = Director.play
			Director.play = function(path, time, rank, ...)
				local mine = { name = if asked ~= "?" then asked elseif scr.now and string.find(scr.now, "^cine") then "scene" else "picture of a move", t = seat.world.t, time = time, rank = rank, event = scr.now }
				if asked == "face" then mine.face, mine.insert = table.find(seat.models, scr.face[1]), scr.face[4] end
				local wrapped = function(...) mine.seen = seat.world.t; return path(...) end
				play(wrapped, time, rank, ...)
				table.insert(scr.shots, mine)
			end
			local view = seat.Camera.fight
			seat.Camera.fight = function(me, foe, ...) scr.foe = foe.Parent; return view(me, foe, ...) end
			local event = Show.event
			Show.event = function(e)
				if e.type == "move" then table.insert(scr.moves, { t = seat.world.t, e = e }) end
				scr.now = e.type .. (if e.move then ":" .. e.move else ""); event(e); scr.now = nil
			end
		end
	end
	local before = {}
	s.watch.before = function(fight)
		for i, f in fight.fighters do before[i] = { hp = f.hp, state = f.state, y = f.y, grounded = f.grounded, burn = f.burnT > 0, cd = f.comboHits, brawl = f.lastHurt } end
	end
	s.watch.stepped = function(fight, events)
		local v, told = {}, {}
		for _, e in events do
			if e.type == "impulse" then v[e.id] = e
			elseif e.type == "hit" or e.type == "beat" or e.type == "blocked" or e.type == "guardbreak" or e.type == "splat" or e.type == "defend" then told[e.id] = true end
			if e.type == "hit" or e.type == "cineend" or e.type == "splat" then
				e.v = if v[e.id] then { x = v[e.id].x, y = v[e.id].y, z = v[e.id].z } else nil
				e.up = before[e.id].y > 2 or not before[e.id].grounded
				count("hits")
				local f = fight.fighters[e.id]
				local a = fight.fighters[e.from]
				e.near = a and flatten(f, a)
			end
		end
		-- Blows that the rules let nobody feel: against a raised wall, or against someone who is safe just then.
		for i, f in fight.fighters do
			if f.state ~= "active" or not f.move or f.move.shape.kind == "proj" then continue end
			for n, o in fight.fighters do
				if o.team ~= f.team and (o.invuln > 0 or fight.arena:wallBetween(f.x, f.z, o.x, o.z)) then
					j.cover[i * 100 + n] = j.cover[i * 100 + n] or {}
					table.insert(j.cover[i * 100 + n], s.t)
				end
			end
		end
		for i, f in fight.fighters do
			local lost = before[i].hp - f.hp
			if lost > 0.001 and not told[i] then
				if lost < 0.5 then count("burn frames") else fault("silent loss", before[i].state, s.t, string.format("fighter %d lost %.1f", i, lost)) end
			end
		end
	end
	s.watch.fired = function(seat, list)
		local scr = j.screens[seat.id]
		for _, e in list do if e.type ~= "impulse" then table.insert(scr.events, { t = seat.world.t, e = e }) end end
	end
	s.watch.put = function(id)
		table.insert(j.blows, { put = id, t = s.t })
		if placed or s.session.fight.fighters[id].t == 0 and s.session.fight.fighters[id].hp >= 119 then return end -- the test, or a fighter who comes back
		local f = s.session.fight.fighters[id]
		fault("server corrects a position", f.state, s.t, string.format("fighter %d at %.0f, %.0f, state %s for %.2f s", id, f.x, f.z, f.state, f.t))
	end
	s.watch.drawn = function(seat)
		local scr, w = j.screens[seat.id], seat.world
		local info = seat.client.info()
		if not info or s.t < 1.5 then return end -- the first pictures put everyone in their place
		local row = { t = w.t, st = s.t, bodies = {}, wall = seat.stopped ~= nil and s.t - seat.stopped < 0.03 }
		for i in s.seats do
			local m = seat.models[i]
			local root = m.HumanoidRootPart
			local cf = root.CFrame
			local hip, waist = m.LowerTorso.Root, m.UpperTorso.Waist
			local body = cf * hip.Transform
			if hip:IsA("AnimationConstraint") and hip.Attachment0 then -- drawn away from its place for this picture
				local a = hip.Attachment0.CFrame
				scr.rest = scr.rest or {}
				local rest = scr.rest[m] or { a = a }
				if rest.last == a then rest.a = a end -- it is moved for one picture at most, so what stays is its place
				rest.last, scr.rest[m] = a, rest
				body = cf * (a * rest.a:Inverse()) * hip.Transform
			end
			local chest = body * waist.Transform.Rotation
			local up, look = chest.UpVector, chest.LookVector
			local clip, p = seat.Anim.doing(m)
			local st = info.states[i]
			local legs = math.deg(math.acos(math.clamp(m.RightUpperLeg.RightHip.Transform.UpVector:Dot(m.LeftUpperLeg.LeftHip.Transform.UpVector), -1, 1))) -- how wide the step is
			row.bodies[i] = { x = body.X, y = body.Y - 3, z = body.Z, rx = cf.X, ry = cf.Y - 3, rz = cf.Z, rlx = cf.LookVector.X, rlz = cf.LookVector.Z, up = body.UpVector.Y, ux = up.X, uy = up.Y, uz = up.Z, lx = look.X, ly = look.Y, lz = look.Z, clip = clip, p = p, legs = legs, state = st and st.state, hidden = m.UpperTorso.LocalTransparencyModifier >= 1 }
		end
		local cam = w.workspace.CurrentCamera
		local cf = cam.CFrame
		local newest = nil
		for n = #scr.shots, math.max(1, #scr.shots - 4), -1 do if scr.shots[n].seen and scr.shots[n].seen >= math.min(w.t - 0.02, scr.drawnAt or 0) then newest = scr.shots[n]; break end end
		row.cam = { foe = scr.foe, at = table.find(seat.models, scr.foe), x = cf.X, y = cf.Y, z = cf.Z, lx = cf.LookVector.X, ly = cf.LookVector.Y, lz = cf.LookVector.Z, fov = cam.FieldOfView, shot = newest }
		scr.drawnAt = w.t
		if newest then
			row.cam.full, row.cam.whose, row.cam.hidden = Lens.look(cf, cam.FieldOfView, seat.models, newest.face and w.t - newest.t < newest.insert and newest.face)
		end
		table.insert(scr.frames, row)
	end

	---------------------------------------------------------------- Comparing
	local function covered(from, id, st)
		for _, t in j.cover[from * 100 + id] or {} do if math.abs(t - st) < 0.6 then return true end end
		return false
	end
	local function frameAtServer(frames, st)
		local a, b = 1, #frames
		while a < b do
			local m = (a + b) // 2
			if frames[m].st < st then a = m + 1 else b = m end
		end
		return a
	end
	local function frameAt(frames, t) -- index of the first frame at or after t
		local a, b = 1, #frames + 1
		while a < b do local m = (a + b) // 2; if frames[m].t < t - 1e-6 then a = m + 1 else b = m end end
		return a
	end
	local NEXT = { hit = true, cine = true, beat = true, chase = true, escape = true, respawn = true, ko = true, splat = true, slam = true, down = true, guardbreak = true, blocked = true, cineend = true, dash = true, defend = true, move = true }
	local function angle(a, b) -- how far the chest has turned between two pictures, degrees
		local u = math.clamp(a.ux * b.ux + a.uy * b.uy + a.uz * b.uz, -1, 1)
		local l = math.clamp(a.lx * b.lx + a.ly * b.ly + a.lz * b.lz, -1, 1)
		return math.deg(math.max(math.acos(u), math.acos(l)))
	end

	local function quiet(st) -- the test has just put someone somewhere
		if placed then for _, x in j.blows do if st - x.t > -0.05 and st - x.t < 1.05 then return true end end end
		return false
	end
	-- Protected on purpose: just got up, came back, dashed or left a scene.
	local function safe(scr, i, t)
		for n = #scr.events, 1, -1 do
			local x = scr.events[n]
			if x.t < t - 5.5 then break end
			if x.t <= t + 0.4 and x.e.id == i then
				local y = x.e.type
				if y == "cineend" then return true end
				if x.t > t - 1.3 and (y == "down" or y == "rise" or y == "dash" or y == "escape" or y == "chase") or x.t > t - 2.2 and y == "respawn" then return true end
			end
		end
		return false
	end
	-- Does what is seen of a move touch the body that is seen? On every screen, at the moment the blow is drawn.
	-- Only moves that stand in one place: a sphere or a cone in front of or around the one who uses it.
	local function touches(seat, scr)
		local frames = scr.frames
		for _, it in scr.moves do
			local e = it.e
			local m = moveOf(e.move, e.air)
			local soon = frames[frameAt(frames, it.t + math.min(0.08, e.startup * 0.6))]
			if soon and frames[1].t < it.t and soon.bodies[e.id].clip == nil then
				local stopped = false
				for _, x in scr.events do if x.t >= it.t and x.t < it.t + 0.12 and x.e.id == e.id and x.e ~= e and x.e.type ~= "attune" and x.e.type ~= "reaction" and x.e.type ~= "move" then stopped = true end end
				if not stopped then fault("move without a pose", e.move .. (if e.air then " (air)" else ""), it.t, string.format("fighter %d on the screen of %d", e.id, seat.id)) end
			end
			if not m or m.travel or m.defend or m.shape.kind ~= "sphere" and m.shape.kind ~= "cone" or m.hits then continue end
			local at = frameAt(frames, it.t + e.startup)
			local f = frames[at]
			if not f or not frames[at + 40] then continue end
			local a = f.bodies[e.id]
			local l = math.sqrt(a.rlx ^ 2 + a.rlz ^ 2)
			local lx, lz = a.rlx / l, a.rlz / l
			-- interrupted before the blow, or its answer
			local cut, met = false, {}
			for _, x in scr.events do
				if x.t < it.t - 0.05 then continue end
				if x.t > it.t + e.startup + 0.9 then break end
				if x.e.id == e.id and x.t < it.t + e.startup + 0.45 and (NEXT[x.e.type] and x.e ~= e and not (x.e.type == "move" and x.e.move == e.move) and x.e.type ~= "defend" and x.e.type ~= "dash") then cut = true end
				if x.e.type == "perfect" and x.e.from == e.id then cut = true end
				if x.e.from == e.id and (x.e.type == "hit" and x.e.move == e.move or x.e.type == "blocked" or x.e.type == "perfect" or x.e.type == "guardbreak" or x.e.type == "defend" or x.e.type == "cine") then met[x.e.id] = met[x.e.id] or x end
			end
			for i, b in f.bodies do
				if s.seats[i].team == s.seats[e.id].team then continue end
				local dx, dz = b.x - a.rx, b.z - a.rz
				local gap
				if m.shape.kind == "sphere" then gap = math.sqrt((dx - lx * m.shape.range) ^ 2 + (dz - lz * m.shape.range) ^ 2) - m.shape.radius
				else
					local d = math.sqrt(dx * dx + dz * dz)
					local off = math.deg(math.acos(math.clamp((dx * lx + dz * lz) / math.max(d, 0.01), -1, 1)))
					gap = math.max(d - m.shape.range, if d < 2.5 then -1 else math.rad(off - m.shape.angle) * d)
				end
				local whose = if e.id == seat.id then "seen by the attacker" elseif i == seat.id then "seen by the victim" else "seen by others"
				local x = met[i]
				if x and x.e.type == "hit" then
					count("touch hits")
					local wait = x.t - (it.t + e.startup)
					if e.id == seat.id then count("answer waits", wait); count("answers") end
					if wait > 0.18 then fault("reaction long after the blow", whose, it.t, string.format("%s lands %.2f s before the victim reacts, screen of %d", e.move, wait, seat.id)) end
					if gap > 3.5 then fault("hit without touching", whose, it.t, string.format("%s is drawn %.1f studs away from fighter %d, screen of %d", e.move, gap, i, seat.id)) end
				elseif not x and covered(e.id, i, f.st) then count("blows against a wall or a safe fighter")
				elseif not x and not cut and not (m.ultimate and next(met)) and not safe(scr, i, it.t + e.startup) and gap < -2 and math.abs(b.y - a.y) < 6 and b.state ~= "down" and b.state ~= "dead" and b.state ~= "knocked" and b.state ~= "held" and b.state ~= "cine" and b.state ~= "dash" and not quiet(f.st) then
					fault("goes through without a hit", whose .. ", " .. tostring(b.state), it.t, string.format("%s, %.1f studs inside, fighter %d, clip %s, screen of %d", e.move, -gap, i, tostring(b.clip), seat.id))
				end
			end
		end
	end
	local function reactions(seat, scr)
		local frames = scr.frames
		for n, it in scr.events do
			local e, t = it.e, it.t
			if not e.id then continue end
			local whose = if e.id == seat.id then "own screen" else "other screen"
			if s.seats[e.id].world == nil then whose = "bot, " .. whose end
			local start = frameAt(frames, t)
			if not frames[start] or not frames[start - 1] then continue end
			local was = frames[start - 1].bodies[e.id]
			-- Until when nothing else happens to this body.
			local free = t + 3
			local by = "end"
			for k = n + 1, #scr.events do
				local x = scr.events[k]
				if x.t > t + 3 then break end
				if NEXT[x.e.type] and (x.e.id == e.id or x.e.type == "cine" and x.e.from == e.id) or x.e.type == "chase" and x.e.target == e.id then free, by = x.t, x.e.type; break end
			end
			if frames[#frames].t < math.min(free, t + 0.8) then continue end
			local seed = string.format("screen of %d, fighter %d", seat.id, e.id)
			if e.type == "hit" then
				local m = moveOf(e.move, false)
				local want = Expect.hit(e.move, e, e.v, e.up)
				local kind = if e.down then "knockdown" elseif e.lift > 24 then "launch" else "flinch"
				count("judged " .. kind)
				-- 1. The right pose, in time
				if free > t + 0.1 then
					local seen, turned = nil, 0
					for k = start, #frames do
						local f = frames[k]
						if f.t > t + 0.12 then break end
						local b = f.bodies[e.id]
						if b.clip and (want.clips[b.clip] or Expect.OWN[b.clip]) then seen = seen or f.t end
					end
					for k = start, #frames do
						local f = frames[k]
						if f.t > math.min(free, t + 0.3) then break end
						turned = math.max(turned, angle(was, f.bodies[e.id]))
					end
					local b = frames[math.min(#frames, start + 3)].bodies[e.id]
					if not seen then fault("no reaction", kind .. " shows " .. tostring(b.clip), it.t, e.move .. ", " .. seed .. ", " .. whose)
					elseif turned < 12 and free > t + 0.25 then fault("reaction too small", kind .. " after " .. tostring(was.clip), it.t, string.format("%s, chest turned %.0f degrees, %s", e.move, turned, seed)) end
					-- 2. Not cut short
					if seen then
						local till = math.min(free, t + math.max(0.3, (e.stun or 0.4) - 0.05), t + 0.8)
						for k = start + 4, #frames do
							local f = frames[k]
							if f.t >= till - 0.02 then break end
							local c = f.bodies[e.id].clip
							if not Expect.HURT[c or ""] then
								fault("reaction cut short", kind .. " by " .. tostring(c) .. ", " .. whose, it.t, string.format("%s, after %.2f of %.2f s, %s", e.move, f.t - t, till - t, seed))
								break
							end
							if c == "land" and f.bodies[e.id].y > 2.5 then
								fault("lands in the air", kind .. ", " .. whose, it.t, string.format("%s at height %.1f after %.2f s, %s", e.move, f.bodies[e.id].y, f.t - t, seed))
								break
							end
						end
					end
				end
				-- 3. The body goes up
				if want.lift > 2 then
					local due = e.v.y / G
					if free > t + due + 0.05 then
						local top, half = 0, nil
						for k = start, #frames do
							local f = frames[k]
							if f.t > t + due + 0.35 or f.t > free then break end
							local h = f.bodies[e.id].y - was.y
							top = math.max(top, h)
							if not half and h >= want.lift * 0.4 then half = f.t - t end
						end
						if top < want.lift * 0.5 then fault("not lifted", kind .. ", " .. whose, it.t, string.format("%s: %.1f of %.1f studs, from height %.1f, %s", e.move, top, want.lift, was.y, seed))
						elseif half > due * 0.5 + 0.12 then fault("lifted late", kind .. ", " .. whose, it.t, string.format("%s: %.2f s, %s", e.move, half, seed)) end
					end
				end
				-- 4. The body is thrown or pulled
				if want.push > 3 and e.v then
					local l = math.sqrt(e.v.x ^ 2 + e.v.z ^ 2)
					local dx, dz = e.v.x / l, e.v.z / l
					-- What really happened, on the machine that moves this body
					local due = want.push / l
					local ease = if e.move == "GustPalm" then 0.3 else 0.13 -- its own act holds the body on the palm first
					local truth = s.seats[e.id].world and j.screens[e.id]
					local real = nil
					if truth then
						for _, x in truth.events do
							if x.e.type == "hit" and x.e.of == e.of then
								local k = frameAt(truth.frames, x.t)
								local a, b = truth.frames[k - 1], truth.frames[math.min(#truth.frames, frameAt(truth.frames, x.t + math.min(due, free - t)))]
								if a and b then local p, q = a.bodies[e.id], b.bodies[e.id]; real = (q.rx - p.rx) * dx + (q.rz - p.rz) * dz end
								for n = k, math.min(#truth.frames, k + 30) do if truth.frames[n].wall then real = nil; break end end
								break
							end
						end
					end
					if free > t + due and real ~= nil then
						count("judged push")
						if e.id == seat.id and real < want.push * 0.4 and real < 0.6 * math.max(0, (e.near or 99) - 4) + (if e.move and m and m.push < 0 then 0 else 99) then
							fault("not pushed", e.move .. ", " .. whose, it.t, string.format("%.1f of %.1f studs, %s", real, want.push, seed))
						end
						if real > 3 and e.id ~= seat.id then
							local half, most = nil, 0
							for k = start, #frames do
								local f = frames[k]
								if f.t > t + due + 0.5 or f.t > free then break end
								local b = f.bodies[e.id]
								local go = (b.x - was.x) * dx + (b.z - was.z) * dz
								most = math.max(most, go)
								if not half and go > real * 0.5 then half = f.t - t end
							end
							if not half then fault("push not shown", kind .. ", " .. whose, it.t, string.format("%s: %.1f of %.1f studs, %s", e.move, most, real, seed))
							elseif half > math.max(due * 0.5 + ease, (Expect.WAY[frames[math.min(#frames, start + 3)].bodies[e.id].clip or ""] or 0) + 0.12) then fault("push shown late", kind .. ", " .. whose, it.t, string.format("%s: half way after %.2f s instead of %.2f, %s", e.move, half, due * 0.5, seed)) end
						end
					end
				end
			elseif e.type == "down" or e.type == "ko" then
				-- 5. Falls and stays down until it gets up
				local from = t + (if e.type == "ko" then 1.1 else 0.22)
				local till = math.min(free, t + (if e.type == "ko" then 2 else 0.66))
				count("judged " .. e.type)
				for k = frameAt(frames, from), #frames do
					local f = frames[k]
					if f.t > till - 0.02 then break end
					local b = f.bodies[e.id]
					if math.abs(b.up) > 0.5 and not (Expect.OWN[b.clip or ""] and f.t < t + 0.9) then fault("not lying", e.type .. " shows " .. tostring(b.clip) .. ", " .. whose, it.t, string.format("after %.2f s, %s", f.t - t, seed)); break end
					if b.y > 1.5 then fault("lies in the air", e.type .. ", " .. whose, it.t, string.format("height %.1f after %.2f s, %s", b.y, f.t - t, seed)); break end
				end
			elseif e.type == "perfect" then
				count("judged stagger")
				local b = frames[math.min(#frames, start + 8)].bodies[e.from]
				if b.state == "stun" or b.state == nil then
					if not Expect.HURT[b.clip or ""] then fault("no stagger", "perfect guard, attacker shows " .. tostring(b.clip), it.t, seed) end
				end
			elseif e.type == "blocked" or e.type == "guardbreak" then
				count("judged block")
				local turned = 0
				for k = start, math.min(#frames, start + 14) do turned = math.max(turned, angle(was, frames[k].bodies[e.id])) end
				if turned < 6 and free > t + 0.2 then fault("block without a jolt", e.type .. ", " .. tostring(was.clip), it.t, string.format("%.0f degrees, %s", turned, seed)) end
			elseif e.type == "cine" then
				count("judged scene")
				-- the one who is held must be seen in some pose the whole time
				local bare = 0
				for k = start + 6, #frames do
					local f = frames[k]
					if f.t > math.min(free, t + e.time) then break end
					if not f.bodies[e.id].clip then bare += 1 end
				end
				if bare > 12 then fault("scene without a pose", e.move .. ", " .. (if e.id == seat.id or e.from == seat.id then "in it" else "from outside"), it.t, bare .. " pictures, " .. seed) end
			end
		end
	end

	-- Bodies that are suddenly somewhere else.
	local function jumps(seat, scr)
		local frames, last, off = scr.frames, {}, {}
		for k = 2, #frames do
			local f, p = frames[k], frames[k - 1]
			if quiet(f.st) then continue end
			for i, b in f.bodies do
				local a = p.bodies[i]
				if a.hidden or b.hidden or frames[math.max(1, k - 9)].bodies[i].hidden then off[i] = nil; continue end
				local d = math.sqrt((b.x - a.x) ^ 2 + (b.y - a.y) ^ 2 + (b.z - a.z) ^ 2)
				local r = math.sqrt((b.rx - a.rx) ^ 2 + (b.ry - a.ry) ^ 2 + (b.rz - a.rz) ^ 2)
				local whose = if i == seat.id then "own body" elseif s.seats[i].world then "another player" else "bot"
				-- The drawn body waits for the real one, but not for long: blows would go through it.
				-- Drawn ahead is right when the fighter's own machine has them there already, or soon will.
				local away = math.sqrt((b.x - b.rx) ^ 2 + (b.z - b.rz) ^ 2)
				if away >= 2 then
					local true_ = if s.seats[i].world and i ~= seat.id then j.screens[i].frames else frames
					for n = math.max(1, frameAtServer(true_, f.st - 0.35)), math.min(#true_, frameAtServer(true_, f.st + 0.45)), 2 do
						local o = true_[n].bodies[i]
						away = math.min(away, math.sqrt((b.x - o.rx) ^ 2 + (b.z - o.rz) ^ 2))
					end
				end
				if away < 2 or b.state == "cine" or b.state == "held" or b.state == "dead" then off[i] = nil
				else
					off[i] = off[i] or { t = f.t, most = 0 }
					off[i].most = math.max(off[i].most, away)
					if f.t - off[i].t > 0.7 and not off[i].told then
						off[i].told = true
						fault("drawn beside the real body", whose .. ", " .. tostring(b.state), f.t, string.format("up to %.1f studs for more than 0.7 s, clip %s, fighter %d on the screen of %d", off[i].most, tostring(b.clip), i, seat.id))
					end
				end
				if last[i] and f.t - last[i] < 0.5 then continue end
				local why, latest
				for n = #scr.events, 1, -1 do
					local x = scr.events[n]
					if x.t > f.t then continue end
					if x.t < f.t - 1 then break end
					if x.e.id == i or x.e.from == i and (x.e.type == "cine" or x.e.type == "cineend") or x.e.target == i then latest = x; break end
				end
				local slow = math.max(1, (f.t - p.t) * 60) -- a machine that draws fewer pictures moves things further in each
				if d > 4 * slow and (b.state == "cine" or b.state == "held") then
					last[i] = f.t; count("jumps inside a scene")
				elseif d > 4 * slow and d < 6.5 * slow and latest and latest.e.type == "hit" and f.t - latest.t < 0.05 then
					last[i] = f.t; count("bodies folded over the blow") -- the snap of the hit itself
				elseif d > 4 * slow then
					last[i] = f.t
					if latest and latest.e.type == "respawn" then continue end
					for _, x in j.blows do if x.put == i and f.st - x.t > -0.05 and f.st - x.t < 0.8 then why = "server put it there" end end
					why = why or (if r < d * 0.5 then "drawing" else "body") .. ", after " .. (if latest then latest.e.type .. (if latest.e.move and latest.e.type ~= "hit" then " " .. latest.e.move else "") else "nothing")
					fault("jump", whose .. ", " .. why, f.t, string.format("%.1f studs in one picture, %.2f s after %s, clip %s, fighter %d on the screen of %d", d, latest and f.t - latest.t or -1, latest and latest.e.type .. " " .. tostring(latest.e.move) or "nothing", tostring(b.clip), i, seat.id))
				elseif k > 9 and f.t - frames[k - 9].t < 0.17 then
					local o = frames[k - 9].bodies[i]
					local go = flatten(b, o)
					-- 35 studs a second is well over a run; a body that goes that fast must look like it.
					if go > 6.5 then
						local shown = false
						for n = k - 9, k do local c = frames[n].bodies[i].clip; if c and (Expect.MOVING[c] or Expect.HURT[c] or frames[n].bodies[i].legs > 40 or b.state == "cine" or b.state == "held") then shown = true end end
						if not shown then
							last[i] = f.t
							if latest and latest.e.type == "respawn" then continue end
							fault("moves without a pose", whose .. ", after " .. (if latest then latest.e.type .. " " .. tostring(latest.e.move or "") else "nothing"), f.t, string.format("%.1f studs in 0.15 s, clip %s, step %.0f degrees, state %s, fighter %d on the screen of %d", go, tostring(b.clip), b.legs, tostring(b.state), i, seat.id))
						end
					end
				end
			end
		end
	end

	local function camera(seat, scr)
		local frames = scr.frames
		count("screen seconds", #frames / 60)
		-- Only shots that were really shown; one of lower rank than the present one is refused.
		local shown = nil
		for _, x in scr.shots do
			if not x.seen then continue end
			count("shots")
			count("shot " .. x.name)
			if shown and x.t - shown.seen < 0.05 and x.name ~= "scene" then
				local lasted = x.t - shown.t
				if lasted < shown.time * 0.8 and shown.name ~= "scene" then
					fault("shot cut off", shown.name .. " by " .. x.name, x.t, string.format("%s, after %.2f of %.2f s, by %s, screen of %d", tostring(shown.event), lasted, shown.time, tostring(x.event), seat.id))
				end
			end
			shown = x
		end
		local function turn(a, b) return math.deg(math.acos(math.clamp(a.lx * b.lx + a.ly * b.ly + a.lz * b.lz, -1, 1))) end
		local last, swing = -9, -9
		local function near(k) -- within 6 studs of an opponent: a small step turns the view far
			for n = k, math.min(#frames, k + 42), 6 do
				for i, b in frames[n].bodies do
					if s.seats[i].team ~= s.seats[seat.id].team and flatten(b, frames[n].bodies[seat.id]) < 6 then return true end
				end
			end
			return false
		end
		-- During the shot of a move both fighters should stay in the picture (16 to 9; the chest of each).
		-- Counted as pictures: "seen <what asked for the shot>" and of those "lost me" and "lost foe".
		for _, f in frames do
			local c, me, foe = f.cam, f.bodies[seat.id], f.bodies[f.cam.at]
			if not c.shot or c.shot.name == "scene" or not foe or foe.state == "dead" or me.state == "dead" or foe.state == "cine" or foe.state == "held" or me.state == "cine" or me.state == "held" or quiet(f.st) then continue end
			local flat = math.max(0.001, math.sqrt(c.lx * c.lx + c.lz * c.lz))
			local rx, rz = -c.lz / flat, c.lx / flat -- the picture's right
			local ux, uy, uz = -rz * c.ly, rz * c.lx - rx * c.lz, rx * c.ly -- and its top
			local high = math.tan(math.rad(c.fov) / 2)
			local function out(b)
				local dx, dy, dz = b.x - c.x, b.y + 3 - c.y, b.z - c.z
				local deep = dx * c.lx + dy * c.ly + dz * c.lz
				return deep < 0.3 or math.abs(dx * rx + dz * rz) > deep * high * 16 / 9 or math.abs(dx * ux + dy * uy + dz * uz) > deep * high
			end
			local key = c.shot.name .. " " .. tostring(c.shot.event)
			count("seen " .. key)
			if out(me) then count("lost me " .. key) end
			if out(foe) then count("lost foe " .. key) end
		end
		-- A special shot shows something: not the inside of an arm, and a face that is not behind somebody.
		local since, told = {}, {}
		for _, f in frames do
			local c = f.cam
			for code, on in { ["a body fills the picture"] = (c.full or 0) >= 0.5, ["the face is hidden"] = c.hidden ~= nil } do
				since[code] = if on then since[code] or f.t else nil
				if c.shot and on and f.t - since[code] > 0.12 and told[code] ~= c.shot then
					told[code] = c.shot
					local own = c.shot.face and (c.hidden or c.whose) == c.shot.face
					fault(code, c.shot.name .. (if c.shot.face then if own then ", by their own arm" else ", by someone else" else ""), f.t, string.format("%.0f%%, %s, screen of %d", (c.full or 0) * 100, tostring(c.shot.event), seat.id))
				end
			end
			if c.shot and c.shot.face then count("face pictures"); if c.hidden then count("face pictures hidden") end end
		end
		-- Left out of a close-up, or on the way back from a knockout: never for long.
		local gone = {}
		for _, f in frames do
			for i, b in f.bodies do
				gone[i] = if b.hidden then gone[i] or f.t else nil
				if gone[i] and gone[i] > 0 and f.t - gone[i] > 1.2 then
					gone[i] = -1
					fault("a body stays invisible", tostring(b.state), f.t, string.format("fighter %d on the screen of %d", i, seat.id))
				end
			end
		end
		-- The opponent the view faces must not flip there and back.
		local past = {}
		for _, f in frames do
			local at = f.cam.at
			if at and (#past == 0 or past[#past].at ~= at) then
				count("opponents faced")
				local two = past[#past - 1]
				if two and two.at == at and f.t - past[#past].t < 1.2 and f.bodies[past[#past].at].state ~= "dead" then
					fault("view flips between two opponents", "there and back", f.t, string.format("%d, %d, %d in %.2f s, screen of %d", at, past[#past].at, at, f.t - past[#past].t, seat.id))
				end
				table.insert(past, { at = at, t = f.t })
			end
		end
		-- In the fight view the opponent has to stay in the picture.
		local lost, gone = nil, 0
		for _, f in frames do
			local c, o = f.cam, f.bodies[f.cam.at]
			local out = false
			if o and not c.shot and o.state ~= "dead" and not quiet(f.st) then
				local dx, dz, l = o.x - c.x, o.z - c.z, math.max(0.01, math.sqrt(c.lx ^ 2 + c.lz ^ 2))
				local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
				out = (dx * c.lx + dz * c.lz) / (d * l) < math.cos(math.rad(50))
			end
			if out then
				count("frames without the opponent")
				lost = lost or f.t
				if f.t - lost > 0.35 and gone ~= lost then gone = lost; fault("opponent out of the picture", "fight view", lost, string.format("longer than 0.35 s, screen of %d", seat.id)) end
			else lost = nil end
		end
		for k = 2, #frames do
			local a, b = frames[k - 1].cam, frames[k].cam
			local t = frames[k].t
			if quiet(frames[k].st) then swing = t; continue end
			local inScene = (a.shot and a.shot.name == "scene") and (b.shot and b.shot.name == "scene")
			local d, w = math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2), turn(a, b)
			local slow = math.max(1, (t - frames[k - 1].t) * 60)
			if not inScene and (d > 5 * slow or w > 13 * slow) and t - last > 0.3 then
				last = t
				local why
				if b.shot and a.shot and a.shot ~= b.shot then why = b.shot.name .. " replaces " .. a.shot.name
				elseif b.shot and b.shot == a.shot then why = "inside " .. b.shot.name .. (if t - b.shot.t > b.shot.time then ", going home" else "")
				elseif b.shot then why = b.shot.name .. " begins" else why = if a.foe ~= b.foe or frames[math.max(1, k - 8)].cam.foe ~= b.foe then "fight view, new opponent faced" else "fight view" end
				local p, q = frames[k - 1].bodies[seat.id], frames[k].bodies[seat.id]
				if not b.shot and (p.rx - q.rx) ^ 2 + (p.rz - q.rz) ^ 2 > 400 then why = "back from a knockout" end
				local meant = why == "back from a knockout" or b.shot and (b.shot.name == "face" or b.shot.name == "thrown" or b.shot.name == "scene" or b.shot.name == "picture of a move")
				fault(if meant then "camera cuts on purpose" else "camera leaps", why, t, string.format("%.1f studs and %.0f degrees in one picture, screen of %d, %s", d, w, seat.id, tostring(b.shot and b.shot.event)))
			end
			-- There and back: the view swings away and returns within 0.7 s.
			if k > 42 and t - swing > 0.7 and not inScene then
				local from = frames[k - 42].cam
				if turn(from, b) < 10 then
					local most, at = 0, nil
					for n = k - 41, k - 1 do local x = turn(from, frames[n].cam); if x > most then most, at = x, frames[n].cam end end
					if most > 25 then
						swing = t
						fault("camera swings and returns", if at.shot then at.shot.name .. " (" .. tostring(at.shot.event and string.split(at.shot.event, ":")[1]) .. ")" else (if a.foe ~= frames[math.min(#frames, k + 42)].cam.foe or at.foe ~= a.foe then "fight view, other opponent" elseif near(k) then "fight view, opponent close by" else "fight view"), t, string.format("%.0f degrees, %s, screen of %d", most, tostring(at.shot and at.shot.event), seat.id))
					end
				end
			end
		end
	end

	function j.verdict()
		for i, scr in j.screens do
			local seat = s.seats[i]
			reactions(seat, scr); touches(seat, scr); jumps(seat, scr); camera(seat, scr)
		end
		for _, p in s.problems() do fault("error", string.sub(p, 1, 160), 0, p) end
		return j
	end
	-- Each hit gets a number of its own, so the same one can be found on every screen.
	local n = 0
	local stepped = s.watch.stepped
	s.watch.stepped = function(fight, events)
		for _, e in events do n += 1; e.of = n end
		stepped(fight, events)
	end
	return j
end
return Judge
