local Host = require("./host")
local Fire = require("../../src/shared/content/Chapters/Fire") :: any
local args = require("@lune/process").args
for _, c in Fire do
	if c.id ~= args[1] then continue end
	local st = c.steps[tonumber(args[2])]
	if st.route then for i, p in st.route do print("route", i, p.x, p.y, p.z) end end
	local h = Host.chapter(c, { seed = 1, level = 4.5, rank = 2, from = tonumber(args[2]), kit = Host.kit("Water","Air"), memory = {} })
	local last = 0
	h:run(tonumber(args[3]) or 10, function()
		local me = h.players[1]
		if h.t - last > 0.15 then last = h.t; local i = h.inputs[me.id] or {}; print(string.format("%.2f %.1f,%.1f,%.1f %s mv %.1f,%.1f %s chase %.0f", h.t, me.x, me.y, me.z, me.state, i.moveX or 0, i.moveZ or 0, i.jump and "J" or "", h.stage.chase)) end
		return false end)
end
