--!strict
-- Headless tests of the shop stream. Add checks here; every file named run*.luau in tests/ runs on each push.
local C = require("../lib/check")
C.that("shop has a place for its tests", true)
C.done()
