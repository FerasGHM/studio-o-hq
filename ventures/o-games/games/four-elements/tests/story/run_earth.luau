--!strict
-- The Earth temple, played by bot players.  lune run tests/story/run_earth.luau [Earth3]
require("./read").temple("Earth", require("../../src/shared/content/Chapters/Earth") :: any, require("@lune/process").args[1])
