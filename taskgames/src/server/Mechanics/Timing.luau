-- TIMING: do something at exactly the right moment, with no clock on screen.
-- params:
--   target = seconds | range = { min, max }  (a random target is written into the card text as {T})
--   trigger = "plate" (step on a plate across the area) | "bell" (ring the bell)
--           | "button" (press the button on your screen)
-- One attempt each. Score = how many seconds off you were.

local M = { kind = "Timing", unit = "s off", decimals = 2, higherIsBetter = false }

function M.new(ctx)
	local self = {}
	local p = ctx.params
	local Kit = ctx.Kit
	local target = p.target or ctx.rng:NextInteger((p.range or { 20, 45 })[1], (p.range or { 20, 45 })[2])
	local results: { [Player]: number } = {}
	local stamp: { [Player]: number } = {}
	self.target = target
	ctx.target = target -- RoundManager substitutes {T} in the card text

	local function lock(player: Player)
		if not ctx.active or results[player] or not ctx.isParticipant(player) then
			return
		end
		local t = ctx.elapsed()
		stamp[player] = t
		results[player] = math.abs(t - target)
		ctx.toast(player, "Locked in. Pip has written down the exact moment.")
	end

	local trigger = p.trigger or "plate"
	if trigger == "plate" or trigger == "bell" then
		local forward, room = ctx.lane()
		local pos = ctx.groundAt(ctx.cardCFrame.Position + forward * math.min(26, room))
		if trigger == "plate" then
			local plate = Kit.part({ Name = "TimingPlate", Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.6, 12, 12), CFrame = CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color = Color3.fromRGB(230, 180, 60), Material = Enum.Material.Neon, CanCollide = false, Parent = ctx.folder })
			Kit.billboard(plate, "STEP HERE", Vector3.new(0, 5, 0), Color3.fromRGB(255, 220, 120))
			ctx.connect(plate.Touched, function(hit)
				local player = Kit.playerFromPart(hit)
				if player then
					lock(player)
				end
			end)
		else
			local bell = ctx.makeProp("bell", CFrame.new(pos))
			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Ring the bell"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 10
			prompt.RequiresLineOfSight = false
			prompt.Parent = bell.PrimaryPart
			ctx.connect(prompt.Triggered, lock)
		end
	end

	function self:Start()
		if trigger == "button" then
			ctx.inputAll({ mode = "button", label = p.buttonLabel or "NOW!" })
		end
	end

	function self:OnAction(player: Player, action: string)
		if action == "Button" then
			lock(player)
		end
	end

	function self:Stop() end

	function self:IsComplete()
		for _, player in ctx.livePlayers() do
			if not results[player] then
				return false
			end
		end
		return true
	end

	function self:GetScores()
		return results
	end

	function self:GetNote(player: Player)
		local t = stamp[player]
		return t and string.format("at %.2fs (target %ds)", t, target) or nil
	end

	return self
end

return M
