-- Parties and private games.
--
-- Anyone can start a party and invite FRIENDS who are in the same server.
-- The leader can then take the party to a private (reserved) server where
-- only party members play. Who hosts there:
--   * leader owns the Custom Game pass -> leader picks the Taskman and Pip
--     (any member, or the AI) and can pick the tasks and episode length;
--   * otherwise -> members who own the Taskman / Pip pass can volunteer,
--     and the AI fills any role nobody takes.
-- Settings travel to the private server through MemoryStore, keyed by the
-- reserved server's PrivateServerId (never through client teleport data).

local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

local Config = require(ReplicatedStorage:WaitForChild("Shared").Config)
local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Roles = require(script.Parent.Roles)

local Party = {}

type Settings = {
	taskman: any?, -- userId or "ai" (custom games only)
	pip: any?,
	taskCount: number?,
	tasks: { string }?, -- explicit task ids (custom games only)
	kinds: { string }?, -- allowed task kinds (custom games only)
}

type PartyData = {
	leader: Player,
	members: { Player },
	invites: { [number]: number },
	settings: Settings,
}

local parties: { [number]: PartyData } = {}
local memberOf: { [number]: number } = {}

-- Filled in when this server is a party's private server.
Party.private = nil :: { leaderId: number, memberIds: { number }, settings: Settings, custom: boolean }?
-- Used in Studio (where reserved servers don't exist) to run a private episode in place.
local localOverride: { members: { Player }, settings: Settings, custom: boolean }? = nil

local taskCatalog: { [string]: boolean } = {}

function Party.setCatalog(ids: { string })
	for _, id in ids do
		taskCatalog[id] = true
	end
end

local function toast(player: Player, text: string)
	Net.GameEvent:FireClient(player, "Toast", { text = text })
end

local function snapshot(p: PartyData, viewer: Player)
	local members = {}
	for _, m in p.members do
		table.insert(members, { userId = m.UserId, name = m.DisplayName, taskmanPass = Roles.owns(m, "Taskman"), pipPass = Roles.owns(m, "Pip") })
	end
	return {
		leaderId = p.leader.UserId,
		leaderName = p.leader.DisplayName,
		isLeader = viewer == p.leader,
		canCustomize = Roles.owns(p.leader, "CustomGame"),
		members = members,
		settings = p.settings,
		maxSize = Config.MaxPartySize,
	}
end

local function broadcast(p: PartyData)
	for _, m in p.members do
		if m.Parent then
			Net.GameEvent:FireClient(m, "Party", snapshot(p, m))
		end
	end
end

local function removeMember(player: Player, reason: string?)
	local leaderId = memberOf[player.UserId]
	if not leaderId then
		return
	end
	local p = parties[leaderId]
	memberOf[player.UserId] = nil
	if player.Parent then
		Net.GameEvent:FireClient(player, "Party", nil)
		if reason then
			toast(player, reason)
		end
	end
	if not p then
		return
	end
	local i = table.find(p.members, player)
	if i then
		table.remove(p.members, i)
	end
	if player == p.leader then
		for _, m in p.members do
			memberOf[m.UserId] = nil
			if m.Parent then
				Net.GameEvent:FireClient(m, "Party", nil)
				toast(m, "The party leader left, so the party was disbanded.")
			end
		end
		parties[leaderId] = nil
	else
		broadcast(p)
	end
end

local function sanitizeSettings(p: PartyData, raw: any): Settings
	local s: Settings = {}
	if type(raw) ~= "table" then
		return s
	end
	local custom = Roles.owns(p.leader, "CustomGame")
	local function validRole(v)
		if v == "ai" then
			return "ai"
		end
		if type(v) == "number" then
			for _, m in p.members do
				if m.UserId == v then
					return v
				end
			end
		end
		return nil
	end
	if type(raw.taskCount) == "number" then
		s.taskCount = math.clamp(math.floor(raw.taskCount), 3, custom and 10 or 5)
	end
	if custom then
		s.taskman = validRole(raw.taskman)
		s.pip = validRole(raw.pip)
		if s.taskman ~= nil and s.taskman == s.pip and s.taskman ~= "ai" then
			s.pip = nil
		end
		if type(raw.tasks) == "table" then
			local list = {}
			for _, id in raw.tasks do
				if type(id) == "string" and taskCatalog[id] and #list < 10 and not table.find(list, id) then
					table.insert(list, id)
				end
			end
			if #list > 0 then
				s.tasks = list
			end
		end
		if type(raw.kinds) == "table" then
			local kinds = {}
			for _, k in raw.kinds do
				if type(k) == "string" and #kinds < 30 then
					table.insert(kinds, k)
				end
			end
			if #kinds > 0 then
				s.kinds = kinds
			end
		end
	end
	return s
end

local function start(p: PartyData)
	local members = {}
	for _, m in p.members do
		if m.Parent then
			table.insert(members, m)
		end
	end
	local custom = Roles.owns(p.leader, "CustomGame")

	if RunService:IsStudio() or game.PlaceId == 0 then
		localOverride = { members = members, settings = p.settings, custom = custom }
		for _, m in members do
			toast(m, "Studio test: private servers need a published game, so your private episode will run here next.")
		end
		return
	end

	for _, m in members do
		toast(m, "Heading to your private Taskman house...")
	end
	local ok, err = pcall(function()
		local code, privateServerId = TeleportService:ReserveServer(game.PlaceId)
		local memberIds = {}
		for _, m in members do
			table.insert(memberIds, m.UserId)
		end
		local map = MemoryStoreService:GetHashMap(Config.PartyMemoryMap)
		map:SetAsync(privateServerId, {
			leaderId = p.leader.UserId,
			memberIds = memberIds,
			settings = p.settings,
			custom = custom,
		}, 3600)
		local options = Instance.new("TeleportOptions")
		options.ReservedServerAccessCode = code
		TeleportService:TeleportAsync(game.PlaceId, members, options)
	end)
	if not ok then
		warn("[Taskgames] Party teleport failed:", err)
		for _, m in members do
			toast(m, "Couldn't open a private server right now. Try again in a moment.")
		end
	end
end

function Party.handle(player: Player, kind: string, payload: any): boolean
	if string.sub(kind, 1, 5) ~= "Party" then
		return false
	end
	if Party.private then
		toast(player, "You're already in a private game.")
		return true
	end
	local leaderId = memberOf[player.UserId]
	local p = leaderId and parties[leaderId]

	if kind == "PartyCreate" then
		if p then
			return true
		end
		local new: PartyData = { leader = player, members = { player }, invites = {}, settings = {} }
		parties[player.UserId] = new
		memberOf[player.UserId] = player.UserId
		broadcast(new)
	elseif kind == "PartyInvite" then
		if not p or p.leader ~= player then
			return true
		end
		local target = type(payload) == "number" and Players:GetPlayerByUserId(payload)
		if not target or target == player then
			return true
		end
		if memberOf[target.UserId] then
			toast(player, target.DisplayName .. " is already in a party.")
			return true
		end
		if #p.members >= Config.MaxPartySize then
			toast(player, "Your party is full.")
			return true
		end
		local okFriends, friends = pcall(function()
			return player:IsFriendsWith(target.UserId)
		end)
		if not (okFriends and friends) and not RunService:IsStudio() then
			toast(player, "Parties are friends-only. Add " .. target.DisplayName .. " as a friend first.")
			return true
		end
		p.invites[target.UserId] = os.clock() + Config.PartyInviteSeconds
		Net.GameEvent:FireClient(target, "PartyInvite", { leaderId = player.UserId, leaderName = player.DisplayName, seconds = Config.PartyInviteSeconds })
		toast(player, "Invite sent to " .. target.DisplayName .. ".")
	elseif kind == "PartyAccept" then
		local target = type(payload) == "number" and parties[payload]
		if not target or p then
			return true
		end
		local expires = target.invites[player.UserId]
		if not expires or expires < os.clock() then
			toast(player, "That invite has expired.")
			return true
		end
		if #target.members >= Config.MaxPartySize then
			toast(player, "That party is full.")
			return true
		end
		target.invites[player.UserId] = nil
		table.insert(target.members, player)
		memberOf[player.UserId] = target.leader.UserId
		broadcast(target)
	elseif kind == "PartyDecline" then
		local target = type(payload) == "number" and parties[payload]
		if target then
			target.invites[player.UserId] = nil
			if target.leader.Parent then
				toast(target.leader, player.DisplayName .. " declined your invite.")
			end
		end
	elseif kind == "PartyLeave" then
		removeMember(player, "You left the party.")
	elseif kind == "PartyKick" then
		if p and p.leader == player and type(payload) == "number" and payload ~= player.UserId then
			local target = Players:GetPlayerByUserId(payload)
			if target and memberOf[payload] == player.UserId then
				removeMember(target, "You were removed from the party.")
			end
		end
	elseif kind == "PartySettings" then
		if p and p.leader == player then
			p.settings = sanitizeSettings(p, payload)
			broadcast(p)
		end
	elseif kind == "PartyStart" then
		if p and p.leader == player then
			start(p)
		end
	end
	return true
end

-- Called by RoundManager before an episode. Returns a description of who may
-- play and how roles/tasks are chosen, or nil for a normal public episode.
function Party.episodeOverride(): { members: { Player }?, memberIds: { number }?, settings: Settings, custom: boolean }?
	if Party.private then
		return { memberIds = Party.private.memberIds, settings = Party.private.settings, custom = Party.private.custom }
	end
	if localOverride then
		local o = localOverride
		localOverride = nil
		return { members = o.members, settings = o.settings, custom = o.custom }
	end
	return nil
end

function Party.isPrivateServer(): boolean
	return Party.private ~= nil
end

function Party.init()
	Players.PlayerRemoving:Connect(function(player)
		removeMember(player, nil)
	end)
	-- Is this a party's reserved server?
	if game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then
		local map = MemoryStoreService:GetHashMap(Config.PartyMemoryMap)
		for attempt = 1, 5 do
			local ok, data = pcall(function()
				return map:GetAsync(game.PrivateServerId)
			end)
			if ok and type(data) == "table" then
				Party.private = {
					leaderId = data.leaderId,
					memberIds = data.memberIds or {},
					settings = data.settings or {},
					custom = data.custom == true,
				}
				break
			end
			task.wait(attempt)
		end
		if not Party.private then
			-- Settings expired or unavailable: still a friends-only server.
			Party.private = { leaderId = 0, memberIds = {}, settings = {}, custom = false }
		end
	end
end

return Party
