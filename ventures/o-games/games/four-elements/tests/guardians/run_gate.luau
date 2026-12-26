--!strict
-- The lobby side: who may start a fight, what the ticket says, and the clear-time boards.
local C = require("../lib/check")
local fake = require("./fake")
local Levels = require("../../src/shared/content/Guardians/Levels")
local Profile = require("../../src/shared/economy/Profile")

-- Starting a fight
do
	local actions: { [string]: any }, sent: { any }, told: { any } = {}, {}, {}
	local saves: { [any]: any } = {}
	local later: { () -> () } = {}
	local party: { any } = {}
	local works, on = true, true
	local Gate = fake("gate/Gate", {}, {
		Actions = { on = function(name, fn) actions[name] = fn end },
		Config = { on = function() return on end },
		Data = { get = function(p) return saves[p] end },
		Travel = { send = function(team, place, ticket) table.insert(sent, { team = team, place = place, ticket = ticket }); return works end },
		Net = { Toast = { FireClient = function(_, p, key, args) table.insert(told, { p, key, args }) end } },
		Times = { read = function(g, l) return g .. l end },
	}, { task = { delay = function(_, fn) table.insert(later, fn) end } })
	local function player(id: number): any
		local p = { UserId = id, Name = "P" .. id }
		saves[p] = Profile.new("Fire")
		return p
	end
	local a, b = player(1), player(2)
	Gate.start(function() return party end)
	local start = actions.guardian
	party = { a, b }
	C.that("a party starts together", start(a, "EmberFox", "Challenger") == true and #sent == 1 and sent[1].place == "story")
	local t = sent[1].ticket
	C.that("the ticket names the fight and every player", t.kind == "guardian" and t.mode == "EmberFox:Challenger" and #t.seats == 2 and t.seats[2].userId == 2 and t.seats[2].kit == nil)
	C.that("a second press does nothing", start(b, "EmberFox", "Challenger") == false and #sent == 1)
	for _, fn in later do fn() end
	C.that("a closed level is refused", start(a, "EmberFox", "Champion") == false and #sent == 1 and told[1][2] == "guardians.closed")
	Levels.clear(saves[a], "EmberFox", "Challenger", 100)
	C.that("and names who has not opened it", start(a, "EmberFox", "Champion") == false and told[2][3].name == "P2")
	Levels.clear(saves[b], "EmberFox", "Challenger", 100)
	C.that("opens once everyone has beaten the level before", start(a, "EmberFox", "Champion") == true)
	for _, fn in later do fn() end
	C.that("an unknown Guardian is refused", start(a, "Firebird", "Challenger") == false)
	party = { a, b, player(3), player(4), player(5) }
	C.that("five are too many", start(a, "EmberFox", "Challenger") == false)
	party = { a, { UserId = 9, Name = "New" } }
	C.that("a player without a save waits", start(a, "EmberFox", "Challenger") == false)
	party, on = { a }, false
	C.that("switched off means off", start(a, "EmberFox", "Challenger") == false)
	on, works = true, false
	C.that("a failed journey is reported", start(a, "EmberFox", "Challenger") == false)
	C.that("boards only for real fights", actions.times(a, "EmberFox", "Legend") == "EmberFoxLegend" and actions.times(a, "Nobody", "Legend") == false)
end

-- Boards
do
	local kept: { [string]: { [string]: number } }, reads, now, down = {}, 0, 0, false
	local Times = fake("gate/Times", {
		RunService = { IsStudio = function() return false end },
		Players = { GetPlayerByUserId = function() return nil end, GetNameFromUserIdAsync = function(_, id) return "Name" .. id end },
		DataStoreService = { GetOrderedDataStore = function(_, name)
			if down then error("Roblox does not answer") end
			kept[name] = kept[name] or {}
			local store = kept[name]
			return {
				UpdateAsync = function(_, key, fn) local v = fn(store[key]); if v then store[key] = v end end,
				GetSortedAsync = function(_, _up, size)
					reads += 1
					local rows = {}
					for key, value in store do table.insert(rows, { key = key, value = value }) end
					table.sort(rows, function(x, y) return x.value < y.value end)
					return { GetCurrentPage = function() return table.move(rows, 1, size, 1, {}) end }
				end,
			}
		end },
	}, {}, { os = { clock = function() return now end }, warn = function() end })
	Times.write(1, "FrostStag", "Legend", 300.5); Times.write(2, "FrostStag", "Legend", 250); Times.write(1, "FrostStag", "Legend", 310)
	local rows = Times.read("FrostStag", "Legend")
	C.that("fastest first, each player's best only", #rows == 2 and rows[1].name == "Name2" and rows[2].seconds == 300.5)
	Times.write(3, "FrostStag", "Legend", 100)
	C.that("read at most once a minute", #Times.read("FrostStag", "Legend") == 2 and reads == 1)
	now = 61
	C.that("then again", Times.read("FrostStag", "Legend")[1].seconds == 100 and reads == 2)
	now, down = 200, true
	C.that("keeps the last board when Roblox does not answer", #Times.read("FrostStag", "Legend") == 3)
	Times.write(4, "FrostStag", "Legend", 90)
	C.that("each fight has its own board", (function() down = false; return #Times.read("FrostStag", "Champion") == 0 end)())
end
C.done()
