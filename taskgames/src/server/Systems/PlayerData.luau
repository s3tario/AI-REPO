-- Player profiles: lifetime stats, personal bests and cosmetic choices,
-- saved in a DataStore. Also owns leaderstats (Points this episode, lifetime
-- Wins and Task Wins).
--
-- Profile fields:
--   wins, taskWins, points, tasksPlayed, episodes, clues, hosted   (numbers)
--   pb        = { [taskId] = best measured value }
--   envelopes = currency balance; vipGranted = got the one-time VIP Envelopes
--   items     = { [itemId] = true } bought in the shop
--   seasons   = { [seasonId] = true } seasons unlocked with the Season Pass
--   cosmetics = { hat, trail, pet, chair (item ids or "none"),
--                 seat (preferred studio seat, VIP), seatColor (index or "gold"),
--                 ownOutfit (Custom Outfit on/off) }

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)

local PlayerData = {}

PlayerData.StatKeys = { "wins", "taskWins", "points", "tasksPlayed", "episodes", "clues", "hosted" }

-- Called after each successful save (Leaderboards uses it to update the global boards).
PlayerData.onSaved = nil :: ((Player, { [string]: any }) -> ())?

local store: DataStore? = nil
do
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("[Taskgames] DataStore unavailable; progress will not be saved:", result)
	end
end

local profiles: { [Player]: { [string]: any } } = {}
local dirty: { [Player]: boolean } = {}

local function blank(): { [string]: any }
	local p: { [string]: any } = {
		pb = {},
		envelopes = 0,
		vipGranted = false,
		items = {},
		seasons = {},
		cosmetics = { hat = "none", trail = "none", pet = "none", chair = "none", seat = nil, seatColor = nil, ownOutfit = true },
	}
	for _, k in PlayerData.StatKeys do
		p[k] = 0
	end
	return p
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function stat(player: Player, name: string): IntValue?
	local ls = player:FindFirstChild("leaderstats")
	return ls and ls:FindFirstChild(name) :: IntValue?
end

local function syncLeaderstats(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	local w, t = stat(player, "Wins"), stat(player, "Task Wins")
	if w then
		w.Value = p.wins
	end
	if t then
		t.Value = p.taskWins
	end
end

local function onPlayerAdded(player: Player)
	local profile = blank()
	if store then
		local ok, saved = pcall(function()
			return (store :: DataStore):GetAsync(keyFor(player))
		end)
		if ok and type(saved) == "table" then
			for _, k in PlayerData.StatKeys do
				if type(saved[k]) == "number" then
					profile[k] = saved[k]
				end
			end
			if type(saved.pb) == "table" then
				profile.pb = saved.pb
			end
			if type(saved.cosmetics) == "table" then
				for k, v in saved.cosmetics do
					-- older saves stored pet/trail as booleans: ignore those
					if type(v) ~= "boolean" or k == "ownOutfit" then
						profile.cosmetics[k] = v
					end
				end
			end
			if type(saved.envelopes) == "number" then
				profile.envelopes = saved.envelopes
			end
			profile.vipGranted = saved.vipGranted == true
			for _, k in { "items", "seasons" } do
				if type(saved[k]) == "table" then
					profile[k] = saved[k]
				end
			end
		end
	end
	if not player.Parent then
		return
	end
	profiles[player] = profile

	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	for _, name in { "Points", "Wins", "Task Wins" } do
		local v = Instance.new("IntValue")
		v.Name = name
		v.Parent = ls
	end
	ls.Parent = player
	syncLeaderstats(player)
	player:SetAttribute("ProfileLoaded", true)
end

local function save(player: Player)
	local p = profiles[player]
	if not p then
		return
	end
	dirty[player] = nil
	if store then
		local ok, err = pcall(function()
			(store :: DataStore):SetAsync(keyFor(player), p)
		end)
		if not ok then
			warn("[Taskgames] Failed to save", player.Name, err)
			return
		end
	end
	if PlayerData.onSaved then
		pcall(PlayerData.onSaved, player, p)
	end
end

function PlayerData.init()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		save(player)
		profiles[player] = nil
		dirty[player] = nil
	end)
	game:BindToClose(function()
		for _, player in Players:GetPlayers() do
			save(player)
		end
	end)
	-- Autosave changed profiles every couple of minutes
	task.spawn(function()
		while true do
			task.wait(120)
			for player in table.clone(dirty) do
				if player.Parent then
					task.spawn(save, player)
				end
			end
		end
	end)
end

function PlayerData.get(player: Player): { [string]: any }?
	return profiles[player]
end

function PlayerData.bump(player: Player, key: string, amount: number?)
	local p = profiles[player]
	if not p or type(p[key]) ~= "number" then
		return
	end
	p[key] += amount or 1
	dirty[player] = true
	syncLeaderstats(player)
end

-- Record a measured task result. Returns true if it's a new personal best.
function PlayerData.personalBest(player: Player, taskId: string, value: number, higherIsBetter: boolean): boolean
	local p = profiles[player]
	if not p then
		return false
	end
	local old = p.pb[taskId]
	if old == nil or (higherIsBetter and value > old) or (not higherIsBetter and value < old) then
		p.pb[taskId] = value
		dirty[player] = true
		return true
	end
	return false
end

function PlayerData.setCosmetic(player: Player, key: string, value: any)
	local p = profiles[player]
	if p then
		p.cosmetics[key] = value
		dirty[player] = true
	end
end

function PlayerData.markDirty(player: Player)
	dirty[player] = true
end

function PlayerData.addEnvelopes(player: Player, amount: number): number
	local p = profiles[player]
	if not p or amount == 0 then
		return p and p.envelopes or 0
	end
	p.envelopes = math.max(0, p.envelopes + math.floor(amount))
	dirty[player] = true
	return p.envelopes
end

-- Spend Envelopes. Returns false (and spends nothing) if the balance is too low.
function PlayerData.spend(player: Player, amount: number): boolean
	local p = profiles[player]
	if not p or amount < 0 or p.envelopes < amount then
		return false
	end
	p.envelopes -= amount
	dirty[player] = true
	return true
end

function PlayerData.saveNow(player: Player)
	task.spawn(save, player)
end

-- Episode points (not saved: they reset every episode)
function PlayerData.getPoints(player: Player): number
	local s = stat(player, "Points")
	return s and s.Value or 0
end

function PlayerData.addPoints(player: Player, amount: number)
	local s = stat(player, "Points")
	if s then
		s.Value += amount
	end
end

function PlayerData.resetPoints(player: Player)
	local s = stat(player, "Points")
	if s then
		s.Value = 0
	end
end

function PlayerData.addWin(player: Player)
	PlayerData.bump(player, "wins", 1)
	PlayerData.saveNow(player)
end

return PlayerData
