--!strict
-- Names shared between streams that are not remotes. A test fails if code uses a name missing here.
local Events = {}

-- Events a Fight step returns; the server sends them on Net.Events and Show.luau plays them.
-- id = the fighter it happens to, from = the fighter who caused it. Fields marked ? may be nil.
Events.FIGHT = {
	impulse = "id x y z set from? pull?", -- velocity for a body; the client that owns the body applies it. from: whose blow it was, nil = its own movement; pull: it draws the body towards `from`
	move = "id move name element startup active recovery air",
	reaction = "id element x z radius counts",
	hit = "id from move element damage combo heavy stun lift down launch slam air",
	blocked = "id from", perfect = "id from", guardbreak = "id from",
	defend = "id from move kind", -- NEW, stream 1: a defensive skill stopped something. move = the defensive skill, kind = counter | shell | deflect
	ko = "id from move",
	cine = "id from move element time beats", beat = "id from move n of damage combo", cineend = "id from move",
	swap = "id element cancel set?", -- set: NEW, stream 1: the set switched to, 1 or 2
	attune = "id element", -- NEW, stream 1: strikes changed element because of the last skill used
	dash = "id x z element", chase = "id target element x z time", escape = "id",
	down = "id", rise = "id",
	shot = "shot id move element x y z dx dz speed", shotend = "shot x z hit",
	shotback = "shot id dx dz", -- NEW, stream 1: Deflect turned a projectile round; id is its new owner
	slam = "id from element x z radius counts", splat = "id x z damage",
	wall = "id cells", wallbreak = "cell",
	wallhit = "cell from move", -- NEW, stream 4: a blow or shot was stopped by a wall that still stands
	safe = "id from move", -- NEW, stream 4: a blow reached someone who cannot be hurt right now; once per victim and use of a move
	respawn = "id x z", -- NEW, stream 4: Brawl
}
-- Fields of Fighter.stats. Quests and results read these.
Events.STATS = {
	"damage", "reactions", "swaps", "maxCombo", "perfect", -- exist today
	"skillHits", "ultHits", "defended", "kos", "assists", "deaths", -- NEW, stream 1
}
-- Inputs a client may send with Net.Press.
Events.PRESS = { strike = true, dash = true, ult = true, guard = true, skill = true, swap = true, skip = true, lock = true }

-- Client-side events on Bus: any screen may fire or listen. Payload after the dash.
Events.BUS = {
	profile = "the new View.data, after every change to the player's save",
	open = "screen name, args? - open a menu screen",
	close = "screen name",
	fight = "\"start\" | \"end\", info - a fight began or ended on this client",
	quality = "tier 1..3",
	settings = "key, value",
}
-- Screens that can be opened with Bus "open". Owner in brackets.
Events.SCREENS = {
	"play", "sets", "skills", "story", "guardians", "quests", "profile", "settings", -- [lobby]
	"shop", "tryon", -- [shop]
	"results", -- [match]
}
-- Analytics: Analytics.log(player, name, fields).
Events.ANALYTICS = {
	"joined", "element_chosen", "prologue_done", "first_purchase", "first_match", "returned", "room_open", "first_battle",
	"match", "pick", "essence_in", "essence_out",
	"chapter_start", "chapter_clear", "chapter_fail", "guardian_start", "guardian_clear", "guardian_fail",
	"shop_view", "shop_buy", "performance", "input_dropped", "queue_wait",
}
return Events
