--!strict
-- Every look a player can wear. Owner: shop (stream 7). Source: plan/shop.md, story.md, modes.md.
-- place = where it is worn: theme:<element> | finisher | pose | emote | trail | aura | title
-- from = how it is obtained: robux | vip | founder | free | group | story | guardian
-- robux is nil where the plan gives only a range; stream 7 sets it (finishers 149 to 299, poses 99 to 199,
-- trails 99 to 149, emotes 49 to 99). A look never changes a shape, a size, a timing or a windup.
export type Look = { id: string, name: string, place: string, from: string, robux: number?, limited: boolean? }
local L: { Look } = {}
local function add(place: string, from: string, robux: number?, names: { { string } }, limited: boolean?)
	for _, n in names do table.insert(L, { id = n[1], name = n[2] or n[1], place = place, from = from, robux = robux, limited = limited }) end
end
for _, t in {
	{ "Fire", "DragonLantern", "Dragon Lantern", 249 }, { "Water", "KoiStream", "Koi Stream", 249 }, { "Earth", "CrystalVein", "Crystal Vein", 249 }, { "Air", "CherryBlossom", "Cherry Blossom", 249 },
	{ "Fire", "SolarFlare", "Solar Flare", 399 }, { "Water", "Glacier", "Glacier", 399 }, { "Earth", "AutumnGarden", "Autumn Garden", 399 }, { "Air", "Thunderhead", "Thunderhead", 399 },
} :: { { any } } do add("theme:" .. t[1], "robux", t[4], { { t[2], t[3] } }) end
for _, t in { { "Fire", "SunriseFlame", "Sunrise Flame" }, { "Water", "MorningTide", "Morning Tide" }, { "Earth", "GildedStone", "Gilded Stone" }, { "Air", "RoseWind", "Rose Wind" } } do add("theme:" .. t[1], "robux", 399, { { t[2], t[3] } }, true) end
add("finisher", "robux", nil, { { "Statue" }, { "WashedAway", "Washed Away" }, { "LanternRise", "Lantern Rise" }, { "WhirlwindLift", "Whirlwind Lift" }, { "Fireworks" }, { "Bubble" } })
add("finisher", "robux", 299, { { "Sunbeam" } }, true)
add("pose", "robux", nil, { { "PoseBow", "Bow" }, { "ArmsCrossed", "Arms Crossed" }, { "ElementJuggle", "Element Juggle" }, { "SitAndSipTea", "Sit and Sip Tea" }, { "VictoryLeap", "Victory Leap" }, { "StoneThrone", "Stone Throne" }, { "CloudNap", "Cloud Nap" }, { "FlameDance", "Flame Dance" } })
add("emote", "free", nil, { { "Wave" }, { "Clap" }, { "Laugh" }, { "Sit" } })
add("emote", "robux", nil, { { "Bow" }, { "ShadowBox", "Shadow Box" }, { "WaterJuggle", "Water Juggle" }, { "RockBalance", "Rock Balance" }, { "KiteSpin", "Kite Spin" }, { "Stretch" }, { "ThumbsUp", "Thumbs Up" }, { "Meditate" }, { "Flex" }, { "Spin" }, { "SaluteToTheSun", "Salute to the Sun" }, { "TeaBreak", "Tea Break" } })
add("emote", "group", nil, { { "Salute" } })
add("trail", "robux", nil, { { "Embers" }, { "Droplets" }, { "Pebbles" }, { "Feathers" }, { "Petals" }, { "Sparks" } })
add("trail", "robux", 149, { { "DawnSparks", "Dawn Sparks" } }, true)
add("trail", "vip", nil, { { "GoldKoi", "Gold Koi" } })
add("trail", "founder", nil, { { "FounderTrail", "Founder" } })
add("title", "founder", nil, { { "Founder" } })
add("title", "story", nil, { { "VoiceOfTheTemples", "Voice of the Temples" } })
add("aura", "story", nil, { { "Harmony" } })
add("pose", "story", nil, { { "MentorPose", "The mentor's pose" } })
for _, g in { { "EmberPaw", "Ember-paw", "EmberFoxAura", "Ember Fox", "Foxfire" }, { "FrostHoof", "Frost-hoof", "FrostStagAura", "Frost Stag", "Shatter" }, { "Dune", "Dune", "SandWyrmAura", "Sand Wyrm", "Sinkhole" }, { "StormFeather", "Storm-feather", "ThunderRocAura", "Thunder Roc", "Thunderclap" } } do
	add("trail", "guardian", nil, { { g[1], g[2] } })
	add("aura", "guardian", nil, { { g[3], g[4] } })
	add("finisher", "guardian", nil, { { g[5] } })
end
local ById: { [string]: Look } = {}
for _, l in L do ById[l.id] = l end
return { List = L, ById = ById }
