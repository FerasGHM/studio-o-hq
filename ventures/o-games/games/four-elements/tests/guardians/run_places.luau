--!strict
-- Every Guardian has a body that builds, a pose for each attack, and an arena that builds with free places to
-- stand. Run: lune run tests/guardians/run_places.luau
local C = require("../lib/check")
local Place = require("../story/place")
local Build = require("../../src/shared/content/Guardians/Build")
for _, id in { "EmberFox", "FrostStag", "SandWyrm", "ThunderRoc" } do
	local body = (require("../../src/client/story/bosses/" .. id) :: any).creature
	local missing = {}
	for _, players in { 1, 4 } do
		for _, p in Build.def(id, "Legend", players).phases do
			for _, a in p.attacks do
				local pose = (a :: any).pose or a.id
				if not body.poses[pose] and not table.find(missing, pose) then table.insert(missing, pose) end
			end
		end
	end
	for _, mode in { "rest", "show", "open", "shift", "dead" } do if not body.poses[mode] then table.insert(missing, mode) end end
	C.that(id .. ": a pose for every attack " .. table.concat(missing, " "), #missing == 0)
	local broken = {}
	for pose in body.poses do
		local ok, why = pcall(Place.creature, body, pose, 0.2)
		if not ok then table.insert(broken, pose .. ": " .. tostring(why)) end
	end
	C.that(id .. ": every pose builds " .. table.concat(broken, " "), #broken == 0)
	local place = Build.place(id)
	local bad, k = Place.check(place)
	C.that(id .. ": the arena builds and its starts are free " .. table.concat(bad, " "), #bad == 0)
	-- Nothing solid may stand inside the ring: the fight's rules know no obstacles.
	local inside = 0
	for _, p in if k then k.model:GetDescendants() else {} do
		if p:IsA("BasePart") and p.CanCollide and p.Transparency < 1 and math.sqrt(p.CFrame.Position.X ^ 2 + p.CFrame.Position.Z ^ 2) < 57 then inside += 1 end
	end
	C.that(id .. ": nothing to bump into inside", k ~= nil and inside == 0)
	for _, i in place.islands or {} do C.that("island " .. i.n .. " can sink", k.model:FindFirstChild("Island" .. i.n) ~= nil) end
end
C.done()
