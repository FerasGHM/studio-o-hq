--!strict
-- What the live config holds when nothing is set from outside. Owner: platform (stream 3).
-- modes: each mode on or off. numbers: "Table.path" -> value, laid over a content table, for example
-- ["Pay.win"] = 180 or ["Skills.Quake.damage"] = 16.
return {
	modes = { pc = true, duel = true, ["2v2"] = true, ["3v3"] = true, brawl = true, story = true, guardian = true, shop = true },
	numbers = {} :: { [string]: number },
}
