--!nocheck
-- What the victim of every move must visibly do:  lune run tests/hits/table.luau > tests/hits/EXPECT.md
local Expect = require("./expect")
local World = require("../match/roblox")
print(Expect.table(World.new({}).server.load("shared/rules/Moves")))
