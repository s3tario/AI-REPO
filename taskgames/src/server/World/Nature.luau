-- Trees, shrubs and flowers from layered parts with natural colour variation.

local Kit = require(script.Parent.Parent.Kit)

local part = Kit.part

local Nature = {}

local LEAF = Enum.Material.LeafyGrass
local BARK = Color3.fromRGB(95, 78, 62)

-- Broad shade tree (oak/maple): trunk, a few branches and a cloud of leaf balls.
function Nature.tree(parent: Instance, base: Vector3, height: number, rng: Random, tint: Color3?)
	local model = Instance.new("Model")
	model.Name = "Tree"
	local trunkH = height * 0.45
	local trunkD = height * 0.07
	Kit.cylinder({ Name = "Trunk", Color = Kit.vary(BARK, 0.05, rng), Material = Enum.Material.Wood, Parent = model }, base - Vector3.new(0, 0.5, 0), trunkH + 0.5, trunkD)
	local crownCenter = base + Vector3.new(0, trunkH + height * 0.22, 0)
	local leaf = tint or Color3.fromRGB(78, 150, 52)
	for _ = 1, 3 do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.6, 1), rng:NextNumber(-1, 1)).Unit
		local len = height * 0.28
		local start = base + Vector3.new(0, trunkH * 0.85, 0)
		local finish = start + dir * len
		part({ Name = "Branch", Size = Vector3.new(trunkD * 0.45, trunkD * 0.45, len), CFrame = CFrame.lookAt((start + finish) / 2, finish), Color = BARK, Material = Enum.Material.Wood, Parent = model })
	end
	local blobs = math.floor(10 + height * 0.25)
	for _ = 1, blobs do
		local off = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-0.55, 0.7), rng:NextNumber(-1, 1)) * height * 0.32
		local d = height * rng:NextNumber(0.22, 0.36)
		Kit.ball({ Name = "Leaves", Color = Kit.vary(leaf, 0.08, rng), Material = LEAF, CanCollide = false, Parent = model }, crownCenter + off, d)
	end
	model.Parent = parent
	return model
end

-- Tall evergreen (magnolia-ish dark glossy cone).
function Nature.evergreen(parent: Instance, base: Vector3, height: number, rng: Random)
	local model = Instance.new("Model")
	model.Name = "Evergreen"
	Kit.cylinder({ Name = "Trunk", Color = BARK, Material = Enum.Material.Wood, Parent = model }, base, height * 0.25, height * 0.05)
	local layers = 6
	for i = 0, layers - 1 do
		local t = i / layers
		local y = height * (0.15 + t * 0.8)
		local r = height * 0.32 * (1 - t * 0.8)
		for _ = 1, 4 do
			local off = Vector3.new(rng:NextNumber(-r, r) * 0.5, 0, rng:NextNumber(-r, r) * 0.5)
			Kit.ball({ Name = "Leaves", Color = Kit.vary(Color3.fromRGB(36, 110, 52), 0.06, rng), Material = LEAF, CanCollide = false, Parent = model }, base + Vector3.new(0, y, 0) + off, r * 1.2)
		end
	end
	model.Parent = parent
	return model
end

-- Fruit tree for the orchard: smaller crown dotted with apples.
function Nature.fruitTree(parent: Instance, base: Vector3, rng: Random, fruit: Color3)
	local model = Nature.tree(parent, base, rng:NextNumber(14, 18), rng, Color3.fromRGB(95, 165, 55))
	local leaves = {}
	for _, child in model:GetChildren() do
		if child.Name == "Leaves" then
			table.insert(leaves, child)
		end
	end
	for _ = 1, 14 do
		local blob = leaves[rng:NextInteger(1, #leaves)] :: BasePart
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 0.3), rng:NextNumber(-1, 1)).Unit
		Kit.ball({ Name = "Fruit", Color = fruit, Material = Enum.Material.SmoothPlastic, CanCollide = false, Parent = model }, blob.Position + dir * blob.Size.X * 0.48, 0.7)
	end
	return model
end

-- Clipped boxwood ball.
function Nature.boxwood(parent: Instance, base: Vector3, size: number, rng: Random)
	local color = Kit.vary(Color3.fromRGB(46, 120, 44), 0.05, rng)
	Kit.ball({ Name = "Boxwood", Color = color, Material = LEAF, Parent = parent }, base + Vector3.new(0, size * 0.42, 0), size)
	for _ = 1, 3 do
		local off = Vector3.new(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0.2, 0.5), rng:NextNumber(-0.25, 0.25)) * size
		Kit.ball({ Name = "BoxwoodTuft", Color = Kit.vary(color, 0.04, rng), Material = LEAF, CanCollide = false, Parent = parent }, base + off, size * 0.7)
	end
end

-- Hydrangea: leafy mound with big blue/pink flower heads (from photo 2).
function Nature.hydrangea(parent: Instance, base: Vector3, size: number, rng: Random)
	Kit.ball({ Name = "Hydrangea", Color = Color3.fromRGB(60, 135, 52), Material = LEAF, Parent = parent }, base + Vector3.new(0, size * 0.35, 0), size)
	for _ = 1, 9 do
		local dir = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0.1, 1), rng:NextNumber(-1, 1)).Unit
		local hue = rng:NextNumber() < 0.6 and rng:NextNumber(0.58, 0.66) or rng:NextNumber(0.88, 0.95)
		Kit.ball({ Name = "Bloom", Color = Color3.fromHSV(hue, rng:NextNumber(0.45, 0.7), 1), Material = Enum.Material.Fabric, CanCollide = false, Parent = parent }, base + Vector3.new(0, size * 0.35, 0) + dir * size * 0.45, size * rng:NextNumber(0.28, 0.38))
	end
end

-- A strip of flowers (annuals) in a bed.
function Nature.flowers(parent: Instance, from: Vector3, to: Vector3, count: number, rng: Random)
	for _ = 1, count do
		local t = rng:NextNumber()
		local p = from:Lerp(to, t) + Vector3.new(rng:NextNumber(-0.8, 0.8), 0, rng:NextNumber(-0.8, 0.8))
		part({ Name = "Stem", Size = Vector3.new(0.12, 0.9, 0.12), Position = p + Vector3.new(0, 0.45, 0), Color = Color3.fromRGB(60, 120, 50), CanCollide = false, CastShadow = false, Parent = parent })
		local colors = { Color3.fromRGB(255, 50, 90), Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 200, 20), Color3.fromRGB(190, 80, 255), Color3.fromRGB(255, 120, 30), Color3.fromRGB(40, 150, 255) }
		Kit.ball({ Name = "Flower", Color = colors[rng:NextInteger(1, #colors)], CanCollide = false, CastShadow = false, Parent = parent }, p + Vector3.new(0, 1, 0), 0.5)
	end
end

return Nature
