--!strict
-- The Lobby place. Owner: lobby (stream 6). Matchmaking plugs in through queue/Queue,
-- the story and the Guardian Fights through their gates.
local Server = script.Parent.Parent
local Boot = require(Server.common.Boot)
local Queue = require(script.Parent.queue.Queue)
local Chapters = require(Server.story.gate.Gate)
local Guardians = require(Server.story.guardians.gate.Gate)

Queue.start()
Chapters.start(Queue.party)
Guardians.start(Queue.party)
Boot.start({ joined = Queue.joined, leaving = Queue.leave })
