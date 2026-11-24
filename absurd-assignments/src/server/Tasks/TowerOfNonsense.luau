-- TOWER OF NONSENSE
-- Each contestant has a pad and a pile of crates. Lift crates (prompt), carry
-- them over your head, and drop them (F / Drop button) to stack them. Climb
-- your own tower to reach higher. Tallest tower on your pad at the end wins.

local RunService = game:GetService("RunService")

local ArenaKit = require(script.Parent.Parent.ArenaKit)
local part = ArenaKit.part

local PAD = 16
local SPACING = 44
local CRATES_EACH = 14

local Task = {
	Id = "TowerOfNonsense",
	Title = "Tower of Nonsense",
	Brief = "Build the tallest tower you can on YOUR pad.\n\nWalk up to one of your crates and lift it. Press F (or tap DROP) to put it down. You may climb your own tower. Tower height is measured from the pad to the highest crate on it.",
	Duration = 90,
	HigherIsBetter = true,
}

function Task.Format(value: number): string
	return string.format("%.1f studs tall", value)
end

local function worldHalfHeight(p: BasePart): number
	local cf = p.CFrame
	local half = p.Size / 2
	return math.abs(cf.RightVector.Y) * half.X + math.abs(cf.UpVector.Y) * half.Y + math.abs(cf.LookVector.Y) * half.Z
end

function Task.new(ctx)
	local self = {}
	local origin = ctx.origin
	local active = false

	local pads: { [Player]: Part } = {}
	local crates: { [Player]: { Part } } = {}
	local carrying: { [Player]: { crate: Part, weld: WeldConstraint } } = {}
	local heightLabels: { [Player]: TextLabel } = {}

	local count = #ctx.players
	local width = math.max(count, 1) * SPACING
	part({ Name = "Ground", Size = Vector3.new(width + 40, 2, 120), Position = origin + Vector3.new(0, -1, 0), Color = Color3.fromRGB(170, 140, 100), Material = Enum.Material.Sand, Parent = ctx.folder })

	local function padTop(player: Player): number
		local pad = pads[player]
		return pad.Position.Y + pad.Size.Y / 2
	end

	local function measure(player: Player): number
		local pad = pads[player]
		if not pad then
			return 0
		end
		local best = 0
		local top = padTop(player)
		for _, crate in crates[player] do
			if crate.Parent and not crate:GetAttribute("Carried") then
				local rel = crate.Position - pad.Position
				if math.abs(rel.X) <= PAD / 2 + 0.5 and math.abs(rel.Z) <= PAD / 2 + 0.5 then
					best = math.max(best, crate.Position.Y + worldHalfHeight(crate) - top)
				end
			end
		end
		return math.max(best, 0)
	end

	-- Release the carried crate. Near your own pad it lands over the pad centre,
	-- but only if you are holding it higher than the current tower top: to
	-- build higher you have to climb. `forced` skips that check (respawns).
	local function drop(player: Player, forced: boolean?)
		local held = carrying[player]
		if not held then
			return
		end
		local crate = held.crate
		local root = ArenaKit.getRoot(player)
		local place: Vector3? = nil

		if root then
			local heldY = root.Position.Y + 2.8 + crate.Size.Y / 2
			local forward = root.CFrame.LookVector
			local flat = Vector3.new(forward.X, 0, forward.Z)
			flat = flat.Magnitude > 0.01 and flat.Unit or Vector3.new(0, 0, -1)
			local pad = pads[player]
			local rel = root.Position - pad.Position
			local nearPad = math.abs(rel.X) < PAD / 2 + 8 and math.abs(rel.Z) < PAD / 2 + 8

			if nearPad and not forced then
				local towerTop = padTop(player) + measure(player)
				local bottom = heldY - crate.Size.Y / 2
				if bottom < towerTop - 1.5 then
					ctx.toast(player, "Too low to reach the top! Climb up and try again.")
					return
				end
				local jitter = Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * 1.2
				place = Vector3.new(pad.Position.X, math.max(heldY, towerTop + crate.Size.Y / 2 + 0.2), pad.Position.Z) + jitter
			else
				local distance = math.max(crate.Size.X, crate.Size.Z) / 2 + 2.5
				place = root.Position + flat * distance + Vector3.new(0, 2.8 + crate.Size.Y / 2, 0)
			end
		end

		carrying[player] = nil
		player:SetAttribute("Carrying", nil)
		held.weld:Destroy()
		crate:SetAttribute("Carried", nil)
		if place then
			crate.CFrame = CFrame.new(place) * CFrame.Angles(0, math.random() * 0.3 - 0.15, 0)
		end
		crate.CanCollide = true
		crate.Massless = false
		crate.AssemblyLinearVelocity = Vector3.zero
		crate.AssemblyAngularVelocity = Vector3.zero
		pcall(function()
			crate:SetNetworkOwner(nil)
		end)
		local prompt = crate:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = active
		end
	end

	local function lift(player: Player, crate: Part)
		if not active or carrying[player] or crate:GetAttribute("Carried") then
			return
		end
		local root = ArenaKit.getRoot(player)
		if not root then
			return
		end
		crate:SetAttribute("Carried", true)
		crate.CanCollide = false
		crate.Massless = true
		crate.CFrame = root.CFrame * CFrame.new(0, 2.8 + crate.Size.Y / 2, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = crate
		weld.Parent = crate
		carrying[player] = { crate = crate, weld = weld }
		player:SetAttribute("Carrying", true)
		local prompt = crate:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			prompt.Enabled = false
		end
	end

	for i, player in ctx.players do
		local entry = ArenaKit.colorFor(i)
		local x = (i - (count + 1) / 2) * SPACING
		local padCenter = origin + Vector3.new(x, 0.5, -10)
		local pad = part({ Name = "Pad", Size = Vector3.new(PAD, 1, PAD), Position = padCenter, Color = entry.color, Material = Enum.Material.Neon, Transparency = 0.3, Parent = ctx.folder })
		pads[player] = pad
		player:SetAttribute("ArenaColor", entry.color)

		local signPost = part({ Name = "Sign", Size = Vector3.new(12, 4, 1), Position = padCenter + Vector3.new(0, 3, -PAD / 2 - 2), Color = Color3.fromRGB(60, 45, 35), Material = Enum.Material.Wood, Parent = ctx.folder })
		ArenaKit.surfaceText(signPost, player.DisplayName, Enum.NormalId.Back, entry.color)
		heightLabels[player] = ArenaKit.billboard(pad, "0.0 studs", Vector3.new(0, 4, 0), entry.color)

		crates[player] = {}
		local rng = Random.new()
		for c = 1, CRATES_EACH do
			local s = rng:NextNumber(3.5, 5.5)
			local size = Vector3.new(s + rng:NextNumber(-0.5, 1.5), s * rng:NextNumber(0.6, 1), s + rng:NextNumber(-0.5, 1.5))
			local row = math.floor((c - 1) / 5)
			local col = (c - 1) % 5
			local crate = part({
				Name = "Crate",
				Size = size,
				Position = padCenter + Vector3.new((col - 2) * 7, size.Y / 2 + 1, 18 + row * 8),
				Color = entry.color:Lerp(Color3.fromRGB(140, 100, 60), 0.55),
				Material = Enum.Material.WoodPlanks,
				Anchored = false,
				Parent = ctx.folder,
			})
			crate:SetAttribute("OwnerId", player.UserId)
			pcall(function()
				crate:SetNetworkOwner(nil)
			end)
			table.insert(crates[player], crate)

			local prompt = Instance.new("ProximityPrompt")
			prompt.ActionText = "Lift"
			prompt.ObjectText = player.DisplayName .. "'s crate"
			prompt.HoldDuration = 0
			prompt.MaxActivationDistance = 9
			prompt.RequiresLineOfSight = false
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.Enabled = false
			prompt.Parent = crate

			ctx.connect(prompt.Triggered, function(who)
				if who == player then
					lift(player, crate)
				else
					ctx.toast(who, "That's not your crate. The Assessor saw that.")
				end
			end)
		end

		ctx.setSpawn(player, CFrame.lookAt(padCenter + Vector3.new(0, 4, 10), padCenter + Vector3.new(0, 4, 0)))
	end

	local accumulator = 0
	ctx.connect(RunService.Heartbeat, function(dt)
		accumulator += dt
		if accumulator < 0.4 then
			return
		end
		accumulator = 0
		for player, label in heightLabels do
			label.Text = string.format("%.1f studs", measure(player))
		end
	end)

	function self:Start()
		active = true
		for _, list in crates do
			for _, crate in list do
				local prompt = crate:FindFirstChildOfClass("ProximityPrompt")
				if prompt then
					prompt.Enabled = true
				end
			end
		end
	end

	function self:OnAction(player: Player, action: string)
		if action == "Drop" then
			drop(player)
		end
	end

	function self:OnRespawn(player: Player)
		-- The old character (and its weld) is gone; release the crate.
		if carrying[player] then
			drop(player, true)
		end
	end

	function self:Stop()
		active = false
		-- Pip confiscates anything still being carried, then glues every tower in place.
		for player, held in carrying do
			held.crate:Destroy()
			player:SetAttribute("Carrying", nil)
		end
		table.clear(carrying)
		for _, list in crates do
			for _, crate in list do
				if crate.Parent then
					crate.Anchored = true
					local prompt = crate:FindFirstChildOfClass("ProximityPrompt")
					if prompt then
						prompt.Enabled = false
					end
				end
			end
		end
	end

	function self:GetScores()
		local scores = {}
		for _, player in ctx.players do
			local height = measure(player)
			if height > 0 then
				scores[player] = math.floor(height * 10 + 0.5) / 10
			end
		end
		return scores
	end

	return self
end

return Task
