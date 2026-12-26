--!strict
-- Sends what happens in the game to Roblox analytics. What each event holds: Measure.luau.
-- Roblox accepts 20 calls a minute for each player online, over the whole game. Every server keeps
-- to its own players' share, so the game stays under the limit at any size. When there is too much
-- the most important goes first, the rest waits, and the least important is let go and counted.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Events = require(Shared.api.Events)
local Pay = require(Shared.content.Pay)
local Types = require(Shared.api.Types)
local Measure = require(script.Parent.Measure)
local Analytics = {}
Analytics.PER_PLAYER = 20 -- calls a minute
local MOST_WAITING = 400
local RANKS = 4

type Waiting = { p: Player, row: Measure.Row, session: number? }
local waiting: { { Waiting } } = { {}, {}, {}, {} }
local held = 0 -- how many wait
local spare, last = 0, os.clock() -- calls we may make now; earned at PER_PLAYER a minute per player
local marks: { [Player]: Measure.Mark } = {}
local visits: { [Player]: number } = {} -- shop visits, so each is a funnel of its own
Analytics.sent = {} :: { [string]: number } -- by event name since the server started
Analytics.lost = {} :: { [string]: number }
Analytics.calls = 0
local complained: { [string]: boolean } = {}

local function fields(text: { string }): { [string]: string }?
	if #text == 0 then return nil end
	local out = {}
	for i, v in text do out[(Enum.AnalyticsCustomFieldKeys :: any)["CustomField0" .. i].Name] = v end
	return out
end
local function send(w: Waiting)
	local r, p = w.row, w.p
	Analytics.calls += 1
	Analytics.sent[r.name] = (Analytics.sent[r.name] or 0) + 1
	local good, err = pcall(function()
		if game:GetService("RunService"):IsStudio() then return end -- Roblox takes events from published games only
		local AnalyticsService = game:GetService("AnalyticsService")
		if r.kind == "step" then AnalyticsService:LogFunnelStepEvent(p, Measure.Milestones[r.name], nil :: any, 2, Measure.Milestones[r.name])
		elseif r.kind == "start" then AnalyticsService:LogFunnelStepEvent(p, r.text[1], nil :: any, 1, "Joined")
		elseif r.kind == "shop" then
			AnalyticsService:LogFunnelStepEvent(p, "Shop", p.UserId .. "-" .. game.JobId .. "-" .. (w.session or 0), if r.name == "shop_buy" then 2 else 1, if r.name == "shop_buy" then "Bought" else "Looked", fields(r.text))
		elseif r.kind == "in" or r.kind == "out" then
			local flow = if r.kind == "in" then Enum.AnalyticsEconomyFlowType.Source else Enum.AnalyticsEconomyFlowType.Sink
			AnalyticsService:LogEconomyEvent(p, flow, "Essence", r.value, (r :: any).balance or 0, r.text[1], if r.text[2] ~= "-" then r.text[2] else nil :: any)
		else AnalyticsService:LogCustomEvent(p, r.name, r.value, fields(r.text)) end
	end)
	if not good and not complained[r.name] then complained[r.name] = true; warn("analytics", r.name, err) end
end
local function earn()
	local now, share = os.clock(), Analytics.PER_PLAYER * #Players:GetPlayers()
	spare = math.min(spare + (now - last) * share / 60, share)
	last = now
end
local function pump()
	earn()
	for rank = 1, RANKS do
		local list, n = waiting[rank], 0
		while n < #list and spare >= 1 do
			n += 1
			spare -= 1
			held -= 1
			send(list[n])
		end
		if n > 0 then waiting[rank] = table.move(list, n + 1, #list, 1, {}) end
		if spare < 1 then return end
	end
end
local function lose(w: Waiting) Analytics.lost[w.row.name] = (Analytics.lost[w.row.name] or 0) + 1 end
local function add(p: Player, row: Measure.Row, session: number?)
	table.insert(waiting[row.rank], { p = p, row = row, session = session })
	held += 1
	if held > MOST_WAITING then
		for rank = RANKS, 1, -1 do
			local w = table.remove(waiting[rank])
			if w then lose(w); held -= 1; break end
		end
	end
end

local function record(p: Player?, name: string, f: Measure.Fields?)
	local who = p or Players:GetPlayers()[1]
	if not who then return end
	local row, wrong = Measure.row(name, f)
	if wrong and not complained[name .. wrong] then complained[name .. wrong] = true; warn("analytics event", name, "has a wrong or missing field:", wrong) end
	if row.kind == "none" then return end
	if row.kind == "in" or row.kind == "out" then (row :: any).balance = if f then f.balance else nil end
	if row.kind == "start" then -- step one of every milestone
		for _, funnel in Measure.Milestones do add(who, { name = name, kind = "start", rank = row.rank, value = 1, text = { funnel } }) end
	else
		if name == "shop_view" then visits[who] = (visits[who] or 0) + 1 end
		add(who, row, visits[who])
	end
	pump()
end

-- p = nil: about the server itself; Roblox wants a player on every event, so any of them carries it.
function Analytics.log(p: Player?, name: string, f: Measure.Fields?)
	assert(table.find(Events.ANALYTICS, name) and Measure.Events[name], "unknown analytics event " .. name)
	-- Milestones and Essence are read from the save (Analytics.start), so they are never counted twice.
	if Measure.Events[name].fromSave then return end
	record(p, name, f)
end

-- Every finished match: how it went, and each skill and ultimate brought to it.
function Analytics.match(p: Player, d: Types.Profile, r: Types.Result)
	local queue = if r.mode == "2v2" or r.mode == "3v3" then "teams" else r.mode
	local band = if r.mode == "pc" then "bot " .. (r.botLevel or 1) else Measure.skill(d.skill[queue])
	Analytics.log(p, "match", { mode = r.mode, seconds = r.seconds, result = if r.left then "left" elseif r.won then "won" else "lost", player = #d.sets .. " sets, " .. band })
	if r.left then return end
	local once = {}
	for _, id in r.used do
		if id ~= "" and not once[id] then
			once[id] = true
			Analytics.log(p, "pick", { id = id, mode = r.mode, skill = band, won = r.won })
		end
	end
end

-- Sends what still waits for a player who is leaving; afterwards Roblox no longer knows them.
function Analytics.leaving(p: Player)
	for rank = 1, RANKS do
		local keep = {}
		for _, w in waiting[rank] do
			if w.p ~= p then table.insert(keep, w); continue end
			held -= 1
			-- The important ones go even when the share is spent; what others may send is less for it.
			if rank <= 2 or spare >= 1 then spare -= 1; send(w) else lose(w) end
		end
		waiting[rank] = keep
	end
	marks[p], visits[p] = nil, nil
end

-- Watches every save from here on: the first-visit milestones, and Essence earned and spent.
local started = false
function Analytics.start()
	if started then return end
	started = true
	local Data = require(script.Parent.Data) -- here, not above: Data may itself report events
	Data.onChange(function(p, d)
		local new, old = Measure.mark(d), marks[p]
		marks[p] = new
		for _, e in Measure.changes(old, new, Pay.quest) do record(p, e[1], e[2]) end
	end)
	local function join(p: Player)
		local from = os.clock()
		while p.Parent and not Data.loaded(p) and os.clock() - from < 60 do task.wait(0.2) end
		if not p.Parent or not Data.loaded(p) then return end
		local d = Data.get(p)
		if not d then record(p, "joined") elseif not marks[p] then marks[p] = Measure.mark(d) end
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end
	task.spawn(function()
		while true do task.wait(1); pump() end
	end)
	require(script.Parent.Performance).start()
end
return Analytics
