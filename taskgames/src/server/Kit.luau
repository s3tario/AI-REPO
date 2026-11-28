-- Part-building and player helpers shared by the world builders and tasks.

local Players = game:GetService("Players")

local Kit = {}

Kit.PlayerColors = {
	{ name = "Red", color = Color3.fromRGB(220, 60, 55) },
	{ name = "Blue", color = Color3.fromRGB(50, 120, 220) },
	{ name = "Green", color = Color3.fromRGB(70, 175, 80) },
	{ name = "Yellow", color = Color3.fromRGB(240, 200, 45) },
	{ name = "Purple", color = Color3.fromRGB(150, 80, 190) },
	{ name = "Orange", color = Color3.fromRGB(240, 130, 40) },
	{ name = "Pink", color = Color3.fromRGB(245, 120, 180) },
	{ name = "Teal", color = Color3.fromRGB(30, 170, 160) },
}

function Kit.colorFor(index: number)
	return Kit.PlayerColors[((index - 1) % #Kit.PlayerColors) + 1]
end

local function apply(inst: Instance, props: { [string]: any })
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(inst :: any)[key] = value
		end
	end
	if parent then
		inst.Parent = parent
	end
end

-- Anchored part with smooth surfaces. Parent is applied last.
function Kit.part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	apply(p, props)
	return p
end

function Kit.wedge(props: { [string]: any }): WedgePart
	local p = Instance.new("WedgePart")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	apply(p, props)
	return p
end

-- Vertical cylinder standing on `base` (cylinders point along X by default).
function Kit.cylinder(props: { [string]: any }, base: Vector3, height: number, diameter: number): Part
	props.Shape = Enum.PartType.Cylinder
	props.Size = Vector3.new(height, diameter, diameter)
	props.CFrame = CFrame.new(base + Vector3.new(0, height / 2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	return Kit.part(props)
end

function Kit.ball(props: { [string]: any }, center: Vector3, diameter: number): Part
	props.Shape = Enum.PartType.Ball
	props.Size = Vector3.new(diameter, diameter, diameter)
	props.Position = center
	return Kit.part(props)
end

-- Isoceles triangle (gable end) in the plane of `cf`'s X/Y axes, base centred
-- on cf.Position, apex `height` above. Built from two wedges.
function Kit.triangle(parent: Instance, cf: CFrame, width: number, height: number, thickness: number, props: { [string]: any })
	local half = width / 2
	for _, side in { -1, 1 } do
		local wprops = table.clone(props)
		wprops.Parent = parent
		wprops.Size = Vector3.new(thickness, height, half)
		-- A wedge is tallest at local +Z and slopes to nothing at local -Z.
		-- Point +Z at the centre line so each half slopes outward.
		local rot = side == 1 and CFrame.Angles(0, math.rad(-90), 0) or CFrame.Angles(0, math.rad(90), 0)
		wprops.CFrame = cf * CFrame.new(side * half / 2, height / 2, 0) * rot
		Kit.wedge(wprops)
	end
end

function Kit.weld(a: BasePart, b: BasePart): WeldConstraint
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
	return w
end

-- Weld every BasePart of a model to its PrimaryPart and set anchoring.
function Kit.rig(model: Model, anchored: boolean)
	local primary = model.PrimaryPart
	assert(primary, "model needs a PrimaryPart")
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d ~= primary then
			d.Anchored = false
			Kit.weld(primary, d)
		end
	end
	primary.Anchored = anchored
end

function Kit.surfaceText(part: BasePart, text: string, face: Enum.NormalId?, color: Color3?, font: Enum.Font?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0.2
	gui.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = font or Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.Text = text
	label.Parent = gui
	return label
end

function Kit.billboard(adornee: Instance, text: string, offset: Vector3?, color: Color3?, maxDistance: number?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, 50)
	gui.StudsOffset = offset or Vector3.new(0, 4, 0)
	gui.MaxDistance = maxDistance or 120
	gui.LightInfluence = 0
	gui.Adornee = adornee :: any
	gui.Parent = adornee
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.3
	label.Text = text
	label.Parent = gui
	return label
end

function Kit.light(parent: BasePart, kind: string, props: { [string]: any }?): Light
	local l = Instance.new(kind)
	apply(l, props or {})
	l.Parent = parent
	return l :: Light
end

-- Points on a circle facing the centre.
function Kit.ring(center: Vector3, radius: number, count: number, height: number?): { CFrame }
	local list = {}
	local n = math.max(count, 1)
	for i = 1, n do
		local a = (i - 1) / n * math.pi * 2
		local p = center + Vector3.new(math.cos(a) * radius, height or 3, math.sin(a) * radius)
		table.insert(list, CFrame.lookAt(p, Vector3.new(center.X, p.Y, center.Z)))
	end
	return list
end

-- Points in a row along `cf`'s X axis, facing along its LookVector.
function Kit.row(cf: CFrame, count: number, spacing: number, height: number?): { CFrame }
	local list = {}
	for i = 1, math.max(count, 1) do
		local x = (i - (count + 1) / 2) * spacing
		local p = (cf * CFrame.new(x, height or 3, 0)).Position
		table.insert(list, CFrame.lookAt(p, p + cf.LookVector))
	end
	return list
end

-- The name shown in-game: the player's assigned character during an episode
-- (e.g. "Angela Black"), otherwise their Roblox display name.
function Kit.nameOf(player: Player): string
	local c = player:GetAttribute("CharacterName")
	return type(c) == "string" and c or player.DisplayName
end

function Kit.getCharacter(player: Player): Model?
	local c = player.Character
	if c and c.Parent then
		return c
	end
	return nil
end

function Kit.getRoot(player: Player): BasePart?
	local c = Kit.getCharacter(player)
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function Kit.getHumanoid(player: Player): Humanoid?
	local c = Kit.getCharacter(player)
	local h = c and c:FindFirstChildOfClass("Humanoid")
	if h and h.Health > 0 then
		return h
	end
	return nil
end

function Kit.teleport(player: Player, cf: CFrame)
	local c = Kit.getCharacter(player)
	if not c then
		return
	end
	c:PivotTo(cf)
	local root = c:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
	end
end

function Kit.setFrozen(player: Player, frozen: boolean)
	local root = Kit.getRoot(player)
	if root then
		root.Anchored = frozen
	end
end

function Kit.playerFromPart(part: Instance): Player?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local p = Players:GetPlayerFromCharacter(model)
		if p then
			return p
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

function Kit.stripTaskTools(player: Player)
	for _, container in { player:FindFirstChildOfClass("Backpack"), player.Character } do
		if container then
			for _, item in container:GetChildren() do
				if item:IsA("Tool") and item:GetAttribute("TaskTool") then
					item:Destroy()
				end
			end
		end
	end
end

-- Slight random variation of a colour (for natural-looking materials).
function Kit.vary(color: Color3, amount: number, rng: Random?): Color3
	local r = rng or Random.new()
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, math.clamp(s + r:NextNumber(-amount, amount) * 0.5, 0, 1), math.clamp(v + r:NextNumber(-amount, amount), 0, 1))
end

return Kit
