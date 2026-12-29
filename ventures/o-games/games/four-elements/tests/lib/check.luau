--!strict
-- One way to report for every test file: Check.that(name, ok, detail?) ... Check.done()
local process = require("@lune/process")
local Check = { passed = 0, failed = 0 }
function Check.that(name: string, ok: boolean, detail: any?)
	if ok then Check.passed += 1 else Check.failed += 1 end
	print((if ok then "ok    " else "FAIL  ") .. name .. (if detail ~= nil then "  [" .. tostring(detail) .. "]" else ""))
end
function Check.done()
	print(string.format("%d passed, %d failed", Check.passed, Check.failed))
	process.exit(if Check.failed > 0 then 1 else 0)
end
return Check
