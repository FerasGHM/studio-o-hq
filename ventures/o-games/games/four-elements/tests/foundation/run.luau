--!strict
-- Checks the structure every stream relies on: syntax, that every require in every built place
-- leads somewhere, that shared code stays free of Roblox, and that the contracts agree with the code.
-- Builds are read from build/ when they exist (tests/all.sh makes them first).
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local C = require("../lib/check")
local Events = require("../../src/shared/api/Events")
local Remotes = require("../../src/shared/api/Remotes")
local Text = require("../../src/shared/api/Text")
local Skills = require("../../src/shared/content/Skills")
local Rules = require("../../src/shared/content/FightRules")
local Moves = require("../../src/shared/rules/Moves")
local Modes = require("../../src/shared/content/Modes")
local Arenas = require("../../src/shared/content/Arenas")
local Shop = require("../../src/shared/content/Shop")
local Looks = require("../../src/shared/content/Looks")
local Scaling = require("../../src/shared/content/Guardians/Scaling")

local files: { string } = {}
local function walk(dir: string)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if fs.isDir(path) then walk(path) elseif string.match(name, "%.luau$") then table.insert(files, path) end
	end
end
walk("src"); walk("tests")

-- Syntax
local bad = {}
for _, f in files do
	local ok, err = pcall(luau.compile, fs.readFile(f))
	if not ok then table.insert(bad, f .. ": " .. tostring(err)) end
end
C.that("every file compiles", #bad == 0, if #bad > 0 then table.concat(bad, "\n") else #files .. " files")

-- Shared code runs without Roblox, so it can be tested here. Net and body are the exceptions.
local dirty = {}
for _, f in files do
	if string.match(f, "^src/shared/") and not string.match(f, "/api/Net") and not string.match(f, "/shared/body/") then
		local s = fs.readFile(f)
		for _, word in { "game:", "workspace", "Instance%.new", "task%.", "Vector3" } do if string.find(s, word) then table.insert(dirty, f .. " " .. word) end end
		local good, err = pcall(function() return (require :: any)("../../" .. string.gsub(f, "%.luau$", "")) end)
		if not good then table.insert(dirty, f .. ": " .. tostring(err)) end
	end
end
C.that("shared code uses no Roblox and loads", #dirty == 0, if #dirty > 0 then table.concat(dirty, "\n") else nil)

-- The match and story places are found by their names, page by page, even when they are added later.
do
	local Places = require("../../src/shared/content/Places")
	local set = Places.of(7)
	set.lobby = 1
	local pages: any, waits = nil, 0
	local where: any = luau.load(luau.compile(fs.readFile("src/server/common/Where.luau")), { environment = {
		game = { GameId = 7, GetService = function(_, name)
			if name == "AssetService" then return { GetGamePlacesAsync = function()
				local n = 1
				return setmetatable({
					GetCurrentPage = function() return pages[n] end,
					AdvanceToNextPageAsync = function() n += 1 end,
				}, { __index = function(_, k) return if k == "IsFinished" then n == #pages else nil end })
			end } end
			return { Shared = { content = { Places = "Places" } } }
		end },
		require = function() return Places end, print = function() end,
		task = { spawn = function(fn) fn() end, wait = function()
			waits += 1
			pages = { { { Name = "Story match test", PlaceId = 1 }, { Name = "Four MATCH", PlaceId = 2 } }, { { Name = "Story", PlaceId = 3 } } }
		end },
	}, injectGlobals = true } :: any)()
	pages = { { { Name = "Story match test", PlaceId = 1 } } }
	where.start()
	C.that("places are found by name, also when added later", waits == 1 and set.match == 2 and set.story == 3 and Places.of(7) == set, `match {set.match} story {set.story}`)
	C.that("the test experience knows its lobby", Places.of(10794475950).lobby == 75213009679455)
end

-- Without a lighting technology in the file, Studio takes it for one from before 2024, converts it on
-- every opening and says so in a window. Voxel with the Retro tone is what that conversion gives.
do
	local missing = {}
	for _, f in { "lobby/default", "match/default", "match/test", "story/default" } do
		local s = fs.readFile("places/" .. f .. ".project.json")
		if not (string.find(s, '"Technology": "%w+"') and string.find(s, '"TonemapperPreset": "%w+"')) then table.insert(missing, f) end
	end
	C.that("every place names its lighting", #missing == 0, table.concat(missing, " "))
end

-- Every require in every place leads to a module that exists there.
for _, place in { "lobby", "match", "story", "Test" } do
	local path = "build/" .. place .. ".rbxl"
	if not fs.isFile(path) then print("skip  " .. path .. " is not built"); continue end
	local game = roblox.deserializePlace(fs.readFile(path))
	local lost, n = {}, 0
	local function find(at: any, name: string): any return if name == "Parent" then at.Parent else at:FindFirstChild(name) end
	for _, s in game:GetDescendants() do
		if not (s:IsA("ModuleScript") or s:IsA("Script")) or s.Name == "ProfileStore" then continue end
		local names: { [string]: any } = { script = s, ReplicatedStorage = game:GetService("ReplicatedStorage") }
		local function resolve(expr: string): any
			expr = string.gsub(expr, 'game:GetService%("(%w+)"%)', "%1")
			local at: any = nil
			for i, part in string.split(expr, ".") do
				if i == 1 then
					at = names[part]
					if not at then
						local ok, service = pcall(function() return game:GetService(part) end)
						at = if ok then service else nil
					end
				elseif at then at = find(at, part) end
				if not at then return nil end
			end
			return at
		end
		for line in string.gmatch(s.Source, "[^\n]+") do
			local name, value = string.match(line, "^%s*local (%w+) = ([%w%._:%(%)\"]+)$")
			if name and value and not string.find(value, "require") then names[name] = resolve(value) end
			if string.match(line, "^%s*%-%-") then continue end
			for want in string.gmatch(line, "require(%b())") do
			want = string.sub(want, 2, -2)
			-- A module picked while the game runs (a map, a boss) is a plain variable; the tests of its stream load it.
			if string.match(want, "^%l%w*$") and not names[want] then continue end
			n += 1
			local got: any
			local text = string.match(want, '^"(.-)"$')
			if text then
				got = s.Parent
				for _, part in string.split(text, "/") do
					if part == "." then continue elseif part == ".." then got = got and got.Parent else got = got and got:FindFirstChild(part) end
				end
			else
				got = resolve(want)
			end
			if not got or not got:IsA("ModuleScript") then table.insert(lost, s:GetFullName() .. " -> " .. want) end
			end
		end
	end
	C.that(place .. ": every require leads to a module", #lost == 0 and n > 50, if #lost > 0 then table.concat(lost, "\n") else n .. " requires")
end

-- Fight events: what the rules send, what is listed, what is shown
do
	local function used(file: string, pattern: string): { [string]: boolean }
		local out = {}
		for w in string.gmatch(fs.readFile(file), pattern) do out[w] = true end
		return out
	end
	local unlisted, unshown = {}, {}
	local shown = used("src/client/fx/Show.luau", "\n\t(%w+) = function%(e%)")
	for w in used("src/shared/rules/Fight.luau", 'emit%(self, { type = "(%w+)"') do
		if not (Events.FIGHT :: any)[w] then table.insert(unlisted, w) end
		if not shown[w] and w ~= "impulse" and w ~= "wallbreak" and w ~= "wallhit" and w ~= "safe" then table.insert(unshown, w) end
	end
	C.that("every fight event is listed in api/Events", #unlisted == 0, table.concat(unlisted, " "))
	C.that("every fight event is shown", #unshown == 0, table.concat(unshown, " "))
	for w in shown do if not (Events.FIGHT :: any)[w] then table.insert(unlisted, w) end end
	C.that("Show has no handler for an unknown event", #unlisted == 0, table.concat(unlisted, " "))
end

-- Remotes: the checks accept good messages and refuse bad ones
do
	local good = Remotes.valid("Press", 2, "strike", true) and Remotes.valid("Press", 2, "skill", 3) and Remotes.valid("Press", 2, "swap", "Air") and Remotes.valid("Press", 2, "guard", false) and Remotes.valid("Steer", 4, 0, 1, -1, 0.5)
	C.that("ordinary input passes", good)
	local nan = 0 / 0
	C.that("bad input is refused", not (Remotes.valid("Press", 2, "strike", {}) or Remotes.valid("Press", 1, nil) or Remotes.valid("Press", 2, "skill", 1.5) or Remotes.valid("Press", 3, "strike", true, 1) or Remotes.valid("Steer", 4, nan, 0, 0, 0) or Remotes.valid("Steer", 4, 1e9, 0, 0, 0) or Remotes.valid("Events", 0) or Remotes.valid("Nope", 0)))
	local set = { skills = { "EmberRush" }, ult = "Inferno", lead = "Fire" }
	C.that("ordinary requests pass", Remotes.validAction("setSave", 2, 1, set) and Remotes.validAction("buy", 1, "slot:2") and Remotes.validAction("choose", 3, "Fire", { "EmberRush", "Backdraft" }, "Sunfall") and Remotes.validAction("hello", 0) and Remotes.validAction("choose", 1, "Air"))
	C.that("bad requests are refused", not (Remotes.validAction("setSave", 2, 3, set) or Remotes.validAction("setSave", 2, 1, { skills = { "a", "b", "c", "d" }, lead = "Fire" }) or Remotes.validAction("setSave", 2, 1, { skills = { x = "a" }, lead = "Fire" }) or Remotes.validAction("setSave", 2, 1, { skills = { "a" }, lead = "Fire", extra = 1 }) or Remotes.validAction("buy", 1, string.rep("x", 500)) or Remotes.validAction("__index", 0) or Remotes.validAction({} :: any, 0)))
	local late, unregistered = {}, {}
	local seen = {}
	for _, f in files do
		if string.match(f, "^src/server/") then for w in string.gmatch(fs.readFile(f), 'Actions%.on%("(%w+)"') do seen[w] = true; if not Remotes.Actions[w] then table.insert(unregistered, w) end end end
		if string.match(f, "^src/client/") then for w in string.gmatch(fs.readFile(f), 'Save%.call%("(%w+)"') do if not Remotes.Actions[w] then table.insert(late, f .. " " .. w) end end end
	end
	C.that("every request used is listed in api/Remotes", #late == 0 and #unregistered == 0, table.concat(late, " ") .. table.concat(unregistered, " "))
end

-- Content agrees with the plan and with the rules
do
	local wrong = {}
	local count: { [string]: number } = {}
	for _, s in Skills.List do
		count[s.element .. s.tier] = (count[s.element .. s.tier] or 0) + 1
		if (Moves.ById[s.id] ~= nil) == ((s :: any).new == true) then table.insert(wrong, s.id .. " new flag") end
		local m = (Moves.ById[s.id] or {}) :: any
		local damage, startup = s.set.damage or m.damage, s.set.startup or m.startup
		local stance = (s :: any).new or m.defend -- answers a hit instead of attacking, so nothing needs to be read in time
		if damage and damage >= Rules.MISS_RECOVERY_FROM and not stance and startup < Rules.TELEGRAPH then table.insert(wrong, s.id .. " shown too late") end
	end
	for _, e in Moves.ELEMENTS do
		if count[e .. "basic"] ~= 3 or count[e .. "advanced"] ~= 2 then table.insert(wrong, e .. " skill count") end
		if #Skills.of("ult", e, "basic") ~= 2 or #Skills.of("ult", e, "guardian") ~= 1 then table.insert(wrong, e .. " ultimates") end
	end
	for _, u in Skills.Ultimates do if not Moves.ById[u.id] or Moves.ById[u.id].element ~= u.element or Moves.ById[u.id].startup < Rules.TELEGRAPH_ULT then table.insert(wrong, u.id) end end
	for _, id in Skills.Cut do if Skills.ById[id] then table.insert(wrong, id .. " was cut") end end
	C.that("20 skills and 12 ultimates, all shown in time", #Skills.List == 20 and #Skills.Ultimates == 12 and #wrong == 0, table.concat(wrong, ", "))
	local lost = {}
	for mode in Modes.ById do
		local any = false
		for _, a in Arenas do if table.find(a.modes, mode) then any = true end end
		if not any then table.insert(lost, mode) end
	end
	for _, o in Shop do for _, g in o.gives do local look = string.match(g, "^look:(.+)$"); if look and not Looks.ById[look] then table.insert(lost, g) end end end
	C.that("modes have arenas and offers name real looks", #lost == 0, table.concat(lost, " "))
	local n = 0
	for _ in Looks.ById do n += 1 end
	C.that("no two looks share an id", n == #Looks.List, n)
	C.that("Guardian numbers for 1 to 4 players", #Scaling.Challenger.player == 4 and #Scaling.Legend.player == 4 and Scaling.Legend.revives[1] == 0)
	C.that("text falls back to its key", Text.get("lobby.nothing") == "lobby.nothing")
end
C.done()
