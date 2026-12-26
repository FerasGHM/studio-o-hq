--!strict
-- Live settings: modes on or off, and changed numbers, without publishing a new version.
-- Stream 3 adds the reading from outside every 60 s; until then these are the defaults in content/Flags.
local Flags = require(game:GetService("ReplicatedStorage").Shared.content.Flags)
local Config = {}
function Config.on(mode: string): boolean return (Flags.modes :: any)[mode] == true end
-- Config.number("Pay.win", Pay.win): the live value, or the one in the table.
function Config.number(path: string, usual: number): number return Flags.numbers[path] or usual end
return Config
