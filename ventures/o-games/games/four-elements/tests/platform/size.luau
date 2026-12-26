--!nocheck
-- About how many bytes Roblox needs to send a value: 9 for a number, 2 for true or false, 2 and its letters
-- for text, 2 for a table and everything in it. An estimate; Roblox does not publish it.
--   size(value)   size.all(...)
local Size = {}
local function size(v)
	local t = typeof(v)
	if t == "number" then return 9 elseif t == "boolean" then return 2 elseif t == "string" then return 2 + #v
	elseif t == "buffer" then return 3 + buffer.len(v) elseif t == "nil" then return 1
	elseif t == "Vector3" then return 13
	elseif t == "table" and not getmetatable(v) then
		local n, list = 2, #v
		for k, x in v do n += size(x) + (if type(k) == "number" and k <= list then 0 else size(k)) end
		return n
	end
	return 5 -- a reference to an instance
end
function Size.all(...) local n = 0; for i = 1, select("#", ...) do n += size((select(i, ...))) end; return n end
return setmetatable(Size, { __call = function(_, v) return size(v) end })
