--!strict
-- The private test version: testers may fight with every skill, every ultimate and two sets, without
-- owning them. Only in the experiences listed here, by Roblox's number (game.GameId), and in Studio.
-- Any other experience has it off. The public files (tools/release.sh) have LAUNCHED set in content/Looks: off everywhere,
-- in Studio too.
-- Before the public launch: README.md, "Before the public launch".
local Looks = require("./Looks")
local Testing = {}
Testing.ByGame = {
	[10794475950] = true, -- "Four Elements Test"
} :: { [number]: boolean }
-- Set once by the server (server/common/Data). A client learns it from its save: `data.tester` is only sent when open.
Testing.open = false
function Testing.start(gameId: number, studio: boolean) Testing.open = not Looks.LAUNCHED and (studio or Testing.ByGame[gameId] == true) end
return Testing
