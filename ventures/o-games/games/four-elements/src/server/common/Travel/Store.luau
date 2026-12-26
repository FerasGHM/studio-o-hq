--!strict
-- The shared memory all servers see (Roblox MemoryStore), behind a few calls that never throw.
-- Every call returns first whether it worked. Tests use tests/queue/world.luau in its place.
-- Hash maps hold single things by key; a queue is a list sorted by a number.
local MemoryStoreService = game:GetService("MemoryStoreService")
local Store = {}

function Store.get(map: string, key: string): (boolean, any)
	return pcall(function() return MemoryStoreService:GetHashMap(map):GetAsync(key) end)
end
function Store.put(map: string, key: string, value: any, keep: number): boolean
	return (pcall(function() MemoryStoreService:GetHashMap(map):SetAsync(key, value, keep) end))
end
-- fn(old) -> new, or nil to leave it as it is; then the second result is nil too. fn may run more than once.
function Store.update(map: string, key: string, fn: (any) -> any, keep: number): (boolean, any)
	return pcall(function() return MemoryStoreService:GetHashMap(map):UpdateAsync(key, fn, keep) end)
end
function Store.remove(map: string, key: string): boolean
	return (pcall(function() MemoryStoreService:GetHashMap(map):RemoveAsync(key) end))
end

function Store.qput(queue: string, key: string, value: any, sort: number, keep: number): boolean
	return (pcall(function() MemoryStoreService:GetSortedMap(queue):SetAsync(key, value, keep, sort) end))
end
function Store.qget(queue: string, key: string): (boolean, any)
	return pcall(function() return (MemoryStoreService:GetSortedMap(queue):GetAsync(key)) end)
end
-- fn(old) -> new value, new sort number (or nil to keep it).
function Store.qupdate(queue: string, key: string, fn: (any) -> (any, number?), keep: number): (boolean, any)
	return pcall(function()
		return (MemoryStoreService:GetSortedMap(queue):UpdateAsync(key, function(old: any, sort: any)
			local new, newSort = fn(old)
			if new == nil then return nil :: any end
			return new, if newSort ~= nil then newSort else sort
		end, keep))
	end)
end
function Store.qremove(queue: string, key: string): boolean
	return (pcall(function() MemoryStoreService:GetSortedMap(queue):RemoveAsync(key) end))
end
-- Up to `most` { key, value }: the lowest first, or from just under `below` downwards.
function Store.qrange(queue: string, most: number, below: number?): (boolean, any)
	return pcall(function()
		local map = MemoryStoreService:GetSortedMap(queue)
		if below then return map:GetRangeAsync(Enum.SortDirection.Descending, most, nil, { sortKey = below } :: any) end
		return map:GetRangeAsync(Enum.SortDirection.Ascending, most)
	end)
end
return Store
