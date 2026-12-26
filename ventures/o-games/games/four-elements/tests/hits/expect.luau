--!nocheck
-- What a player should see happen to a body, for every fight event that touches one. This is the
-- reference the judge holds each screen against. It is worked out from the rules (rules/Moves and the
-- velocity the rules give the body), never from the drawing code, so the two can disagree.
local Expect = {}
Expect.GRAVITY = 196.2
Expect.HOLD = 0.22 -- seconds a push is held on the ground (body/Push)

-- Poses that read as "I was hit".
Expect.HURT = { hurtR = true, hurtL = true, gut = true, launch = true, land = true, fly = true, lie = true, rise = true, broken = true, GustFold = true, TempestCaught = true }
-- Poses made for whoever one certain move hits; the judge fills this from the drawn acts, by these endings.
Expect.OWN = {}
Expect.WAY = {} -- seconds until such a pose has let the body go half of its throw
Expect.TAILS = { "Thrown", "Struck", "Caught", "Felled", "Flung", "Lifted", "Bumped", "Carried", "Cut", "Swallowed", "Stopped", "Folded" }
-- Poses that read as "I am moving fast on purpose".
Expect.MOVING = { dash = true, chase = true, EmberRush = true, EmberRushAir = true, CometDrive = true, CometDriveAir = true, Slipstream = true, Skystep = true, Firebird = true, Skybreaker = true, GustPalm = true, QuakeAir = true, Tempest = true, TempestCast = true }

-- `v`: the velocity the rules gave the body; `up`: it was off the ground.
-- flinch: a reaction pose. push: studs. lift: studs of height. fall: must end lying down. drive: must be driven down.
function Expect.hit(m, e, v, up)
	local vy = v and v.y or 0
	local flight = if vy > 4 then 2 * vy / Expect.GRAVITY elseif up then 0.3 else 0
	local flat = v and math.sqrt(v.x * v.x + v.z * v.z) or 0
	return {
		flinch = true,
		clips = if e.down then { fly = true, lie = true, GustFold = m == "GustPalm" } elseif e.lift > 24 then { launch = true, fly = true } else { hurtR = true, hurtL = true, gut = true, launch = true, GustFold = m == "GustPalm" },
		push = flat * math.max(Expect.HOLD, flight),
		lift = if vy > 0 then vy * vy / (2 * Expect.GRAVITY) else 0,
		fall = e.down == true,
		drive = vy < -30 and up,
	}
end

-- The reference as a table, one line for every strike, skill and ultimate.
function Expect.table(Moves)
	local out = { "| Move | On the ground | In the air |", "|---|---|---|" }
	local function says(m)
		if m.shape.kind == "none" then return "stance: " .. (({ counter = "the attacker is knocked down", shell = "the blow is absorbed, the bubble bursts", deflect = "the attacker is pushed back, a projectile turns round" })[m.defend] or "") end
		local t = {}
		local vy = m.lift
		local high = if vy > 0 then vy * vy / (2 * Expect.GRAVITY) else 0
		local long = math.abs(m.push) * math.max(Expect.HOLD, if vy > 4 then 2 * vy / Expect.GRAVITY else 0)
		if m.cine then table.insert(t, "held for a " .. m.cine.time .. " s scene, struck " .. #m.cine.beats .. " times, then") end
		table.insert(t, if m.knockdown then "knocked off the feet" elseif vy >= 44 then "launched" elseif m.damage >= 9 then "folds over (stagger)" else "flinches")
		if high >= 1 then table.insert(t, string.format("%.0f studs up", high)) elseif vy < -30 then table.insert(t, "driven into the ground") end
		if long >= 2 then table.insert(t, string.format("%.0f studs %s", long, if m.push < 0 then "towards the attacker" else "away")) end
		table.insert(t, if m.knockdown then "lies down, gets up" else string.format("held %.2f s", m.stun))
		return table.concat(t, ", ")
	end
	local function line(m)
		local air = Moves.resolve(m, true)
		table.insert(out, string.format("| %s %s | %s | %s |", m.element, m.name, says(m), if air == m then "the same" else says(air)))
	end
	for _, e in Moves.ELEMENTS do
		for _, m in Moves.Strikes[e] do line(m) end
		for _, m in Moves.Skills[e] do line(m) end
		for _, m in Moves.Ultimates[e] do line(m) end
	end
	return table.concat(out, "\n")
end
return Expect
