--!strict
-- What every chapter test asks: is the chapter well formed, can it be finished, and how long does it take?
local Host = require("./host")
local Foes = require("../../src/shared/story/Foes")
local Pattern = require("../../src/shared/story/Pattern")
local Course = require("../../src/shared/story/Course")
local Text = require("../../src/shared/api/Text")
local Read = {}
Read.PLAYERS = { { name = "beginner", level = 3 }, { name = "average", level = 4.5 }, { name = "good", level = 6 } }

function Read.problems(list: { any }): { string }
	local bad = {}
	for _, c in list do
		local function no(text: string) table.insert(bad, c.id .. ": " .. text) end
		local function word(key: any) if type(key) == "string" and Text.get(key) == key then no("no text for " .. key) end end
		word(c.name)
		local ids = {}
		for _, d in c.devices or {} do
			if ids[d.id] then no("two devices called " .. d.id) end
			ids[d.id] = true
		end
		local solids = {}
		for _, s in c.solids or {} do if s.id then solids[s.id] = true end end
		for _, d in c.devices or {} do for _, k in { "opens", "closes" } do if d[k] and not solids[d[k]] then no(d.id .. " works a missing solid " .. d[k]) end end end
		if not c.ground and not c.bottom then no("has no arena floor and no bottom") end
		if c.bottom and c.bottom < 5 then no("bottom must be 5 or more: heights below 0 are not seen") end
		for n, st in c.steps do
			word(st.objective); word(st.hint)
			for _, l in st.say or {} do word(if type(l) == "string" then l else l.key) end
			for _, l in st.after or {} do word(if type(l) == "string" then l else l.key) end
			local groups = {}
			for _, w in st.waves or {} do for _, s in w do table.insert(groups, s) end end
			for _, s in if st.stream then st.stream.of else {} do table.insert(groups, s) end
			for _, s in groups do
				if not Foes.KINDS[s.kind] then no("step " .. n .. " has an unknown enemy " .. s.kind) end
				if s.quarry and not ids[s.quarry] then no("step " .. n .. ": no device " .. s.quarry) end
			end
			for _, id in st.all or st.order or {} do if not ids[id] then no("step " .. n .. ": no device " .. id) end end
			if (st.chase or st.ride) and not st.route then no("step " .. n .. " needs a route") end
			if st.route and st.spots and c.solids then
				for i, s in st.spots do
					local y = Course.new(c.solids, if c.ground then function() return 0 end else nil):floor(s.x, s.z, 0, s.y)
					if not y or math.abs(y - s.y) > 1.5 then no("step " .. n .. " safe spot " .. i .. " is not on the ground") end
				end
			end
			if st.boss then for _, p in Pattern.check(st.boss) do no(p) end; for _, p in st.boss.phases do word(p.hint) end end
			if (st.boss or st.rival) and not (st.boss or st.hint or st.lesson) then no("step " .. n .. " has no hint") end
			if (st.solved or st.all or st.order) and not st.solve then no("step " .. n .. " has no solve for the test player") end
		end
	end
	return bad
end

-- Plays a chapter `runs` times. opts: level, rank, kit, runs, limit (seconds of play, default 2400), players.
-- `time` counts everything a player lives through, failed attempts included.
function Read.play(c: any, opts: any): any
	local r = { won = 0, runs = opts.runs or 6, time = 0, losses = 0, longest = 0, at = {} :: { [string]: number }, text = "" }
	for seed = 1, r.runs do
		local h = Host.chapter(c, { seed = seed, level = opts.level, rank = opts.rank, kit = opts.kit, players = opts.players, memory = {}, watch = function(kind, info, host)
			if kind == "failed" then local s = host.stage; local at = "step " .. s.n .. (if s.phase > 1 then "." .. s.phase else ""); r.at[at] = (r.at[at] or 0) + 1 end
		end })
		h:run(opts.limit or 2400, function() return h.stage.over ~= nil end)
		if h.stage.over == "won" then r.won += 1 end
		r.time += h.t / r.runs
		r.losses += h.stage.losses / r.runs
		r.longest = math.max(r.longest, h.t)
	end
	local where = {}
	for at, n in r.at do table.insert(where, at .. " x" .. string.format("%.1f", n / r.runs)) end
	table.sort(where)
	r.text = string.format("%d of %d, %.1f min, %.1f lost attempts%s", r.won, r.runs, r.time / 60, r.losses, if #where > 0 then " (" .. table.concat(where, ", ") .. ")" else "")
	return r
end
return Read
