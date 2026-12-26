--!strict
-- Checks on everything a player's device sends: known name, right types and ranges, not too often,
-- and movement no faster than the rules allow. What fails is dropped and counted. Players who keep
-- sending what no honest game client can send are removed from the server.
--
-- Each offence adds points and time forgives them, so a bad connection never adds up. Pressing a skill that is still cooling down is not an offence: honest players do it all the time.
--   Guard.on(name, fn)                       listen to a remote; fn sees only what passed
--   Guard.placed(p, x, z)                    start of a fight or respawn: the server put the body here
--   Guard.push(p, vx, vy, vz)                the rules moved the body (event "impulse")
--   x, z = Guard.moved(p, x, z, grounded, speed, dt)   every step; use the returned position
--   Guard.impossible(p, what)                a host refused an input the rules do not allow
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Remotes = require(Shared.api.Remotes)
local Text = require(Shared.api.Text)
local Analytics = require(script.Parent.Analytics)
local Config = require(script.Parent.Config)
local Motion = require(script.Parent.Motion)
local Guard = {}
Guard.LIMIT = 100 -- points at which a player is removed
-- far: per stud moved that was not possible. air: per second of hanging in the air.
Guard.POINTS = { wrong = 5, flood = 10, far = 1, air = 10, impossible = 0, fast = 0 }
-- Points forgiven a second. Movement needs a longer memory: a bad connection claims about 10
-- impossible studs a minute, a cheat about 70 (tests/platform/run-movement).
local FORGIVE, FORGIVE_MOVING = 1, 0.25
local FLOOD = 2 -- times the allowed rate that no late burst explains
local JUMP = 25 -- most points one leap can cost, so a single glitch never removes anyone

type Window = { t: number, n: number, flood: boolean }
type Watch = {
	windows: { [string]: Window }, t: number,
	points: number, moving: number, -- for messages, and for movement; judged apart
	dropped: number, removed: boolean,
	why: { [string]: { [string]: number } }, -- reason -> remote -> times, for analytics
	track: Motion.Track?, owed: number, -- movement points not charged yet
}
local watch: { [Player]: Watch } = {}
local function of(p: Player): Watch?
	local w = watch[p]
	if not w and p.Parent == Players then -- a message can arrive after its player has left
		w = { windows = {}, points = 0, moving = 0, t = os.clock(), dropped = 0, removed = false, why = {}, track = nil, owed = 0 } :: Watch
		watch[p] = w
	end
	return w
end

local function offence(p: Player, w: Watch, name: string, why: string, times: number?)
	w.dropped += 1
	local list = w.why[why] or {}
	w.why[why] = list
	list[name] = (list[name] or 0) + 1
	local points = (Guard.POINTS :: any)[why] * (times or 1)
	if points == 0 then return end
	local now = os.clock()
	local gone = now - w.t
	w.points, w.moving, w.t = math.max(0, w.points - gone * FORGIVE), math.max(0, w.moving - gone * FORGIVE_MOVING), now
	local move = why == "far" or why == "air"
	if move then w.moving += points else w.points += points end
	if not w.removed and (if move then w.moving >= Guard.LIMIT and Config.on("removalMoving") else w.points >= Guard.LIMIT and Config.on("removal")) then
		w.removed = true
		warn("removed", p.UserId, "for", why, name)
		p:Kick(Text.get("platform.removed"))
	end
end
-- True when this message is one too many in the current second.
local function tooOften(p: Player, w: Watch, name: string, rate: number): boolean
	local now = os.clock()
	local win = w.windows[name]
	if not win then win = { t = now, n = 0, flood = false }; w.windows[name] = win end
	if now - win.t >= 1 then win.t, win.n, win.flood = now, 0, false end
	win.n += 1
	if win.n <= rate then return false end
	local flood = win.n > rate * FLOOD and not win.flood
	if flood then win.flood = true end
	offence(p, w, name, if flood then "flood" else "fast")
	return true
end

-- For a host that refuses a message for a reason of its own.
function Guard.drop(p: Player, name: string)
	local w = of(p)
	if w then offence(p, w, name, "wrong") end
end
function Guard.impossible(p: Player, what: string)
	local w = of(p)
	if w then offence(p, w, what, "impossible") end
end
function Guard.dropped(p: Player): number return if watch[p] then watch[p].dropped else 0 end
-- Points now: for messages, and for movement.
function Guard.points(p: Player): (number, number)
	local w = watch[p]
	if not w then return 0, 0 end
	local gone = os.clock() - w.t
	return math.max(0, w.points - gone * FORGIVE), math.max(0, w.moving - gone * FORGIVE_MOVING)
end

-- Listens to a client event; `fn` only ever sees messages that passed.
function Guard.on(name: string, fn: (Player, ...any) -> ())
	local rate = Remotes.Events[name].rate or 20
	Net[name].OnServerEvent:Connect(function(p: Player, ...)
		local w = of(p)
		if not w or w.removed or tooOften(p, w, name, rate) then return end
		if not Remotes.valid(name, select("#", ...), ...) then offence(p, w, name, "wrong"); return end
		fn(p, ...)
	end)
end
function Guard.action(p: Player, name: any, n: number, ...: any): boolean
	local w = of(p)
	if not w or w.removed or tooOften(p, w, "Action", Remotes.Events.Action.rate or 10) then return false end
	if Remotes.validAction(name, n, ...) then return true end
	offence(p, w, if type(name) == "string" and Remotes.Actions[name] then name else "unknown", "wrong")
	return false
end

function Guard.placed(p: Player, x: number, z: number)
	local w = of(p)
	if w then w.track = Motion.new(x, z) end
end
function Guard.push(p: Player, vx: number, vy: number, vz: number)
	local w = watch[p]
	if w and w.track then Motion.push(w.track, vx, vy, vz) end
end
function Guard.moved(p: Player, x: number, z: number, grounded: boolean, speed: number, dt: number): (number, number)
	local w = of(p)
	if not w then return x, z end
	local t = w.track or Motion.new(x, z)
	w.track = t
	if x ~= x or z ~= z then x, z = 1e6, 1e6 end
	local far, hangs = Motion.step(t, x, z, grounded, speed, dt)
	-- Charged a few studs at a time, so what is counted is a leap or a run, not every frame of it.
	w.owed += math.min(far, JUMP)
	if w.owed >= 5 then offence(p, w, "movement", "far", w.owed); w.owed = 0 end
	if hangs then t.air -= 0.5; offence(p, w, "movement", "air", 0.5) end
	return t.x, t.z
end
-- Studs between where the body claims to be and where the rules see it; 0 for an honest player.
function Guard.gap(p: Player): number
	local w = watch[p]
	return if w and w.track then w.track.gap else 0
end

-- Reports what was dropped, once per visit, so a flood of bad messages is not a flood of events.
function Guard.leaving(p: Player)
	local w = watch[p]
	if w then
		for why, list in w.why do
			for name, times in list do Analytics.log(p, "input_dropped", { remote = name, why = why, times = times }) end
			w.why[why] = nil
		end
	end
	Analytics.leaving(p)
end
function Guard.forget(p: Player)
	Guard.leaving(p)
	watch[p] = nil
end
return Guard
