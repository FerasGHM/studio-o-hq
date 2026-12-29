--!strict
-- Everything in an arena that moves by itself or answers the fight. It is only scenery: no fighter is
-- touched by it. Whatever the camera cannot see stands still, and all that moves is moved in one go.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Scene = require(script.Parent.Parent.Parent.fx.Scene)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
export type Put = (Part, CFrame) -> ()
type Mover = { at: Vector3, reach: number, step: (number, Put) -> (), n: number }
local Life = {
	cheer = 0, -- 0 to 1: how excited the crowd is; a blow lifts it, then it sinks
	shake = 0, -- 0 to 1: how hard the last blow shook what hangs loose
	all = false, -- true: move everything, also behind the camera (for tools)
}
local movers: { Mover } = {}
local ears: { [string]: { (any) -> () } } = {}
local round: any = { round = 1 }
local home: Instance? = nil -- the arena it belongs to
local placed = false -- everything has been put in its place once
local function stands(): boolean return home ~= nil and home:IsDescendantOf(workspace) end
local parts: { BasePart }, places: { CFrame } = {}, {}
local function put(p: Part, cf: CFrame)
	table.insert(parts, p)
	table.insert(places, cf)
end

-- step(t, put) runs while something within `reach` studs of `at` can be in the picture.
function Life.move(at: Vector3, reach: number, step: (number, Put) -> ()) table.insert(movers, { at = at, reach = reach, step = step, n = #movers }) end
-- kind: "round" { round } | "ko" | "ult" | "heavy" | "end"
function Life.on(kind: string, fn: (any) -> ())
	ears[kind] = ears[kind] or {}
	table.insert(ears[kind], fn)
	if kind == "round" then fn(round) end
end
function Life.tell(kind: string, info: any)
	if kind == "round" then round = info end
	if not stands() then return end
	local lift = if kind == "ko" or kind == "end" then 1 elseif kind == "ult" then 0.8 elseif kind == "heavy" then 0.45 else 0
	Life.cheer, Life.shake = math.max(Life.cheer, lift), math.max(Life.shake, lift)
	for _, fn in ears[kind] or {} do fn(info) end
end
-- The hours of the match, one for each round; the last one stays. The light passes over in two seconds.
function Life.hours(list: { Scene.Light })
	local now: { [string]: any } = list[1] :: any
	local turn, folder = 0, workspace:FindFirstChild("ReactiveGround")
	Life.on("round", function(info)
		local to: { [string]: any } = list[math.clamp(info.round or 1, 1, #list)] :: any
		turn += 1
		if to == now then return end
		local from, mine = now, turn
		now = to
		task.spawn(function()
			for k = 1, 60 do
				task.wait(1 / 30)
				if turn ~= mine or folder ~= workspace:FindFirstChild("ReactiveGround") then return end
				local mix, u = {}, k / 60
				for name, v in to do
					local a = from[name]
					mix[name] = if type(v) == "number" then a + (v - a) * u else a:Lerp(v, u)
				end
				Scene.hour(mix :: any)
			end
		end)
	end)
end

local last, frame = 0, 0
local function step(t: number)
	if not stands() then return end
	local dt = math.clamp(t - last, 0, 0.1)
	last = t
	frame += 1
	Life.cheer = math.max(0, Life.cheer - dt * 0.22)
	Life.shake = math.max(0, Life.shake - dt * 0.7)
	-- Weak devices move each thing every second or third frame.
	local every = if Quality.at(2.5) then 1 elseif Quality.at(1.5) then 2 else 3
	-- The first time everything goes to its place, also what nobody sees yet: it was built in the middle of the ring.
	local all = Life.all
	Life.all = all or not placed
	local eye = workspace.CurrentCamera.CFrame
	local from, look = eye.Position, eye.LookVector
	for _, m in movers do
		if placed and (frame + m.n) % every ~= 0 then continue end
		if not Life.all then
			local to = m.at - from
			local ahead = to:Dot(look)
			if ahead < -m.reach or (to - look * ahead).Magnitude > math.max(ahead, 0) * 1.45 + m.reach then continue end
		end
		m.step(t, put)
	end
	placed, Life.all = true, all
	if parts[1] then
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(places)
	end
end
-- An arena calls this before it builds anything that moves.
function Life.begin()
	table.clear(movers)
	table.clear(ears)
	Life.cheer, Life.shake = 0, 0
	placed = false
	home = workspace:FindFirstChild("ReactiveGround")
	Scene.move(step)
end
-- Listens to the fight. Once, when the place opens.
function Life.start()
	local Net = require(ReplicatedStorage.Shared.api.Net)
	Net.Match.OnClientEvent:Connect(function(kind, info)
		if kind == "start" then Life.tell("round", { round = info.round }) elseif kind == "end" then Life.tell("end", info) end
	end)
	Net.Events.OnClientEvent:Connect(function(batch)
		for _, e in batch do
			if e.type == "ko" then Life.tell("ko", e) elseif e.type == "cine" then Life.tell("ult", e) elseif e.type == "hit" and (e.heavy or e.down) then Life.tell("heavy", e) end
		end
	end)
end
return Life
