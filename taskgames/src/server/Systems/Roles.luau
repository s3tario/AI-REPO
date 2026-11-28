-- Gamepasses and the Taskman / Pip roles.
--
-- Five passes (Config.PassInfo): VIP, Season, Gold, Star, CustomOutfit.
-- They stack: Star includes Gold, Gold includes VIP, and Star also includes
-- Season and CustomOutfit. Roles.has() applies that; Roles.owns() is the raw
-- "bought this exact pass" check.
-- Volunteering as Taskman/Pip and leading Custom Games are gated by
-- Config.Perks ("free" or a pass). Without a human in a role, the AI steps in.

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)

local Roles = {}

local owned: { [number]: { [string]: boolean } } = {}
Roles.onPurchased = nil :: ((Player, string) -> ())?
local lastHosted: { [number]: number } = {}

local function passId(name: string): number
	return Config.GamePasses[name] or 0
end

local function check(player: Player, name: string): boolean
	if RunService:IsStudio() and Config.StudioOwnsAllPasses then
		return true
	end
	local id = passId(name)
	if id == 0 then
		return false
	end
	local ok, result = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(player.UserId, id)
	end)
	return ok and result == true
end

function Roles.owns(player: Player, name: string): boolean
	local cache = owned[player.UserId]
	if not cache then
		cache = {}
		owned[player.UserId] = cache
	end
	if cache[name] == nil then
		cache[name] = check(player, name)
	end
	return cache[name]
end

local INCLUDED_BY = {
	VIP = { "VIP", "Gold", "Star" },
	Gold = { "Gold", "Star" },
	Star = { "Star" },
	Season = { "Season", "Star" },
	CustomOutfit = { "CustomOutfit", "Star" },
}

-- Does the player have this pass's benefits (directly or through a bigger pass)?
function Roles.has(player: Player, pass: string): boolean
	for _, name in INCLUDED_BY[pass] or { pass } do
		if Roles.owns(player, name) then
			return true
		end
	end
	return false
end

-- Config.Perks check: "free" perks are open to everyone.
function Roles.can(player: Player, perk: string): boolean
	local need = Config.Perks[perk]
	if need == nil or need == "free" then
		return true
	end
	return Roles.has(player, need)
end

-- Set by init.server: extra profile data for the client (envelopes, items, cosmetics).
Roles.getProfileView = nil :: ((Player) -> { [string]: any }?)?

function Roles.sendState(player: Player)
	local has, configured = {}, {}
	for name, id in Config.GamePasses do
		has[name] = Roles.has(player, name)
		configured[name] = id ~= 0
	end
	local perks = {}
	for perk in Config.Perks do
		perks[perk] = Roles.can(player, perk)
	end
	Net.GameEvent:FireClient(player, "Passes", {
		owned = has,
		configured = configured,
		perks = perks,
		volunteerTaskman = player:GetAttribute("VolunteerTaskman") == true,
		volunteerPip = player:GetAttribute("VolunteerPip") == true,
		profile = Roles.getProfileView and Roles.getProfileView(player) or nil,
	})
end

function Roles.handle(player: Player, kind: string, payload: any): boolean
	if kind == "BuyPass" then
		local name = tostring(payload)
		local id = passId(name)
		if id ~= 0 and not Roles.owns(player, name) then
			MarketplaceService:PromptGamePassPurchase(player, id)
		elseif id == 0 then
			Net.GameEvent:FireClient(player, "Toast", { text = "This pass hasn't been set up by the game owner yet." })
		end
		return true
	elseif kind == "SetVolunteer" and type(payload) == "table" then
		local role = payload.role
		local on = payload.on == true
		if role == "Taskman" or role == "Pip" then
			if on and not Roles.can(player, role) then
				Net.GameEvent:FireClient(player, "Toast", { text = "You need the " .. tostring(Config.Perks[role]) .. " pass to volunteer for that role." })
				on = false
			end
			player:SetAttribute("Volunteer" .. role, on)
			Roles.sendState(player)
		end
		return true
	end
	return false
end

-- Choose the Taskman and Pip for an episode.
-- `forced` (from a Custom Game party) maps role -> userId or "ai".
function Roles.pick(candidates: { Player }, forced: { [string]: any }?): { Taskman: Player?, Pip: Player? }
	local result: { Taskman: Player?, Pip: Player? } = {}
	local byId = {}
	for _, p in candidates do
		byId[p.UserId] = p
	end

	for _, role in { "Taskman", "Pip" } do
		local f = forced and forced[role]
		if f ~= nil then
			if f ~= "ai" and byId[f] and byId[f] ~= result.Taskman then
				result[role] = byId[f]
			end
		else
			local pool = {}
			for _, p in candidates do
				if p:GetAttribute("Volunteer" .. role) and Roles.can(p, role) and p ~= result.Taskman then
					table.insert(pool, p)
				end
			end
			-- Whoever hosted least recently gets priority.
			table.sort(pool, function(a, b)
				return (lastHosted[a.UserId] or 0) < (lastHosted[b.UserId] or 0)
			end)
			result[role] = pool[1]
		end
	end
	for _, role in { "Taskman", "Pip" } do
		local p = result[role]
		if p then
			lastHosted[p.UserId] = os.clock()
		end
	end
	return result
end

function Roles.init()
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, purchased)
		if not purchased then
			return
		end
		for name, pid in Config.GamePasses do
			if pid == id then
				owned[player.UserId] = owned[player.UserId] or {}
				owned[player.UserId][name] = true
				Net.GameEvent:FireClient(player, "Toast", { text = "Thanks! The " .. name .. " pass is now yours." })
				if Roles.onPurchased then
					Roles.onPurchased(player, name)
				end
			end
		end
		Roles.sendState(player)
	end)
	Players.PlayerAdded:Connect(function(player)
		task.wait(1)
		Roles.sendState(player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		owned[player.UserId] = nil
	end)
	for _, player in Players:GetPlayers() do
		task.spawn(Roles.sendState, player)
	end
end

return Roles
