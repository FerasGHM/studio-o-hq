--!strict
-- The player's own save as this client knows it, and the way to ask the server for anything.
--   Save.data()            the latest save (api/Types.Profile without its private parts), nil before the first element
--   Save.call(name, ...)   one request from api/Remotes.Actions; false when refused or offline
--   Bus "profile"          fires after every change
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Net = require(Shared.api.Net)
local Save = {}
local view: any = nil

local function take(v: any)
	view = v
	Bus.fire("profile", v.data)
end
function Save.data(): any return view and view.data end
function Save.view(): any return view end
-- True when Roblox could not load the save: playable, but nothing is kept.
function Save.lost(): boolean return view ~= nil and view.unsaved == true end
function Save.call(name: string, ...: any): any
	local args = table.pack(...)
	local good, res = pcall(function() return Net.Action:InvokeServer(name, table.unpack(args, 1, args.n)) end)
	if not good then return false end
	if type(res) == "table" and res.unsaved ~= nil then take(res) end
	return res
end
-- Waits for the server to have the save. Call once when the client starts.
function Save.load()
	Net.Profile.OnClientEvent:Connect(take)
	while type(Save.call("hello")) ~= "table" do task.wait(1) end
end
return Save
