--!strict
-- Arena layout, shared so the server rules, the client visuals and the tests agree.
local Map = {}
Map.SIZE = 30 -- cells per side

function Map.baseAt(x: number, z: number): string
	local d = math.sqrt((x - 15.5) ^ 2 + (z - 15.5) ^ 2)
	if d > 13 then return "Stone" end
	if (x - 8) ^ 2 + (z - 9) ^ 2 < 10 or (x - 23) ^ 2 + (z - 22) ^ 2 < 10 then return "Pool" end
	if (x - 22) ^ 2 + (z - 8) ^ 2 < 14 then return "Sand" end
	if (x == 9 or x == 10) and z > 18 and z < 25 then return "Wood" end
	return "Grass"
end

return Map
