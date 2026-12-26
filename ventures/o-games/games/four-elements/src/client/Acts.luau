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
	stop = 0.1, foe = "GustFold", melt = 0.72, over = 0.4,
	keys = {
		T(-0.55, "out", { 4, -96, -8, 0, 0, 0.7 }, { -26, -46, 6 }, { -44, 26, 122, 0, -80 }, { 104, -22, 16, 0, -40 }, { 2, 26, 74 }, { 64, 14, 104 }, { 6, 20 }),
		T(-0.3, "io", { 2, -112, -11, 0, 0, 0.9 }, { -32, -54, 8 }, { -56, 24, 134, 0, -86 }, { 112, -30, 10, 0, -50 }, { 6, 28, 88 }, { 70, 16, 116 }, { 8, 24 }),
		T(0, "snap", { -40, 84, 10, 0, 0, -1.9 }, { -14, 40, -4 }, { 92, 2, 0, 0, 88 }, { -84, 30, 6, 0, -50 }, { -84, 10, 2 }, { 96, 6, 92 }, { -6, 0 }),
		-- past the mark: the shoulder follows the palm
		T(0.09, "out", { -48, 104, 14, 0, 0, -2.5 }, { -18, 52, -6 }, { 88, -14, 0, 0, 70 }, { -98, 40, 14, 0, -40 }, { -88, 12, 6 }, { 100, 6, 102 }, { -10, -6 }),
		T(0.3, "io", { -40, 90, 10, 0, 0, -2.2 }, { -12, 40, -4 }, { 94, -4, 6, 0, 80 }, { -78, 34, 18, 0, -40 }, { -82, 12, 8 }, { 94, 6, 96 }, { -6, 0 }),
		T(0.72, "io", { -34, 82, 8, 0, 0, -2 }, { -8, 34, -2 }, { 90, 0, 12, 0, 74 }, { -66, 32, 26, 0, -34 }, { -76, 12, 12 }, { 88, 6, 92 }, { -4, 4 }),
	},
}
-- Folds round the palm, is carried off it backwards, turns over once, bounces and slides.
A.GustFold = {
	melt = 0.86, over = 0.3, loose = 0.8,
	keys = {
		T(-0.05, "lin", { 0, 10, 0 }, { 0, 0 }, { 40, 14, 50 }, { 40, 14, 50 }, { 4, 8, 20 }, { 10, 8, 24 }),
		T(0.02, "out", { -18, 6, 4, 0, 0.5, 1.1, 1 }, { -72, 0, 6 }, { 118, 14, 12, 0, 30 }, { 104, 20, 20, 0, 30 }, { 74, 10, 14, 0, -50 }, { 62, 14, 26, 0, -50 }, { -46, 8 }),
		T(0.1, "io", { -26, 4, 5, 0, 0.7, 1.3, 1 }, { -80, 0, 8 }, { 128, 12, 6, 0, 30 }, { 112, 18, 12, 0, 30 }, { 84, 10, 8, 0, -50 }, { 70, 14, 18, 0, -50 }, { -50, 8 }),
		-- let go: legs and arms are left behind by the hips
		T(0.2, "out", { 34, -14, 12, 0, 1.6, 0, 1 }, { -44, 10, 10 }, { 150, 26, 14, 0, 20 }, { 128, 36, 30, 0, 20 }, { 96, 16, 12, 0, -50 }, { 70, 22, 40, 0, -50 }, { -30, 20 }),
		T(0.36, "lin", { 168, -30, 20, 0, 1.3, 0, 1 }, { 16, 16, 12 }, { 168, 40, 22, 0, -20 }, { 120, 60, 36, 0, -20 }, { 30, 20, 50, 0, -50 }, { 66, 26, 84, 0, -50 }, { 26, -20 }),
		-- the shoulders hit first
		T(0.47, "in", { 262, -38, 12, 0, -0.5, 0, 0 }, { -30, 8, 0 }, { 120, 70, 30, 0, -30 }, { 70, 74, 40, 0, -30 }, { 92, 18, 40, 0, -40 }, { 60, 22, 70, 0, -40 }, { -30, -20 }),
		T(0.6, "out", { 330, -30, -8, 0, 0.9, 0, 1 }, { -38, -10, -6 }, { 60, 44, 70 }, { 40, 40, 80 }, { 60, 16, 110, 0, -30 }, { 30, 20, 96, 0, -30 }, { -16, 0 }),
		-- one hand and one knee dig in
		T(0.72, "in", { 326, 34, -10, 0, 0, 0, 0 }, { -26, 20, -6 }, { 84, 20, 14, 0, 40 }, { -40, 40, 40 }, { -20, 18, 84, 0, -10 }, { 84, 16, 118 }, { 26, -10 }),
		T(0.86, "out", { 332, 30, -8 }, { -20, 16, -4 }, { 76, 22, 22, 0, 40 }, { -20, 36, 56 }, { -16, 16, 76, 0, -10 }, { 78, 14, 106 }, { 24, -6 }),
	},
}
return Acts
