--!nocheck
-- Every purchase with Essence in the public files, by a new player on their own screen who presses only what is
-- there, picks nothing first and reads nothing. A press that does nothing without a word is a fault.
local process = require("@lune/process")
local Hand = require("./hand")
local Life = require("./life")
local me = Hand.new({ seed = 91, name = "Buyer", released = true })
local net = me.net
local function set(essence, fights)
	net:data(me.who).change(me.who.p, function(d) d.essence = essence; if fights then d.record["pc:pc"] = { played = fights, won = fights, lost = 0, drawn = 0, left = 0 }; d.fights = fights end end)
	net:run(0.5)
end
local function words() return table.concat(me:words(), " | ") end
-- Two presses on the same button, as the screen asks. Then an open choice is made, if there is one.
local function buy(card, name)
	local press = if card then function() return me:inside(card, name) end else function() return me:tap(name) end
	press(); net:run(0.5)
	local asked = words()
	press(); net:run(1)
	return asked
end
local CASES = {
	{ item = "ult:GreatWave", cost = 400, open = function() me:open(); me:altar("Water") end, card = "GreatWave", button = "Buy", has = function(d) return d.ults.GreatWave end },
	{ item = "skill:Undertow", cost = 800, open = function() me:open(); me:altar("Water") end, card = "Undertow", button = "Buy", has = function(d) return d.skills.Undertow end },
	{ item = "element:Fire", cost = 2500, open = function() me:open(); me:altar("Fire") end, button = "BuyElement", has = function(d) return table.find(d.elements, "Fire") ~= nil end },
	{ item = "element:Earth", cost = 4000, fights = 15, open = function() me:open(); me:altar("Earth") end, button = "BuyElement", has = function(d) return table.find(d.elements, "Earth") ~= nil end },
	{ item = "slot:2", cost = 3000, open = function() me:open("Menu", "Door_sets") end, button = "BUY 3,000", sure = "Sure?", has = function(d) return d.slots == 2 end },
}
me:join(); net:run(1)
me:travel("match", function() me:ask("choose", "Water", { "Geyser", "TideShell" }, "Abyss") end) -- on to the first battle, and out of it
me:travel("lobby", function() me:direct("home") end)
net:run(12); me:settle()
for _, c in CASES do
	-- Not enough battles yet: the button says so.
	if c.fights then
		set(c.cost); c.open(); net:run(0.5)
		me:check(me:sees(tostring(c.fights)), c.item .. ": nothing says how many battles are missing: " .. words())
		me:check(not c.has(me:save()), c.item .. ": bought before its battles")
	end
	-- Too little: told so, nothing taken.
	set(c.cost - 1, c.fights); c.open(); net:run(0.5)
	local before = words()
	if c.card then me:inside(c.card, c.button) else me:tap(c.button) end
	net:run(0.5)
	me:check(not c.has(me:save()) and me:save().essence == c.cost - 1, c.item .. ": bought with too little")
	me:check(words() ~= before, c.item .. ": too little Essence, and the press says nothing")
	-- Exactly enough: asked once, then it is theirs.
	set(c.cost); c.open(); net:run(0.5)
	if c.sure then me:tap(c.button); me:tap(c.sure); net:run(1)
	else me:check(string.find(string.lower(buy(c.card, c.button)), "sure") ~= nil, c.item .. ": no question before paying") end
	local d = me:save()
	me:check(c.has(d) and d.essence == 0, c.item .. ": pressed twice, not bought, Essence " .. d.essence .. "; the screen says: " .. string.sub(words(), 1, 500))
	-- A choice that opens now can be made.
	local e = string.match(c.item, "^element:(%w+)")
	if e and me:find("Keep") then
		local two = { Life.BASIC[e][2], Life.BASIC[e][3] }
		for _, id in two do me:tap(id) end
		me:tap("Keep"); net:run(1)
		me:check(me:save().skills[two[1]] and me:save().skills[two[2]] and not me:save().skills[Life.BASIC[e][1]], c.item .. ": the two chosen skills are not the ones owned")
	end
	me:sound("after " .. c.item)
end
-- What is bought can be fought with.
me:open("Menu", "Door_sets"); net:run(0.5)
me:direct("setSave", 2, { skills = { Life.BASIC.Fire[2] }, ult = "Abyss", lead = "Fire" })
me:same(#me:save().sets, 2, "second set saved")
local d = me:quit("after buying"); me:join()
me:check(Life.diff(d, me:save()) == nil, "after coming back: " .. tostring(Life.diff(d, me:save())))
print(string.format("%d checks, %d failed", me.checks, #me.failed))
if #me.failed > 0 then process.exit(1) end
