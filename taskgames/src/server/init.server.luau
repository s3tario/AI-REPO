-- Taskgames: server entry point.

local World = require(script.World)
local PlayerData = require(script.Systems.PlayerData)
local Roles = require(script.Systems.Roles)
local Party = require(script.Systems.Party)
local Cosmetics = require(script.Systems.Cosmetics)
local Leaderboards = require(script.Systems.Leaderboards)
local TaskList = require(script.TaskList)
local TaskRunner = require(script.TaskRunner)
local RoundManager = require(script.RoundManager)

local MaterialPacks = require(script.Systems.MaterialPacks)
local PropModels = require(script.Systems.PropModels)

local root = World.build()
MaterialPacks.start() -- high-res textures load in the background
PropModels.start() -- detailed prop models replace the built-in ones as they load
task.spawn(World.Studio.useAvatars) -- real avatars for the Taskman and Pip
PlayerData.init()
Roles.getProfileView = function(player)
	local profile = PlayerData.get(player)
	if not profile then
		return nil
	end
	return {
		envelopes = profile.envelopes,
		items = Cosmetics.ownedIds(player),
		cosmetics = profile.cosmetics,
	}
end
Roles.onPurchased = function(player)
	Cosmetics.grantPassPerks(player)
	Cosmetics.apply(player)
end
Roles.init()
Party.init()
Cosmetics.init()
Leaderboards.init(root, TaskList.all, TaskRunner.format, TaskRunner.higherIsBetter, TaskRunner.isJudged)
RoundManager.start()
