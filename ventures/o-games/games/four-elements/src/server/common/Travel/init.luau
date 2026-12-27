--!strict
-- Moves players between the three places. A ticket says what the new server must run. It is kept in
-- MemoryStore under that server's id, never in the players' own teleport data, which a client can fake.
-- Owner: matchmaking (stream 5).
--   Travel.send(players, "match" | "story", ticket)  a new server for this ticket
--   Travel.ticket()                                  on arrival: what this server must run
--   Travel.home(players)                             back to the lobby each one came from, while it is open
--   Travel.turnAway()                                a server opened without a ticket: everyone to the lobby
--   Travel.visit(player)                             in the lobby, on arrival: whether they come from such a server
--   Travel.lobby()                                   a lobby says that it is open; call once
--   Travel.open(ticket) / Travel.shut()              a Brawl server that Quick Match may fill
--   Travel.party(player)                             the party this player is in, as a name to compare
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Places = (require(Shared.content.Places).of(game.GameId) :: any) :: { [string]: number }
local Types = require(Shared.api.Types)
local Data = require(script.Parent.Data)
local Open = require(script.Open)
local Store = require(script.Store)
local Travel = {}
local KEEP = 900 -- seconds a ticket is kept
local FROM = 3600 -- seconds it is remembered from which lobby somebody left
local TRIES = 4
local STUCK = 45 -- seconds after which someone who is still here counts as not travelling

-- Everyone on their way out of this server.
type Trip = { place: number, tries: number, at: number, server: string?, back: string? }
local moving: { [Player]: Trip } = {}
-- Everyone who shall go home, until they are gone: a refused journey is tried again.
local going: { [Player]: string } = {} -- the lobby they came from, "" when it is not known
local onMoving: { (Player) -> () } = {}
local onFailed: { (Player) -> () } = {}
function Travel.onMoving(fn: (Player) -> ()) table.insert(onMoving, fn) end
-- Someone could not be moved after several tries and is still here.
function Travel.onFailed(fn: (Player) -> ()) table.insert(onFailed, fn) end
function Travel.moving(p: Player): boolean
	local t = moving[p]
	return t ~= nil and os.clock() - t.at < STUCK
end

local function giveUp(p: Player)
	if not moving[p] then return end
	moving[p] = nil
	if p.Parent then for _, fn in onFailed do task.spawn(fn, p) end end
end
local function go(players: { Player }): boolean
	local good, err = false, nil :: any
	for try = 1, 3 do
		local still = {}
		for _, p in players do if p.Parent and moving[p] then table.insert(still, p) end end
		if #still == 0 then return false end
		local trip = moving[still[1]]
		good, err = pcall(function()
			local options = Instance.new("TeleportOptions")
			if trip.server then
				options.ReservedServerId = trip.server
				-- Only a wish: which lobby to return to. In someone's private server Roblox takes care of it.
				if game.PrivateServerId == "" then options:SetTeleportData({ back = game.JobId }) end
			elseif trip.back then
				options.ServerInstanceId = trip.back
			end
			TeleportService:TeleportAsync(trip.place, still, options)
		end)
		if good then return true end
		if trip.back then for _, p in still do moving[p].back = nil end end -- that lobby is gone: any lobby
		if try < 3 then task.wait(try) end
	end
	warn("travel failed", err)
	for _, p in players do giveUp(p) end
	return false
end
-- Roblox can refuse a single player after the call itself went well. Those who were refused at the
-- same moment try again together, so a party is not split.
local again: { [string]: { Player } } = {}
TeleportService.TeleportInitFailed:Connect(function(p: Player, result: Enum.TeleportResult, message: string)
	local trip = moving[p]
	if not trip or result == Enum.TeleportResult.IsTeleporting then return end
	trip.tries += 1
	if trip.tries > TRIES or result == Enum.TeleportResult.Unauthorized then
		warn("travel failed for", p.UserId, result.Name, message)
		giveUp(p)
		return
	end
	trip.at = os.clock()
	if trip.back and result ~= Enum.TeleportResult.Flooded then trip.back = nil end
	local key = (trip.server or trip.back or "any") .. trip.tries
	if again[key] then table.insert(again[key], p); return end
	again[key] = { p }
	task.delay(if result == Enum.TeleportResult.Flooded then 5 * trip.tries else 1, function()
		local list = again[key]
		again[key] = nil
		go(list)
	end)
end)
Players.PlayerRemoving:Connect(function(p) moving[p], going[p] = nil, nil end)

local function depart(players: { Player }, place: number, server: string?, back: string?): { Player }
	local out = {}
	for _, p in players do
		if p.Parent and not Travel.moving(p) then
			moving[p] = { place = place, tries = 0, at = os.clock(), server = server, back = back }
			table.insert(out, p)
		end
	end
	for _, p in out do for _, fn in onMoving do task.spawn(fn, p) end end
	return out
end

-- To a server whose ticket is already stored. The first to arrive opens it; others may come from other lobbies.
function Travel.join(players: { Player }, place: string, server: string): boolean
	local id = Places[place]
	if not id or id == 0 then return false end
	local out = depart(players, id, server)
	if #out == 0 then return false end
	for _, p in out do
		going[p] = nil -- they chose another way than home
		-- For a friend who follows them through Roblox (Travel.turnAway).
		if game.PrivateServerId == "" then task.spawn(Store.put, "from", tostring(p.UserId), game.JobId, FROM) end
		Data.save(p)
	end
	return go(out)
end
function Travel.stored(server: string, ticket: Types.Ticket): boolean return Store.put("tickets", server, ticket, KEEP) end
-- kind of place: "match" | "story". False when the place does not exist yet or Roblox refused.
function Travel.send(players: { Player }, place: string, ticket: Types.Ticket): boolean
	if (Places[place] or 0) == 0 or #players == 0 then return false end
	local server = HttpService:GenerateGUID(false)
	return Travel.stored(server, ticket) and Travel.join(players, place, server)
end
-- A lobby closes when its last player leaves, often while they fight. Asking Roblox for a closed or full
-- server shows the player an error before we can choose another, so each lobby keeps a line in shared
-- memory with its free places, and `home` only asks for a lobby that has one.
local LOBBY = { look = 2, beat = 10, keep = 25, spare = 2 } -- seconds; spare: places left for others arriving
function Travel.lobby()
	if game.PrivateServerId ~= "" then return end
	local said, at, closing = 0, -math.huge, false
	task.spawn(function()
		while not closing do
			local n = 0
			for _, p in Players:GetPlayers() do if not Travel.moving(p) then n += 1 end end
			local free = if n > 0 then Players.MaxPlayers - n else 0 -- the last one is leaving: as good as closed
			if free ~= said or (free > 0 and os.clock() - at >= LOBBY.beat) then
				local good = if free > 0 then Store.put("lobbies", game.JobId, free, LOBBY.keep) else Store.remove("lobbies", game.JobId)
				if good then said, at = free, os.clock() end
			end
			task.wait(LOBBY.look)
		end
	end)
	game:BindToClose(function()
		closing = true
		Store.remove("lobbies", game.JobId)
	end)
end
local function isOpen(lobby: string, count: number): boolean
	local good, free = Store.get("lobbies", lobby)
	return good and type(free) == "number" and free >= count + LOBBY.spare
end
-- The lobby itself when it is open, else the one that took its place (Travel.visit), else nil: any.
local function lobbyFor(back: string, count: number): string?
	for _ = 1, 3 do
		if isOpen(back, count) then return back end
		local good, new = Store.get("instead", back)
		if not good or type(new) ~= "string" then return nil end
		back = new
	end
	return nil
end
local AGAIN = 10 -- seconds between tries
-- Players who came from the same lobby go back to it together. Those whose lobby is closed or full go
-- together to one that Roblox picks.
local function homeward(players: { Player }): boolean
	local from: { [string]: { Player } } = {}
	local function put(groups: { [string]: { Player } }, key: string, list: { Player })
		groups[key] = groups[key] or {}
		table.move(list, 1, #list, #groups[key] + 1, groups[key])
	end
	for _, p in players do if going[p] then put(from, going[p], { p }) end end
	local to: { [string]: { Player } } = {}
	for back, list in from do put(to, if back == "" then "" else lobbyFor(back, #list) or "", list) end
	local good, left = true, 0
	for lobby, list in to do
		left += 1
		task.spawn(function()
			local out = depart(list, Places.lobby, nil, if lobby ~= "" then lobby else nil)
			if #out == 0 or not go(out) then good = false end
			left -= 1
		end)
	end
	while left > 0 do task.wait() end
	return good
end
local trying = false
local function keepTrying()
	if trying then return end
	trying = true
	task.spawn(function()
		while next(going) do
			task.wait(AGAIN)
			local still = {}
			for p in going do if not Travel.moving(p) then table.insert(still, p) end end
			if #still > 0 then homeward(still) end
		end
		trying = false
	end)
end
-- Only a wish, so it may come with the player.
local function cameFrom(p: Player): string?
	local data = p:GetJoinData().TeleportData
	return if type(data) == "table" and type(data.back) == "string" and #data.back <= 64 then data.back else nil
end
function Travel.home(players: { Player }): boolean
	if Places.lobby == 0 or #players == 0 then return false end
	for _, p in players do if not going[p] and p.Parent then going[p] = cameFrom(p) or "" end end
	keepTrying()
	return homeward(players)
end

-- Roblox's "Join" on a friend who is in a battle cannot lead into that reserved server: it opens an ordinary
-- one of the same place, without a ticket. So does a direct link. Nothing runs there and no save is opened:
-- everyone goes to the lobby, the friend's own when Roblox tells whom they followed.
function Travel.turnAway()
	local function away(p: Player)
		task.spawn(function()
			while p.Parent do
				Net.Toast:FireClient(p, "match.leaving")
				task.wait(5)
			end
		end)
		local lobby = cameFrom(p) -- known when their ticket could not be read
		if not lobby then
			lobby = ""
			if p.FollowUserId ~= 0 then
				local good, from = Store.get("from", tostring(p.FollowUserId))
				if good and type(from) == "string" then lobby = from end
			end
			Store.put("visits", tostring(p.UserId), lobby, 180)
		end
		if not p.Parent then return end
		going[p] = lobby
		keepTrying()
		homeward({ p })
	end
	Players.PlayerAdded:Connect(away)
	for _, p in Players:GetPlayers() do task.spawn(away, p) end
end
-- In the lobby, for someone who has just arrived. "here": they followed a friend who will come back to this
-- lobby. "away": turned away, but that is not known. nil: an ordinary arrival, or on the way to the friend's lobby.
-- With the places closed to outsiders (Roblox's Access Control for Places) "Join" leads straight to a lobby,
-- but to any.
function Travel.visit(p: Player): string?
	local key = tostring(p.UserId)
	task.spawn(Store.remove, "from", key) -- back from wherever they were
	if game.PrivateServerId ~= "" then return nil end
	local good, lobby = Store.get("visits", key)
	local sent = good and type(lobby) == "string"
	if sent then
		task.spawn(Store.remove, "visits", key)
		if lobby == "" then return "away" end
	else
		local friend = p.FollowUserId
		if friend == 0 or Players:GetPlayerByUserId(friend) then return nil end
		good, lobby = Store.get("from", tostring(friend))
		if not good or type(lobby) ~= "string" then return nil end
	end
	local open = if lobby == game.JobId then lobby else lobbyFor(lobby, 1)
	if open == game.JobId then return "here" end
	-- The friend's lobby has closed. From now on this one stands in for it, for all who left it.
	if not open then return if Store.put("instead", lobby, game.JobId, FROM) then "here" else "away" end
	if sent then return "away" end -- moved once already
	Store.put("visits", key, lobby, 180)
	go(depart({ p }, Places.lobby, nil, open))
	return nil
end
-- The ticket this server was opened with, or nil when it was opened without one (a test, or the lobby).
function Travel.ticket(): Types.Ticket?
	if game.PrivateServerId == "" or game.PrivateServerOwnerId ~= 0 then return nil end
	for try = 1, 3 do
		local good, res = Store.get("tickets", game.PrivateServerId)
		if good then return res end
		task.wait(try)
	end
	return nil
end

-- Brawl servers opened by Quick Match (their ticket has a setCount) are listed so lobbies can fill
-- them. Call at the start, whenever someone comes or goes, and every 10 s. Other tickets: does nothing.
local listed: string? = nil
local renewed, closed = os.clock(), false
function Travel.open(ticket: Types.Ticket)
	if ticket.mode ~= "brawl" or not ticket.setCount or game.PrivateServerId == "" then return end
	closed = false
	local here = {}
	for _, p in Players:GetPlayers() do table.insert(here, p.UserId) end
	local now = workspace:GetServerTimeNow()
	listed = Open.list(ticket.setCount)
	Store.qupdate(listed, game.PrivateServerId, function(old)
		if closed then return nil end
		local line = Open.beat(old, here, now)
		return line, Open.taken(line, now)
	end, Open.KEEP)
	if os.clock() - renewed > KEEP / 3 then
		renewed = os.clock()
		Travel.stored(game.PrivateServerId, ticket)
	end
end
-- The Brawl server closes: nobody new is sent here.
function Travel.shut()
	closed = true
	if listed then Store.qremove(listed, game.PrivateServerId) end
end

function Travel.party(p: Player): string?
	local good, res = Store.get("parties", tostring(p.UserId))
	return if good and type(res) == "string" then res else nil
end
return Travel
