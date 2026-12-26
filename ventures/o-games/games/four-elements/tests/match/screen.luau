--!nocheck
-- Writes what is on the player's screen as a web page, so it can be looked at without Studio.
-- Used by looks.luau. Text widths and rounding differ a little from Roblox.
return function(w, wide, high)
	local raw = w.raw
	local out = {}
	local function n(v) return string.format("%.2f", v) end
	local function css(c, t) return string.format("rgba(%d,%d,%d,%.3f)", c.R * 255, c.G * 255, c.B * 255, 1 - (t or 0)) end
	local function esc(s) return (string.gsub(string.gsub(string.gsub(s, "&", "&amp;"), "<", "&lt;"), "\n", "<br>")) end
	local draw
	local function children(o, list)
		local kids = {}
		for i, c in o:GetChildren() do if c:IsA("GuiObject") then table.insert(kids, { c, i }) end end
		if list then table.sort(kids, function(a, b) local x, y = a[1].LayoutOrder, b[1].LayoutOrder; return if x ~= y then x < y else a[2] < b[2] end) end
		for _, k in kids do draw(k[1], list) end
	end
	function draw(o, inList)
		if not o.Visible then return end
		local function one(class) return o:FindFirstChildOfClass(class) end
		local corner, stroke, scale, pad, list, grad = one("UICorner"), one("UIStroke"), one("UIScale"), one("UIPadding"), one("UIListLayout"), one("UIGradient")
		local p, s, a = o.Position, o.Size, o.AnchorPoint
		local auto = o.AutomaticSize.Name
		local st = {}
		local function add(k, v) table.insert(st, k .. ":" .. v) end
		add("position", if inList then "relative" else "absolute")
		if not inList then add("left", "calc(" .. n(p.X.Scale * 100) .. "% + " .. n(p.X.Offset) .. "px)"); add("top", "calc(" .. n(p.Y.Scale * 100) .. "% + " .. n(p.Y.Offset) .. "px)") else add("flex-shrink", "0") end
		local function long(u) return if u.Scale == 0 then n(u.Offset) .. "px" else "calc(" .. n(u.Scale * 100) .. "% + " .. n(u.Offset) .. "px)" end
		local W, H = long(s.X), long(s.Y)
		if auto == "X" or auto == "XY" then add("min-width", W); add("width", "max-content") else add("width", W) end
		if auto == "Y" or auto == "XY" then add("min-height", H) else add("height", H) end
		local t = ""
		if not inList and (a.X ~= 0 or a.Y ~= 0) then t = "translate(" .. n(-a.X * 100) .. "%," .. n(-a.Y * 100) .. "%) " end
		if scale then t ..= "scale(" .. n(scale.Scale) .. ")" end
		if o.Rotation ~= 0 then t ..= " rotate(" .. n(o.Rotation) .. "deg)" end
		if t ~= "" then add("transform", t); add("transform-origin", if scale then n(a.X * 100) .. "% " .. n(a.Y * 100) .. "%" else "50% 50%") end
		if o.BackgroundTransparency < 1 then add("background", css(o.BackgroundColor3, o.BackgroundTransparency)) end
		if corner then add("border-radius", if corner.CornerRadius.Scale > 0 then n(math.min(50, corner.CornerRadius.Scale * 100)) .. "%" else n(corner.CornerRadius.Offset) .. "px") end
		local text = o:IsA("TextLabel") or o:IsA("TextButton")
		if stroke and stroke.Enabled ~= false then
			if text and stroke.ApplyStrokeMode.Name == "Contextual" then add("-webkit-text-stroke", n(stroke.Thickness) .. "px " .. css(stroke.Color, stroke.Transparency)); add("paint-order", "stroke fill")
			else add("box-shadow", "0 0 0 " .. n(stroke.Thickness) .. "px " .. css(stroke.Color, stroke.Transparency)) end
		end
		if pad then for _, k in { "Top", "Bottom", "Left", "Right" } do add("padding-" .. string.lower(k), n(pad["Padding" .. k].Offset) .. "px") end end
		if o.ClipsDescendants then add("overflow", "hidden") end
		add("z-index", tostring(o.ZIndex))
		if list then
			local across = list.FillDirection.Name == "Horizontal"
			local where = { Left = "flex-start", Center = "center", Right = "flex-end", Top = "flex-start", Bottom = "flex-end" }
			add("display", "flex"); add("flex-direction", if across then "row" else "column"); add("gap", n(list.Padding.Offset) .. "px")
			local x, y = where[list.HorizontalAlignment.Name], where[list.VerticalAlignment.Name]
			add("justify-content", if across then x else y); add("align-items", if across then y else x)
		end
		table.insert(out, '<div style="' .. table.concat(st, ";") .. '">')
		if text and o.Text ~= "" and o.TextTransparency < 1 then
			local where = { Left = "flex-start", Center = "center", Right = "flex-end", Top = "flex-start", Bottom = "flex-end" }
			local font = o.Font.Name
			local ts = {
				"position:absolute;inset:0;display:flex", "justify-content:" .. where[o.TextXAlignment.Name], "align-items:" .. where[o.TextYAlignment.Name], "text-align:" .. string.lower(o.TextXAlignment.Name),
				"color:" .. css(o.TextColor3, o.TextTransparency), "font-size:" .. n(o.TextSize * 0.86) .. "px", "line-height:1.1", "font-weight:" .. (if string.find(font, "Black") then "900" elseif string.find(font, "Bold") then "700" else "500"),
				"white-space:" .. (if o.TextWrapped then "normal" else "nowrap"),
			}
			if auto ~= "None" then ts[1] = "display:block" end
			if o.TextStrokeTransparency < 1 then table.insert(ts, "text-shadow:0 0 2px #000,0 0 2px #000") end
			table.insert(out, '<div style="' .. table.concat(ts, ";") .. '"><span>' .. esc(o.Text) .. "</span></div>")
		end
		children(o, list ~= nil)
		table.insert(out, "</div>")
	end
	local screens = {}
	for i, g in w.me.PlayerGui:GetChildren() do if g.ClassName == "ScreenGui" and g.Enabled then table.insert(screens, { g, i }) end end
	table.sort(screens, function(a, b) return if a[1].DisplayOrder ~= b[1].DisplayOrder then a[1].DisplayOrder < b[1].DisplayOrder else a[2] < b[2] end)
	for _, s in screens do
		table.insert(out, '<div style="position:absolute;inset:0">')
		children(s[1], false)
		table.insert(out, "</div>")
	end
	return string.format('<!doctype html><meta charset="utf-8"><style>*{box-sizing:border-box}body{margin:0;font-family:Montserrat,Poppins,Arial,sans-serif;background:linear-gradient(#a9cbe6 0 45%%,#7f9a5e 45%%);width:%dpx;height:%dpx;overflow:hidden;position:relative}</style>%s', wide, high, table.concat(out))
end
