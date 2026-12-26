--!nocheck
-- Chapters through the real server and screens: see whole.luau. Without a name, the short ones.
local process = require("@lune/process")
local run = require("./whole")
if process.args[1] then run(process.args[1]) else run("Shapes", "Picks", "Trial", "Prologue", "Ash1") end
