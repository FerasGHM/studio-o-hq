--!strict
-- How much to draw. Starts from the device and steps down if frames run long.
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Quality = { level = (if UserInputService.TouchEnabled then 2 else 3) :: number, calm = false } -- calm: reduced camera motion
local SHARE = { 0.35, 0.65, 1 }
-- Levels move in halves: 3, 2.5, 2 look alike, below that is for weak phones.
local function share(): number
	local low = math.floor(Quality.level)
	return SHARE[low] + ((SHARE[low + 1] or 1) - SHARE[low]) * (Quality.level - low)
end
function Quality.n(count: number): number return math.max(1, math.ceil(count * share())) end
function Quality.at(level: number): boolean return Quality.level >= level end

-- `slow` counts time spent below about 52 frames a second, `poor` below 45.
local slow, poor, watched = 0, 0, 0
RunService.RenderStepped:Connect(function(dt)
	if dt > 0.5 then return end -- app was in the background
	watched += dt
	if dt > 1 / 52 then slow += dt end
	if dt > 1 / 45 then poor += dt end
	if watched >= 2 then
		if (slow / watched > 0.35 and Quality.level > 2) or (poor / watched > 0.35 and Quality.level > 1) then Quality.level -= 0.5 end
		slow, poor, watched = 0, 0, 0
	end
end)
return Quality
