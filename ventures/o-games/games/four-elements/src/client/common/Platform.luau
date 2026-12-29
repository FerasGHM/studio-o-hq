--!strict
-- The live numbers on the player's side, and the frame report. Every place's client starts it first.
-- Owner: platform (stream 3).
local GuiService = game:GetService("GuiService")
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Flags = require(ReplicatedStorage.Shared.content.Flags)
local Platform = {}
local EVERY = 60

-- The server has checked these; the client only follows, so both use the same numbers.
local function follow()
	local text = ReplicatedStorage:GetAttribute("Live")
	if type(text) ~= "string" then return end
	local good, live = pcall(HttpService.JSONDecode, HttpService, text)
	if good then Flags.apply(live.modes, live.numbers) end
end
local function device(): string
	if UserInputService.VREnabled then return "vr" end
	if GuiService:IsTenFootInterface() then return "console" end
	if not UserInputService.TouchEnabled or UserInputService.MouseEnabled then return "desktop" end
	local cam = workspace.CurrentCamera
	local size = if cam then cam.ViewportSize else Vector2.zero
	return if math.min(size.X, size.Y) >= 600 then "tablet" else "phone"
end
function Platform.start()
	ReplicatedStorage:GetAttributeChangedSignal("Live"):Connect(follow)
	follow()
	local frames: { number }, watched = {}, 0
	RunService.RenderStepped:Connect(function(dt)
		if dt > 0.5 then return end -- the app was in the background
		watched += dt
		table.insert(frames, dt * 1000)
		if watched < EVERY then return end
		local list = frames
		frames, watched = {}, 0
		table.sort(list)
		local usual, slow = list[math.ceil(#list / 2)], list[math.ceil(#list * 0.95)]
		task.spawn(function() require(script.Parent.Save).call("performance", device(), usual, slow) end)
	end)
end
return Platform
