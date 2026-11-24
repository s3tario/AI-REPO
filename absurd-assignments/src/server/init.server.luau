-- Absurd Assignments: server entry point.

local PlayerData = require(script.PlayerData)
local WorldBuilder = require(script.WorldBuilder)
local RoundManager = require(script.RoundManager)

WorldBuilder.buildLobby()
PlayerData.init()
RoundManager.start()
