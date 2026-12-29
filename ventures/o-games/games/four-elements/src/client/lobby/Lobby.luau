--!strict
-- The order in which the lobby comes to life: the save, then the Choice Room for someone new, then the
-- prologue, then the plaza with its menu.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local Shared = game:GetService("ReplicatedStorage").Shared
local Net = require(Shared.api.Net)
local Text = require(Shared.api.Text)
local Flags = require(Shared.content.Flags)
local Client = script.Parent.Parent
local Sfx = require(Client.fx.Sfx)
local Save = require(Client.common.Save)
local Market = require(Client.looks.Market)
local Choice = require(script.Parent.Choice)
local Guide = require(script.Parent.Guide)
local Home = require(script.Parent.Home)
local Nav = require(script.Parent.Nav)
local Panel = require(script.Parent.Panel)
local School = require(script.Parent.School)
local World = require(script.Parent.World)
local Plaza = require(script.Parent.world.Plaza)
local screens = script.Parent.screens
local Settings = require(screens.Settings)
local Book = require(screens.Book)
local Emotes = require(screens.Emotes)
local Pick = require(screens.Pick)
local Menu = require(screens.Menu)
local Play = require(screens.Play)
local Lobby = {}
local BATTLE = 25 -- the same for the move to the first battle, which needs a new server
local WAIT = 12 -- seconds to wait for the move to the prologue before opening the lobby instead

Lobby.Screens = {
	menu = Menu, more = Menu.More, play = Play, versus = Play.Versus, sets = require(screens.Sets), test = require(screens.Sets), skills = require(screens.Skills), story = require(screens.Story),
	guardians = require(screens.Guardians), quests = require(screens.Quests), profile = require(screens.Profile), settings = Settings,
	party = require(screens.Party), emotes = Emotes, book = Book, pick = Pick,
} :: { [string]: any }

-- Asks for a journey and waits for it behind the title screen. Comes back only when it does not happen.
local function go(text: string, wait: number, ...: string)
	World.veil(Text.get(text))
	if Save.call(...) ~= true then return end
	local failed = false
	local teleport = Players.LocalPlayer.OnTeleport:Connect(function(state) if state == Enum.TeleportState.Failed then failed = true end end)
	local queue = Net.Queue.OnClientEvent:Connect(function(kind) if kind == "cancelled" then failed = true end end)
	local from = os.clock()
	while not failed and os.clock() - from < wait do task.wait(0.25) end
	teleport:Disconnect()
	queue:Disconnect()
end

function Lobby.start()
	World.veil(Text.get("lobby.loading"))
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false) end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false) end)
	for name, s in Lobby.Screens do Panel.add(name, s.draw) end
	Panel.start()
	task.spawn(Sfx.load)
	Nav.start() -- listens from the start, so no message about the battle spots is missed
	Save.load()
	Settings.apply()
	Market.start(Panel)
	Emotes.start()
	local new = not Save.data()
	if new then Choice.run() end
	local d = Save.data()
	-- Straight on to the first fight: the prologue, or without the story a first battle against a gentle Trainee,
	-- which teaches while they fight (server/match/Room). When that cannot open, the lobby does.
	if not Save.lost() then
		if Flags.modes.story then
			if not d.story.done.Prologue and d.fights == 0 then go("lobby.toPrologue", WAIT, "chapter", "Prologue") end
		elseif new and Flags.modes.duel then go("lobby.toBattle", BATTLE, "play", "duel") end
	end
	World.show("lobby", Guide.spawn(d))
	World.spawn = Plaza.arrive(Players.LocalPlayer.UserId) -- from now on, also after a fall
	Home.start()
	Nav.open()
	Book.practice = function() School.start("full") end
	Guide.start()
	if Pick.pending() then Panel.open("pick") end
	if Save.lost() then Home.toast(Text.get("lobby.lost")) end
end
return Lobby
