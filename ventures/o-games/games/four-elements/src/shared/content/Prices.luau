--!strict
-- Every Essence price and the gates on them. Owner: economy (stream 2). Source: plan/progression.md.
return {
	thirdBasicFirst = 150, secondUltFirst = 400, -- the first element's third basic skill and other basic ultimate
	thirdBasicLater = 1000, basicUltLater = 2500, -- the same for every later element
	advanced = { 1500, 2000, 2500, 3000, 3500, 4000 }, -- by how many advanced skills are already owned; the last repeats
	secondSet = 5000,
	elements = { 3000, 6000, 10000 }, -- the second, third and fourth element
	guardianUlt = 6000,
	elementFights = { 0, 15, 30 }, -- fights played before buying the second, third and fourth element
	templeFights = { 0, 15, 30 }, -- fights played before the first, second and third temple opens
}
