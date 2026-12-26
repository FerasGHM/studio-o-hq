--!strict
-- One clock for everything drawn: poses, effects and particles slow down together.
-- The rules on the server never slow; only what this player sees does.
local RunService = game:GetService("RunService")
local Palette = require(script.Parent.Palette)
local Tempo = { rate = 1 }
type Job = { t: number, time: number, step: ((number, number) -> ())?, done: (() -> ())?, group: Group?, hand: Palette.Hand? }
-- Effects of ordinary blows share a group, so a scene can hurry the old ones off the stage.
type Group = { pace: number, quiet: boolean? }
local blows: Group = { pace = 1 }
local inside: Group? = nil
local jobs: { Job } = {}
local emitters: { [ParticleEmitter]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local slowTo, holdFor = 1, 0

-- Run `step(k, dt)` with k going 0 to 1 over `time`, then `done`.
function Tempo.run(time: number, step: ((number, number) -> ())?, done: (() -> ())?)
	table.insert(jobs, { t = 0, time = math.max(0.001, time), step = step, done = done, group = inside, hand = Palette.hand })
end
-- Everything `fn` starts, now or later, belongs to the ordinary blows.
function Tempo.blow(fn: () -> ())
	local was = inside
	if not (was and was.quiet) then inside = blows end
	local ok, why = pcall(fn)
	inside = was
	if not ok then warn("effect", why) end
end
-- Everything `fn` starts, now or later, belongs to others: it is drawn in the world, but whatever is only
-- for the one who feels it (camera, shaking, sky, white picture, slow motion) asks Tempo.quiet and stays out.
function Tempo.apart(fn: () -> ())
	local was = inside
	inside = { pace = 1, quiet = true }
	local ok, why = pcall(fn)
	inside = was
	if not ok then warn("effect", why) end
end
function Tempo.quiet(): boolean return inside ~= nil and inside.quiet == true end
-- Old blows finish at once; new ones start on a clean stage.
function Tempo.sweep()
	blows.pace = 9
	blows = { pace = 1 }
end
function Tempo.after(time: number, fn: () -> ()) Tempo.run(time, nil, fn) end
function Tempo.clean(o: Instance, time: number) Tempo.run(time, nil, function() o:Destroy() end) end
function Tempo.track(e: ParticleEmitter)
	emitters[e] = true
	e.TimeScale = Tempo.rate
end
-- Slow to `rate` for `time` real seconds, then ease back.
function Tempo.slow(rate: number, time: number)
	if Tempo.quiet() or (holdFor > 0 and rate > slowTo) then return end
	slowTo, holdFor = rate, math.max(holdFor, time)
end
function Tempo.reset() slowTo, holdFor = 1, 0 end

RunService:BindToRenderStep("Tempo", Enum.RenderPriority.First.Value, function(dt)
	dt = math.min(dt, 0.1)
	holdFor -= dt
	local was = Tempo.rate
	local want = if holdFor > 0 then slowTo else 1
	Tempo.rate += (want - Tempo.rate) * (1 - math.exp(-dt * (if want < Tempo.rate then 40 else 9)))
	if math.abs(Tempo.rate - want) < 0.01 then Tempo.rate = want end
	if was ~= Tempo.rate then for e in emitters do e.TimeScale = Tempo.rate end end
	local scaled = dt * Tempo.rate
	-- Jobs may add jobs while running, so finished ones are swapped out from the end.
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		j.t += scaled * (if j.group then j.group.pace else 1)
		inside, Palette.hand = j.group, j.hand
		local good, err = true, nil
		if j.step then good, err = pcall(j.step, math.min(1, j.t / j.time), scaled) end
		if not good then warn("effect", err) end
		if j.t >= j.time or not good then
			jobs[i] = jobs[#jobs]
			jobs[#jobs] = nil
			if j.done then
				local ok, why = pcall(j.done)
				if not ok then warn("effect", why) end
			end
		end
	end
	inside, Palette.hand = nil, nil
end)
return Tempo
