--!strict
-- Writes a Guardian's arena for tests/story/look.mjs: lune run tests/guardians/draw.luau EmberFox
local process = require("@lune/process")
local Place = require("../story/place")
local Build = require("../../src/shared/content/Guardians/Build")
for _, id in if process.args[1] then process.args else { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" } do
	local bad, k = Place.check(Build.place(id))
	for _, b in bad do print(b) end
	if not k then continue end
	local list, ground, spots = {}, {}, {}
	Place.shapes(list, k.model)
	local place = Build.place(id)
	for z = 1, 30 do for x = 1, 30 do table.insert(ground, place.ground(x, z)) end end
	for _, s in place.start do table.insert(spots, { x = s.x, y = 0, z = s.z, name = "start" }) end
	Place.save(id, { parts = list, ground = ground, spots = spots })
	print(id .. ": " .. k.parts .. " parts, " .. #bad .. " problems")
end
