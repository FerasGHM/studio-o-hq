--!strict
-- The Story place: chapters and Guardian Fights. Owner: story framework (stream 9).
-- Travel.ticket() says which chapter or Guardian to run; kind "guardian" goes to guardians/Guardians.
local Server = script.Parent.Parent
local Boot = require(Server.common.Boot)
local Travel = require(Server.common.Travel)
local Guardians = require(script.Parent.guardians.Guardians)

Boot.start({})
local ticket = Travel.ticket()
if ticket and ticket.kind == "guardian" then Guardians.run(ticket) end
