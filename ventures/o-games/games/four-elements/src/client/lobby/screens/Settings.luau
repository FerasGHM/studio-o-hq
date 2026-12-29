--!strict
-- Settings. Settings.apply puts the saved choices into effect; the lobby calls it when the save arrives.
local Shared = game:GetService("ReplicatedStorage").Shared
local Bus = require(Shared.api.Bus)
local Client = script.Parent.Parent.Parent
local Save = require(Client.common.Save)
local Ui = require(Client.common.Ui)
local Quality = require(Client.fx.Quality)
local Sfx = require(Client.fx.Sfx)
local Panel = require(script.Parent.Parent.Panel)
local Settings = {}
local say = Panel.say
-- `on` = what the switch shows for a saved true; the last two are off until chosen.
local SWITCHES = { { "music", true }, { "sound", true }, { "motion", true }, { "flashes", true }, { "standardLooks", false } } :: { { any } }
local device = Quality.level

local function value(key: string, usual: any): any
	local d = Save.data()
	local v = d and d.settings[key]
	return if v == nil then usual else v
end
function Settings.apply()
	Sfx.set("music", value("music", true))
	Sfx.set("sound", value("sound", true))
	Quality.calm = not value("motion", true)
	local q = value("quality", 0)
	Quality.level = if q >= 1 and q <= 3 then q else device
end
local function choose(key: string, v: any)
	local d = Save.data()
	d.settings[key] = v
	Settings.apply()
	Bus.fire("settings", key, v)
	if key == "quality" then Bus.fire("quality", Quality.level) end
	Panel.redraw()
	task.spawn(Save.call, "setting", key, v)
end

function Settings.draw(body: Frame)
	for i, s in SWITCHES do
		local key, on = s[1], value(s[1], s[2])
		local c = Panel.card(body, if on then Panel.GO else Ui.MUTE, false, function() choose(key, not on) end)
		c.Name = key
		c.Position, c.Size = UDim2.fromOffset(0, (i - 1) * 76), UDim2.new(0.62, 0, 0, 68)
		Panel.heading(c, say("set_" .. key), 21, nil, { Position = UDim2.fromOffset(18, 9), Size = UDim2.new(1, -130, 0, 26) })
		Panel.words(c, say("setSays_" .. key), 17, Ui.MUTE, { Position = UDim2.fromOffset(18, 38), Size = UDim2.new(1, -130, 0, 20) })
		local track = Ui.make("Frame", c, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(76, 38), BackgroundColor3 = if on then Panel.GO else Panel.DEEP })
		Ui.round(track, 19)
		local knob = Ui.make("Frame", track, { Position = UDim2.fromOffset(if on then 42 else 4, 4), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = Ui.PAPER })
		Ui.round(knob, 15)
	end
	local function choice(at: number, key: string, options: { string })
		local now = value(key, 0)
		Panel.heading(body, say("set_" .. key), 21, nil, { Position = UDim2.new(0.66, 0, 0, at), Size = UDim2.new(0.34, 0, 0, 26) })
		Panel.words(body, say("setSays_" .. key), 17, Ui.MUTE, { Position = UDim2.new(0.66, 0, 0, at + 28), Size = UDim2.new(0.34, 0, 0, 40) })
		for i, o in options do
			local b = Panel.button(body, say(o), Ui.GOLD, 152, 50, function() choose(key, i - 1) end, i - 1 ~= now)
			b.Position = UDim2.new(0.66, (i - 1) % 2 * 160, 0, at + 72 + (i - 1) // 2 * 58)
		end
	end
	choice(0, "quality", { "auto", "low", "medium", "high" })
	choice(210, "controls", { "controlsNormal", "controlsBig" })
	if Save.lost() then Panel.words(body, say("lost"), 18, Ui.GOLD, { Position = UDim2.new(0, 0, 1, -56), Size = UDim2.new(1, 0, 0, 52) }) end
end
return Settings
