--!strict
-- Every chapter of the story by its id, and which ones a player may enter. Pure.
local Types = require("../api/Types")
local Temples = require("../economy/Temples")
local Book = { ById = {} :: { [string]: any } }
for _, part in { require("../content/Chapters/Around"), require("../content/Chapters/Fire"), require("../content/Chapters/Water"), require("../content/Chapters/Earth"), require("../content/Chapters/Air") } :: { any } do
	for _, c in part do Book.ById[c.id] = c end
end
-- Their next chapters, and those they have cleared.
function Book.may(p: Types.Profile, id: string): boolean
	return Book.ById[id] ~= nil and (p.story.done[id] ~= nil or Temples.isNext(p, id))
end
-- Where this player starts a chapter: step and phase. They are kept in one number, step * 10 + phase.
function Book.from(p: Types.Profile, id: string): (number, number)
	local c = p.story.checkpoint
	if not c or c.chapter ~= id then return 1, 1 end
	local n = math.floor(c.phase / 10)
	if n < 1 or n > #Book.ById[id].steps then return 1, 1 end
	return n, math.max(1, c.phase % 10)
end
return Book
