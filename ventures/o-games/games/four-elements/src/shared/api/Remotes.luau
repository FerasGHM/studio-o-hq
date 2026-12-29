--!strict
-- Every message between client and server: its kind, who sends it, what it carries, how often
-- it may be sent. Net.luau creates them from this list. A new one is added here, nowhere else.
local Check = require("./Check")
local Remotes = {}

export type Remote = { class: string, from: string, owner: string, args: { Check.Test }?, rate: number?, says: string }
local unit = Check.number(-1.5, 1.5)
local ELEMENT = Check.one("Fire", "Water", "Earth", "Air")
local ID = Check.text(40)
local SLOT = Check.whole(1, 2)
local MODE = Check.one("pc", "duel", "2v2", "3v3", "brawl")

-- rate = most calls accepted per second from one player.
Remotes.Events = {
	-- Fights (Match and Story places)
	Press = { class = "RemoteEvent", from = "client", owner = "match", rate = 40, args = { Check.text(8), Check.maybe(Check.any(Check.bool, Check.whole(1, 12), ELEMENT)) }, says = "kind, value. Kinds: Events.PRESS" },
	Steer = { class = "UnreliableRemoteEvent", from = "client", owner = "match", rate = 70, args = { unit, unit, unit, unit }, says = "moveX, moveZ, faceX, faceZ" },
	Events = { class = "RemoteEvent", from = "server", owner = "match", says = "list of fight events, see Events.FIGHT; the fight's time in seconds" },
	Snapshot = { class = "UnreliableRemoteEvent", from = "server", owner = "match", says = "today a table per fighter id: hp energy guard ult element state cds dash escape combo burn. Stream 4 turns it into a packed buffer, because an unreliable message over about 1,000 bytes is dropped" },
	Ground = { class = "RemoteEvent", from = "server", owner = "match", says = "buffer of changed cells, six bytes each" },
	Match = { class = "RemoteEvent", from = "server", owner = "match", says = "\"start\", { you, fighters = { { id, team, name, model, bot, kit, elements, loadout, ults } }, origin, countdown } | \"lesson\", step | \"round\", info | \"seat\", a fighter joined | \"gone\", a fighter left | \"score\", info | \"clock\", info | \"away\" (left out for doing nothing) | \"end\", { won, paid, stats }" },
	-- Player data
	Profile = { class = "RemoteEvent", from = "server", owner = "economy", says = "View, after every change" },
	-- Lobby, queue, story, shop: `kind`, then a table the owner documents in its own module
	Queue = { class = "RemoteEvent", from = "server", owner = "queue", says = "\"searching\" | \"found\" | \"pad\" | \"cancelled\" | \"party\" (members and invitations), info" },
	Lobby = { class = "RemoteEvent", from = "server", owner = "lobby", says = "\"bell\", name | \"emote\", { userId, id } | ..." },
	Story = { class = "RemoteEvent", from = "server", owner = "story", says = "\"chapter\" | \"objective\" | \"line\" | \"telegraph\" | \"hint\" | \"team\" | \"end\", info" },
	Shop = { class = "RemoteEvent", from = "server", owner = "shop", says = "\"granted\", { item, number? }" },
	Looks = { class = "RemoteEvent", from = "server", owner = "shop", says = "userId, worn - what a player wears, sent to everyone near" },
	Toast = { class = "RemoteEvent", from = "server", owner = "platform", says = "Strings key, args - one line on screen" },
	-- The one request channel: Action:InvokeServer(name, ...) -> result, or false when refused
	Action = { class = "RemoteFunction", from = "client", owner = "platform", rate = 10, says = "see Remotes.Actions" },
} :: { [string]: Remote }

-- Requests that go through Action. The owner registers the handler with Actions.on(name, fn);
-- arguments are checked against `args` before the handler runs.
export type Action = { owner: string, args: { Check.Test }, says: string }
Remotes.Actions = {
	hello = { owner = "economy", args = {}, says = "-> View" },
	choose = { owner = "economy", args = { ELEMENT, Check.maybe(Check.list(ID, 2)), Check.maybe(ID) }, says = "first element, 2 basic skills, 1 basic ultimate -> View" },
	buy = { owner = "economy", args = { ID, Check.maybe(Check.list(ID, 2)) }, says = "item id, the 2 basic skills when it is an element -> View" },
	setSave = { owner = "economy", args = { SLOT, Check.shape({ skills = Check.list(ID, 3), ult = Check.maybe(ID), lead = ELEMENT, name = Check.maybe(Check.text(24)) }) }, says = "set number, set -> View" },
	test = { owner = "economy", args = { Check.bool }, says = "private test version: fight with everything open, or with the own sets again -> View" },
	testSave = { owner = "economy", args = { SLOT, Check.shape({ skills = Check.list(ID, 3), ult = Check.maybe(ID), lead = ELEMENT, name = Check.maybe(Check.text(24)) }) }, says = "private test version: set number, a set of any skills and ultimate -> View" },
	startOver = { owner = "economy", args = {}, says = "private test version: clears the player's own save and sends them out; the next visit is a first one -> false when it could not" },
	setting = { owner = "economy", args = { Check.text(24), Check.any(Check.bool, Check.number(0, 10)) }, says = "key, value -> true" },
	play = { owner = "queue", args = { MODE }, says = "join Quick Match -> true" },
	roomOpen = { owner = "economy", args = {}, says = "a new player's device shows the Choice Room; only counted -> true" },
	cancel = { owner = "queue", args = {}, says = "leave the queue -> true" },
	pad = { owner = "queue", args = { Check.one("fill", "quick") }, says = "answer of a player waiting on a challenge pad -> true" },
	pc = { owner = "queue", args = { Check.whole(0, 8), Check.maybe(ID) }, says = "Versus PC: bot level (0 = the still dummy, which counts for nothing), arena -> true" },
	party = { owner = "queue", args = { Check.one("invite", "accept", "leave"), Check.maybe(Check.whole(1, 2 ^ 53)) }, says = "what, user id -> true" },
	chapter = { owner = "story", args = { ID }, says = "start or join a chapter -> true" },
	claim = { owner = "story", args = { ELEMENT, Check.list(ID, 2) }, says = "the two basic skills to take with an element won in the story -> true" },
	guardian = { owner = "guardians", args = { ID, Check.one("Challenger", "Champion", "Legend") }, says = "Guardian, level -> true" },
	times = { owner = "guardians", args = { ID, Check.one("Challenger", "Champion", "Legend") }, says = "-> fastest clears" },
	order = { owner = "shop", args = { ID, Check.maybe(Check.list(ID, 5)) }, says = "Shop offer id or look id to buy with Robux, and the five emotes when it is the emote pack -> { ok, why? }" },
	wear = { owner = "shop", args = { Check.text(24), Check.maybe(ID) }, says = "place on the body, look id or nil to take off -> View" },
	emotes = { owner = "shop", args = { Check.list(ID, 8) }, says = "the emote wheel -> View" },
	emote = { owner = "shop", args = { ID }, says = "play an emote -> true" },
	group = { owner = "shop", args = {}, says = "claim the group reward -> View" },
	performance = { owner = "platform", args = { Check.one("phone", "tablet", "desktop", "console", "vr"), Check.number(0, 1000), Check.number(0, 1000) }, says = "device, usual frame ms, slowest-5% frame ms, once a minute -> true" },
	home = { owner = "match", args = {}, says = "leave and return to the lobby -> true" },
} :: { [string]: Action }

-- Everything a server must confirm before acting on a client's message.
function Remotes.valid(name: string, n: number, ...: any): boolean
	local r = Remotes.Events[name]
	return r ~= nil and r.from == "client" and r.args ~= nil and Check.args(r.args, n, ...)
end
function Remotes.validAction(name: any, n: number, ...: any): boolean
	if type(name) ~= "string" then return false end
	local a = Remotes.Actions[name]
	return a ~= nil and Check.args(a.args, n, ...)
end
return Remotes
