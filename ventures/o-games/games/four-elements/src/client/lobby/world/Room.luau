--!strict
-- The Choice Room: a small round terrace above the clouds, seen once by a new player. Four stands in an
-- arc, one per element, each with a fighter showing its moves and a dummy to hit.
local Layout = require(game:GetService("ReplicatedStorage").Shared.lobby.Layout)
local Kit = require(script.Parent.Kit)
local Plaza = require(script.Parent.Plaza)
local Room = {}
local M, C = Enum.Material, Color3.fromRGB
local GOLD, TINT = Plaza.GOLD, Plaza.TINT
local MID = CFrame.new(Layout.ROOM.x, Layout.ROOM.y, Layout.ROOM.z)

export type Stand = { element: string, frame: CFrame, dummy: CFrame, fighter: CFrame, target: Vector3 }
Room.Order = { "Fire", "Water", "Earth", "Air" }
Room.SPAWN = MID * CFrame.new(0, 4, 17)
Room.Stands = {} :: { [string]: Stand }
for i, e in Room.Order do
	-- An arc in front of the spawn point; each stand looks outward, like the temples do.
	local f = MID * CFrame.new(0, 0, 13) * CFrame.Angles(0, -(i - 2.5) * 0.62, 0)
	Room.Stands[e] = {
		element = e, frame = f,
		dummy = f * CFrame.new(0, 0, -25), -- where the player's own dummy stands
		fighter = f * CFrame.new(-6.4, 2.2, -36) * CFrame.Angles(0, -math.pi / 2, 0), -- shows its moves to the side
		target = (f * CFrame.new(6.4, 2.2, -36)).Position,
	}
end

-- What stands behind each fighter.
local BACK: { [string]: (Kit.Kit, CFrame) -> () } = {
	Fire = function(k, f)
		for s = -1, 1, 2 do
			Kit.box(k, f, s * 9.4, 0, 43, 4, 15, 4, C(74, 58, 62), M.Basalt)
			Kit.box(k, f, s * 9.4, 2, 40.8, 0.8, 11, 0.4, C(255, 132, 40), M.Neon, { solid = false })
			Kit.flame(k, f, s * 9.4, 16.4, 43, 4.4)
		end
		Kit.roof(k, f, 0, 14.4, 43, 24, 9, 5, C(186, 52, 42), GOLD)
		Kit.box(k, f, 0, 0, 45, 15, 14, 1, C(214, 92, 58), M.Brick)
		-- A rising sun behind the fighter.
		for i = 0, 10 do
			local a = i / 10 * math.pi
			Kit.bar(k, f, Vector3.new(math.cos(a) * 4.4, 5 + math.sin(a) * 4.4, 44.3), Vector3.new(math.cos(a) * 7, 5 + math.sin(a) * 7, 44.3), 0.55, 0.3, C(255, 196, 96), M.Neon, { solid = false, shadow = false, d = if i % 2 == 0 then 1 else 2 })
		end
		Kit.ring(k, f, 0, 5, 44.3, 3.6, 18, 0.6, 0.5, GOLD, M.Metal, { solid = false, shadow = false })
		Kit.box(k, f, 0, 2.6, 44.4, 4.8, 4.8, 0.3, C(255, 150, 58), M.Neon, { solid = false, shadow = false })
		Kit.box(k, f, 0, 2.6, 44.38, 4.8, 4.8, 0.3, C(255, 150, 58), M.Neon, { rz = math.pi / 4, solid = false, shadow = false })
	end,
	Water = function(k, f)
		for s = -1, 1, 2 do
			Kit.pillar(k, f, s * 9.4, 0, 43, 2.4, 14, C(236, 240, 236), M.Marble)
			Kit.egg(k, f, s * 9.4, 16, 43, 6, 6, 6, C(26, 128, 146), M.Slate, { solid = false })
			Kit.ball(k, f, s * 9.4, 20, 43, 0.9, GOLD, M.Metal, { d = 2 })
		end
		Kit.box(k, f, 0, 0, 46, 17, 17, 1, C(206, 226, 230), M.Marble)
		local fall = Kit.box(k, f, 0, 0, 45, 12, 16, 0.6, C(120, 212, 238), M.Glass, { t = 0.15, solid = false, shadow = false })
		local base = fall.CFrame
		for i = 0, 5 do
			local streak = Kit.box(k, f, 0, 6, 44, 1, 4.6, 0.3, C(232, 250, 255), M.Neon, { t = 0.3, solid = false, shadow = false, d = if i % 2 == 0 then 1 else 2 })
			local function run(t: number) streak.CFrame = base * CFrame.new(-5 + i * 2, 5.6 - (t * 12 + i * 3.7) % 11.2, 0.6) end
			run(0)
			Kit.move(k, base.Position, run)
		end
	end,
	Earth = function(k, f)
		for s = -1, 1, 2 do
			Kit.box(k, f, s * 9.4, 0, 43, 5, 13, 5, C(196, 116, 74), M.Sandstone, { ry = s * 0.1 })
			Kit.box(k, f, s * 9.4, 13, 43, 6, 2, 6, C(168, 104, 70), M.Sandstone, { solid = false })
			Kit.box(k, f, s * 9.4, 5, 40.4, 1.8, 1.8, 0.5, C(132, 214, 120), M.Neon, { rz = math.pi / 4, solid = false })
		end
		Kit.box(k, f, 0, 15, 43, 27, 3, 6, C(226, 176, 124), M.Sandstone, { solid = false })
		Kit.box(k, f, 0, 18, 43, 19, 2.4, 5, C(196, 116, 74), M.Sandstone, { solid = false })
		Kit.box(k, f, 0, 20.4, 43, 17, 0.9, 5, C(118, 158, 74), M.Grass, { solid = false })
		Kit.box(k, f, 0, 0, 45.4, 15, 15, 1, C(206, 140, 98), M.Sandstone)
		-- A fan of crystals grown out of the rock.
		for i = -3, 3 do
			local tall = 11 - math.abs(i) * 2.1
			Kit.bar(k, f, Vector3.new(i * 0.9, 1.4, 44.2), Vector3.new(i * 2, 1.4 + tall, 44.2), 1.5 - math.abs(i) * 0.15, 0.8, if i % 2 == 0 then C(150, 226, 128) else C(96, 176, 96), M.Glass, { solid = false, shadow = false, shine = 0.2, d = if math.abs(i) == 3 then 2 else 1 })
		end
	end,
	Air = function(k, f)
		for s = -1, 1, 2 do
			Kit.pillar(k, f, s * 9.4, 0, 43, 1.3, 15, C(250, 250, 252), M.Marble)
			for j = 0, 2 do Kit.pillar(k, f, s * 9.4, 15 + j * 1.8, 43, 1.7 - j * 0.5, 1.9, if j == 0 then GOLD else C(86, 184, 196), if j == 0 then M.Metal else M.Slate, { solid = false }) end
		end
		Kit.ring(k, f, 0, 11, 45, 8.4, 20, 1.2, 1.2, C(250, 250, 252), M.Marble, { solid = false })
		Kit.ring(k, f, 0, 11, 45, 6.9, 20, 0.5, 0.8, TINT.Air, M.Neon, { solid = false })
		Kit.tree(k, f, 13.6, 0, 42, 9, C(248, 176, 204), C(255, 232, 240), 4)
	end,
}

function Room.build(k: Kit.Kit)
	Kit.pillar(k, MID, 0, -4, 0, 48, 4, C(206, 186, 158), M.Limestone, { shadow = false })
	Kit.pillar(k, MID, 0, -3.94, 0, 45.4, 4, GOLD, M.Metal, { shadow = false })
	Kit.pillar(k, MID, 0, -3.88, 0, 44.6, 4, C(188, 164, 136), M.Marble, { shadow = false })
	for i = 0, 3 do Kit.pillar(k, MID, 0, -11 - i * 7, 0, 44 - i * 11, 7.4, C(142, 134, 144):Lerp(C(100, 94, 116), i / 4), M.Slate, { solid = false }) end
	local s = MID * CFrame.new(0, 0, 13)
	Kit.pillar(k, s, 0, -3.8, 0, 9, 4, GOLD, M.Metal, { shadow = false })
	Kit.pillar(k, s, 0, -3.74, 0, 8.3, 4, C(96, 82, 104), M.Marble, { shadow = false })
	Kit.ring(k, s, 0, 0.24, 0, 6.4, 20, 0.4, 0.4, GOLD, M.Metal, { shadow = false, solid = false }, true)
	-- Four coloured arcs around the start, one towards each stand.
	for i, e in Room.Order do
		local a = -(i - 2.5) * 0.62
		Kit.ring(k, s, 0, 0.14, 0, 11, 6, 1.1, 0.3, TINT[e], M.Neon, { shadow = false, solid = false }, true, a - 0.27, a + 0.27)
	end
	for _, e in Room.Order do
		local f = Room.Stands[e].frame
		Kit.box(k, f, 0, -4, 17, 6, 4.16, 16, TINT[e]:Lerp(C(120, 104, 110), 0.55), M.Marble, { shadow = false })
		for x = -1, 1, 2 do Kit.box(k, f, x * 2.6, -4, 17, 0.35, 4.24, 16, TINT[e], M.Neon, { shadow = false, solid = false }) end
		Kit.pillar(k, f, 0, -3.9, 25, 5.6, 4.1, GOLD, M.Metal, { shadow = false })
		Kit.pillar(k, f, 0, -3.84, 25, 5, 4.1, TINT[e]:Lerp(C(60, 50, 66), 0.5), M.Slate, { shadow = false })
		Kit.box(k, f, 0, 0, 37, 21, 2.2, 7.4, C(214, 196, 168), M.Marble)
		Kit.box(k, f, 0, 1.6, 33.2, 21.4, 0.5, 0.5, TINT[e], M.Neon, { solid = false })
		BACK[e](k, f)
		Kit.spot(k, f, 0, 25, 41).Name = "Stand_" .. e
	end
	-- A rail, and nothing but cloud beyond it.
	Kit.ring(k, MID, 0, 0.6, 0, 47, 40, 1, 1.6, C(230, 212, 182), M.Marble, { shadow = false }, true)
	Kit.ring(k, MID, 0, 8, 0, 48.4, 24, 1, 18, C(255, 255, 255), M.SmoothPlastic, { t = 1, shadow = false }, true)
	local rng = Random.new(8)
	for i = 1, 26 do
		local a, r = i * 2.39996, rng:NextNumber(66, 190)
		local cloud = Kit.egg(k, MID, math.cos(a) * r, rng:NextNumber(-46, -22), math.sin(a) * r, rng:NextNumber(46, 90), rng:NextNumber(14, 24), rng:NextNumber(40, 70), C(255, 250, 250), M.SmoothPlastic, { t = 0.08, solid = false, shadow = false, d = if i % 3 == 0 then 2 else 1 })
		local base = cloud.CFrame
		Kit.move(k, base.Position, function(t) cloud.CFrame = base * CFrame.new(math.sin(t * 0.1 + i) * 5, 0, 0) end)
	end
end
return Room
