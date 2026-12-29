--!strict
-- What each element is made of: every colour, particle texture and sound a move may use.
-- Moves decide shape, size and timing and look the rest up here, so a theme can repaint
-- one fighter's moves without changing how they read.
local Palette = {}
local C = Color3.fromRGB
local P = "rbxasset://textures/particles/"
export type Look = {
	ink: { Color3 }, -- white-hot, core, body, deep, ash
	edge: Color3, soft: Color3, shade: Color3, -- a cut in the air: bright line, body, dark side
	spark: Color3, -- the star of a clean hit
	tex: { [string]: string },
	sound: { [string]: string }, -- role to a name in Sfx
	-- Only in themes (client/looks/Themes):
	puff: string?, -- the texture of its flames, spray, dust or wind
	mote: { [string]: any }?, -- small things that fly along with them: a Grand.Spray without life, speed and spread
	dust: Color3?, -- smoke and dust are tinted towards it
	solid: { [Enum.Material]: { any } }?, -- rock and ice: material -> { colour, material }
	swap: { [string]: { any } }?, -- a name in Sfx -> { another name, pitch? }
}
local TEX = {
	flame = P .. "explosion01_core_main.dds", glow = P .. "explosion01_implosion_main.dds", ring = P .. "explosion01_shockwave_main.dds",
	wisp = P .. "fire_main.dds", smoke = P .. "smoke_main.dds", star = P .. "sparkles_main.dds", dot = P .. "SquareParticle.png",
}
Palette.TEX = TEX
local function look(ink: { Color3 }, edge: Color3, soft: Color3, shade: Color3, sound: { [string]: string }): Look
	return { ink = ink, edge = edge, soft = soft, shade = shade, spark = C(255, 255, 255), tex = TEX, sound = sound }
end
Palette.Base = {
	Fire = look({ C(255, 246, 206), C(255, 196, 84), C(255, 112, 30), C(206, 36, 12), C(52, 30, 28) }, C(255, 246, 206), C(255, 170, 70), C(190, 50, 16), { inhale = "FireGather", crack = "slam", rush = "FireHeavy" }),
	Water = look({ C(236, 252, 255), C(150, 226, 255), C(52, 156, 250), C(16, 70, 186), C(30, 60, 96) }, C(236, 252, 255), C(150, 226, 255), C(36, 110, 210), { inhale = "WaterGather", crack = "slam", rush = "WaterHeavy" }),
	Earth = look({ C(255, 238, 190), C(226, 186, 112), C(158, 128, 88), C(92, 72, 54), C(70, 60, 50) }, C(255, 238, 190), C(200, 164, 110), C(110, 88, 64), { inhale = "EarthGather", crack = "slam", rush = "EarthHeavy" }),
	Air = look({ C(232, 250, 246), C(204, 242, 238), C(176, 226, 226), C(112, 168, 178), C(150, 170, 180) }, C(255, 255, 255), C(206, 224, 228), C(120, 142, 152), { inhale = "inhale", crack = "crack", rush = "rush" }),
} :: { [string]: Look }
-- A theme for one fighter: any part of a Look, for one element. nil takes it off.
local worn: { [Model]: { [string]: Look } } = setmetatable({}, { __mode = "k" }) :: any
function Palette.wear(model: Model, element: string, theme: { [string]: any }?)
	worn[model] = worn[model] or {}
	worn[model][element] = if theme then setmetatable(theme, { __index = Palette.Base[element] }) :: any else nil
end
function Palette.of(element: string, model: Model?): Look
	local own = model and worn[model]
	return own and own[element] or Palette.Base[element]
end
-- Whose effects are being drawn right now, and which element's; nil is nobody's, the standard look.
-- Show sets it for each event and Tempo carries it into everything the event starts later, so an effect
-- needs to know nothing about themes: Grand, MoveFx, Fx and Sfx ask here.
export type Hand = { model: Model, element: string? }
Palette.hand = nil :: Hand?
function Palette.now(element: string): Look
	local h = Palette.hand
	return Palette.of(element, if h then h.model else nil)
end
-- The theme in use, or nil when the look is the standard one.
function Palette.theme(): Look?
	local h = Palette.hand
	local own = h and h.element and worn[h.model]
	return if own then own[(h :: any).element] else nil
end
function Palette.with(model: Model?, element: string?, fn: () -> ())
	local was = Palette.hand
	Palette.hand = if model then { model = model, element = element } else nil
	local good, why = pcall(fn)
	Palette.hand = was
	if not good then error(why, 0) end
end
-- A table by element that always answers for the fighter at hand.
function Palette.table(pick: (Look, string) -> any): any
	return setmetatable({}, { __index = function(_, element) return if Palette.Base[element] then pick(Palette.now(element), element) else nil end })
end
return Palette
