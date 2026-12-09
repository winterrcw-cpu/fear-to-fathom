--!strict
-- Remembers which endings a player has found. Uses a DataStore when the place is published
-- with API access enabled; otherwise it quietly keeps them for the current server only.

local DataStoreService = game:GetService("DataStoreService")

local Progress = {}

local store: DataStore? = nil
pcall(function()
	store = DataStoreService:GetDataStore("ToldInTheDark_Endings_v1")
end)

local cache: { [number]: { [string]: boolean } } = {}

function Progress.Load(player: Player): { [string]: boolean }
	if cache[player.UserId] then
		return cache[player.UserId]
	end
	local data: { [string]: boolean } = {}
	if store and player.UserId > 0 then
		local ok, result = pcall(function()
			return (store :: DataStore):GetAsync(tostring(player.UserId))
		end)
		if ok and typeof(result) == "table" then
			for k, v in result do
				if typeof(k) == "string" and v == true then
					data[k] = true
				end
			end
		end
	end
	cache[player.UserId] = data
	return data
end

function Progress.Unlock(player: Player, endingId: string)
	local data = Progress.Load(player)
	if data[endingId] then
		return
	end
	data[endingId] = true
	if store and player.UserId > 0 then
		task.spawn(function()
			pcall(function()
				(store :: DataStore):SetAsync(tostring(player.UserId), data)
			end)
		end)
	end
end

function Progress.List(player: Player): { string }
	local list = {}
	for id in Progress.Load(player) do
		table.insert(list, id)
	end
	return list
end

return Progress
