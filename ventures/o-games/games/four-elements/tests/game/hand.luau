--!nocheck
-- A player who does everything on their own screen: buttons are pressed only when they can be seen.
--   local me = Hand.new({ seed, name, screen })   then the same helpers as life.luau, and
--   me:tap("Menu")      presses the button with this name (or this text), and waits a moment
--   me:sees("Essence")  true when these words are on the screen
local Life = require("./life")
local Hand = setmetatable({}, { __index = Life })
Hand.__index = Hand
function Hand.new(o)
	o.client = true
	return setmetatable(Life.new(o), Hand)
end
function Hand.gui(self) return self.who.at and self.who.at.w.me and self.who.at.w.me:FindFirstChild("PlayerGui") end
local function shown(d)
	local o = d
	while o do
		if o:IsA("GuiObject") and not o.Visible or o:IsA("ScreenGui") and not o.Enabled then return false end
		if o:IsA("ScreenGui") then return true end
		o = o.Parent
	end
	return false
end
local function within(d, name)
	while d do
		if d.Name == name then return true end
		d = d.Parent
	end
	return false
end
function Hand.buttons(self)
	local out = {}
	local gui = self:gui()
	if gui then for _, d in gui:GetDescendants() do if d:IsA("TextButton") and shown(d) then table.insert(out, d) end end end
	return out
end
function Hand.find(self, name)
	local by = nil
	for _, b in self:buttons() do
		if b.Name == name then return b end
		if not by and b.Text ~= "" and string.find(string.lower(b.Text), string.lower(name), 1, true) then by = b end
	end
	return by
end
function Hand.words(self)
	local out = {}
	local gui = self:gui()
	if gui then for _, d in gui:GetDescendants() do if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.Text ~= "" and shown(d) then table.insert(out, d.Text) end end end
	return out
end
function Hand.sees(self, text) for _, w in self:words() do if string.find(string.lower(w), string.lower(text), 1, true) then return true end end return false end
function Hand.tap(self, name, seconds)
	local b
	self.net:till(seconds or 6, function() b = self:find(name); return b ~= nil end)
	if not self:check(b ~= nil, "no button " .. name .. "; the screen says: " .. string.sub(table.concat(self:words(), " | "), 1, 400)) then return false end
	b.Activated:Fire()
	self.net:run(0.5)
	return true
end
function Hand.print(self)
	local names = {}
	for _, b in self:buttons() do table.insert(names, b.Name .. "=" .. b.Text) end
	print("WORDS", table.concat(self:words(), " | "))
	print("BUTTONS", table.concat(names, ", "))
end
---------------------------------------------------------------- The same requests, pressed
function Hand.open(self, ...)
	-- Out of whatever window is open, then through these buttons.
	for _ = 1, 3 do local x = self:find("Close"); if x and x.Text == "X" then x.Activated:Fire(); self.net:run(0.3) end end
	for _, name in { ... } do if not self:tap(name) then return false end end
	return true
end
-- Presses the button inside the card with this name.
function Hand.inside(self, card, name)
	local b
	self.net:till(4, function()
		for _, x in self:buttons() do if x.Name == name and within(x.Parent, card) then b = x; return true end end
		return false
	end)
	if not self:check(b ~= nil, "no button " .. name .. " for " .. card) then return false end
	b.Activated:Fire()
	self.net:run(0.5)
	return true
end
-- The mentor's card and a pending choice are answered first, as a player would.
function Hand.settle(self)
	for _ = 1, 4 do
		local b = self:find("Reply2")
		if not b then break end
		b.Activated:Fire()
		self.net:run(0.4)
	end
end
function Hand.travel(self, to, fn, seconds)
	local good = Life.travel(self, to, fn, seconds)
	if good then
		self:check(self.net:till(20, function() return not self:sees("FOUR ELEMENTS") and #self:buttons() > 2 end), "the " .. to .. " never appeared on the screen")
		self.net:run(1)
		if to == "lobby" then self:settle() end
	end
	return good
end
function Hand.join(self)
	local good = Life.join(self)
	self.net:till(20, function() return #self:buttons() > 2 and not self:sees("FOUR ELEMENTS") end)
	self.net:run(1)
	if self:save() then self:settle() end
	return good
end
-- Every kind of battle once by hand; the rest up to the next gate are only counted.
function Hand.battles(self, till)
	while self:save().fights < till do
		self.turn = self.turn or 0
		if self.turn < #Life.ROUND then
			self.turn += 1
			self:battle(Life.ROUND[self.turn])
			continue
		end
		self.net:data(self.who).change(self.who.p, function(d)
			local r = d.record["pc:pc"]
			r.played += till - d.fights; r.won += till - d.fights; d.stats.wins += till - d.fights
			d.fights = till
		end)
		self.net:run(0.5)
	end
end
local DO = {}
function DO.choose(self, e, two, ult)
	self:tap("Go_" .. e); self.net:run(1.5)
	self:tap("Choose"); self:tap(two[1]); self:tap(two[2]); self:tap("Next"); self:tap(ult)
	local b = self:find("Next")
	b.Activated:Fire()
	self.net:run(0.2)
end
function DO.play(self, mode) return self:open("Play", "Mode_" .. mode) end
function DO.pc(self, level)
	if not self:open("Play", "Open_versus") then return false end
	local best = self:direct("hello").data.botLevel
	return self:tap(if level == best then "StartPc" else "Level" .. level)
end
function DO.pad(self, what) return self:tap(if what == "fill" then "Fill" else "Quick") end
function DO.guardian(self, id, level)
	if not self:open("Play", "Open_guardians", "Tab_" .. level) then return false end
	return self:inside(id, "Fight")
end
function DO.chapter(self, id)
	if id == "Prologue" then return true end -- the lobby goes there by itself
	if self.who.at.kind == "story" then
		self.net:till(8, function() return self:find("Play again") ~= nil end)
		return self:tap(if self:sees("Next chapter") then "Next chapter" else "Play again")
	end
	return self:open("Menu", "Door_story", "Play_" .. id)
end
function DO.home(self) return self:tap("Back to the lobby") end
function DO.buy(self, item, picks)
	local kind, id = string.match(item, "^(%w+):(.+)$")
	if kind == "slot" then return self:open("Menu", "Door_sets") and self:tap("BUY 3,000") and self:tap("Sure?") end
	local e = id
	for x, list in Life.BASIC do if table.find(list, id) then e = x end end
	for x, list in Life.ULTS do if table.find(list, id) then e = x end end
	-- The altar in that temple.
	self:open()
	self:altar(e)
	if kind == "element" then
		self:check(self:find("Pick") == nil, "skills to pick before " .. id .. " is owned")
		return self:tap("BuyElement") and self:tap("BuyElement") and DO.claim(self, id, picks)
	end
	return self:inside(id, "Buy") and self:inside(id, "Buy")
end
function Hand.altar(self, e)
	local L = self:shared("lobby/Layout")
	local x, z = L.at(L.Temples[e].way, 0, L.ALTAR.out - 6)
	self.who.p.Character:PivotTo(self.who.at.w.server.env.CFrame.new(x, 8, z))
	self.net:run(1)
	self:tap("Prompt"); self:tap("Tab_" .. e)
end
function DO.claim(self, e, two)
	if self.who.at.kind == "story" then self:tap("Choose") end
	for _, id in two do self:tap(id) end
	self:tap(if self.who.at.kind == "story" then "Take" else "Keep")
	return self:save().skills[two[1]] == true and self:save().skills[two[2]] == true
end
function Hand.ask(self, name, ...)
	if not DO[name] then return self:direct(name, ...) end
	return DO[name](self, ...)
end
return Hand
