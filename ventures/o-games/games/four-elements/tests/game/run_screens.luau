-- A new player who starts with Air and does everything by pressing what is on the real screens, from the first
-- join to the end of the finale. Any error on their device or a server fails it. Another element: name it.
local process = require("@lune/process")
require("./whole")(process.args[1] or "Air", 53, require("./hand"))
