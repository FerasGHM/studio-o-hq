local Fire = require("../../src/shared/content/Chapters/Fire") :: any
for _, c in Fire do
	if not c.solids or c.ground then continue end
	print(c.id, #c.solids)
	for i, s in c.solids do if s.w > 12 or s.d > 12 then print(string.format("  %d  x %.0f y %.0f z %.0f  w %.0f d %.0f", i, s.x, s.y, s.z, s.w, s.d)) end end
end
