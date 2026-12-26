--!strict
-- The court of the player's own temple: prologue and the first part of the finale. One plan for all four
-- temples; the element changes the stone, the roof, the banners and what stands in the corners.
local STYLE = {
	Fire = { wall = "basalt", floor = "basalt", roof = "roof", cloth = Color3.fromRGB(208, 72, 40), lamp = Color3.fromRGB(255, 150, 70) },
	Water = { wall = "marble", floor = "slate", roof = "tile", cloth = Color3.fromRGB(44, 120, 186), lamp = Color3.fromRGB(150, 220, 255) },
	Earth = { wall = "stone", floor = "sand", roof = "wood", cloth = Color3.fromRGB(112, 146, 62), lamp = Color3.fromRGB(255, 206, 120) },
	Air = { wall = "marble", floor = "cloud", roof = "tile", cloth = Color3.fromRGB(214, 226, 240), lamp = Color3.fromRGB(230, 244, 255) },
} :: { [string]: any }

return function(k: any, _chapter: any)
	local s = STYLE[k.element]
	k:court(s.floor, 104)
	-- The hall behind the court, up a wide stair.
	for i = 1, 5 do k:block(s.wall, 0, i * 1.2, -62 - i * 2, 56 - i * 2, 1.2 * i, 4) end
	k:block(s.wall, 0, 6, -88, 62, 6, 32)
	for x = -24, 24, 12 do k:pillar(s.wall, x, 6, -76, 3, 18); k:pillar(s.wall, x, 6, -98, 3, 18) end
	k:block("dark", 0, 25, -87, 58, 1.6, 30)
	for i = 0, 4 do -- a stepped roof with lifted corners
		k:block(s.roof, 0, 27 + i * 2.4, -87, 72 - i * 13, 2, 42 - i * 8)
	end
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do k:block(s.roof, x * 34, 29, -87 + z * 19, 8, 1.6, 8, { roll = x * 22, tilt = -z * 22, solid = false }) end end
	k:block("dark", 0, 22, -99, 50, 16, 1)
	-- The bell that stopped, in the middle of the hall's front.
	k:pillar("gold", 0, 14, -80, 6, 6)
	k:ball("gold", 0, 17.5, -80, 6, { solid = false })
	k:pillar("dark", 0, 20, -80, 0.8, 5, { solid = false })
	-- Cloisters on both sides.
	for _, x in { -1, 1 } do
		k:block(s.wall, x * 66, 2, 0, 8, 2, 112)
		for z = -48, 48, 16 do
			k:pillar(s.wall, x * 63, 2, z, 2.2, 12)
			k:block("cloth", x * 62, 12, z + 8, 0.3, 8, 4, { color = s.cloth, solid = false })
		end
		k:block("dark", x * 67, 15, 0, 12, 1, 116)
		k:block(s.roof, x * 64, 17.6, 0, 10, 1.4, 120, { roll = x * -20 })
		k:block(s.roof, x * 72, 17.6, 0, 10, 1.4, 120, { roll = x * 20 })
		k:block(s.wall, x * 76, 15, 0, 2, 15, 116)
		for z = -40, 40, 40 do k:lamp(x * 60.5, 9, z, s.lamp) end
	end
	-- The gate, behind the player.
	k:gate("cloth", 0, 66, 26, 20)
	for _, x in { -1, 1 } do k:block(s.wall, x * 42, 12, 68, 52, 12, 3); k:block(s.roof, x * 42, 13.6, 68, 54, 1.6, 6) end
	-- Something of the element in each corner.
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			local cx, cz = x * 50, z * 60.5
			if z < 0 then cx = x * 40 end
			k:pillar(s.wall, cx, 0, cz, 5, 3)
			if k.element == "Fire" then k:fire(cx, 3, cz, 4)
			elseif k.element == "Water" then k:pillar("water", cx, 3, cz, 4.4, 0.3, { solid = false }); k:pillar("water", cx, 3, cz, 0.8, 5, { solid = false })
			elseif k.element == "Earth" then k:pillar("dark", cx, 3, cz, 1.2, 7); k:ball("grass", cx, 8, cz, 7, { solid = false }); k:ball("grass", cx + 2, 11, cz + 1, 5, { solid = false })
			else k:pillar("dark", cx, 3, cz, 0.5, 12); k:block("cloth", cx, 14, cz, 0.3, 4, 5, { color = s.cloth, solid = false, turn = 30 }) end
		end
	end
	-- Mountains around.
	k:around(11, 190, function(x, z, _, i) k:peak(if k.element == "Fire" then "basalt" else "rock", x, -30, z, 90 + (i * 17) % 40, 90 + (i * 37) % 70, if k.element == "Air" or k.element == "Water" then "snow" else nil) end, 16)
end
