--!nocheck
-- Writes everything the shop sells as Roblox needs it, most important first, and each item's picture as shapes
-- for icons.cjs. From the game folder:
--   lune run tools/products/list <folder for the shapes>   ->  tools/products/list.json
--   node tools/products/icons.cjs <that folder> tools/products/icons
local fs, process, serde, rbx = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local Stand = require("../../tests/shop/stand")
local Rules = require("../../src/shared/content/Market")
local Looks = require("../../src/shared/content/Looks")
local shapes = process.args[1]
fs.writeDir(shapes)

local SAYS = {
	theme = "A new look and sound for every %s move. It hits exactly the same.", finisher = "Plays when you win a match. For looks only.", pose = "Your pose on the result screen when you win.",
	emote = "An emote for the lobby and after a match.", trail = "Follows you in the lobby and shows behind your dashes.",
	vip = "Gold name tag and crown, 20% more Essence from every match, 8 emotes on the wheel instead of 4, and the Gold Koi trail. Nothing that changes a fight.",
	boost = "Matches pay double Essence for one hour. The hour only runs during matches.",
	essence = "Essence buys skills, ultimates and elements. It can also be earned by playing.",
}
local FIRST = { "vip", "essence500", "essence1200", "essence3000", "essence7000", "boost" }
for _, l in { Looks.LIMITED, Looks.PICKS } do for _, id in l do table.insert(FIRST, id) end end
local order, twice = {}, {}
for _, i in Rules.Items do
	if not i.off and (Rules.current(i) or process.args[2] == "all") then table.insert(order, i) end
	twice[i.name] = (twice[i.name] or 0) + 1
end
local at = {}
for n, i in order do at[i] = table.find(FIRST, i.id) or 100 + n end
table.sort(order, function(a, b) return at[a] < at[b] end)

local s = Stand.new()
s.w.player.Character = s.body("Me", rbx.CFrame.new())
local Picture = s.w.load("client/looks/Picture")
local list = {}
for _, i in order do
	local kind, element = "", nil
	if i.look then kind, element = string.match(i.look.place, "^(%w+):?(%w*)$") end
	local says = SAYS[i.id] or (if i.look then string.format(SAYS[kind], element) else SAYS.essence)
	if i.look and i.look.limited then says ..= " A limited look, with its own purchase number." end
	table.insert(list, { id = i.id, kind = i.kind, name = if twice[i.name] > 1 then i.name .. (if kind == "pose" then " (win pose)" else " (emote)") else i.name, robux = i.robux, says = says, icon = i.id .. ".jpg" })

	local holder = s.w.make("Frame", i.id)
	holder.Parent = s.w.gui
	Picture.draw(holder, i, 512)
	s.pass(0.1)
	local tints = {}
	for _, k in holder:FindFirstChild("UIGradient").Color.Keypoints do table.insert(tints, { math.round(k.Value.R * 255), math.round(k.Value.G * 255), math.round(k.Value.B * 255) }) end
	local out = { tints = tints, lines = nil, faces = nil }
	local view = holder:FindFirstChild("Body")
	if view then
		-- The sides of each part that face the camera, lit from above.
		out.faces = {}
		local cam, light = view.CurrentCamera.CFrame, rbx.Vector3.new(-0.45, 0.75, -0.6).Unit
		for _, p in view:GetDescendants() do
			if not p:IsA("BasePart") or p.Transparency == 1 then continue end
			for _, f in { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } } do
				local n = rbx.Vector3.new(f[1], f[2], f[3])
				local u = if f[1] ~= 0 then rbx.Vector3.new(0, 1, 0) else rbx.Vector3.new(1, 0, 0)
				local v = n:Cross(u)
				local mid = p.CFrame * (n * p.Size / 2)
				local out_ = p.CFrame:VectorToWorldSpace(n)
				if out_:Dot(cam.Position - mid) <= 0 then continue end
				local points = {}
				for _, c in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
					local q = cam:PointToObjectSpace(p.CFrame * ((n + u * c[1] + v * c[2]) * p.Size / 2))
					local k = 1 / (-q.Z * math.tan(math.rad(20)))
					table.insert(points, { q.X * k, -q.Y * k })
				end
				local lit = 0.62 + 0.45 * math.max(0, out_:Dot(light))
				table.insert(out.faces, { far = (cam.Position - mid).Magnitude, points = points, color = { p.Color.R * 255 * lit, p.Color.G * 255 * lit, p.Color.B * 255 * lit } })
			end
		end
	else
		out.lines = s.w.load("client/common/Icon").SHAPES["Shop" .. Picture.FACE[i.id][1]]
	end
	fs.writeFile(shapes .. "/" .. i.id .. ".json", serde.encode("json", out))
end
fs.writeFile("tools/products/list.json", serde.encode("json", list, true))
print(#list .. " items")
