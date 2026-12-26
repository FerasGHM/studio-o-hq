--!strict
-- Validators for anything a client sends. Pure, so every remote's rules can be tested headlessly.
local Check = {}
export type Test = (any) -> boolean

function Check.text(max: number): Test
	return function(v) return type(v) == "string" and #v > 0 and #v <= max end
end
function Check.number(low: number, high: number): Test
	return function(v) return type(v) == "number" and v == v and v >= low and v <= high end
end
function Check.whole(low: number, high: number): Test
	local fits = Check.number(low, high)
	return function(v) return fits(v) and v % 1 == 0 end
end
function Check.bool(v: any): boolean return type(v) == "boolean" end
function Check.none(v: any): boolean return v == nil end
function Check.maybe(t: Test): Test
	return function(v) return v == nil or t(v) end
end
function Check.any(...: Test): Test
	local tests = { ... }
	return function(v)
		for _, t in tests do if t(v) then return true end end
		return false
	end
end
function Check.one(...: string): Test
	local allowed = {}
	for _, s in { ... } do allowed[s] = true end
	return function(v) return type(v) == "string" and allowed[v] == true end
end
-- A plain list with no gaps and no extra keys.
function Check.list(t: Test, max: number): Test
	return function(v)
		if type(v) ~= "table" then return false end
		local n = 0
		for k in v do
			n += 1
			if n > max or type(k) ~= "number" then return false end
		end
		for i = 1, n do if v[i] == nil or not t(v[i]) then return false end end
		return true
	end
end
-- A table with exactly these fields.
function Check.shape(fields: { [string]: Test }): Test
	return function(v)
		if type(v) ~= "table" then return false end
		for k in v do if type(k) ~= "string" or not fields[k] then return false end end
		for k, t in fields do if not t(v[k]) then return false end end
		return true
	end
end
-- True when the arguments match the tests one by one and nothing is left over.
function Check.args(tests: { Test }, n: number, ...: any): boolean
	if n > #tests then return false end
	local values = { ... }
	for i, t in tests do if not t(values[i]) then return false end end
	return true
end
return Check
