--!nocheck
-- One moment of a seed, picture by picture:  lune run tests/hits/look.luau fight|trial <seed> <kind or move or -> <screen> <fighter> <from> <to> [seconds]
local process = require("@lune/process")
local a = process.args
local Fight = require("./fight")
local seed, who, from, to = tonumber(a[2]), tonumber(a[5]), tonumber(a[6]), tonumber(a[7])
local j, _, s = Fight.play(seed, { seconds = tonumber(a[8]) or 25, kind = if a[3] == "-" then nil else a[3] })
local scr = j.screens[tonumber(a[4])]
local n = 1
for _, f in scr.frames do
	while scr.events[n] and scr.events[n].t <= f.t do
		local x = scr.events[n]
		if x.t >= from and x.t <= to and (x.e.id == who or x.e.from == who or x.e.target == who) then
			local e = x.e
			print(string.format("   %.2f  %s %s id %s from %s lift %s stun %s combo %s v %s", x.t, e.type, tostring(e.move or ""), tostring(e.id), tostring(e.from), tostring(e.lift), tostring(e.stun), tostring(e.combo), if e.v then string.format("%.0f %.0f %.0f", e.v.x, e.v.y, e.v.z) else "-"))
		end
		n += 1
	end
	if f.t >= from and f.t <= to then
		local b = f.bodies[who]
		print(string.format("%.2f drawn %6.1f %5.1f %6.1f  real %6.1f %5.1f %6.1f  %-14s %-9s cam %s %.0f %.0f %.0f", f.t, b.x, b.y, b.z, b.rx, b.ry, b.rz, tostring(b.clip) .. " " .. string.format("%.1f", b.p or 0), tostring(b.state), if f.cam.shot then f.cam.shot.name else "-", f.cam.x, f.cam.y, f.cam.z))
	end
end
