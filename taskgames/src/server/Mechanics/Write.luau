-- WRITE (judged): type an answer (a slogan, a poem, an excuse...). Answers
-- are run through Roblox's text filter before anyone else sees them.
-- params: maxLength? (150), placeholder?
-- Client sends Submit { text = string }

local ServerScriptService = game:GetService("ServerScriptService")

local M = { kind = "Write", judged = true, unit = "", decimals = 0 }

function M.new(ctx)
	local self = {}
	local Filter = require(ServerScriptService:WaitForChild("Server").Systems.Filter)
	local maxLength = math.clamp(ctx.params.maxLength or 150, 20, 300)
	local entries: { [Player]: { [string]: any } } = {}
	local pending: { [Player]: string } = {}
	local Kit = ctx.Kit

	-- Writing desks (small tables with a notepad) round the card table
	local ring = Kit.ring(ctx.cardCFrame.Position, 9, #ctx.players, 0)
	for i, player in ctx.players do
		local pos = ctx.groundAt(ring[i].Position)
		Kit.part({ Name = "WritingDesk", Size = Vector3.new(3, 0.3, 2), CFrame = CFrame.new(pos + Vector3.new(0, 3, 0)), Color = Color3.fromRGB(140, 100, 65), Material = Enum.Material.Wood, Parent = ctx.folder })
		Kit.part({ Name = "DeskLeg", Size = Vector3.new(0.4, 3, 0.4), CFrame = CFrame.new(pos + Vector3.new(0, 1.5, 0)), Color = Color3.fromRGB(110, 80, 50), Material = Enum.Material.Wood, Parent = ctx.folder })
		Kit.part({ Name = "Notepad", Size = Vector3.new(1.2, 0.05, 1.6), CFrame = CFrame.new(pos + Vector3.new(0, 3.18, 0)), Color = Color3.fromRGB(250, 240, 170), Material = Enum.Material.Fabric, Parent = ctx.folder })
		ctx.setSpawn(player, CFrame.lookAt(pos + Vector3.new(0, 3, 0) + (pos - ctx.cardCFrame.Position).Unit * 2.5, pos + Vector3.new(0, 3, 0)))
	end

	function self:Start()
		ctx.inputAll({ mode = "text", maxLength = maxLength, placeholder = ctx.params.placeholder or "Type your answer..." })
	end

	function self:OnAction(player: Player, action: string, payload: any)
		if action ~= "Submit" or type(payload) ~= "table" or type(payload.text) ~= "string" then
			return
		end
		local text = string.sub(payload.text, 1, maxLength)
		pending[player] = text
		task.spawn(function()
			local filtered = Filter.broadcast(player, text)
			if pending[player] == text then
				entries[player] = { kind = "text", text = filtered }
			end
		end)
		ctx.toast(player, "Answer saved. You can change it until time is up.")
	end

	function self:Stop() end

	function self:GetEntries()
		return entries
	end

	return self
end

return M
