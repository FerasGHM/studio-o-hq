--!strict
-- The key pose every act is written in. Same numbers as Acts.T and Clips.K:
-- T(time, ease, root, waist, right arm, left arm, right leg, left leg, neck?)
--   root { pitch, yaw, roll, x, y, z, off }, waist { pitch, yaw, roll },
--   arm { raise, out, bend, twist, wrist }, leg { raise, out, bend, twist, ankle }.
-- Time is in seconds around contact (0). Eases: lin, in, out, io, snap.
local function fill(v: { number }?, n: number): { number }
	local o = table.create(n, 0)
	for i, x in v or {} do o[i] = x end
	return o
end
return function(t: number, ease: string, root: { number }, waist: { number }, ra: { number }, la: { number }, rl: { number }, ll: { number }, neck: { number }?): any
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
