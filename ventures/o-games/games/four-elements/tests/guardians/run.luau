--!strict
-- Headless tests of the guardians stream. Add checks here; every file named run*.luau in tests/ runs on each push.
local C = require("../lib/check")
C.that("guardians has a place for its tests", true)
C.done()
