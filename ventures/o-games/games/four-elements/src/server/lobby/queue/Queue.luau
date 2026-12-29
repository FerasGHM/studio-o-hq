--!strict
-- Quick Match, challenge pads, parties and moving players to a match. Owner: matchmaking (stream 5).
-- This file connects Desk, which decides everything, to Roblox. Actions: play, cancel, pad, pc, party.
--
-- For the lobby's server:
--   Queue.stand(player, pad, side) -> false when there is no place; Queue.step(player)
--     pad: an id from shared/lobby/Layout.Pads, or "quick" for the Quick Match pad. side: 1 or 2.
--   Queue.onPad(fn), Queue.pads(): { pad, mode, places, sides = { { userId }, { userId } }, sets = { ["userId"] = n }, ends?,
--       count, most, need, starter? }   people there, most that fit, how many more until it counts down by itself,
--       userId of who came first and may start now (nil on a full or empty spot)
--     ends: server time (workspace:GetServerTimeNow) at which the battle starts
--   Queue.party(player): everyone in the party, the player included
--   Boot.start({ joined = Queue.joined, leaving = Queue.leave })
-- What the client gets on Net.Queue: kind, info
--   "searching" { mode, since, players = { { id, name } } }    "found" { mode }
--   "cancelled" { why = "player" | "party" | "travel" }
--   "pad" { on, offer, and the state above }   offer: this player is the starter: show START NOW (action pad "fill")
--   "party" { members = { { id, name } }, from = { id, name }? }  empty = no party; from: who invites
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Arenas = require(Shared.content.Arenas)
local Flags = require(Shared.content.Flags)
local Modes = require(Shared.content.Modes)
local Skills = require(Shared.content.Skills)
local Profile = require(Shared.economy.Profile)
local Layout = require(Shared.lobby.Layout)
local Moves = require(Shared.rules.Moves)
local Server = script.Parent.Parent.Parent
local Actions = require(Server.common.Actions)
local Analytics = require(Server.common.Analytics)
local Config = require(Server.common.Config)
local Data = require(Server.common.Data)
local Travel = require(Server.common.Travel)
local Open = require(Server.common.Travel.Open)
local Standing = require(Server.common.Travel.Standing)
local Store = require(Server.common.Travel.Store)
local Desk = require(script.Parent.Desk)
local Parties = require(script.Parent.Parties)
local Search = require(script.Parent.Search)
local Queue = {}

-- Numbers from content/Modes, or the live value when one is set.
local rules = setmetatable({}, { __index = function(_, key) return Config.number("Modes.Queue." .. key, (Modes.Queue :: any)[key]) end }) :: any
local modes = table.clone(Modes.ById) :: any
modes.brawlBots, modes.brawlPadBots = Modes.Brawl.bots, Modes.Brawl.padBots

-- Only a Guardian Fight has room for a fourth.
local function size() Parties.MAX = if Config.on("guardian") then 4 else 3 end
Flags.onChange(size)
size()

local desk = Desk.new({
	now = function() return workspace:GetServerTimeNow() end,
	wait = function(s) task.wait(s) end,
	spawn = function(fn) task.spawn(fn) end,
	id = function() return HttpService:GenerateGUID(false) end,
	store = Store,
	number = Config.number,
	present = function(p) return p.Parent == Players end,
	info = function(p)
		local d = Data.get(p)
		if not d then return nil end
		return { sets = math.max(1, Profile.setCount(d)), quick = d.stats.quick or 0, fights = d.fights, pause = Standing.pause(d, os.time(), rules) }
	end,
	skill = function(p, mode)
		local d = Data.get(p)
		return if d then Standing.of(d, mode) else 1
	end,
	friends = function(p, q)
		local good, yes = pcall(function() return p:IsFriendsWithAsync(q.UserId) end)
		return good and yes
	end,
	open = Config.on,
	arena = function(mode, id)
		for _, a in Arenas do if a.id == id then return a.ready and table.find(a.modes, mode) ~= nil end end
		return false
	end,
	remember = function(p, mode) Data.change(p, function(d) d.settings.mode = mode end) end,
	send = function(list, ticket) return Travel.send(list, "match", ticket) end,
	join = function(list, server) return Travel.join(list, "match", server) end,
	tell = function(p, kind, info) Net.Queue:FireClient(p, kind, info) end,
	toast = function(p, key, args) Net.Toast:FireClient(p, key, args) end,
	log = function(p, info) Analytics.log(p, "queue_wait", info) end,
	hold = Open.hold, taken = Open.taken, list = Open.list, keep = Open.KEEP,
}, modes, rules, { Skills = Skills, Moves = Moves }, Random.new(), Layout.Pads :: any)

function Queue.start()
	Actions.on("play", function(p, mode) return desk:play(p, mode) end)
	Actions.on("cancel", function(p) return desk:cancel(p) end)
	Actions.on("pad", function(p, what) return desk:answer(p, what) end)
	Actions.on("pc", function(p, level, arena) return desk:pc(p, level, arena) end)
	Actions.on("party", function(p, what, id)
		return desk:party(p, what, if id then Players:GetPlayerByUserId(id) else nil)
	end)
	Travel.lobby()
	Travel.onMoving(function(p) desk:moving(p) end)
	Travel.onFailed(function(p) desk:failed(p) end)
	task.spawn(function()
		while true do
			task.wait(0.25)
			local good, err = pcall(desk.tick, desk)
			if not good then warn("queue", err) end
		end
	end)
	task.spawn(function()
		while true do
			task.wait(Search.TICK)
			desk:beat()
		end
	end)
end
function Queue.stand(p: Player, pad: string, side: number): boolean return desk:stand(p, pad, side) end
function Queue.step(p: Player) desk:step(p) end
function Queue.onPad(fn: (any) -> ()) table.insert(desk.watchers, fn) end
function Queue.pads(): { any } return desk:states() end
function Queue.joined(p: Player)
	task.spawn(function()
		local visit = Travel.visit(p)
		-- Someone new chooses an element first; the words would come long after.
		if visit and Data.get(p) then Net.Toast:FireClient(p, if visit == "here" then "queue.friendHere" else "queue.friendAway") end
	end)
	desk:joined(p)
end
function Queue.leave(p: Player) desk:leave(p) end
function Queue.party(p: Player): { Player } return desk.parties:members(p) end
return Queue
