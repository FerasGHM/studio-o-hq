--!strict
-- Small helpers every ultimate scene uses to place cameras and creatures.
local Paths = {}
function Paths.out(k: number): number return 1 - (1 - k) ^ 3 end
function Paths.mix(a: Vector3, b: Vector3, k: number): Vector3 return a:Lerp(b, k) end
-- How far `t` is between two times, 0 to 1.
function Paths.span(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end
-- A smooth path through points.
function Paths.through(p: { Vector3 }): (number) -> Vector3
	return function(k)
		local n = #p - 1
		local i = math.clamp(math.floor(k * n) + 1, 1, n)
		local t = k * n - (i - 1)
		local a, b, c, d = p[math.max(1, i - 1)], p[i], p[i + 1], p[math.min(#p, i + 2)]
		return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
	end
end
-- Points that wind round a centre line from `a` to `b`.
function Paths.coil(a: Vector3, b: Vector3, dir: Vector3, side: Vector3, turns: number, r0: number, r1: number, n: number, phase: number?): { Vector3 }
	local p = {}
	for i = 0, n do
		local k = i / n
		local w, r = (phase or 0) + k * turns * math.pi * 2, r0 + (r1 - r0) * k
		table.insert(p, a:Lerp(b, k) + dir * (math.cos(w) * r) + side * (math.sin(w) * r))
	end
	return p
end
function Paths.join(...: { Vector3 }): { Vector3 }
	local all = {}
	for _, list in { ... } do for _, x in list do table.insert(all, x) end end
	return all
end
return Paths
