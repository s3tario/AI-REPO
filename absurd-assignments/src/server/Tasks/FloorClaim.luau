-- FLOOR CLAIM
-- Every tile you stand on turns your colour. Tiles can be stolen back.
-- Most tiles when the time runs out wins.

local RunService = game:GetService("RunService")

local ArenaKit = require(script.Parent.Parent.ArenaKit)
local part = ArenaKit.part

local GRID = 16
local TILE = 7
local NEUTRAL = Color3.fromRGB(200, 200, 205)

local Task = {
	Id = "FloorClaim",
	Title = "Floor Claim",
	Brief = "Every tile you step on becomes YOUR colour.\n\nOther contestants can steal tiles back. When time is up, whoever owns the most floor owns the most floor. That is how floors work.",
	Duration = 60,
	HigherIsBetter = true,
}

function Task.Format(value: number): string
	return string.format("%d tiles", value)
end

function Task.new(ctx)
	local self = {}
	local origin = ctx.origin
	local active = false

	local tiles: { { Part } } = {}
	local owner: { [Part]: Player } = {}
	local colorOf: { [Player]: Color3 } = {}
	local counts: { [Player]: number } = {}

	local size = GRID * TILE
	local corner = origin - Vector3.new(size / 2, 0, size / 2)

	part({ Name = "Base", Size = Vector3.new(size + 20, 2, size + 20), Position = origin + Vector3.new(0, -1.2, 0), Color = Color3.fromRGB(50, 50, 60), Parent = ctx.folder })
	for gx = 1, GRID do
		tiles[gx] = {}
		for gz = 1, GRID do
			tiles[gx][gz] = part({
				Name = "Tile",
				Size = Vector3.new(TILE - 0.3, 1, TILE - 0.3),
				Position = corner + Vector3.new((gx - 0.5) * TILE, -0.5, (gz - 0.5) * TILE),
				Color = NEUTRAL,
				Parent = ctx.folder,
			})
		end
	end
	local wallHeight = 12
	for _, offset in { Vector3.new(size / 2 + 6, 0, 0), Vector3.new(-size / 2 - 6, 0, 0), Vector3.new(0, 0, size / 2 + 6), Vector3.new(0, 0, -size / 2 - 6) } do
		local wallSize = offset.X ~= 0 and Vector3.new(2, wallHeight, size + 14) or Vector3.new(size + 14, wallHeight, 2)
		part({ Name = "Wall", Size = wallSize, Position = origin + offset + Vector3.new(0, wallHeight / 2, 0), Color = Color3.fromRGB(80, 80, 100), Transparency = 0.3, Parent = ctx.folder })
	end

	local spots = ArenaKit.ring(origin, size / 2 - 6, #ctx.players)
	for i, player in ctx.players do
		local entry = ArenaKit.colorFor(i)
		colorOf[player] = entry.color
		counts[player] = 0
		player:SetAttribute("ArenaColor", entry.color)
		ctx.setSpawn(player, spots[i])
		ctx.toast(player, "Your colour is " .. entry.name .. ".")
	end

	local function tileAt(position: Vector3): Part?
		local rel = position - corner
		local gx = math.floor(rel.X / TILE) + 1
		local gz = math.floor(rel.Z / TILE) + 1
		local column = tiles[gx]
		return column and column[gz]
	end

	local accumulator = 0
	ctx.connect(RunService.Heartbeat, function(dt)
		if not active then
			return
		end
		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		accumulator = 0
		for _, player in ctx.players do
			local root = ArenaKit.getRoot(player)
			local humanoid = ArenaKit.getHumanoid(player)
			if root and humanoid and humanoid.FloorMaterial ~= Enum.Material.Air then
				local tile = tileAt(root.Position)
				if tile and owner[tile] ~= player then
					local previous = owner[tile]
					if previous then
						counts[previous] -= 1
					end
					owner[tile] = player
					counts[player] = (counts[player] or 0) + 1
					tile.Color = colorOf[player]
				end
			end
		end
	end)

	function self:Start()
		active = true
	end

	function self:Stop()
		active = false
	end

	function self:GetScores()
		return counts
	end

	return self
end

return Task
