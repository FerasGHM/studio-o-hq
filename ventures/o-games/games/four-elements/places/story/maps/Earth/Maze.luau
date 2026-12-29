--!strict
local Scene = require(game:GetService("ReplicatedStorage").Shared.content.Chapters.EarthScene) :: any
-- 4. The Maze Keeper's garden: the walls inside rise and sink; around them stands the old rampart.
return function(k: any, chapter: any)
	local s = Scene.new(k, Color3)
	k:court("stone", 110, 51)
	-- The rampart, in pieces, with golden bands and lanterns.
	for turn = 0, 3 do
		local a = math.rad(turn * 90)
		local function at(x: number, z: number): (number, number) return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a) end
		for i = -2, 2 do
			local tall = 20 + (i * 7 + turn * 5) % 6
			local x, z = at(i * 23, -57)
			k:block("stone", x, tall, z, 23, tall + 2, 8, { turn = turn * 90, color = if i % 2 == 0 then Color3.fromRGB(176, 156, 126) else Color3.fromRGB(164, 142, 114) })
			local gx, gz = at(i * 23, -52.8)
			k:block("gold", gx, 13.5, gz, 21, 1, 0.8, { turn = turn * 90, solid = false })
			k:block("slate", gx, 3, gz, 23, 3, 1.4, { turn = turn * 90, solid = false })
			for n = -1, 1 do local bx, bz = at(i * 23 + n * 7.4, -57); k:block("stone", bx, tall + 3, bz, 4, 3, 8, { turn = turn * 90, solid = false }) end
			if i % 2 ~= 0 then
				local lx, lz = at(i * 23, -51.6)
				k:lamp(lx, 9, lz, Color3.fromRGB(255, 188, 104), 24)
				k:block("iron", lx, 9.2, lz, 2, 0.5, 2, { turn = turn * 90, solid = false })
			else
				local vx, vz = at(i * 23 + 6, -52.4)
				k:block("grass", vx, tall, vz, 5, 9 + (i + 2) * 2, 0.7, { turn = turn * 90, solid = false, color = Color3.fromRGB(92, 124, 58) })
			end
		end
		-- A tower in each corner, and a sleeping face over the middle of each wall.
		local tx, tz = at(-58, -58)
		k:block("stone", tx, 34, tz, 18, 38, 18, { solid = false }); k:block("gold", tx, 30, tz, 19, 1.4, 19, { solid = false }); k:block("stone", tx, 38, tz, 21, 4, 21, { solid = false })
		k:fire(tx, 38, tz, 5)
		local fx, fz = at(0, -58)
		s:face(fx, 19, fz, 19, turn * 90, true)
		-- Outside: trees and tables of rock.
		for i = -1, 1 do local ox, oz = at(i * 40 + 12, -84); s:tree(ox, 0, oz, 2 + i * 0.3) end
		for i = 0, 1 do local mx, mz = at(-90 + i * 150, -170 - i * 40); s:mesa(mx, -8, mz, 60, 70 + i * 34 + turn * 8) end
	end
	-- The floor: a pattern of rings that shows where rooms meet, and slits the walls rise from.
	for i = 1, 5 do for j = 1, 5 do k:pillar("gold", (i - 3) * 17, -0.5, (j - 3) * 17, 2.6, 0.58, { solid = false }) end end
	for _, w in chapter.solids do if w.stays then continue end; k:block("dark", w.x, 0.06, w.z, if w.w > w.d then w.w - 3 else w.w, 0.4, if w.d > w.w then w.d - 3 else w.d, { solid = false, color = Color3.fromRGB(116, 98, 80) }) end
end
