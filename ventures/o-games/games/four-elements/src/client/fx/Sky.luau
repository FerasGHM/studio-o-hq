--!strict
-- The sky answers great power: light, haze and time of day shift for a while, then return.
-- Every change eases over at least a tenth of a second, so nothing ever strobes.
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Tempo = require(script.Parent.Tempo)
local Sky = {}
type Mood = { clock: number, bright: number, expose: number, ambient: Color3, outdoor: Color3, air: Color3, decay: Color3, density: number, haze: number, glare: number, tint: Color3, sat: number, contrast: number, bloom: number }
local C = Color3.fromRGB
local MOOD: { [string]: Mood } = {
	Fire = { clock = 18.05, bright = 1.1, expose = -0.3, ambient = C(112, 84, 80), outdoor = C(118, 88, 82), air = C(214, 70, 34), decay = C(92, 14, 16), density = 0.44, haze = 3.4, glare = 1.6, tint = C(255, 228, 214), sat = 0.16, contrast = 0.2, bloom = 0.7 },
	Water = { clock = 17.72, bright = 1, expose = -0.2, ambient = C(78, 90, 114), outdoor = C(84, 100, 130), air = C(90, 150, 210), decay = C(20, 44, 92), density = 0.45, haze = 2.4, glare = 0.4, tint = C(212, 232, 255), sat = 0.06, contrast = 0.18, bloom = 0.55 },
	Earth = { clock = 16.9, bright = 1.2, expose = -0.28, ambient = C(92, 80, 60), outdoor = C(110, 94, 70), air = C(190, 160, 110), decay = C(80, 62, 40), density = 0.5, haze = 3, glare = 0.4, tint = C(255, 240, 214), sat = -0.06, contrast = 0.2, bloom = 0.4 },
	Air = { clock = 17.8, bright = 0.9, expose = -0.3, ambient = C(92, 98, 116), outdoor = C(96, 104, 126), air = C(112, 126, 150), decay = C(44, 50, 72), density = 0.5, haze = 3, glare = 0.2, tint = C(232, 240, 255), sat = -0.14, contrast = 0.2, bloom = 0.4 },
}
local base: Mood? = nil
local turn = 0
local dims = 0

local function parts(): (Atmosphere?, ColorCorrectionEffect?, BloomEffect?)
	return Lighting:FindFirstChildOfClass("Atmosphere"), Lighting:FindFirstChildOfClass("ColorCorrectionEffect"), Lighting:FindFirstChildOfClass("BloomEffect")
end
local function ease(o: Instance?, time: number, props: { [string]: any })
	if o then TweenService:Create(o, TweenInfo.new(math.max(0.1, time), Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), props):Play() end
end
local function apply(m: Mood, time: number)
	local air, grade, bloom = parts()
	ease(Lighting, time, { ClockTime = m.clock, Brightness = m.bright, ExposureCompensation = m.expose, Ambient = m.ambient, OutdoorAmbient = m.outdoor })
	ease(air, time, { Color = m.air, Decay = m.decay, Density = m.density, Haze = m.haze, Glare = m.glare })
	ease(grade, time, { TintColor = m.tint, Saturation = m.sat, Contrast = m.contrast })
	ease(bloom, time, { Intensity = m.bloom })
end
-- Shift to an element's sky within `rise`, stay for `stay`, then go home over `fall`.
function Sky.mood(element: string, rise: number, stay: number, fall: number)
	if Tempo.quiet() then return end -- a scene between others leaves your sky alone
	local air, grade, bloom = parts()
	if not air or not grade or not bloom then return end
	if not base then
		base = { clock = Lighting.ClockTime, bright = Lighting.Brightness, expose = Lighting.ExposureCompensation, ambient = Lighting.Ambient, outdoor = Lighting.OutdoorAmbient, air = air.Color, decay = air.Decay, density = air.Density, haze = air.Haze, glare = air.Glare, tint = grade.TintColor, sat = grade.Saturation, contrast = grade.Contrast, bloom = bloom.Intensity }
	end
	turn += 1
	local mine = turn
	apply(MOOD[element], rise)
	task.delay(rise + stay, function() if turn == mine then apply(base :: Mood, fall) end end)
end
-- A short dip in the light under a heavy blow, so the power looks brighter than the day.
-- `grey` drains the colour instead, so only the blow has any.
function Sky.dim(depth: number, hold: number, grey: number?)
	if Tempo.quiet() then return end
	local cam = workspace.CurrentCamera
	local shade = cam:FindFirstChild("Dim") :: ColorCorrectionEffect?
	if not shade then
		local new = Instance.new("ColorCorrectionEffect")
		new.Name, new.Parent = "Dim", cam
		shade = new
	end
	dims += 1
	local mine = dims
	ease(shade, 0.12, { Brightness = -depth, Contrast = if grey then depth * 0.3 else depth, Saturation = if grey then -grey else depth * 0.6 })
	task.delay(0.12 + hold, function() if dims == mine then ease(shade, 0.45, { Brightness = 0, Contrast = 0, Saturation = 0 }) end end)
end
-- The world falls back behind a great move: darker by `depth`, washed with the element.
function Sky.veil(color: Color3, depth: number, rise: number, stay: number, fall: number)
	if Tempo.quiet() then return end
	local cam = workspace.CurrentCamera
	local shade = cam:FindFirstChild("Veil") :: ColorCorrectionEffect?
	if not shade then
		local new = Instance.new("ColorCorrectionEffect")
		new.Name, new.Parent = "Veil", cam
		shade = new
	end
	local mine = (shade:GetAttribute("n") or 0) :: number + 1
	shade:SetAttribute("n", mine)
	local wash = Color3.new(1, 1, 1):Lerp(color, 0.5)
	ease(shade, rise, { TintColor = Color3.new(wash.R * (1 - depth), wash.G * (1 - depth), wash.B * (1 - depth)), Contrast = depth * 0.3 })
	task.delay(rise + stay, function() if shade:GetAttribute("n") == mine then ease(shade, fall, { TintColor = Color3.new(1, 1, 1), Contrast = 0 }) end end)
end
function Sky.clear()
	turn += 1
	if base then apply(base, 0.4) end
end
-- A new arena has its own light: what it looks like now is home.
function Sky.forget()
	turn += 1
	base = nil
end
return Sky
