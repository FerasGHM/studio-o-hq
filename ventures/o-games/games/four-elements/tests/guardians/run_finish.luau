--!strict
-- What a finished Guardian Fight pays, records and tells, with real bot fights and the game's own reward rules.
-- Run: lune run tests/guardians/run_finish.luau
local C = require("../lib/check")
local fake = require("./fake")
local Party = require("./party")
local Measure = require("../../src/server/common/Measure")
local Profile = require("../../src/shared/economy/Profile")
local Rewards = require("../../src/shared/economy/Rewards")

local saves: { [any]: any }, logged, shown, written = {}, {}, {}, {}
local fails: any = nil
local Finish = fake("Finish", {}, {
	Data = { saveSoon = function() end, guardian = function(p: any, ...) if p == fails then error("save trouble") end return (Rewards :: any).guardian(saves[p], ...) end },
	Analytics = { log = function(_: any, name: string, f: any) local row, bad = Measure.row(name, f); table.insert(logged, { name = name, bad = bad or not row }) end },
	Net = { Story = { FireClient = function(_: any, p: any, kind: string, info: any) shown[p] = { kind = kind, info = info } end } },
	Times = { write = function(id: number, guardian: string, level: string, s: number) table.insert(written, { id, guardian, level, s }) end },
}, { task = { spawn = function(fn: any) pcall(fn) end } })

local function play(level: string, skills: { number }, seed: number): (any, { any })
	local stage = Party.fight("EmberFox", level, skills, 8, seed)
	local seats = {}
	for id in stage.run.team do
		local p = { Name = "P" .. id, UserId = id, Parent = true }
		saves[p] = Profile.new("Fire")
		table.insert(seats, { player = p, id = id, kit = { sets = { { skills = { "EmberRush", "FlareBurst" }, ult = "" } } } })
	end
	return stage, seats
end
local function find(result: string, skills: { number }, level: string): (any, { any })
	for seed = 1, 40 do
		local stage, seats = play(level, skills, seed)
		if stage.run.result == result then return stage, seats end
	end
	error("no fight was " .. result)
end

local stage, seats = find("won", { 7, 7, 7 }, "Challenger")
table.sort(seats, function(a, b) return a.id < b.id end)
Finish.start("EmberFox", "Challenger", seats)
stage.run.team[seats[2].id].state = "out" -- knocked out when it fell
stage.run.team[seats[3].id].state = "left"
Finish.done("EmberFox", "Challenger", stage, seats, 3)
local a, b, gone = seats[1].player, seats[2].player, seats[3].player
C.that("a clear is saved with its time", saves[a].guardians["EmberFox:Challenger"] == stage.run.time)
C.that("everyone is paid the same, also when knocked out", shown[a].info.paid.lines[1].essence > 0 and shown[a].info.paid.lines[1].essence == shown[b].info.paid.lines[1].essence)
C.that("the look is won", saves[b].looks.owned.EmberPaw ~= nil)
C.that("who left gets nothing", shown[gone] == nil and saves[gone].guardians["EmberFox:Challenger"] == nil)
C.that("the board gets both times", #written == 2 and written[1][4] == stage.run.time)
local bad = 0
for _, l in logged do if l.bad then bad += 1 end end
C.that("analytics accepts every event", bad == 0 and #logged == 5)

stage, seats = find("lost", { 1 }, "Champion")
written = {}
Finish.done("EmberFox", "Champion", stage, seats, 1)
local p = seats[1].player
C.that("a loss gives no look, time or board entry", shown[p].info.won == false and shown[p].info.look == nil and #written == 0 and next(saves[p].guardians) == nil)

stage, seats = find("won", { 7, 7 }, "Challenger")
fails = seats[1].player
Finish.done("EmberFox", "Challenger", stage, seats, 2)
C.that("one player's save trouble does not cost the other", shown[seats[2].player] ~= nil)
C.done()
