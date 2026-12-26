--!strict
-- Every remote in one place. The server creates them; clients wait for them.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local KINDS = { Press = "RemoteEvent", Steer = "UnreliableRemoteEvent", Events = "RemoteEvent", Snapshot = "UnreliableRemoteEvent", Ground = "RemoteEvent", Match = "RemoteEvent", Action = "RemoteFunction" }
local Net: { [string]: any } = {}
if RunService:IsServer() then
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for name, class in KINDS do
		local r = Instance.new(class :: any)
		r.Name = name
		r.Parent = folder
		Net[name] = r
	end
	folder.Parent = ReplicatedStorage
else
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for name in KINDS do Net[name] = folder:WaitForChild(name) end
end
return Net
