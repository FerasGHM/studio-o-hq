--!strict
-- Headless tests of the match stream. Add checks here; every file named run*.luau in tests/ runs on each push.
local C = require("../lib/check")
C.that("match has a place for its tests", true)
C.done()
