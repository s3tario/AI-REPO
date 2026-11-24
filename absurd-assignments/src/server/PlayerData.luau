-- leaderstats (Merits for the current episode, Wins lifetime) and saving Wins.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local PlayerData = {}

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[AbsurdAssignments] DataStore unavailable; wins will not be saved:", result)
	end
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function getStat(player: Player, name: string): IntValue?
	local stats = player:FindFirstChild("leaderstats")
	return stats and stats:FindFirstChild(name) :: IntValue?
end

local function onPlayerAdded(player: Player)
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"

	local merits = Instance.new("IntValue")
	merits.Name = "Merits"
	merits.Parent = stats

	local wins = Instance.new("IntValue")
	wins.Name = "Wins"
	wins.Parent = stats

	stats.Parent = player

	if store then
		local ok, saved = pcall(function()
			return (store :: DataStore):GetAsync(keyFor(player))
		end)
		if ok and type(saved) == "table" and type(saved.wins) == "number" then
			wins.Value = saved.wins
		end
	end
end

local function save(player: Player)
	local wins = getStat(player, "Wins")
	if not (store and wins) then
		return
	end
	local value = wins.Value
	local ok, err = pcall(function()
		(store :: DataStore):SetAsync(keyFor(player), { wins = value })
	end)
	if not ok then
		warn("[AbsurdAssignments] Failed to save", player.Name, err)
	end
end

function PlayerData.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(save)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end)
end

function PlayerData.getMerits(player: Player): number
	local stat = getStat(player, "Merits")
	return stat and stat.Value or 0
end

function PlayerData.addMerits(player: Player, amount: number)
	local stat = getStat(player, "Merits")
	if stat then
		stat.Value += amount
	end
end

function PlayerData.resetMerits(player: Player)
	local stat = getStat(player, "Merits")
	if stat then
		stat.Value = 0
	end
end

function PlayerData.addWin(player: Player)
	local stat = getStat(player, "Wins")
	if stat then
		stat.Value += 1
	end
	task.spawn(save, player)
end

return PlayerData
