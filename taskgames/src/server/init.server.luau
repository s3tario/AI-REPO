-- Taskgames: server entry point.

local World = require(script.World)
local PlayerData = require(script.Systems.PlayerData)
local Roles = require(script.Systems.Roles)
local Party = require(script.Systems.Party)
local RoundManager = require(script.RoundManager)

World.build()
PlayerData.init()
Roles.init()
Party.init()
RoundManager.start()
