--!strict
-- Every word a player reads, so Roblox can translate it. Each stream fills its own file in
-- content/Strings; keys are "<stream>.<name>". {name} is replaced by args.name.
local Text = {}
local TABLES = {
	economy = require("../content/Strings/Economy"), fight = require("../content/Strings/Fight"), guardians = require("../content/Strings/Guardians"),
	lobby = require("../content/Strings/Lobby"), match = require("../content/Strings/Match"), platform = require("../content/Strings/Platform"),
	queue = require("../content/Strings/Queue"), shop = require("../content/Strings/Shop"), story = require("../content/Strings/Story"),
} :: { [string]: { [string]: string } }
Text.TABLES = TABLES

function Text.get(key: string, args: { [string]: any }?): string
	local area, name = string.match(key, "^(%w+)%.(.+)$")
	local s = area and TABLES[area] and TABLES[area][name :: string]
	if not s then return key end
	return (string.gsub(s, "{(%w+)}", function(k) return if args and args[k] ~= nil then tostring(args[k]) else nil :: any end))
end
return Text
