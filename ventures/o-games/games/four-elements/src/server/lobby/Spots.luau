--!strict
-- Who stands on which battle spot. Looks at where every player is a few times a second, tells the queue,
-- and tells everyone in the lobby what each spot looks like now.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Layout = require(Shared.lobby.Layout)
local Data = require(script.Parent.Parent.common.Data)
local Queue = require(script.Parent.queue.Queue)
local Spots = {}
local EVERY = 0.2
local GRACE = 0.5 -- a jump or a step over the edge does not cost the place
export type On = { key: string, held: boolean, off: number? }
local on: { [Player]: On } = {}

-- What to do for one player. Pure enough to test: `at` is nil when they have no body.
function Spots.look(p: any, at: Vector3?, now: number, queue: any)
	local pad, side = nil :: Layout.Pad?, 1
	if at and at.Y > -5 and at.Y < 14 then pad, side = Layout.padAt(at.X, at.Z) end
	if pad and pad.id == "pc" then pad = nil end -- one tap on the screen starts that one
	local was, key = on[p], if pad then pad.id .. side else nil
	if was and was.key == key then
		was.off = nil
		-- The side was full; a place may have come free.
		if not was.held and pad then was.held = queue.stand(p, pad.id, side) ~= false end
		return
	end
	if was then
		if not key then
			was.off = was.off or now
			if now - (was.off :: number) < GRACE then return end
		end
		on[p] = nil
		queue.step(p)
	end
	if pad and key then on[p] = { key = key, held = queue.stand(p, pad.id, side) ~= false } end
end
function Spots.forget(p: any) on[p] = nil end

function Spots.start()
	Queue.onPad(function(state) Net.Lobby:FireAllClients("pad", state) end)
	Players.PlayerRemoving:Connect(Spots.forget)
	task.spawn(function()
		while true do
			task.wait(EVERY)
			local now = os.clock()
			for _, p in Players:GetPlayers() do
				local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
				if Data.get(p) then Spots.look(p, root and root.Position, now, Queue) end
			end
		end
	end)
end
-- Someone new gets the state of every spot.
function Spots.tell(p: Player)
	for _, state in Queue.pads() do Net.Lobby:FireClient(p, "pad", state) end
end
return Spots
