--!strict
-- Every Essence price and the gates on them. Owner: economy (stream 2). Source: plan/progression.md.
-- Lowered on 27 December 2026, when the story and the Guardian Fights left the first version: they gave three elements,
-- the second set and about 23,000 Essence. With these prices battles alone open everything in about 20 hours, as before.
-- When the story comes back, raise them again (tests/economy/run_pace.luau).
return {
	thirdBasicFirst = 150, secondUltFirst = 400, -- the first element's third basic skill and other basic ultimate
	thirdBasicLater = 500, basicUltLater = 1000, -- the same for every later element
	advanced = { 800, 1000, 1200, 1400, 1600, 1800 }, -- by how many advanced skills are already owned; the last repeats
	secondSet = 3000,
	elements = { 2500, 4000, 5500 }, -- the second, third and fourth element
	guardianUlt = 2000,
	elementFights = { 0, 15, 30 }, -- fights played before buying the second, third and fourth element
	templeFights = { 0, 15, 30 }, -- fights played before the first, second and third temple opens
}
