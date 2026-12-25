local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local bad = 0
for _, d in { "src/shared", "src/server", "src/client", "src/dev", "tests" } do
	for _, f in fs.readDir(d) do
		local ok, err = pcall(luau.compile, fs.readFile(d .. "/" .. f))
		if not ok then bad += 1; print(d .. "/" .. f, err) end
	end
end
print(bad .. " files with syntax errors")
process.exit(math.min(bad, 1))
