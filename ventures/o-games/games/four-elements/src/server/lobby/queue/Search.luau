--!strict
-- Quick Match across all lobby servers. Pure: time, waiting and the shared memory come in through `env`.
--
-- Everyone waiting is a line in a shared queue, which all lobbies see. In each queue one lobby leads for a few
-- seconds at a time and forms the matches (Pairing). To start one it first claims every line in it; a line
-- can only be claimed by one match, and not when its player just cancelled. Then it stores the match's
-- ticket. That single write decides: a claimed player whose ticket exists travels, and a claim without a
-- ticket lapses after HOLD seconds. So a server that stops halfway never leaves anyone stuck.
-- If no lobby leads, or the shared memory fails, each lobby starts its own players with bots.
local Pairing = require("./Pairing")
local Search = {}
Search.__index = Search
type Entry = Pairing.Entry
export type Env = {
	now: () -> number, wait: (number) -> (), spawn: (() -> ()) -> (), id: () -> string, store: any,
	number: (string, number) -> number, -- a live setting, or the usual value
	build: (Pairing.Group) -> any, -- the ticket for a match
	found: (Entry, string, any) -> (), -- this lobby's players travel to that server; third: the ticket if this lobby has it
	failed: (Entry) -> (), -- nothing could be started
}
type Mine = { entry: Entry, stored: boolean, done: boolean, polling: boolean }
Search.TICK = 1.5
local HOLD, LEASE, KEEP, MOST = 3, 5, 45, 200
local PATIENCE = 1.5 -- seconds past the bots' time before a lobby helps itself
local LIMIT = 40 -- give up; only when the shared memory is down

function Search.new(env: Env, rules: Pairing.Rules, modes: { [string]: Pairing.Mode })
	return setmetatable({
		env = env, rules = rules, modes = modes, me = env.id(),
		mine = {} :: { [string]: Mine }, leading = {} :: { [string]: boolean }, busy = {} :: { [string]: boolean },
	}, Search)
end
export type Search = typeof(Search.new(nil :: any, nil :: any, nil :: any))

-- Duel never mixes set counts, so each count has its own queue. "Queue.bands" and "Queue.shards" are live
-- settings that split a queue by skill, and then again, when there are very many players.
function Search.bucket(self: Search, e: { mode: string, sets: number, skill: number, people: { any } }): string
	local name = if e.mode == "duel" then "duel:" .. e.sets else e.mode
	local bands, shards = self.env.number("Queue.bands", 1), self.env.number("Queue.shards", 1)
	if bands > 1 then name ..= ":b" .. math.min(bands - 1, math.floor((e.skill - 1) / 7 * bands)) end
	if shards > 1 then name ..= ":s" .. e.people[1].id % shards end
	return "queue:" .. name
end

local function store(self: Search, m: Mine)
	local e = m.entry
	m.stored = self.env.store.qput(e.bucket, e.key, e, e.at, KEEP)
	-- Cancelled while it was being written.
	if m.done then self.env.store.qremove(e.bucket, e.key) end
end
function Search.add(self: Search, e: Entry)
	local m = { entry = e, stored = false, done = false, polling = true }
	self.mine[e.key] = m
	self.env.spawn(function()
		store(self, m)
		m.polling = false
	end)
end
local function finish(self: Search, m: Mine)
	m.done = true
	self.mine[m.entry.key] = nil
	self.env.spawn(function() self.env.store.qremove(m.entry.bucket, m.entry.key) end)
end
-- The player pressed cancel. False when a match has already claimed them.
function Search.cancel(self: Search, key: string): boolean
	local m = self.mine[key]
	if not m then return false end
	local e, held = m.entry, false
	local good = self.env.store.qupdate(e.bucket, key, function(old)
		held = old ~= nil and old.hold ~= nil and self.env.now() < old.till
		if old == nil or held then return nil end
		old.gone = true
		return old
	end, KEEP)
	if m.done or (good and held) then return false end
	finish(self, m)
	return true
end
-- The players are leaving: nothing to ask.
function Search.drop(self: Search, key: string)
	local m = self.mine[key]
	if m then finish(self, m) end
end

local function take(self: Search, m: Mine, server: string, ticket: any)
	if m.done then return end
	finish(self, m)
	self.env.found(m.entry, server, ticket)
end
local function release(self: Search, list: { Entry }, id: string)
	for _, e in list do
		self.env.store.qupdate(e.bucket, e.key, function(old)
			if old == nil or old.hold ~= id then return nil end
			old.hold, old.till = nil, nil
			return old
		end, KEEP)
	end
end
-- Claims everyone in a match and stores its ticket.
local function start(self: Search, g: Pairing.Group): boolean
	local env, id, from = self.env, self.env.id(), self.env.now()
	local claimed: { Entry } = {}
	for _, team in g.teams do
		for _, e in team do
			local good, got = env.store.qupdate(e.bucket, e.key, function(old)
				if old == nil or old.gone or (old.hold and env.now() < old.till) then return nil end
				old.hold, old.till = id, from + HOLD
				return old
			end, KEEP)
			if not good or got == nil then
				release(self, claimed, id)
				return false
			end
			table.insert(claimed, e)
		end
	end
	local ticket = env.build(g)
	-- Too slow: the first claims are about to lapse.
	if env.now() - from > HOLD * 0.6 or not env.store.put("tickets", id, ticket, 900) then
		release(self, claimed, id)
		return false
	end
	for _, e in claimed do
		local m = self.mine[e.key]
		if m then take(self, m, id, ticket) end
	end
	return true
end

local function lead(self: Search, bucket: string)
	local env = self.env
	if not self.leading[bucket] then
		local good, lease = env.store.get("leads", bucket)
		if not good or (lease and lease.by ~= self.me and env.now() < lease.till) then return end
	end
	local good, lease = env.store.update("leads", bucket, function(old)
		if old and old.by ~= self.me and env.now() < old.till then return nil end
		return { by = self.me, till = env.now() + LEASE }
	end, 60)
	self.leading[bucket] = good and lease ~= nil or nil
	if not self.leading[bucket] then return end
	local read, lines = env.store.qrange(bucket, MOST)
	if not read then return end
	local now, waiting = env.now(), {}
	for _, line in lines do
		local e = line.value
		if not e.gone and not (e.hold and now < e.till) and now - e.at < LIMIT then table.insert(waiting, e) end
	end
	if #waiting == 0 then return end
	for _, g in Pairing.find(waiting, now, self.rules, self.modes[waiting[1].mode]) do env.spawn(function() start(self, g) end) end
end
-- Nobody of ours waits there any more: another lobby may lead at once.
local function resign(self: Search, bucket: string)
	self.leading[bucket] = nil
	self.env.store.update("leads", bucket, function(old)
		if old == nil or old.by ~= self.me then return nil end
		return { by = self.me, till = 0 }
	end, 60)
end

-- Has someone matched this line? If nobody does in time, start it with bots.
local function poll(self: Search, m: Mine)
	local env, e = self.env, m.entry
	local age = env.now() - e.at
	local late = age >= self.rules.botsAfter + PATIENCE
	if not m.stored then store(self, m) end
	if m.done then return end
	if m.stored then
		local good, line = env.store.qget(e.bucket, e.key)
		if m.done then return end
		if good and line == nil then m.stored = false -- lost; written again next time
		elseif good and line.hold then
			local read, ticket = env.store.get("tickets", line.hold)
			if read and ticket then take(self, m, line.hold, ticket); return end
			if env.now() < line.till then return end
		end
	end
	if not late or m.done then return end
	local g = Pairing.alone(e, self.modes[e.mode])
	if m.stored then
		start(self, g)
	else
		local id, ticket = env.id(), env.build(g)
		if env.store.put("tickets", id, ticket, 900) then take(self, m, id, ticket) end
	end
	if not m.done and age > LIMIT then
		finish(self, m)
		env.failed(e)
	end
end

function Search.beat(self: Search)
	local buckets: { [string]: boolean } = {}
	for _, m in self.mine do buckets[m.entry.bucket] = true end
	local function alone(key: string, fn: () -> ())
		if self.busy[key] then return end
		self.busy[key] = true
		self.env.spawn(function()
			local good, err = pcall(fn)
			self.busy[key] = nil
			if not good then warn("quick match", err) end
		end)
	end
	for bucket in buckets do alone(bucket, function() lead(self, bucket) end) end
	for bucket in self.leading do if not buckets[bucket] then alone(bucket, function() resign(self, bucket) end) end end
	for _, m in self.mine do
		if m.polling then continue end
		m.polling = true
		self.env.spawn(function()
			local good, err = pcall(poll, self, m)
			m.polling = false
			if not good then warn("quick match", err) end
		end)
	end
end
return Search
