-- The Taskgames look: a late-night TV studio. Ink-black felt panels with brass
-- hairlines and corner brackets, oxblood buttons, broadcast headings (Oswald),
-- typewritten task cards on real paper stock, handwritten notes.
-- Everything here is shared by every screen.

local TweenService = game:GetService("TweenService")

local Theme = {}

-- Palette ------------------------------------------------------------------
Theme.Ink = Color3.fromRGB(43, 32, 38) -- text on paper
Theme.Panel = Color3.fromRGB(21, 20, 27) -- panel base
Theme.Navy = Color3.fromRGB(34, 33, 44) -- secondary buttons, bars
Theme.PanelLight = Color3.fromRGB(40, 38, 51) -- raised rows / sections
Theme.Line = Color3.fromRGB(74, 70, 88) -- dividers
Theme.Gold = Color3.fromRGB(214, 178, 96) -- brass: rules, headings, numbers
Theme.GoldDeep = Color3.fromRGB(150, 116, 52)
Theme.Red = Color3.fromRGB(160, 42, 46) -- oxblood: primary actions
Theme.Signal = Color3.fromRGB(226, 72, 58) -- urgent (last ten seconds)
Theme.Cream = Color3.fromRGB(242, 234, 219)
Theme.White = Color3.fromRGB(246, 242, 234)
Theme.Muted = Color3.fromRGB(170, 164, 184)
Theme.Green = Color3.fromRGB(58, 128, 96)
Theme.Pink = Color3.fromRGB(196, 86, 120)
Theme.Blue = Color3.fromRGB(62, 120, 172)
Theme.Purple = Color3.fromRGB(104, 80, 156)

-- Type ---------------------------------------------------------------------
Theme.Title = Enum.Font.Oswald -- broadcast headings, buttons
Theme.Body = Enum.Font.Roboto
Theme.Bold = Enum.Font.ArimoBold
Theme.Serif = Enum.Font.Merriweather
Theme.Type = Enum.Font.SpecialElite -- typewriter (task cards)
Theme.Hand = Enum.Font.PatrickHand -- handwriting (hidden notes, Pip)
Theme.Mono = Enum.Font.RobotoMono -- timers, scores

-- Textures (Creator Store decals, shown through rbxthumb so no upload is needed)
Theme.Textures = {
	Paper = 132770860, -- cream card stock with soft edges
	AgedPaper = 4061980998,
	Felt = 118921836767473, -- dark felt for panels
	Grain = 9392437747, -- film grain overlay
	Linen = 17363187416,
}

function Theme.image(id: number, size: number?): string
	local s = size or 420
	return string.format("rbxthumb://type=Asset&id=%d&w=%d&h=%d", id, s, s)
end

function Theme.make(className: string, props: { [string]: any }, children: { Instance }?): any
	local inst = Instance.new(className)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	if children then
		for _, c in children do
			c.Parent = inst
		end
	end
	inst.Parent = parent
	return inst
end

local make = Theme.make

function Theme.corner(r: number): UICorner
	return make("UICorner", { CornerRadius = UDim.new(0, r) })
end

function Theme.stroke(color: Color3, thickness: number?, transparency: number?): UIStroke
	return make("UIStroke", { Color = color, Thickness = thickness or 1, Transparency = transparency or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
end

function Theme.pad(px: number): UIPadding
	return make("UIPadding", { PaddingTop = UDim.new(0, px), PaddingBottom = UDim.new(0, px), PaddingLeft = UDim.new(0, px), PaddingRight = UDim.new(0, px) })
end

function Theme.list(padding: number?, horizontal: boolean?): UIListLayout
	return make("UIListLayout", {
		Padding = UDim.new(0, padding or 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		FillDirection = horizontal and Enum.FillDirection.Horizontal or Enum.FillDirection.Vertical,
	})
end

function Theme.label(props: { [string]: any }): TextLabel
	local defaults: { [string]: any } = { BackgroundTransparency = 1, Font = Theme.Body, TextColor3 = Theme.White, TextSize = 16, TextWrapped = true }
	for k, v in props do
		defaults[k] = v
	end
	return make("TextLabel", defaults)
end

-- A tiled texture behind everything else in `parent`.
-- Offsets that undo the parent's UIPadding, so decoration covers the whole frame.
local function unpadded(parent: Instance, inset: number): (UDim2, UDim2)
	local pad = parent:FindFirstChildOfClass("UIPadding")
	local l, t, r, b = 0, 0, 0, 0
	if pad then
		l, t, r, b = pad.PaddingLeft.Offset, pad.PaddingTop.Offset, pad.PaddingRight.Offset, pad.PaddingBottom.Offset
	end
	return UDim2.fromOffset(-l + inset, -t + inset), UDim2.new(1, l + r - inset * 2, 1, t + b - inset * 2)
end

function Theme.texture(parent: GuiObject, id: number, opts: { [string]: any }?): ImageLabel
	local o = opts or {}
	local pos, size = unpadded(parent, 0)
	return make("ImageLabel", {
		Name = "Texture",
		Position = pos,
		Size = size,
		BackgroundTransparency = 1,
		Image = Theme.image(id),
		ImageColor3 = o.color or Color3.new(1, 1, 1),
		ImageTransparency = o.transparency or 0,
		ScaleType = o.stretch and Enum.ScaleType.Stretch or Enum.ScaleType.Tile,
		TileSize = UDim2.fromOffset(o.tile or 210, o.tile or 210),
		ZIndex = 0,
		Parent = parent,
	}, o.corner and { Theme.corner(o.corner) } or nil)
end

-- Thin brass rule (horizontal unless `vertical`).
function Theme.rule(parent: Instance, position: UDim2, size: UDim2, color: Color3?, transparency: number?): Frame
	return make("Frame", { Name = "Rule", Position = position, Size = size, BackgroundColor3 = color or Theme.Gold, BackgroundTransparency = transparency or 0, BorderSizePixel = 0, Parent = parent })
end

-- Little L-shaped brass brackets in the four corners of a frame.
function Theme.brackets(parent: GuiObject, inset: number?, length: number?, color: Color3?)
	local l = length or 14
	local pad = parent:FindFirstChildOfClass("UIPadding")
	local i = (inset or 6) - (pad and pad.PaddingLeft.Offset or 0)
	local c = color or Theme.Gold
	for _, corner in { { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } } do
		local ax, ay = corner[1], corner[2]
		local pos = UDim2.new(ax, ax == 0 and i or -i, ay, ay == 0 and i or -i)
		make("Frame", { Name = "Bracket", AnchorPoint = Vector2.new(ax, ay), Position = pos, Size = UDim2.fromOffset(l, 2), BackgroundColor3 = c, BorderSizePixel = 0, ZIndex = 3, Parent = parent })
		make("Frame", { Name = "Bracket", AnchorPoint = Vector2.new(ax, ay), Position = pos, Size = UDim2.fromOffset(2, l), BackgroundColor3 = c, BorderSizePixel = 0, ZIndex = 3, Parent = parent })
	end
end

-- The "TG" monogram roundel used on panels, cards and the HUD.
function Theme.monogram(parent: Instance, size: number, props: { [string]: any }?): Frame
	local p = props or {}
	local seal = make("Frame", {
		Name = "Monogram",
		AnchorPoint = p.AnchorPoint or Vector2.new(0, 0.5),
		Position = p.Position or UDim2.new(0, 0, 0.5, 0),
		Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = p.color or Theme.Red,
		ZIndex = p.ZIndex or 2,
		Parent = parent,
	}, { Theme.corner(size), Theme.stroke(Theme.Gold, math.max(1, size / 22)) })
	make("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, -size * 0.22, 1, -size * 0.22), BackgroundTransparency = 1, ZIndex = seal.ZIndex, Parent = seal }, { Theme.corner(size), Theme.stroke(Theme.Gold, 1, 0.45) })
	Theme.label({ Size = UDim2.fromScale(1, 1), Font = Theme.Serif, TextScaled = true, TextColor3 = Theme.Gold, Text = "TG", ZIndex = seal.ZIndex + 1, Parent = seal })
	make("UIPadding", { PaddingTop = UDim.new(0.26, 0), PaddingBottom = UDim.new(0.26, 0), PaddingLeft = UDim.new(0.2, 0), PaddingRight = UDim.new(0.2, 0), Parent = seal:FindFirstChildOfClass("TextLabel") })
	return seal
end

local function lighten(c: Color3, amount: number): Color3
	return c:Lerp(Color3.new(1, 1, 1), amount)
end
Theme.lighten = lighten

-- Flat broadcast-style button: solid fill, hairline edge, a highlight line
-- along the top, Oswald caps. Hover lightens, press squashes slightly.
function Theme.button(props: { [string]: any }): TextButton
	local defaults: { [string]: any } = {
		BackgroundColor3 = Theme.Red,
		Font = Theme.Title,
		TextColor3 = Theme.White,
		TextSize = 17,
		AutoButtonColor = false,
		Size = UDim2.fromOffset(120, 40),
	}
	for k, v in props do
		defaults[k] = v
	end
	if type(defaults.Text) == "string" then
		defaults.Text = string.upper(defaults.Text)
	end
	local b = make("TextButton", defaults, {
		Theme.corner(3),
		Theme.stroke(Color3.new(0, 0, 0), 1, 0.35),
		make("UIScale", { Name = "PressScale", Scale = 1 }),
	})
	make("Frame", { Name = "Shine", Position = UDim2.fromOffset(2, 1), Size = UDim2.new(1, -4, 0, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.78, BorderSizePixel = 0, Parent = b })
	make("Frame", { Name = "Shade", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 2, 1, -1), Size = UDim2.new(1, -4, 0, 2), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.7, BorderSizePixel = 0, Parent = b })
	local base: Color3 = b.BackgroundColor3
	local hovering = false
	local quick = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	local scale = b:FindFirstChild("PressScale") :: UIScale
	local function alive(): boolean
		return b.Parent ~= nil and scale ~= nil and scale.Parent ~= nil
	end
	b.MouseEnter:Connect(function()
		if not alive() then
			return
		end
		hovering = true
		base = b.BackgroundColor3
		TweenService:Create(b, quick, { BackgroundColor3 = lighten(base, 0.12) }):Play()
	end)
	b.MouseLeave:Connect(function()
		if hovering and alive() then
			hovering = false
			TweenService:Create(b, quick, { BackgroundColor3 = base }):Play()
		end
	end)
	b.MouseButton1Down:Connect(function()
		if not alive() then
			return
		end
		TweenService:Create(scale, quick, { Scale = 0.96 }):Play()
	end)
	b.MouseButton1Up:Connect(function()
		if not alive() then
			return
		end
		TweenService:Create(scale, quick, { Scale = 1 }):Play()
	end)
	return b
end

-- An outlined (secondary) button.
function Theme.ghostButton(props: { [string]: any }): TextButton
	props.BackgroundColor3 = props.BackgroundColor3 or Theme.Navy
	local b = Theme.button(props)
	local s = b:FindFirstChildOfClass("UIStroke")
	if s then
		s.Color = Theme.Gold
		s.Transparency = 0.45
	end
	return b
end

function Theme.pop(frame: GuiObject)
	frame.Visible = true
	local scale = frame:FindFirstChild("PopScale") or make("UIScale", { Name = "PopScale", Parent = frame })
	scale.Scale = 0.94
	TweenService:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

local DECOR = { Texture = true, Hairline = true, Bracket = true }
local KEEP = { UIListLayout = true, UIGridLayout = true, UIPadding = true, UICorner = true, UIStroke = true, UISizeConstraint = true, UIScale = true }

function Theme.clear(container: Instance, keepLayouts: boolean?)
	for _, c in container:GetChildren() do
		if not (keepLayouts and KEEP[c.ClassName]) and not DECOR[c.Name] then
			c:Destroy()
		end
	end
end

-- Dark felt surface with grain and a brass hairline inset: the base for
-- panels, bars and cards in the studio style.
function Theme.surface(frame: GuiObject, opts: { [string]: any }?)
	local o = opts or {}
	Theme.texture(frame, Theme.Textures.Felt, { transparency = o.feltTransparency or 0.55, color = Color3.fromRGB(120, 116, 140), tile = 180, corner = o.corner })
	Theme.texture(frame, Theme.Textures.Grain, { transparency = 0.93, tile = 128, corner = o.corner })
	if o.hairline ~= false then
		local pos, size = unpadded(frame, 4)
		make("Frame", { Name = "Hairline", Position = pos, Size = size, BackgroundTransparency = 1, ZIndex = 0, Parent = frame }, {
			Theme.corner(math.max(0, (o.corner or 4) - 2)),
			Theme.stroke(Theme.Gold, 1, 0.62),
		})
	end
end

-- A centred modal panel with a title; returns the panel and its content frame.
function Theme.panel(parent: Instance, name: string, size: UDim2, title: string): (Frame, Frame, TextLabel)
	local panel = make("Frame", {
		Name = name,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		BackgroundColor3 = Theme.Panel,
		BackgroundTransparency = 0.02,
		Visible = false,
		Parent = parent,
	}, {
		Theme.corner(6),
		Theme.stroke(Color3.new(0, 0, 0), 2, 0.25),
	})
	Theme.surface(panel, { corner = 6 })
	Theme.brackets(panel, 9, 16)
	make("UISizeConstraint", { MaxSize = Vector2.new(size.X.Offset > 0 and size.X.Offset or 900, size.Y.Offset > 0 and size.Y.Offset or 700), Parent = panel })
	-- Header: monogram, spaced caps title, brass rule
	local header = make("Frame", { Name = "Header", Position = UDim2.fromOffset(18, 14), Size = UDim2.new(1, -36, 0, 34), BackgroundTransparency = 1, Parent = panel })
	Theme.monogram(header, 30)
	local heading = Theme.label({ Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -90, 1, 0), Font = Theme.Title, TextSize = 26, TextColor3 = Theme.Cream, TextXAlignment = Enum.TextXAlignment.Left, TextWrapped = false, TextTruncate = Enum.TextTruncate.AtEnd, Text = string.upper(title), Parent = header })
	Theme.rule(panel, UDim2.fromOffset(18, 54), UDim2.new(1, -36, 0, 1), Theme.Gold, 0.2)
	Theme.rule(panel, UDim2.fromOffset(18, 57), UDim2.new(1, -36, 0, 1), Theme.Gold, 0.75)
	local content = make("Frame", { Name = "Content", Position = UDim2.fromOffset(18, 68), Size = UDim2.new(1, -36, 1, -84), BackgroundTransparency = 1, Parent = panel })
	return panel, content, heading
end

-- A raised section inside a panel: brass accent bar on the left, caps heading.
function Theme.section(parent: Instance, title: string, order: number): Frame
	local f = make("Frame", { Size = UDim2.new(1, -8, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = Theme.PanelLight, BackgroundTransparency = 0.15, LayoutOrder = order, Parent = parent }, {
		Theme.corner(3),
		Theme.stroke(Theme.Line, 1, 0.4),
		make("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 12) }),
		Theme.list(7),
	})
	local head = make("Frame", { Name = "Head", Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, LayoutOrder = 0, Parent = f })
	make("Frame", { Name = "Accent", Position = UDim2.fromOffset(-16, -2), Size = UDim2.fromOffset(3, 28), BackgroundColor3 = Theme.Gold, BorderSizePixel = 0, Parent = head })
	Theme.label({ Size = UDim2.fromScale(1, 1), Font = Theme.Title, TextSize = 18, TextColor3 = Theme.Gold, TextXAlignment = Enum.TextXAlignment.Left, Text = string.upper(title), Parent = head })
	return f
end

return Theme
