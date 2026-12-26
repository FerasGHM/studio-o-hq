--!nocheck
-- Hands for the pretend players of roblox.luau: the local one through keys and the stick, the others as
-- messages from their machines. They walk up to the nearest opponent and use everything they have.
local Players = {}
local KEYS = { "E", "R", "C", "Q", "G", "One", "Two" }

-- Every message a player got from the match, newest last, and the fight they are in.
function Players.listen(w)
	w.said = {}
	w.heard = function(p, remote, kind, info)
		if remote == "Events" and p == w.me then for _, e in kind do if e.type == "respawn" then w.stood = (w.stood or 0) + 1 end end end
		if remote ~= "Match" then return end
		if kind == "seat" then local start = Players.last(w, p, "start"); if start then start.fighters[tostring(info.id)] = info end end
		w.said[p] = w.said[p] or {}
		table.insert(w.said[p], { kind = kind, info = info, t = w.t })
	end
end
function Players.last(w, p, kind)
	local list = w.said[p] or {}
	for i = #list, 1, -1 do if list[i].kind == kind then return list[i].info, list[i].t end end
	return nil
end
function Players.count(w, p, kind)
	local n = 0
	for _, m in w.said[p] or {} do if m.kind == kind then n += 1 end end
	return n
end

-- `skill` 0 = stands still, 1 = attacks all the time
function Players.play(w, p, rng, skill)
	local wait = 0
	local E = w.roblox.Enum
	w.each(function(dt)
		if skill == 0 or not p.Parent or not p.Character or not p.Character.Parent then return end
		local start = Players.last(w, p, "start")
		if not start then return end
		local me = start.fighters[tostring(start.you)]
		local root = p.Character.HumanoidRootPart
		local at, best, near = root.Position, nil, 1e9
		for _, f in start.fighters do
			if f.team ~= me.team and f.model and f.model.Parent then
				local d = (f.model.HumanoidRootPart.Position - at).Magnitude
				if d < near then best, near = f.model.HumanoidRootPart.Position, d end
			end
		end
		if not best then return end
		local to = (best - at) * w.roblox.Vector3.new(1, 0, 1)
		local dir = if to.Magnitude > 0.1 then to.Unit else w.roblox.Vector3.xAxis
		p.Character.Humanoid:Move(if near > 5 then dir else w.roblox.Vector3.zero)
		wait -= dt
		if p ~= w.me then
			w.says(p, "Steer", if near > 5 then dir.X else 0, if near > 5 then dir.Z else 0, dir.X, dir.Z)
		end
		if wait > 0 then return end
		wait = 0.18 + rng() * 0.2
		local roll = rng()
		if p == w.me then
			local uis = w.services.UserInputService
			local function key(k) uis.InputBegan:Fire({ UserInputType = E.UserInputType.Keyboard, KeyCode = E.KeyCode[k] }, false) end
			if near < 7 and roll < 0.55 then uis.InputBegan:Fire({ UserInputType = E.UserInputType.MouseButton1, KeyCode = E.KeyCode.World0 }, false)
			elseif roll < 0.62 then
				key("F")
				w.task.delay(0.4, function() uis.InputEnded:Fire({ UserInputType = E.UserInputType.Keyboard, KeyCode = E.KeyCode.F }, false) end)
			elseif roll < 0.65 then key("T")
			else key(KEYS[1 + math.floor(rng() * #KEYS)]) end
		elseif near < 7 and roll < 0.6 then w.says(p, "Press", "strike", true)
		elseif roll < 0.9 then w.says(p, "Press", "skill", 1 + math.floor(rng() * 3))
		elseif roll < 0.95 then w.says(p, "Press", "ult", true)
		else w.says(p, "Press", "dash", true) end
	end)
end
function Players.dice(seed)
	local s = seed * 7919 + 1
	return function() s = s * 48271 % 2147483647; return s / 2147483647 end
end
return Players
