--!strict
-- Events between modules on the same machine. Names are listed in Events.BUS.
local Events = require("./Events")
local Bus = {}
local listeners: { [string]: { (...any) -> () } } = {}

local function known(name: string) assert((Events.BUS :: any)[name], "unknown bus event " .. tostring(name)) end
-- Returns a function that stops listening.
function Bus.on(name: string, fn: (...any) -> ()): () -> ()
	known(name)
	local list = listeners[name] or {}
	listeners[name] = list
	table.insert(list, fn)
	return function()
		local i = table.find(list, fn)
		if i then table.remove(list, i) end
	end
end
-- One failing listener never stops the others.
function Bus.fire(name: string, ...: any)
	known(name)
	for _, fn in table.clone(listeners[name] or {}) do
		local good, err = pcall(fn, ...)
		if not good then warn("bus", name, err) end
	end
end
return Bus
