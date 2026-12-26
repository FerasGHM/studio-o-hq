--!nocheck
-- Writes every act and clip as JSON, for sheet.cjs (pose sheets without Studio).
--   lune run tools/poses/dump.luau > /tmp/poses.json
local serde = require("@lune/serde")
local Acts = require("../../src/client/fx/Acts")
local Clips = require("../../src/client/fx/Clips")
local acts, clips = {}, {}
for name, a in Acts.All do
	acts[name] = { keys = a.keys, melt = a.melt, over = a.over, stop = a.stop, foe = a.foe, way = a.way, spin = a.spin, loose = a.loose }
end
for name, c in Clips.Moves do clips[name] = { keys = c.keys, out = c.out, spin = c.spin, floor = c.floor } end
local stance = {}
for e, k in Clips.Stance do stance[e] = k end
print(serde.encode("json", { acts = acts, clips = clips, stance = stance, guard = Clips.Guard }))
