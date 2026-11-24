-- THE INTERNAL CLOCK
-- Step on the plate when you think exactly N seconds have passed. No timer is
-- shown. One attempt each. Smallest error wins.

local ArenaKit = require(script.Parent.Parent.ArenaKit)
local part = ArenaKit.part

local Task = {
	Id = "InternalClock",
	Title = "The Internal Clock",
	Brief = "",
	Duration = 60,
	HigherIsBetter = false,
	HideTimer = true,
}

function Task.Format(value: number): string
	return string.format("%.2fs off", value)
end

function Task.new(ctx)
	local self = {}
	local target = math.random(25, 45)
	self.duration = target + 20
	self.brief = string.format(
		"Step onto the golden plate when you believe EXACTLY %d seconds have passed since the whistle.\n\nThere is no clock. You get ONE step. Closest to %d seconds wins.",
		target,
		target
	)

	local origin = ctx.origin
	local active = false
	local startedAt = 0
	local guesses: { [Player]: number } = {}
	local elapsedFor: { [Player]: number } = {}

	-- Arena: a quiet, round room. Nothing to look at. That is the point.
	part({ Name = "Floor", Size = Vector3.new(130, 2, 130), Position = origin + Vector3.new(0, -1, 0), Color = Color3.fromRGB(60, 64, 82), Material = Enum.Material.Slate, Parent = ctx.folder })
	for i = 0, 7 do
		local angle = i / 8 * math.pi * 2
		part({
			Name = "Pillar",
			Size = Vector3.new(6, 30, 6),
			Position = origin + Vector3.new(math.cos(angle) * 60, 15, math.sin(angle) * 60),
			Color = Color3.fromRGB(85, 90, 115),
			Material = Enum.Material.Marble,
			Parent = ctx.folder,
		})
	end
	for _, side in { Vector3.new(66, 0, 0), Vector3.new(-66, 0, 0), Vector3.new(0, 0, 66), Vector3.new(0, 0, -66) } do
		local size = side.X ~= 0 and Vector3.new(2, 20, 134) or Vector3.new(134, 20, 2)
		part({ Name = "Wall", Size = size, Position = origin + side + Vector3.new(0, 10, 0), Transparency = 0.6, Color = Color3.fromRGB(40, 40, 60), Parent = ctx.folder })
	end

	local plate = part({
		Name = "TimingPlate",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1, 14, 14),
		CFrame = CFrame.new(origin + Vector3.new(0, 0.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(230, 180, 60),
		Material = Enum.Material.Neon,
		Parent = ctx.folder,
	})
	ArenaKit.billboard(plate, "STEP HERE AT " .. target .. "s", Vector3.new(0, 6, 0), Color3.fromRGB(255, 220, 120))

	for i, player in ctx.players do
		local spots = ArenaKit.ring(origin, 38, #ctx.players)
		ctx.setSpawn(player, spots[i])
	end

	ctx.connect(plate.Touched, function(hit)
		if not active then
			return
		end
		local player = ArenaKit.playerFromPart(hit)
		if not player or not ctx.isParticipant(player) or guesses[player] then
			return
		end
		local elapsed = os.clock() - startedAt
		elapsedFor[player] = elapsed
		guesses[player] = math.abs(elapsed - target)
		ctx.toast(player, "Locked in. The Assessor has written down the exact moment.")
		-- Nudge them off the plate so their friends get a clean step.
		local root = ArenaKit.getRoot(player)
		if root then
			ArenaKit.teleport(player, ctx.spawns[player] or root.CFrame)
		end
	end)

	function self:Start()
		startedAt = os.clock()
		active = true
	end

	function self:Stop()
		active = false
	end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if not guesses[player] then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		return guesses
	end

	function self:GetNote(player: Player)
		local elapsed = elapsedFor[player]
		if elapsed then
			return string.format("stepped at %.2fs", elapsed)
		end
		return nil
	end

	return self
end

return Task
