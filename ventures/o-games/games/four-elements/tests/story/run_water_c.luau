--!strict
-- The Water temple, played by bot players: chapters 6 to 9. It is split into run_water, run_water_b and run_water_c, which run side by side.
--   lune run tests/story/run_water.luau [Water3]      any one chapter, 6 times
require("./read").temple("Water", require("../../src/shared/content/Chapters/Water") :: any, require("@lune/process").args[1], { 6, 9 })
