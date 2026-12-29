--!strict
-- Writes what tests/story/look.mjs draws.
--   lune run tests/story/draw.luau Fire1            the chapter's map, to build/places/Fire1.json
--   lune run tests/story/draw.luau Prologue Water   around the temples: the player's own element
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local Place = require("./place")
-- lune run tests/story/draw.luau body <file> [name]   all poses of a creature in a row
if process.args[1] == "body" then
	local body = require("../../" .. string.gsub(process.args[2], "%.luau$", "")) :: any
	local name = process.args[3]
	body = if name then body[name] else body.creature or body
	local list, n, names = {}, 0, {}
	for pose in body.poses do table.insert(names, pose) end
	table.sort(names)
	local wide = tonumber(process.args[4]) or 14
	for _, pose in names do
		Place.shapes(list, Place.creature(body, pose).model, roblox.CFrame.new((n - (#names - 1) / 2) * wide, 0, 0) * roblox.CFrame.Angles(0, math.rad(215), 0))
		n += 1
	end
	Place.save(name or "body", { parts = list, spots = {} })
	print(table.concat(names, " "))
end

local id = process.args[1]
if id ~= "body" then
	for _, name in { "Around", "Fire", "Water", "Earth", "Air" } do
		for _, c in require("../../src/shared/content/Chapters/" .. name) :: any do
			if c.id ~= id then continue end
			local bad, k = Place.check(c, process.args[2])
			for _, b in bad do print(b) end
			if not k then process.exit(1) end
			local list, spots = {}, {}
			Place.shapes(list, k.model)
			for _, d in c.devices or {} do table.insert(spots, { x = d.x, y = d.y or 0, z = d.z, name = d.id }) end
			for _, s in c.start do table.insert(spots, { x = s.x, y = s.y or 0, z = s.z, name = "start" }) end
			local ground = nil
			if c.ground then
				ground = {}
				for z = 1, 30 do for x = 1, 30 do table.insert(ground, c.ground(x, z)) end end
			end
			Place.save(id, { parts = list, spots = spots, ground = ground })
			print(id .. ": " .. k.parts .. " parts, " .. #bad .. " problems, build/places/" .. id .. ".json")
		end
	end
end
