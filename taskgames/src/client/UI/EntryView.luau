-- Renders a judged entry (text, drawing or build) into a frame.

local Theme = require(script.Parent.Theme)

local make, label = Theme.make, Theme.label

local EntryView = {}

local SHAPES = { "Block", "Wedge", "Ball", "Cylinder" }

local function drawing(parent: GuiObject, entry: { [string]: any })
	local size = tonumber(entry.size) or 24
	local pixels = entry.pixels or ""
	local palette = entry.palette or {}
	local canvas = make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), Parent = parent }, { make("UIAspectRatioConstraint", { AspectRatio = 1 }) })
	for y = 0, size - 1 do
		local x = 0
		while x < size do
			local c = string.sub(pixels, y * size + x + 1, y * size + x + 1)
			-- merge runs of the same colour into one frame
			local run = 1
			while x + run < size and string.sub(pixels, y * size + x + run + 1, y * size + x + run + 1) == c do
				run += 1
			end
			if c ~= "0" and c ~= "" then
				local hex = palette[tonumber(c)]
				if hex then
					make("Frame", { BorderSizePixel = 0, Position = UDim2.fromScale(x / size, y / size), Size = UDim2.fromScale(run / size + 0.002, 1 / size + 0.002), BackgroundColor3 = Color3.fromHex(hex), Parent = canvas })
				end
			end
			x += run
		end
	end
end

local function build(parent: GuiObject, entry: { [string]: any })
	local vp = make("ViewportFrame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(170, 205, 235), Ambient = Color3.fromRGB(170, 170, 170), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(-1, -2, -1), Parent = parent }, { Theme.corner(8) })
	local world = make("WorldModel", { Parent = vp })
	make("Part", { Anchored = true, Size = Vector3.new(26, 0.4, 26), CFrame = CFrame.new(0, -0.2, 0), Color = Color3.fromRGB(235, 232, 222), Material = Enum.Material.SmoothPlastic, Parent = world })
	local top = 2
	for _, p in entry.parts or {} do
		if type(p) == "table" and p.p and p.z then
			local shape = SHAPES[p.s or 1] or "Block"
			local inst
			if shape == "Wedge" then
				inst = Instance.new("WedgePart")
			else
				inst = Instance.new("Part")
				if shape == "Ball" then
					inst.Shape = Enum.PartType.Ball
				elseif shape == "Cylinder" then
					inst.Shape = Enum.PartType.Cylinder
				end
			end
			inst.Anchored = true
			inst.Size = Vector3.new(p.z[1], p.z[2], p.z[3])
			local r = p.r or { 0, 0, 0 }
			inst.CFrame = CFrame.new(p.p[1], p.p[2], p.p[3]) * CFrame.fromEulerAnglesYXZ(r[1], r[2], r[3])
			inst.Color = p.h and Color3.fromHex(p.h) or Color3.new(1, 1, 1)
			inst.Material = Enum.Material.SmoothPlastic
			inst.Parent = world
			top = math.max(top, p.p[2] + p.z[2] / 2)
		end
	end
	local cam = Instance.new("Camera")
	local dist = 26 + top * 0.8
	cam.CFrame = CFrame.lookAt(Vector3.new(dist * 0.55, top * 0.6 + dist * 0.45, dist * 0.8), Vector3.new(0, top * 0.4, 0))
	cam.FieldOfView = 50
	cam.Parent = vp
	vp.CurrentCamera = cam
	-- Slow turntable
	task.spawn(function()
		local a = 0
		while vp.Parent do
			a += 0.01
			cam.CFrame = CFrame.lookAt(Vector3.new(math.cos(a) * dist * 0.9, top * 0.6 + dist * 0.45, math.sin(a) * dist * 0.9), Vector3.new(0, top * 0.4, 0))
			task.wait(1 / 30)
		end
	end)
end

function EntryView.render(parent: GuiObject, entry: { [string]: any }?)
	Theme.clear(parent)
	if not entry or entry.kind == "none" then
		label({ Size = UDim2.fromScale(1, 1), Font = Theme.Title, TextSize = 22, TextColor3 = Theme.Muted, Text = "No entry.", Parent = parent })
	elseif entry.kind == "text" then
		label({ Size = UDim2.fromScale(1, 1), Font = Theme.Serif, TextSize = 22, TextScaled = false, Text = "\u{201C}" .. (entry.text or "") .. "\u{201D}", Parent = parent })
	elseif entry.kind == "drawing" then
		drawing(parent, entry)
	elseif entry.kind == "build" then
		build(parent, entry)
	end
end

return EntryView
