--!strict
-- Signs over heads. With more than one opponent every other fighter shows a name and a health bar
-- (blue = your side, red = against you); the one you face has an arrow, gold while you hold the lock.
local K = require(game:GetService("ReplicatedStorage").Shared.content.FightRules)
local Hud = require(script.Parent.Hud)
local Ui = require(script.Parent.Ui)
local Marks = {}
type Mark = { gui: BillboardGui, fill: Frame, name: TextLabel, arrow: Frame, tint: Color3, max: number }
local marks: { [number]: Mark } = {}
local match: any = nil

function Marks.join(f: any)
	if not match or f.id == match.you or not match.many or not f.model then return end
	local root = f.model:FindFirstChild("HumanoidRootPart")
	if not root then return end
	local tint = if f.team == match.fighters[match.you].team then Hud.MATE else Hud.ENEMY
	local g = Ui.make("BillboardGui", root, { Name = "Mark", Size = UDim2.fromOffset(92, 38), StudsOffsetWorldSpace = Vector3.new(0, 4.6, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 260 })
	local name = Ui.text(g, f.name, 12, { Position = UDim2.fromOffset(0, 0), Size = UDim2.new(1, 0, 0, 14), TextStrokeTransparency = 0.4, TextColor3 = tint:Lerp(Color3.new(1, 1, 1), 0.4), TextTruncate = Enum.TextTruncate.AtEnd, TextWrapped = false })
	local back = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 16), Size = UDim2.fromOffset(64, 7), BackgroundColor3 = Ui.INK, BackgroundTransparency = 0.25 })
	Ui.round(back, 4)
	local fill = Ui.make("Frame", back, { Size = UDim2.fromScale(1, 1), BackgroundColor3 = tint })
	Ui.round(fill, 4)
	-- A small square stood on its corner reads as an arrow at this size.
	local arrow = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 31), Size = UDim2.fromOffset(9, 9), Rotation = 45, BackgroundColor3 = Ui.PAPER, Visible = false })
	Ui.line(arrow, Ui.INK, 1.5)
	marks[f.id] = { gui = g, fill = fill, name = name, arrow = arrow, tint = tint, max = f.maxHp or K.HP }
end
function Marks.leave(id: number)
	local m = marks[id]
	if m then m.gui:Destroy(); marks[id] = nil end
end
function Marks.open(info: any)
	Marks.close()
	match = info
	match.many = match.mode == "2v2" or match.mode == "3v3" or match.mode == "brawl"
	for _, f in info.fighters do Marks.join(f) end
end
function Marks.close()
	for id in marks do Marks.leave(id) end
	match = nil
end
function Marks.target(id: number?, locked: boolean)
	for i, m in marks do
		m.arrow.Visible = i == id
		m.arrow.BackgroundColor3 = if locked then Ui.GOLD else Ui.PAPER
	end
end
function Marks.down(id: number, down: boolean)
	local m = marks[id]
	if m then m.gui.Enabled = not down end
end
function Marks.snapshot(s: any)
	for id, m in marks do
		local x = s[id]
		if not x then continue end
		m.fill.Size = UDim2.fromScale(math.clamp(x.hp / m.max, 0, 1), 1)
		-- Pale while nobody can hurt them.
		m.fill.BackgroundColor3 = if x.safe then Ui.PAPER else m.tint
	end
end
return Marks
