--!strict
-- The big performances: attacks and the reactions to them, keyed in real seconds around the
-- moment of contact. Time 0 is contact. Keys before it are squeezed into the move's own
-- startup; keys after it run at their own pace, long past the point where control returns,
-- and melt away as soon as the fighter does something else.
--
-- Principles every act keeps: wind up away from the blow, arrive all at once, hold the blow,
-- go past it, settle slowly. No arm is ever left hanging sideways.
--
-- T(time, ease, root, waist, right arm, left arm, right leg, left leg, neck?) with the same
-- numbers as Clips.K: root { pitch, yaw, roll, x, y, z, off }, arm { raise, out, bend, twist,
-- wrist }, leg { raise, out, bend, twist, ankle }.
local Acts = {}
export type Key = { t: number, ease: string, g: { { number } } }
export type Act = {
	keys: { Key }, melt: number, -- when it starts to melt, and over how long
	over: number,
	stop: number?, -- how long both bodies are held on contact
	foe: string?, -- the act played by whoever this one hits
	way: { { number } }?, -- { time, share }: how far along its throw the body is drawn
	loose: number?, -- 0 to 1: how much the limbs trail behind the body's own swing
}
local function fill(v: { number }?, n: number): { number }
	local o = table.create(n, 0)
	for i, x in v or {} do o[i] = x end
	return o
end
local function T(t: number, ease: string, root: { number }, waist: { number }, ra: { number }, la: { number }, rl: { number }, ll: { number }, neck: { number }?): Key
	local function leg(v: { number }): { number }
		local o = fill(v, 5)
		if not v[5] then
			local tilt = root[1] + v[1] - (v[3] or 0)
			o[5] = if math.abs(tilt) < 75 then math.clamp(-tilt, -40, 40) else -20
		end
		return o
	end
	return { t = t, ease = ease, g = { fill(root, 7), fill(waist, 3), fill(neck, 3), fill(ra, 5), fill(la, 5), leg(rl), leg(ll) } }
end
local A: { [string]: Act } = {}
Acts.All = A

---------------------------------------------------------------- AIR: Gust Palm
-- Coils until the back almost faces the enemy, then the whole body unwinds into one palm.
A.GustPalm = {
	stop = 0.1, foe = "GustFold", melt = 0.62, over = 0.45,
	keys = {
		T(-0.55, "out", { 4, -96, -8, 0, 0, 0.7 }, { -26, -46, 6 }, { -44, 26, 122, 0, -80 }, { 104, -22, 16, 0, -40 }, { 2, 26, 74 }, { 64, 14, 104 }, { 6, 20 }),
		T(-0.2, "io", { 2, -112, -11, 0, 0, 0.9 }, { -32, -54, 8 }, { -56, 24, 134, 0, -86 }, { 112, -30, 10, 0, -50 }, { 6, 28, 88 }, { 70, 16, 116 }, { 8, 24 }),
		T(0, "snap", { -40, 84, 10, 0, 0, -1.9 }, { -14, 40, -4 }, { 138, 4, 0, 0, 80 }, { -84, 30, 6, 0, -50 }, { -84, 10, 2 }, { 96, 6, 92 }, { -6, 0 }),
		-- past the mark, then held: palm out, back leg straight, one long line
		T(0.1, "lin", { -42, 88, 11, 0, 0, -2 }, { -15, 42, -4 }, { 140, 4, 0, 0, 80 }, { -88, 30, 4, 0, -50 }, { -86, 10, 0 }, { 97, 6, 94 }, { -6, 0 }),
		T(0.17, "out", { -52, 108, 14, 0, 0, -2.9 }, { -20, 56, -6 }, { 154, 2, 0, 0, 76 }, { -106, 40, 8, 0, -40 }, { -92, 12, 0 }, { 102, 6, 104 }, { -12, -8 }),
		T(0.56, "out", { -48, 102, 12, 0, 0, -2.7 }, { -17, 50, -5 }, { 150, 4, 0, 0, 80 }, { -96, 36, 10, 0, -40 }, { -90, 12, 0 }, { 99, 6, 100 }, { -9, -4 }),
		T(1.07, "io", { -20, 60, 6, 0, 0, -1.2 }, { -10, 24, -2 }, { 70, 4, 50, 0, 40 }, { -30, 30, 60, 0, -30 }, { -46, 12, 24 }, { 70, 8, 80 }, { -4, 4 }),
	},
}
-- Folds round the palm and is carried off it backwards: two turns in the air, one hard
-- bounce, a slide on it, and a roll onto one hand and one knee.
A.GustFold = {
	melt = 1.42, over = 0.3, loose = 0.8,
	way = { { 0, 0 }, { 0.1, 0 }, { 0.2, 0.3 }, { 0.56, 0.74 }, { 0.76, 0.84 }, { 1.1, 1 } },
	keys = {
		T(-0.05, "lin", { 0, 10, 0 }, { 0, 0 }, { 40, 14, 50 }, { 40, 14, 50 }, { 4, 8, 20 }, { 10, 8, 24 }),
		T(0.02, "out", { -18, 6, 4, 0, 0.5, 1.1, 1 }, { -72, 0, 6 }, { 118, 14, 12, 0, 30 }, { 104, 20, 20, 0, 30 }, { 74, 10, 14, 0, -50 }, { 62, 14, 26, 0, -50 }, { -46, 8 }),
		T(0.1, "io", { -26, 4, 5, 0, 0.7, 1.3, 1 }, { -80, 0, 8 }, { 128, 12, 6, 0, 30 }, { 112, 18, 12, 0, 30 }, { 84, 10, 8, 0, -50 }, { 70, 14, 18, 0, -50 }, { -50, 8 }),
		-- let go: still folded, legs and arms left behind by the hips
		T(0.17, "out", { 26, -10, 10, 0, 1, 0, 1 }, { -62, 8, 8 }, { 150, 22, 12, 0, 20 }, { 132, 30, 24, 0, 20 }, { 98, 14, 10, 0, -50 }, { 76, 20, 34, 0, -50 }, { -36, 16 }),
		T(0.34, "lin", { 372, -26, 16, 0, 2.4, 0, 1 }, { -62, 14, 10 }, { 160, 36, 22, 0, -20 }, { 124, 50, 36, 0, -20 }, { 84, 20, 40, 0, -50 }, { 100, 26, 70, 0, -50 }, { -20, -16 }),
		-- flat on the back, hard
		T(0.56, "lin", { 826, -18, 8, 0, -1.7, 0, 1 }, { -30, 8, 0 }, { 134, 60, 24, 0, -30 }, { 90, 70, 40, 0, -30 }, { 98, 18, 30, 0, -40 }, { 70, 22, 60, 0, -40 }, { -36, -16 }),
		T(0.64, "out", { 800, -20, 18, 0, 0.5, 0, 1 }, { 30, 14, 10 }, { 160, 40, 10, 0, -20 }, { 134, 56, 20, 0, -20 }, { -26, 16, 50, 0, -40 }, { 8, 20, 76, 0, -40 }, { 30, 18 }),
		-- and the back slides
		T(0.76, "in", { 808, -14, 8 }, { -8, 6, 4 }, { 140, 44, 12 }, { 110, 60, 20 }, { 46, 14, 30, 0, -30 }, { 66, 18, 50, 0, -30 }, { -20, 14 }),
		T(1.05, "out", { 822, -4, -6 }, { -20, -4, -4 }, { 96, 50, 20 }, { 80, 58, 30 }, { 72, 12, 40, 0, -30 }, { 90, 16, 80, 0, -30 }, { -34, -6 }),
		-- over the shoulder: one hand and one knee dig in
		T(1.22, "io", { 1046, 26, -10 }, { -30, 20, -6 }, { 88, 20, 10, 0, 40 }, { -40, 40, 40 }, { -20, 18, 84, 0, -10 }, { 84, 16, 118 }, { 26, -10 }),
		T(1.42, "out", { 1052, 24, -8 }, { -20, 16, -4 }, { 76, 22, 22, 0, 40 }, { -20, 36, 56 }, { -16, 16, 76, 0, -10 }, { 78, 14, 106 }, { 24, -6 }),
	},
}
return Acts
