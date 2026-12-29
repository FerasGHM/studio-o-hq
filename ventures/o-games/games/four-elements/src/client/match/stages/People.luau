--!strict
-- Spectators and drummers: a few plain parts each, in the look of Roblox figures. They sway to the drums,
-- jump and throw up their arms when a blow lands well (Life.cheer), and stand still while nobody sees them.
local Kit = require(script.Parent.Kit)
local Life = require(script.Parent.Life)
local Quality = require(script.Parent.Parent.Parent.fx.Quality)
local part, rgb, M, TUBE, BALL = Kit.part, Kit.rgb, Kit.M, Kit.TUBE, Kit.BALL
local ang = CFrame.Angles
local People = {}
local SKIN = { rgb(241, 200, 160), rgb(214, 160, 118), rgb(166, 108, 74), rgb(104, 68, 50) }
local HAIR = { rgb(40, 32, 34), rgb(74, 48, 38), rgb(126, 78, 44), rgb(196, 190, 186) }
People.CLOTH = { rgb(196, 60, 48), rgb(44, 96, 140), rgb(232, 176, 72), rgb(92, 136, 84), rgb(150, 84, 140), rgb(232, 224, 208), rgb(66, 62, 92), rgb(226, 120, 70) }
local BEAT = 2.1 -- drum beats a second

type Person = { cf: CFrame, body: Part, head: Part, hair: Part, arms: { Part }, held: Part?, late: number, keen: number }
-- places: where each stands, looking at the ring. cloth: colours of the place, if not everybody's.
function People.crowd(f: Instance, places: { CFrame }, rng: Random, cloth: { Color3 }?)
	local colors = cloth or People.CLOTH
	local keep = Quality.n(#places) / #places
	local groups: { { Person } } = {}
	for i, cf in places do
		if rng:NextNumber() > keep then continue end
		local tall = rng:NextNumber(0.82, 1.08)
		local c = colors[rng:NextInteger(1, #colors)]:Lerp(Color3.new(1, 1, 1), 0.12)
		local straw = rng:NextNumber() < 0.22
		local skin = SKIN[rng:NextInteger(1, #SKIN)]
		local p: Person = {
			cf = cf * CFrame.new(0, 1.7 * tall, 0), late = rng:NextNumber(0, 0.5), keen = rng:NextNumber(0.5, 1.2),
			body = part(f, Vector3.new(2, 3.4 * tall, 1.2), cf, c, M.SmoothPlastic), head = part(f, Vector3.new(1.2, 1.2, 1.2), cf, skin, M.SmoothPlastic),
			hair = if straw then part(f, Vector3.new(0.5, 2.5, 2.5), cf, rgb(226, 192, 122), M.SmoothPlastic, TUBE) else part(f, Vector3.new(1.34, 0.6, 1.34), cf, HAIR[rng:NextInteger(1, #HAIR)], M.SmoothPlastic),
			arms = {}, held = nil,
		}
		for s = 1, 2 do p.arms[s] = part(f, Vector3.new(0.75, 2.1, 0.75), cf, c:Lerp(Color3.new(), 0.12), M.SmoothPlastic) end
		if rng:NextNumber() < 0.3 then p.held = part(f, Vector3.new(1.3, 1.6, 1.3), cf, if rng:NextNumber() < 0.5 then rgb(255, 176, 84) else rgb(255, 110, 70), M.Neon, BALL) end
		local g = (i - 1) // 13 + 1
		groups[g] = groups[g] or {}
		table.insert(groups[g], p)
	end
	for _, list in groups do
		if not list[1] then continue end
		local mid = Vector3.zero
		for _, p in list do mid += p.cf.Position / #list end
		Life.move(mid, 22, function(t, put)
			for _, p in list do
				local joy = math.clamp(Life.cheer * 1.6 * p.keen - 0.12, 0, 1)
				local beat = math.abs(math.sin((t + p.late) * BEAT * math.pi / 2))
				local hop = beat * (0.14 + joy * 1.5 * p.keen)
				local cf = p.cf * CFrame.new(0, hop, 0) * ang(0, math.sin(t * 0.7 + p.late * 9) * 0.2, math.sin((t + p.late) * BEAT * math.pi / 2) * 0.05)
				put(p.body, cf)
				local up = cf * CFrame.new(0, p.body.Size.Y / 2 + 0.6, 0)
				put(p.head, up)
				put(p.hair, if p.hair.Shape == TUBE then up * CFrame.new(0, 0.65, 0) * ang(0, 0, math.pi / 2) else up * CFrame.new(0, 0.5, 0.08))
				for s, arm in p.arms do
					local side = if s == 1 then -1 else 1
					local lift = if s == 2 and p.held then 2.5 else 0.15 + joy * 2.7 + math.sin(t * 11 + p.late * 20 + s) * 0.25 * joy
					local a = cf * CFrame.new(side * 1.3, p.body.Size.Y / 2 - 0.5, 0) * ang(lift, 0, side * 0.12) * CFrame.new(0, -0.8, 0)
					put(arm, a)
					if s == 2 and p.held then put(p.held, CFrame.new((a * CFrame.new(0, -2, 0)).Position)) end
				end
			end
		end)
	end
end

-- A drum of this size on its stand, facing the ring, and a drummer on each side.
function People.drum(f: Instance, cf: CFrame, size: number)
	local mid = cf * CFrame.new(0, size * 0.62, 0)
	part(f, Vector3.new(size * 0.7, size, size), mid * ang(0, math.pi / 2, 0), rgb(150, 40, 34), M.SmoothPlastic, TUBE)
	part(f, Vector3.new(size * 0.76, size * 0.9, size * 0.9), mid * ang(0, math.pi / 2, 0), rgb(240, 222, 188), M.SmoothPlastic, TUBE)
	part(f, Vector3.new(size * 0.78, size * 0.34, size * 0.34), mid * ang(0, math.pi / 2, 0), rgb(196, 60, 48), M.SmoothPlastic, TUBE)
	for s = -1, 1, 2 do part(f, Vector3.new(0.9, size * 0.8, size * 0.6), cf * CFrame.new(s * size * 0.42, size * 0.25, 0) * ang(0, 0, s * 0.3), Kit.WOOD, M.Wood) end
	for s = -1, 1, 2 do
		local at = cf * CFrame.new(s * size * 0.62, 0, -size * 0.52) * ang(0, s * 2.1, 0) -- half turned to the drum
		part(f, Vector3.new(1.8, 1.8, 1.1), at * CFrame.new(0, 0.9, 0), rgb(60, 54, 80), M.SmoothPlastic)
		part(f, Vector3.new(2.1, 2, 1.2), at * CFrame.new(0, 2.7, 0), SKIN[2], M.SmoothPlastic)
		part(f, Vector3.new(2.2, 0.5, 1.3), at * CFrame.new(0, 2, 0), rgb(236, 230, 216), M.SmoothPlastic)
		part(f, Vector3.new(1.2, 1.2, 1.2), at * CFrame.new(0, 4.3, 0), SKIN[2], M.SmoothPlastic)
		part(f, Vector3.new(1.3, 0.35, 1.3), at * CFrame.new(0, 4.5, 0), rgb(200, 52, 40), M.SmoothPlastic)
		local arms, sticks = {}, {}
		for k = 1, 2 do
			arms[k] = part(f, Vector3.new(0.8, 2.1, 0.8), at, SKIN[2], M.SmoothPlastic)
			sticks[k] = part(f, Vector3.new(0.35, 2.4, 0.35), at, rgb(226, 196, 150), M.Wood)
		end
		Life.move(at.Position, 8, function(t, put)
			local pace = BEAT * (if Life.cheer > 0.3 then 2 else 1)
			for k, arm in arms do
				local u = (t * pace / 2 + k / 2) % 1
				local lift = if u < 0.18 then 2.9 - u / 0.18 * 1.7 else 1.2 + (u - 0.18) / 0.82 * 1.7 -- down fast, up slowly
				local a = at * CFrame.new((if k == 1 then -1 else 1) * 1.4, 3.3, 0) * ang(lift, 0, 0) * CFrame.new(0, -0.9, 0)
				put(arm, a)
				put(sticks[k], a * CFrame.new(0, -1.6, -0.5) * ang(-0.6, 0, 0))
			end
		end)
	end
end
return People
