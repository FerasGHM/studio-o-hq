--!strict
-- The Fire temple, played by bot players.  lune run tests/story/run_fire.luau [Fire3]
require("./read").temple("Fire", require("../../src/shared/content/Chapters/Fire") :: any, require("@lune/process").args[1])
