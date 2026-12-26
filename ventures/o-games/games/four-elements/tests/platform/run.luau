--!strict
-- Headless tests of the platform stream. Add checks here; every file named run*.luau in tests/ runs on each push.
local C = require("../lib/check")
C.that("platform has a place for its tests", true)
C.done()
