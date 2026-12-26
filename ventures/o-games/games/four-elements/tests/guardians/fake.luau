--!strict
-- Runs a server module of this stream without Roblox. A path such as Server.common.Data becomes the text
-- "Server.common.Data", and require looks it up in `modules`; anything under Shared is the real file.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local function path(name: string): any
	return setmetatable({}, { __index = function(_, key) return path(name .. "." .. key) end, __tostring = function() return name end })
end
return function(file: string, services: { [string]: any }, modules: { [string]: any }, globals: { [string]: any }?): any
	local source = fs.readFile("src/server/story/guardians/" .. file .. ".luau")
	local env: { [string]: any } = {
		script = path("script"), os = { time = os.time, clock = os.clock },
		game = { JobId = "job", GetService = function(_: any, name: string) return if name == "ReplicatedStorage" then path("ReplicatedStorage") else services[name] end },
		require = function(at: any): any
			local name = tostring(at)
			local shared = string.match(name, "^ReplicatedStorage%.Shared%.(.+)$")
			local short = string.match(name, "([%w]+)$") :: string
			if modules[short] then return modules[short] end
			assert(shared, "no stand-in for " .. name)
			return (require :: any)("../../src/shared/" .. string.gsub(shared, "%.", "/"))
		end,
		task = { wait = function() end, delay = function() end, spawn = function(fn: any, ...) fn(...) end },
	}
	for k, v in globals or {} do env[k] = v end
	return luau.load(source, { debugName = file, environment = env, injectGlobals = true })()
end
