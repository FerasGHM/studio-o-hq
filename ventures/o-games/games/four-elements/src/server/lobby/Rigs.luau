--!strict
-- One plain R15 body in ReplicatedStorage. Clients copy it for practice dummies, the fighters who show the
-- elements and the mentors, so nobody downloads or simulates anybody else's.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Rigs = {}
function Rigs.start()
	local folder = Instance.new("Folder")
	folder.Name = "Rigs"
	folder.Parent = ReplicatedStorage
	task.spawn(function()
		for try = 1, 5 do
			local good, body = pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R15) end)
			if good and body then
				body.Name = "Body"
				-- Its own scripts would fight with the poses the clients give it.
				for _, s in body:GetDescendants() do if s:IsA("LuaSourceContainer") then s:Destroy() end end
				body.Parent = folder
				return
			end
			warn("body for the lobby not made", body)
			task.wait(try * 2)
		end
	end)
end
return Rigs
