--!nocheck
local P = require("./world")
local s = P.open({ chapter = "Prologue" })
s.w.run(14)
for _, e in s.w.errors do print("ERR", e) end
for _, e in s.w.warnings do print("WARN", e) end
for k, v in s.said do print(k, v) end
print(s.now and s.now.n, s.now and s.now.t)
for id, f in (s.now and s.now.fight.fighters or {}) do print(id, f.x, f.y, f.z, f.hp, f.state) end
