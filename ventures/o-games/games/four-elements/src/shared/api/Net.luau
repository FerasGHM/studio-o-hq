--!strict
-- Makes the remotes listed in Remotes.luau. The server creates them; clients wait for them.
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Remotes = require("./Remotes")
local Net: { [string]: any } = {}
if RunService:IsServer() then
	local folder = Instance.new("Folder")
	folder.Name = "Remotes"
	for name, spec in Remotes.Events do
		local r = Instance.new(spec.class :: any)
		r.Name = name
		r.Parent = folder
		Net[name] = r
	end
	folder.Parent = ReplicatedStorage
else
	local folder = ReplicatedStorage:WaitForChild("Remotes")
	for name in Remotes.Events do Net[name] = folder:WaitForChild(name) end
end
return Net
