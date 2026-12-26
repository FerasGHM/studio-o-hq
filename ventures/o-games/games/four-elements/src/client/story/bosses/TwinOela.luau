--!strict
-- Oela, the violet twin with the long ribbons. Her shape and the band of light are in TwinAeli.
local Aeli = require("./TwinAeli")
return {
	creature = Aeli.dancer({ main = { 156, 118, 204 }, pale = { 246, 230, 214 }, sash = { 226, 172, 84 }, hair = { 234, 226, 236 } }, 1),
	frame = function(scene: any, _dt: number) Aeli.spots.Oela = scene.at() end,
}
