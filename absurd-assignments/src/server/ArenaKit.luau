-- Small helpers for building arenas out of parts and moving players around.

local Players = game:GetService("Players")

local ArenaKit = {}

-- A bright, readable palette for per-player colours.
ArenaKit.PlayerColors = {
	{ name = "Tomato", color = Color3.fromRGB(235, 77, 75) },
	{ name = "Ocean", color = Color3.fromRGB(52, 152, 219) },
	{ name = "Lime", color = Color3.fromRGB(106, 214, 76) },
	{ name = "Sunflower", color = Color3.fromRGB(245, 205, 48) },
	{ name = "Grape", color = Color3.fromRGB(155, 89, 182) },
	{ name = "Tangerine", color = Color3.fromRGB(240, 140, 40) },
	{ name = "Bubblegum", color = Color3.fromRGB(255, 120, 190) },
	{ name = "Teal", color = Color3.fromRGB(26, 188, 156) },
	{ name = "Chocolate", color = Color3.fromRGB(125, 80, 50) },
	{ name = "Snow", color = Color3.fromRGB(240, 240, 245) },
	{ name = "Midnight", color = Color3.fromRGB(44, 62, 120) },
	{ name = "Mustard", color = Color3.fromRGB(190, 160, 30) },
}

function ArenaKit.colorFor(index: number)
	local list = ArenaKit.PlayerColors
	return list[((index - 1) % #list) + 1]
end

-- Create an anchored, smooth part. Any property can be passed in `props`.
-- `Parent` is applied last so the part is fully configured before it replicates.
function ArenaKit.part(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	local parent = props.Parent
	for key, value in props do
		if key ~= "Parent" then
			(p :: any)[key] = value
		end
	end
	p.Parent = parent
	return p
end

-- Put big text on one face of a part.
function ArenaKit.surfaceText(part: BasePart, text: string, face: Enum.NormalId?, color: Color3?): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Face = face or Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.LightInfluence = 0
	gui.Parent = part

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = gui
	return label
end

-- Floating name tag above a part or model.
function ArenaKit.billboard(adornee: Instance, text: string, studsOffset: Vector3?, color: Color3?): TextLabel
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(260, 60)
	gui.StudsOffset = studsOffset or Vector3.new(0, 4, 0)
	gui.AlwaysOnTop = false
	gui.MaxDistance = 250
	gui.LightInfluence = 0
	gui.Adornee = adornee :: any
	gui.Parent = adornee

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = color or Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0.2
	label.Text = text
	label.Parent = gui
	return label
end

-- Evenly spaced spawn points on a circle, all facing the centre.
function ArenaKit.ring(center: Vector3, radius: number, count: number, height: number?): { CFrame }
	local spots = {}
	local y = height or 3
	for i = 1, math.max(count, 1) do
		local angle = (i - 1) / math.max(count, 1) * math.pi * 2
		local pos = center + Vector3.new(math.cos(angle) * radius, y, math.sin(angle) * radius)
		table.insert(spots, CFrame.lookAt(pos, Vector3.new(center.X, pos.Y, center.Z)))
	end
	return spots
end

function ArenaKit.getCharacter(player: Player): Model?
	local character = player.Character
	if character and character.Parent then
		return character
	end
	return nil
end

function ArenaKit.getRoot(player: Player): BasePart?
	local character = ArenaKit.getCharacter(player)
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function ArenaKit.getHumanoid(player: Player): Humanoid?
	local character = ArenaKit.getCharacter(player)
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return humanoid
	end
	return nil
end

function ArenaKit.teleport(player: Player, cframe: CFrame)
	local character = ArenaKit.getCharacter(player)
	if character then
		character:PivotTo(cframe)
		local root = character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end
	end
end

function ArenaKit.setFrozen(player: Player, frozen: boolean)
	local root = ArenaKit.getRoot(player)
	if root then
		root.Anchored = frozen
	end
end

-- Which player (if any) owns the character this part belongs to.
function ArenaKit.playerFromPart(part: Instance): Player?
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		local player = Players:GetPlayerFromCharacter(model)
		if player then
			return player
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return nil
end

-- Remove every tool tagged as an arena tool from a player.
function ArenaKit.stripArenaTools(player: Player)
	local containers = { player:FindFirstChildOfClass("Backpack"), player.Character }
	for _, container in containers do
		if container then
			for _, item in container:GetChildren() do
				if item:IsA("Tool") and item:GetAttribute("ArenaTool") then
					item:Destroy()
				end
			end
		end
	end
end

return ArenaKit
