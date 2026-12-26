--!strict
-- The Lobby place. Owner: lobby (stream 6). Matchmaking plugs in through queue/Queue.
local Server = script.Parent.Parent
local Boot = require(Server.common.Boot)
local Queue = require(script.Parent.queue.Queue)

Queue.start()
Boot.start({ leaving = Queue.leave })
