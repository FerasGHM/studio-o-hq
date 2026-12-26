--!strict
-- Water's effects: what each move of this element draws. Only the Water stream edits this file.
-- Everything a move shows takes its colours, textures and sounds from Palette.of("Water", model).
--   LOOK[id](c)                                  at contact, also when it hits nobody. c: Epic.Ctx
--   AIR[id] = "IdAir"                            the airborne version's name in LOOK
--   START[id](model, root, dir, time)            the wind-up, for the startup the rules give
--   LAND[id](by, at, dir, floor, victim, hold)   the blow landing on a body (needs an act with that id)
--   STOPPED[id](by, foe, at, dir, floor)         the blow met by a guard
-- An entry here replaces the older one of the same id in Epic.luau.
return function(Epic: any)
	local LOOK, AIR, START, LAND, STOPPED = {}, {}, {}, {}, {}
	return { LOOK = LOOK, AIR = AIR, START = START, LAND = LAND, STOPPED = STOPPED }
end
