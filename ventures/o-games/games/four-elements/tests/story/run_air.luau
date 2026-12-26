--!strict
-- The Air temple, played by bot players.  lune run tests/story/run_air.luau [Air3]
require("./read").temple("Air", require("../../src/shared/content/Chapters/Air") :: any, require("@lune/process").args[1])
