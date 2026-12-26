--!strict
-- The Story place on the player's side: joins the fight screens (client/common/FightClient) to a chapter's
-- own: Play (the place and your body), Cast (enemies), Draw (warnings), Devices, Talk (words).
-- Guardian Fights run in this place too; their messages come over the same remote. Owner: story (stream 9).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage.Shared
local Net = require(Shared.api.Net)
local Book = require(Shared.story.Book)
local Client = script.Parent.Parent
require(Client.common.Platform).start()
require(Client.common.Toast).start()
local FightClient = require(Client.common.FightClient)
local Save = require(Client.common.Save)
local Cast = require(script.Parent.Cast)
local Devices = require(script.Parent.Devices)
local Draw = require(script.Parent.Draw)
local Play = require(script.Parent.Play)
local Talk = require(script.Parent.Talk)
local Build = require(Shared.content.Guardians.Build)
local Team = require(script.Parent.guardians.Team)
Talk.cover(true)

local chapter: any = nil
FightClient.body = Cast.body
FightClient.ground = function(info)
	chapter = if info.guardian then Build.place(info.guardian) else Book.ById[info.chapter]
	if not chapter then return nil, nil, nil end
	Play.open(info, chapter)
	local function around() return nil end -- the server builds the surroundings
	if not chapter.ground then
		-- No arena floor up here, only the sky.
		task.defer(Play.light)
		return nil, nil, nil
	end
	task.defer(Play.light)
	return 30, chapter.ground, around
end
FightClient.leave = function() Save.call("home") end

local early: { any } = {} -- what came before the fight had opened
local function hear(kind: string, info: any)
	if kind == "guardian" then
		Team.open(info)
		Talk.cover(false)
	elseif kind == "chapter" then
		local i = FightClient.info()
		if i then
			i.many = true -- signs over every enemy's head
			local me = i.fighters[i.you].model
			if me then Play.jumps(me) end
			Talk.title(chapter, i.element)
		end
		Talk.cover(false)
	elseif kind == "end" then
		local i = FightClient.info()
		if i then i.over = true end
		local mine = chapter
		task.wait(1.6)
		FightClient.stop()
		Cast.clear()
		if info.guardian then Talk.clear(); Team.results(info) else Talk.results(info, mine) end
		return
	end
	Play.message(kind, info)
	Cast.message(kind, info)
	Draw.message(kind, info)
	Devices.message(kind, info)
	Talk.message(kind, info)
	Team.message(kind, info)
end
Net.Story.OnClientEvent:Connect(function(kind, info)
	if FightClient.info() then hear(kind, info or {}) else table.insert(early, { kind, info or {} }) end
end)
RunService.RenderStepped:Connect(function(dt)
	if #early > 0 and FightClient.info() then
		local list = early
		early = {}
		for _, m in list do hear(m[1], m[2]) end
	end
	Talk.step(dt)
	Team.step(dt)
end)
require(Client.looks.Looks).start()
FightClient.start(function() end)
Save.load()
