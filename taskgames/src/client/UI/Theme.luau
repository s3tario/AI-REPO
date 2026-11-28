-- Colours, fonts and tiny helpers for building UI in code.

local TweenService = game:GetService("TweenService")

local Theme = {}

Theme.Navy = Color3.fromRGB(36, 26, 92)
Theme.Panel = Color3.fromRGB(24, 18, 52)
Theme.PanelLight = Color3.fromRGB(58, 42, 118)
Theme.Gold = Color3.fromRGB(255, 204, 51)
Theme.Red = Color3.fromRGB(255, 64, 110)
Theme.Cream = Color3.fromRGB(255, 246, 222)
Theme.Ink = Color3.fromRGB(52, 30, 40)
Theme.White = Color3.new(1, 1, 1)
Theme.Muted = Color3.fromRGB(200, 196, 235)
Theme.Green = Color3.fromRGB(32, 205, 120)
Theme.Pink = Color3.fromRGB(255, 92, 200)
Theme.Blue = Color3.fromRGB(40, 160, 255)
Theme.Purple = Color3.fromRGB(150, 80, 255)

Theme.Title = Enum.Font.FredokaOne
Theme.Body = Enum.Font.GothamMedium
Theme.Bold = Enum.Font.GothamBold
Theme.Serif = Enum.Font.Merriweather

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

function Theme.stroke(color: Color3, thickness: number?): UIStroke
	return make("UIStroke", { Color = color, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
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

function Theme.button(props: { [string]: any }): TextButton
	local defaults: { [string]: any } = {
		BackgroundColor3 = Theme.Red,
		Font = Theme.Title,
		TextColor3 = Theme.White,
		TextSize = 18,
		AutoButtonColor = true,
		Size = UDim2.fromOffset(120, 40),
	}
	for k, v in props do
		defaults[k] = v
	end
	-- glossy top-to-bottom shine over whatever colour the button has
	local b = make("TextButton", defaults, {
		Theme.corner(10),
		make("UIGradient", { Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 210)), Rotation = 90 }),
	})
	return b
end

function Theme.pop(frame: GuiObject)
	frame.Visible = true
	local scale = frame:FindFirstChildOfClass("UIScale") or make("UIScale", { Parent = frame })
	scale.Scale = 0.85
	TweenService:Create(scale, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
end

function Theme.clear(container: Instance, keepLayouts: boolean?)
	for _, c in container:GetChildren() do
		if not (keepLayouts and (c:IsA("UIListLayout") or c:IsA("UIGridLayout") or c:IsA("UIPadding") or c:IsA("UICorner") or c:IsA("UIStroke") or c:IsA("UISizeConstraint") or c:IsA("UIScale"))) then
			c:Destroy()
		end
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
		BackgroundTransparency = 0.04,
		Visible = false,
		Parent = parent,
	}, {
		Theme.corner(16),
		Theme.pad(14),
		make("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(150, 140, 200)), Rotation = 90 }),
		make("UIStroke", { Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = Color3.new(1, 1, 1) }, {
			make("UIGradient", { Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Theme.Gold),
				ColorSequenceKeypoint.new(0.5, Theme.Pink),
				ColorSequenceKeypoint.new(1, Theme.Blue),
			}), Rotation = 45 }),
		}),
	})
	make("UISizeConstraint", { MaxSize = Vector2.new(size.X.Offset > 0 and size.X.Offset or 900, size.Y.Offset > 0 and size.Y.Offset or 700), Parent = panel })
	local heading = Theme.label({ Size = UDim2.new(1, 0, 0, 32), Font = Theme.Title, TextSize = 26, TextColor3 = Theme.Gold, Text = title, Parent = panel })
	local content = make("Frame", { Name = "Content", Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1, Parent = panel })
	return panel, content, heading
end

return Theme
