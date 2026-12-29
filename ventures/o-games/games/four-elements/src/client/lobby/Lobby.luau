--!strict
-- The order in which the lobby comes to life: the save, then the Choice Room for someone new, then the
-- prologue, then the plaza with its menu.
local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local Shared = game:GetService("ReplicatedStorage").Shared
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
local WAIT = 12 -- seconds to wait for the move to the prologue before opening the lobby instead

Lobby.Screens = {
	menu = Menu, more = Menu.More, play = Play, versus = Play.Versus, sets = require(screens.Sets), test = require(screens.Sets), skills = require(screens.Skills), story = require(screens.Story),
	guardians = require(screens.Guardians), quests = require(screens.Quests), profile = require(screens.Profile), settings = Settings,
	party = require(screens.Party), emotes = Emotes, book = Book, pick = Pick,
} :: { [string]: any }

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
	if not Save.data() then Choice.run() end
	-- With the story on, the prologue comes first. When it cannot open, the lobby does, and the mentor offers it there.
	local d = Save.data()
	if Flags.modes.story and not d.story.done.Prologue and d.fights == 0 and not Save.lost() then
		World.veil(Text.get("lobby.toPrologue"))
		if Save.call("chapter", "Prologue") == true then
			local left = false
			local con = Players.LocalPlayer.OnTeleport:Connect(function(state) if state == Enum.TeleportState.Failed then left = true end end)
			local from = os.clock()
			while not left and os.clock() - from < WAIT do task.wait(0.25) end
			con:Disconnect()
		end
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
