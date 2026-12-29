--!strict
-- What is measured: how each name in api/Events.ANALYTICS becomes a Roblox analytics call. Pure.
-- Roblox allows three text fields and one number per event, and has its own charts for return
-- after 1 and 7 days, session length, Robux sales and crashes, so those are not repeated here.
--   Analytics.log(player, name, fields)       fields by event:
--     chapter_start / _clear / _fail   { chapter, seconds?, tries? }
--     guardian_start / _clear / _fail  { guardian, level, players, seconds? }
--     shop_view / shop_buy             { item, robux? }
--     queue_wait                       { mode, seconds, with? = "players" | "bots" }
--   Everything else is logged by the platform itself; fromSave = read from the player's save, and a
--   call from elsewhere is accepted and ignored.
local Measure = {}
export type Fields = { [string]: any }
-- kind: "start" and "step" = funnels; "in", "out" = Essence; "shop" = the shop funnel; "count" =
-- an ordinary event; "none" = accepted, not sent. rank: 1 is sent first when there is too much.
export type Spec = { kind: string, rank: number, value: string?, text: { string }?, optional: { [string]: boolean }?, fromSave: boolean? }
export type Row = { name: string, kind: string, rank: number, value: number, text: { string } }

local function opt(...: string): { [string]: boolean }
	local out = {}
	for _, s in { ... } do out[s] = true end
	return out
end
Measure.Events = {
	joined = { kind = "start", rank = 1, fromSave = true },
	element_chosen = { kind = "step", rank = 1, fromSave = true }, prologue_done = { kind = "step", rank = 1, fromSave = true },
	first_purchase = { kind = "step", rank = 1, fromSave = true }, first_match = { kind = "step", rank = 1, fromSave = true },
	room_open = { kind = "step", rank = 1 }, first_battle = { kind = "step", rank = 1 },
	returned = { kind = "none", rank = 9 }, -- Roblox's retention charts have it
	essence_in = { kind = "in", rank = 1, fromSave = true, value = "amount", text = { "source", "item" }, optional = opt("item", "balance") },
	essence_out = { kind = "out", rank = 1, fromSave = true, value = "amount", text = { "source", "item" }, optional = opt("item", "balance") },
	match = { kind = "count", rank = 2, value = "seconds", text = { "mode", "result", "player" } },
	pick = { kind = "count", rank = 3, value = "won", text = { "id", "mode", "skill" } }, -- average = win rate, count = pick rate
	chapter_start = { kind = "count", rank = 2, text = { "chapter" } },
	chapter_clear = { kind = "count", rank = 2, value = "seconds", text = { "chapter", "tries" }, optional = opt("tries") },
	chapter_fail = { kind = "count", rank = 2, value = "seconds", text = { "chapter", "tries" }, optional = opt("tries", "seconds") },
	guardian_start = { kind = "count", rank = 2, text = { "guardian", "level", "players" } },
	guardian_clear = { kind = "count", rank = 2, value = "seconds", text = { "guardian", "level", "players" } },
	guardian_fail = { kind = "count", rank = 2, value = "seconds", text = { "guardian", "level", "players" }, optional = opt("seconds") },
	shop_view = { kind = "shop", rank = 3, text = { "item" } }, shop_buy = { kind = "shop", rank = 1, text = { "item", "robux" }, optional = opt("robux") },
	performance = { kind = "count", rank = 4, value = "slow", text = { "device", "usual", "ping" } },
	input_dropped = { kind = "count", rank = 4, value = "times", text = { "remote", "why" } },
	queue_wait = { kind = "count", rank = 2, value = "seconds", text = { "mode", "with" }, optional = opt("with") },
} :: { [string]: Spec }

-- The first-visit milestones. Each is a funnel of its own from "Joined": in one long funnel Roblox
-- counts every earlier step as done, so a player who fights before buying would count as a buyer.
Measure.Milestones = { element_chosen = "Chose an element", prologue_done = "Finished the prologue", first_purchase = "Bought at the Altar", first_match = "Played a public match",
	room_open = "Saw the Choice Room", first_battle = "Started a battle" } :: { [string]: string }

-- One event, ready to send, and what was wrong with its fields. A name or number that would make
-- too many different values is never passed on: text is cut at 40 letters.
function Measure.row(name: string, fields: Fields?): (Row, string?)
	local spec, f = Measure.Events[name], fields or {} :: Fields
	local known, wrong = { [spec.value or ""] = true, balance = spec.kind == "in" or spec.kind == "out" }, nil :: string?
	local optional = spec.optional or {}
	local value = 1
	if spec.value then
		local v = f[spec.value]
		if type(v) == "boolean" then v = if v then 1 else 0 end
		if type(v) == "number" and v == v and math.abs(v) < 1e9 then value = v
		else value = 0; if not optional[spec.value] or v ~= nil then wrong = spec.value end end
	end
	local text = {}
	for i, key in spec.text or {} do
		known[key] = true
		local v = f[key]
		if v == nil and not optional[key] then wrong = key end
		text[i] = string.sub(if v == nil then "-" else tostring(v), 1, 40)
	end
	for key in f do if not known[key] then wrong = tostring(key) end end
	return { name = name, kind = spec.kind, rank = spec.rank, value = value, text = text }, wrong
end

-- Bands keep the number of different values small.
function Measure.skill(n: number?): string
	if not n then return "new" end
	local low = math.floor(math.clamp(n, 0, 3999) / 200) * 200
	return low .. "-" .. (low + 199)
end
function Measure.fps(ms: number): string
	local fps = 1000 / math.max(ms, 1)
	return if fps >= 55 then "55+ fps" elseif fps >= 45 then "45-55 fps" elseif fps >= 30 then "30-45 fps" elseif fps >= 20 then "20-30 fps" else "under 20 fps"
end
function Measure.ping(seconds: number): string
	return if seconds < 0.08 then "under 80 ms" elseif seconds < 0.15 then "80-150 ms" elseif seconds < 0.25 then "150-250 ms" else "over 250 ms"
end

-- What a save holds that matters here, and what changed between two looks at it. Reading Essence
-- from the save itself means no stream can forget to report it, or report it twice.
export type Mark = { [string]: any }
local function count(t: { [any]: any }): number local n = 0; for _ in t do n += 1 end; return n end
local function total(t: { [any]: any }): number local n = 0; for _, v in t do n += (if type(v) == "number" then v else 0) end; return n end
function Measure.mark(d: any): Mark
	local public, paid = false, 0
	for mode in d.played do if mode ~= "pc" then public = true end end
	for _, q in d.quests.list do if q.paid then paid += 1 end end
	return {
		essence = d.essence, fights = d.fights, day = d.quests.day, paid = paid, done = total(d.story.done), receipts = d.receipts[#d.receipts],
		guardians = table.clone(d.guardians), clears = count(d.guardians), bought = table.clone(d.bought), spent = table.clone(d.spent),
		element_chosen = true, prologue_done = d.story.done.Prologue ~= nil, first_purchase = next(d.bought) ~= nil, first_match = public,
	}
end
-- quest: what one quest pays now. Returns events as { name, fields }.
function Measure.changes(old: Mark?, new: Mark, quest: number): { { any } }
	local out: { { any } } = {}
	for name in Measure.Milestones do if new[name] and not (old and old[name]) then table.insert(out, { name }) end end
	if not old then return out end
	local balance, left = new.essence, new.essence - old.essence
	local bought
	for item, at in new.bought do if old.bought[item] ~= at then bought = item end end
	if left < 0 then
		table.insert(out, { "essence_out", { amount = -left, balance = balance, source = "Shop", item = bought or "other" } })
	elseif left > 0 then
		local quests = if new.day == old.day then math.min(left, math.max(0, new.paid - old.paid) * quest) else 0
		if quests > 0 then table.insert(out, { "essence_in", { amount = quests, balance = balance, source = "Quests" } }); left -= quests end
		if left > 0 then
			local back
			for item in old.spent do if new.spent[item] == nil then back = item end end
			local source = if new.receipts ~= old.receipts then "IAP" elseif back then "Refund" elseif new.fights > old.fights then "Match" elseif new.done > old.done then "Story" elseif new.clears > old.clears then "Guardians" else "Other"
			table.insert(out, { "essence_in", { amount = left, balance = balance, source = source, item = back } })
		end
	end
	return out
end
return Measure
