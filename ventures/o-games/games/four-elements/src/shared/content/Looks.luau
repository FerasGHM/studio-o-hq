--!strict
-- Every look a player can wear. Owner: shop (stream 7). Source: plan/shop.md, story.md, modes.md.
-- place = where it is worn: theme:<element> | finisher | pose | emote | trail | aura | title
-- from = how it is obtained: robux | vip | founder | free | group | story | guardian
-- A look never changes a shape, a size, a timing or a windup.
-- product = the number Roblox gave the look as a developer product (content/Products); 0 = not created yet, or the private test version, which sells nothing.
-- ready = it is drawn, and can be tried on. Nothing is sold before both are filled in.
-- Every look below is drawn by now (client/looks; tests/shop/run-looks checks it); set ready to false for a new one.
export type Look = { id: string, name: string, place: string, from: string, robux: number?, limited: boolean?, product: number, ready: boolean }
local PRODUCT = require("./Products")
-- THE LIMITED ITEMS ON SALE NOW: two or three ids. To bring new ones, change this line and publish; the shop's first
-- page and the lobby's show stage follow it. What leaves the list is no longer sold, and those who bought it keep it.
-- Drawn and waiting for their turn: every other look below that is added with `limited`.
local LIMITED = { "SunriseFlame", "Sunbeam", "DawnSparks" }
-- Under the limited ones on the shop's first page: one of each kind, so that everyone sees what there is.
local PICKS = { "KoiStream", "Fireworks", "Petals", "KiteSpin", "FlameDance" }
local FOUNDER = true -- the free Founder title and trail can still be earned; set to false to end it
local LAUNCHED = false -- true from the public launch on; closes the test version (content/Testing)
local GROUP = 0 -- the number of our Roblox group, for the joining reward; 0 = no group yet
local L: { Look } = {}
local function add(place: string, from: string, robux: number?, names: { { string } }, limited: boolean?)
	for _, n in names do table.insert(L, { id = n[1], name = n[2] or n[1], place = place, from = from, robux = robux, limited = limited, product = if LAUNCHED then PRODUCT[n[1]] or 0 else 0, ready = true }) end
end
for _, t in {
	{ "Fire", "DragonLantern", "Dragon Lantern", 249 }, { "Water", "KoiStream", "Koi Stream", 249 }, { "Earth", "CrystalVein", "Crystal Vein", 249 }, { "Air", "CherryBlossom", "Cherry Blossom", 249 },
	{ "Fire", "SolarFlare", "Solar Flare", 399 }, { "Water", "Glacier", "Glacier", 399 }, { "Earth", "AutumnGarden", "Autumn Garden", 399 }, { "Air", "Thunderhead", "Thunderhead", 399 },
} :: { { any } } do add("theme:" .. t[1], "robux", t[4], { { t[2], t[3] } }) end
for _, t in { { "Fire", "SunriseFlame", "Sunrise Flame" }, { "Water", "MorningTide", "Morning Tide" }, { "Earth", "GildedStone", "Gilded Stone" }, { "Air", "RoseWind", "Rose Wind" } } do add("theme:" .. t[1], "robux", 399, { { t[2], t[3] } }, true) end
-- Priced one by one, inside the ranges in the plan.
for _, t in {
	{ "finisher", "WhirlwindLift", "Whirlwind Lift", 149 }, { "finisher", "Bubble", "Bubble", 149 }, { "finisher", "WashedAway", "Washed Away", 199 }, { "finisher", "LanternRise", "Lantern Rise", 199 }, { "finisher", "Statue", "Statue", 249 }, { "finisher", "Fireworks", "Fireworks", 299 },
	{ "pose", "PoseBow", "Bow", 99 }, { "pose", "ArmsCrossed", "Arms Crossed", 99 }, { "pose", "ElementJuggle", "Element Juggle", 149 }, { "pose", "SitAndSipTea", "Sit and Sip Tea", 149 }, { "pose", "VictoryLeap", "Victory Leap", 149 }, { "pose", "StoneThrone", "Stone Throne", 199 }, { "pose", "CloudNap", "Cloud Nap", 199 }, { "pose", "FlameDance", "Flame Dance", 199 },
	{ "emote", "Bow", "Bow", 49 }, { "emote", "ThumbsUp", "Thumbs Up", 49 }, { "emote", "Stretch", "Stretch", 49 }, { "emote", "Flex", "Flex", 49 }, { "emote", "Spin", "Spin", 79 }, { "emote", "ShadowBox", "Shadow Box", 79 }, { "emote", "Meditate", "Meditate", 79 }, { "emote", "TeaBreak", "Tea Break", 79 }, { "emote", "WaterJuggle", "Water Juggle", 99 }, { "emote", "RockBalance", "Rock Balance", 99 }, { "emote", "KiteSpin", "Kite Spin", 99 }, { "emote", "SaluteToTheSun", "Salute to the Sun", 99 },
	{ "trail", "Embers", "Embers", 99 }, { "trail", "Droplets", "Droplets", 99 }, { "trail", "Pebbles", "Pebbles", 99 }, { "trail", "Feathers", "Feathers", 149 }, { "trail", "Petals", "Petals", 149 }, { "trail", "Sparks", "Sparks", 149 },
} :: { { any } } do add(t[1], "robux", t[4], { { t[2], t[3] } }) end
add("finisher", "robux", 299, { { "Sunbeam" } }, true)
add("emote", "free", nil, { { "Wave" }, { "Clap" }, { "Laugh" }, { "Sit" } })
add("emote", "group", nil, { { "Salute" } })
add("trail", "robux", 149, { { "DawnSparks", "Dawn Sparks" } }, true)
add("trail", "vip", nil, { { "GoldKoi", "Gold Koi" } })
add("trail", "founder", nil, { { "FounderTrail", "Founder" } })
add("title", "founder", nil, { { "Founder" } })
add("title", "story", nil, { { "VoiceOfTheTemples", "Voice of the Temples" } })
add("aura", "story", nil, { { "Harmony" } })
add("pose", "story", nil, { { "MentorPose", "The mentor's pose" } })
-- One for each mid-boss of the story, in its style: the two duels with Ash, then two per temple.
add("pose", "story", nil, { { "AshBow", "Ash's Bow" }, { "HammerPose", "Hammer Pass" }, { "KeeperStand", "Keeper's Stand" } }) -- Ash at the Gate, Fire 6, Earth 4
add("emote", "story", nil, { { "CrabWalk", "Crab Walk" }, { "TwinSpin", "Twin Spin" } }) -- Water 4, Air 8
add("trail", "story", nil, { { "AshTrail", "Ash" }, { "CinderTrail", "Cinder Paws" }, { "BellToll", "Bell Toll" }, { "BurrowTrail", "Burrow" }, { "KiteTrail", "Kite Tails" } }) -- Ash in the Rain, Fire 3, Water 7, Earth 7, Air 4
for _, g in { { "EmberPaw", "Ember-paw", "EmberFoxAura", "Ember Fox", "Foxfire" }, { "FrostHoof", "Frost-hoof", "FrostStagAura", "Frost Stag", "Shatter" }, { "Dune", "Dune", "SandWyrmAura", "Sand Wyrm", "Sinkhole" }, { "StormFeather", "Storm-feather", "ThunderRocAura", "Thunder Roc", "Thunderclap" } } do
	add("trail", "guardian", nil, { { g[1], g[2] } })
	add("aura", "guardian", nil, { { g[3], g[4] } })
	add("finisher", "guardian", nil, { { g[5] } })
end
local ById: { [string]: Look } = {}
for _, l in L do ById[l.id] = l end
return { List = L, ById = ById, LIMITED = LIMITED, PICKS = PICKS, FOUNDER = FOUNDER, LAUNCHED = LAUNCHED, GROUP = GROUP }
