--!strict
-- Wind on a budget. The same calls as Wind, but Air's moves share a limit on how many ribbons
-- are in the air at once, so a phone keeps up: 120 on a computer, 60 on a phone. The clean cuts
-- come first; dark echoes and speed streaks are what is left out. Only the Air stream edits this.
local Palette = require(script.Parent.Palette)
local Quality = require(script.Parent.Quality)
local Tempo = require(script.Parent.Tempo)
local Wind = require(script.Parent.Wind)
type Look = Palette.Look
local rnd = math.random
local Breath = {}
local live = 0
local function limit(): number return if Quality.at(3) then 112 elseif Quality.at(2) then 45 else 32 end
-- Counts `n` ribbons for `time`; false if that is more than this kind may use.
local function take(n: number, time: number, share: number): boolean
	if live + n > limit() * share then return false end
	live += n
	Tempo.after(time, function() live -= n end)
	return true
end
-- For ribbons drawn by something else (a standing storm, a wake).
function Breath.reserve(n: number, time: number)
	live += n
	Tempo.after(time, function() live -= n end)
end
function Breath.arc(look: Look, cf: CFrame, o: Wind.Arc, follow: (() -> CFrame)?)
	if take(2, o.time, if o.dark then 0.66 else 1) then Wind.arc(look, cf, o, follow) end
end
function Breath.streaks(look: Look, cf: CFrame, n: number, r: number, long: number, speed: number, time: number, low: number?)
	local want = Quality.n(n)
	-- Fewer and longer: half of what is left, at most.
	local can = math.min(want, math.floor((limit() * 0.8 - live) / 4))
	if can < 1 then return end
	take(can * 2, time * 1.25 + 0.08, 1)
	Wind.streaks(look, cf, math.max(1, math.floor(n * can / want)), r, long, speed, time, low)
end
function Breath.star(look: Look, at: Vector3, size: number, hold: number)
	Breath.reserve(if Quality.at(2) then 13 else 9, hold)
	Wind.star(look, at, size, hold)
end
function Breath.cuts(look: Look, cf: CFrame, n: number, r: number, wide: number, time: number, back: number?)
	for i = 1, Quality.n(n) do
		local tilt = CFrame.Angles((rnd() - 0.5) * 0.7, (rnd() - 0.5) * 0.7, 0)
		local way = if i % 2 == 0 then 1 else -1
		Tempo.after((i - 1) * 0.018, function()
			Breath.arc(look, cf * tilt * CFrame.new(0, 0, (rnd() - 0.5) * r * 0.5), { r0 = r * (0.35 + rnd() * 0.3), r1 = r * (0.9 + rnd() * 0.7), from = i / n + rnd() * 0.1, sweep = 0.22 + rnd() * 0.2, spin = way * (0.6 + rnd() * 0.8), wide = wide * (0.5 + rnd()), time = time * (0.75 + rnd() * 0.5), back = back or 0, dark = i % 3 == 0 })
		end)
	end
end
-- These draw no ribbons of their own, or few.
Breath.dust, Breath.leaves, Breath.haze, Breath.gust, Breath.flatten, Breath.tumble = Wind.dust, Wind.leaves, Wind.haze, Wind.gust, Wind.flatten, Wind.tumble
function Breath.lane(look: Look, foot: CFrame, far: number, wide: number, time: number)
	Breath.reserve(12, time * 1.3)
	Wind.lane(look, foot, far, wide, time)
end
return Breath
