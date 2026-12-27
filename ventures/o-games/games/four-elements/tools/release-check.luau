--!nocheck
-- Opens the files of build/public and fails if one of them is not the public version.
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
for _, place in { "lobby", "match" } do
	local content = roblox.deserializePlace(fs.readFile("build/public/" .. place .. ".rbxl")):GetService("ReplicatedStorage").Shared.content
	local wrong = {}
	if not string.find(content.Looks.Source, "\nlocal LAUNCHED = true", 1, true) then table.insert(wrong, "LAUNCHED is off: ALL POWERS and START OVER would show") end
	if not string.find(content.Testing.Source, "Testing.open = not Looks.LAUNCHED and", 1, true) then table.insert(wrong, "Testing no longer asks LAUNCHED") end
	if not string.find(content.Flags.Source, "story = false, guardian = false", 1, true) then table.insert(wrong, "the story or the Guardian Fights are on") end
	local sold = 0
	for _ in string.gmatch(content.Products.Source, "\n%s*%w+ = %d+") do sold += 1 end
	if sold < 40 then table.insert(wrong, "only " .. sold .. " items have a Roblox number") end
	print(place .. ": " .. if #wrong == 0 then "public version, no test buttons, no story, " .. sold .. " items on sale" else table.concat(wrong, "; "))
	if #wrong > 0 then process.exit(1) end
end
