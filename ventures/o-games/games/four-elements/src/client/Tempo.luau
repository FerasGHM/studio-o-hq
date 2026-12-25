--!strict
-- One clock for everything drawn: poses, effects and particles slow down together.
-- The rules on the server never slow; only what this player sees does.
local RunService = game:GetService("RunService")
local Tempo = { rate = 1 }
type Job = { t: number, time: number, step: ((number, number) -> ())?, done: (() -> ())? }
local jobs: { Job } = {}
local emitters: { [ParticleEmitter]: boolean } = setmetatable({}, { __mode = "k" }) :: any
local slowTo, holdFor = 1, 0

-- Run `step(k, dt)` with k going 0 to 1 over `time`, then `done`.
function Tempo.run(time: number, step: ((number, number) -> ())?, done: (() -> ())?)
	table.insert(jobs, { t = 0, time = math.max(0.001, time), step = step, done = done })
end
function Tempo.after(time: number, fn: () -> ()) Tempo.run(time, nil, fn) end
function Tempo.clean(o: Instance, time: number) Tempo.run(time, nil, function() o:Destroy() end) end
function Tempo.track(e: ParticleEmitter)
	emitters[e] = true
	e.TimeScale = Tempo.rate
end
-- Slow to `rate` for `time` real seconds, then ease back.
function Tempo.slow(rate: number, time: number)
	if holdFor > 0 and rate > slowTo then return end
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
		j.t += scaled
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
end)
return Tempo
