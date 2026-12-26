--!strict
-- Headless tests of the story stream. Add checks here; every file named run*.luau in tests/ runs on each push.
local C = require("../lib/check")
C.that("story has a place for its tests", true)
C.done()
