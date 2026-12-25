--!strict
-- How much to draw. Starts from the device and steps down if frames run long.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Quality = { level = if UserInputService.TouchEnabled then 2 else 3, calm = false } -- calm: reduced camera motion
local SHARE = { 0.35, 0.65, 1 }
function Quality.n(count: number): number return math.max(1, math.ceil(count * SHARE[Quality.level])) end
function Quality.at(level: number): boolean return Quality.level >= level end

local long, watched = 0, 0
RunService.RenderStepped:Connect(function(dt)
	if dt > 0.5 then return end -- app was in the background
	watched += dt
	if dt > 1 / 45 then long += dt end
	if watched >= 3 then
		if long / watched > 0.35 and Quality.level > 1 then Quality.level -= 1 end
		long, watched = 0, 0
	end
end)
return Quality
