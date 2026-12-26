--!strict
-- Test controls. Built in only by test.project.json; the release build does not contain this file.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Profile = require(Shared.economy.Profile)
local Economy = require(Shared.economy.Economy)
local Skills = require(Shared.content.Skills)
local Fight = require(Shared.rules.Fight)

return function(host: { Data: any, matchOf: { [Player]: any } })
	local dev = Instance.new("BindableFunction")
	dev.Name = "Dev"
	local actionsRef: any = {}
	local actions: { [string]: (any, Player, any) -> any } = {
		-- Everything unlocked, 100,000 Essence. value = { set, set } or nil for Fire and Water.
		max = function(value, p)
			local full = Profile.new("Fire") :: any
			for _, e in Profile.ELEMENTS do Economy.give(full, "element:" .. e) end
			for _, x in Skills.List do Economy.give(full, "skill:" .. x.id) end
			for _, x in Skills.Ultimates do Economy.give(full, "ult:" .. x.id) end
			Economy.give(full, "slot:2")
			full.essence, full.fights = 100000, 100
			full.learned = { fight = true, swap = true }
			Economy.saveSet(full, 2, { skills = { "TideWhip", "Geyser", "Undertow" }, ult = "GreatWave", lead = "Water" })
			for i, set in value or {} do Economy.saveSet(full, i, set) end
			if not host.Data.create(p, full) then host.Data.change(p, function(d: any) for k, v in full do d[k] = v end end) end
			return true
		end,
		state = function(_, _, m)
			local out = {}
			for i, f in m.fight.fighters do
				out[i] = { hp = f.hp, state = f.state, energy = f.energy, ult = f.ult, element = f.element, x = f.x, y = f.y, z = f.z, combo = f.comboHits, move = if f.move then f.move.id else "" }
			end
			return out
		end,
		-- The bot stands still, or holds guard, facing you.
		dummy = function(value, _, m)
			for _, e in m.entries do
				if e.brain then
					e.brain.input = function(_, fight, f)
						local foe = m:foe(f.id)
						local o = if foe then fight.fighters[foe] else f
						local dx, dz = o.x - f.x, o.z - f.z
						local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
						return { moveX = 0, moveZ = 0, faceX = dx / d, faceZ = dz / d, guard = value == "guard" }
					end
				end
			end
			return true
		end,
		-- The bot walks up and strikes every `value` seconds. Guard is raised for you just in time, or never.
		spar = function(value, p, m)
			local every, parry = value[1], value[2]
			local last, up = os.clock(), false
			for i, e in m.entries do
				if e.brain then
					e.brain.input = function(_, fight, f)
						local foe = m:foe(f.id)
						local o = if foe then fight.fighters[foe] else f
						local dx, dz = o.x - f.x, o.z - f.z
						local d = math.max(0.1, math.sqrt(dx * dx + dz * dz))
						if parry then
							local want = f.state == "startup" and f.t > 0.02
							if want ~= up then up = want; m:press(p, "guard", want) end
						end
						local hit = os.clock() - last > every
						if hit then last = os.clock() end
						return { moveX = if d > 5 then dx / d else 0, moveZ = if d > 5 then dz / d else 0, faceX = dx / d, faceZ = dz / d, strike = hit }
					end
				end
			end
			return true
		end,
		-- Full bars, neutral states, clean ground.
		fill = function(_, _, m)
			local K = Fight.K
			for _, f in m.fight.fighters do
				if f.gone then continue end
				f.hp, f.energy, f.guard, f.ult, f.state, f.invuln, f.move, f.dashCd, f.swapCd, f.escapeCd = f.maxHp or K.HP, K.ENERGY, K.GUARD, 100, "idle", 0, nil, 0, 0, 0
				f.comboHits, f.comboTime, f.comboDmg, f.air, f.ultSafe, f.cine = 0, 0, 0, 0, 0, nil
				table.clear(f.comboSkills)
				table.clear(f.cds)
			end
			return true
		end,
		element = function(value, _, m) m.fight.fighters[1].element = value; return true end,
		-- value = { skill or ultimate id, button 1 to 3 }: into the set in use of the first fighter
		take = function(value, _, m)
			local f = m.fight.fighters[1]
			local sets = table.clone(f.sets)
			local set = table.clone(sets[f.set])
			if Skills.UltById[value[1]] then set.ult = value[1]
			else set.skills = table.clone(set.skills); set.skills[value[2] or 1] = value[1] end
			sets[f.set], f.sets = set, sets
			return true
		end,
		place = function(value, _, m)
			for _, e in m.entries do
				if e.brain then
					local at = m.origin + Vector3.new(value[1], 3.1, value[2])
					e.model:PivotTo(CFrame.lookAt(at, at + Vector3.new(-1, 0, 0)))
					e.model.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
				end
			end
			return true
		end,
		press = function(value, p, m) m:press(p, value[1], value[2]) return true end,
		-- Perform one move on a still target and measure what happened.
		-- value = { element, "strike" | "ult" | ultimate id | skill id, distance, airborne }
		try = function(value, p, m)
			local e, what, dist, air = value[1], value[2], value[3], value[4]
			local fight = m.fight
			local me, foe = fight.fighters[1], fight.fighters[2]
			actionsRef.fill(nil, p, m)
			for _, c in m.arena.cells do c.fire, c.steam, c.dust, c.mud, c.wall = 0, 0, 0, 0, 0; c.wet = if c.base == "Pool" then 1 else 0; if c.base == "Grass" then c.fuel = 1 end end
			for i in m.arena.cells do m.arena.dirty[i] = true end
			me.element = e
			local char = p.Character :: Model
			local at = m.origin + Vector3.new(-dist / 2, if air then 12 else 3.1, 0)
			char:PivotTo(CFrame.lookAt(at, at + Vector3.new(1, 0, 0)));
			(char :: any).HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
			actionsRef.place({ dist / 2, 0 }, p, m)
			task.wait(if air then 0.12 else 0.5)
			if what == "strike" then m:press(p, "strike", true)
			elseif what == "ult" or Skills.UltById[what] then
				actionsRef.take({ if what == "ult" then Skills.of("ult", e, "basic")[1] else what }, p, m)
				m:press(p, "ult", true)
			else actionsRef.take({ what, 1 }, p, m); m:press(p, "skill", 1) end
			local x0, fx0, seen, foeSeen, peak, myPeak, walls, name = me.x, foe.x, {}, {}, 0, 0, 0, ""
			for _ = 1, 100 do
				task.wait()
				if seen[#seen] ~= me.state then table.insert(seen, me.state) end
				if foeSeen[#foeSeen] ~= foe.state then table.insert(foeSeen, foe.state) end
				if me.move then name = me.move.name end
				peak, myPeak = math.max(peak, foe.y), math.max(myPeak, me.y)
				if #seen > 1 and me.state == "idle" and foe.state == "idle" then break end
			end
			local n = { fire = 0, steam = 0, mud = 0, dust = 0, wet = 0, wall = 0 }
			for _, c in m.arena.cells do for k in n do if (c :: any)[k] > 0.05 and not (k == "wet" and c.base == "Pool") then n[k] += 1 end end end
			local ground = {}
			for k, v in n do if v > 0 then table.insert(ground, k .. v) end end
			return string.format("%-7s %-13s %-13s me %-34s foe %-28s dmg %4.1f up %4.1f push %5.1f moved %5.1f  %s", e, what, name, table.concat(seen, ">"), table.concat(foeSeen, ">"), (foe.maxHp or Fight.K.HP) - foe.hp, peak, foe.x - fx0, me.x - x0, table.concat(ground, " "))
		end,
		hp = function(value, _, m) for i, v in value do m.fight.fighters[i].hp = v end return true end,
	}
	for k, v in actions do actionsRef[k] = v end
	dev.OnInvoke = function(what: string, value: any)
		local p = Players:GetPlayers()[1]
		local m = host.matchOf[p]
		if what ~= "max" and not m then return nil end
		return actions[what](value, p, m)
	end
	dev.Parent = game:GetService("ServerStorage")
end
