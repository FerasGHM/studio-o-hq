--!strict
-- The Water temple, played by bot players.  lune run tests/story/run_water.luau [Water3]
require("./read").temple("Water", require("../../src/shared/content/Chapters/Water") :: any, require("@lune/process").args[1])
