--!strict
-- The data every part of the game agrees on. Types only; owned by the integration owner.
-- README.md in this folder says who writes and who reads each one.

---------------------------------------------------------------- Player data (schema 3)
export type Element = string -- "Fire" | "Water" | "Earth" | "Air"
-- `lead` must be the element of one of the skills. `ult` is "" only while the player owns none.
export type Set = { skills: { string }, ult: string, lead: Element, name: string } -- name: a key from Strings "economy.set.<name>"; others are refused
export type Quest = { id: string, group: string, need: number, got: number, paid: boolean, arg: string? }
export type Profile = {
	v: number,
	visit: string?, -- tells one visit's writes from another's; written by Data only
	start: Element,
	elements: { Element }, -- in the order they were won
	skills: { [string]: boolean }, ults: { [string]: boolean }, -- owned
	slots: number, -- set slots owned, 1 or 2
	sets: { Set }, -- never more than `slots`
	essence: number,
	fights: number, -- finished matches in any battle mode; opens temples and gates elements
	record: { [string]: { [string]: any } }, -- "<mode>:<quick|pad|pc>" or "guardian:<Guardian>:<level>" -> counts; read it only through economy/Record
	spent: { [string]: number }, -- Essence paid for an item the story can also give, for the refund
	bought: { [string]: number }, -- item id -> unix time, for quests about new purchases
	story: { done: { [string]: number }, temples: { Element }, checkpoint: { chapter: string, phase: number }? }, -- done: clears per chapter id
	guardians: { [string]: number }, -- "EmberFox:Legend" -> best clear time in seconds
	looks: { owned: { [string]: boolean }, worn: { [string]: string }, emotes: { string }, numbers: { [string]: number }, owed: number?, picks: { string }? }, -- numbers: purchase number of limited items; owed: emotes paid for and not chosen yet; picks: emotes chosen before paying
	passes: { [string]: boolean }, -- "vip"
	boost: number, -- seconds of Double Essence left; runs only in matches
	receipts: { string }, -- latest purchase ids, newest last
	quests: { day: number, list: { Quest } },
	played: { [string]: { [string]: number } }, -- mode -> day number -> matches
	rivals: { day: number, count: { [string]: number } }, -- battles today against each user id
	skill: { [string]: number }, -- hidden skill number per queue: "duel" | "teams" | "brawl"; "pc" = the suggested bot level's number
	quits: { number }, -- unix times of recent early leaves
	stats: { [string]: number }, -- lifetime totals shown on the Profile page
	learned: { [string]: boolean }, -- lessons finished
	settings: { [string]: any },
	tester: { on: boolean, sets: { Set } }?, -- free sets of the private test version; ignored everywhere else (content/Testing)
}
-- What the owning client is sent. Never contains receipts, skill numbers or quits. data.botLevel = the level suggested in Versus PC.
export type View = { data: { [string]: any }?, choose: boolean?, unsaved: boolean, why: string? } -- why = only in the answer to a refused "buy": a word from economy.why

---------------------------------------------------------------- Items
-- One id format for everything that can be owned, priced, granted or rewarded:
--   "element:Water"  "skill:Quake"  "ult:Firebird"  "slot:2"  "look:Embers"  "pass:vip"  "essence:500"
export type ItemId = string

---------------------------------------------------------------- Fights
export type Kit = { sets: { Set } } -- what a fighter brings; built only by Profile.kit or by bot code
export type Seat = {
	team: number, -- 1 or 2; in Brawl every fighter is their own team
	userId: number?, -- nil for a bot
	name: string?,
	botLevel: number?, -- 1 to 8; 0 = the still dummy
	party: number?, -- seats with the same number came together
	kit: Kit?, -- bots and test seats only; a player's kit always comes from their own save
}
-- How a server is told what to run. Written by the sending server into MemoryStore under
-- the reserved server's id. Nothing in the players' own teleport data is trusted.
export type Ticket = {
	kind: string, -- "match" | "story" | "guardian"
	mode: string, -- Modes id, chapter id, or "EmberFox:Challenger"
	arena: string?, -- Arenas id; nil = random for the mode
	seats: { Seat },
	source: string, -- "quick" | "pad" | "pc" | "story" | "guardian"
	setCount: number?, -- Brawl servers are filled by set count
	back: string?, -- JobId of the lobby to return to
	made: number, -- unix time
}
-- One player's result, handed to Data.finish, which pays it. The match never computes Essence.
export type Result = {
	mode: string, source: string,
	draw: boolean?, -- nobody won
	place: number?, -- Brawl: final place, 1 is first
	won: boolean, left: boolean, -- left early: a loss with no pay
	partial: boolean?, -- joined a running Brawl round: paid by the minute, but not a fight played
	seconds: number,
	botLevel: number?, -- the opponent bot's level in Versus PC
	rivals: { number }, -- user ids of the opponents
	friend: boolean, -- in a party with a friend
	kos: number, hitMinutes: number, -- Brawl: KOs, and minutes in which a hit was landed
	stats: { [string]: number }, -- Fight stats of this player, see Events.STATS
	landed: { [Element]: number }, -- skills landed per element
	setsLanded: number, -- how many different sets landed a skill
	used: { string }, -- skill and ultimate ids in the player's sets
}
-- lines: label is a Strings key such as "economy.match".
export type Paid = { essence: number, lines: { { label: string, essence: number } }, quests: { Quest }, fights: number }

---------------------------------------------------------------- Story and Guardians
-- One pattern system for mid-bosses, temple Guardians and Guardian Fights.
export type Shape = { kind: string, range: number, angle: number?, width: number?, radius: number? }
export type Attack = {
	id: string, telegraph: Shape, delay: number, -- seconds shown before it lands; never under 0.35
	hit: Shape, damage: number, opening: number, -- seconds it stands open afterwards
	everyone: boolean?, -- threatens all players at once; at most half of a Guardian's attacks may
	jump: boolean?, -- avoided by leaving the ground
	minPlayers: number?, -- group attacks: 2
	script: string?, -- name of a function in the owner's code, for anything the table cannot say
}
export type Phase = { untilHealth: number, attacks: { Attack }, hint: string? } -- hint: a Strings key
export type Boss = { id: string, name: string, element: Element, health: number, phases: { Phase } }
export type Enemy = { kind: string, level: number, count: number, at: number? }
export type Chapter = {
	id: string, -- "Fire1" .. "Fire9", "Prologue", "Ash1", "Ash2", "Finale1", "Finale2"
	temple: Element?, index: number, kind: string, -- "fight" | "run" | "puzzle" | "midboss" | "guardian"
	name: string, map: string, -- a model under places/story/<temple>
	goal: { [string]: any }, waves: { { Enemy } }?, boss: Boss?, script: string?,
	checkpoint: string?, lines: { string }, -- Strings keys
	reward: { essence: number, items: { ItemId } },
}
return {}
