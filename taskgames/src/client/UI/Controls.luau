-- In-task controls: the DROP button / F key while carrying, and aiming
-- throwable tools at where you click or tap.

local ContextActionService = game:GetService("ContextActionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = require(ReplicatedStorage:WaitForChild("Shared").Net)
local Theme = require(script.Parent.Theme)

local player = Players.LocalPlayer

local Controls = {}

function Controls.init(gui: ScreenGui)
	local drop = Theme.button({ Name = "Drop", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -24, 1, -100), Size = UDim2.fromOffset(150, 56), TextSize = 22, Text = "DROP (F)", Visible = false, Parent = gui })
	Theme.stroke(Theme.Gold, 2).Parent = drop

	local function sendDrop()
		if player:GetAttribute("Carrying") then
			Net.TaskAction:FireServer("Drop")
		end
	end
	drop.Activated:Connect(sendDrop)

	local function onCarrying()
		local carrying = player:GetAttribute("Carrying") ~= nil
		drop.Visible = carrying
		if carrying then
			ContextActionService:BindAction("TaskgamesDrop", function(_, state)
				if state == Enum.UserInputState.Begin then
					sendDrop()
				end
				return Enum.ContextActionResult.Sink
			end, false, Enum.KeyCode.F, Enum.KeyCode.ButtonX)
		else
			ContextActionService:UnbindAction("TaskgamesDrop")
		end
	end
	player:GetAttributeChangedSignal("Carrying"):Connect(onCarrying)
	onCarrying()

	-- Throwables: any tool tagged AimTool fires "Aim" with the mouse/tap hit position.
	local mouse = player:GetMouse()
	local watched: { [Instance]: boolean } = {}
	local function watch(child: Instance)
		if watched[child] or not child:IsA("Tool") then
			return
		end
		watched[child] = true
		child.Destroying:Connect(function()
			watched[child] = nil
		end)
		if child:GetAttribute("AimTool") then
			child.Activated:Connect(function()
				mouse.TargetFilter = player.Character
				Net.TaskAction:FireServer("Aim", mouse.Hit.Position)
			end)
		end
	end
	local function hook()
		local backpack = player:WaitForChild("Backpack")
		backpack.ChildAdded:Connect(watch)
		for _, c in backpack:GetChildren() do
			watch(c)
		end
		local character = player.Character
		if character then
			character.ChildAdded:Connect(watch)
		end
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.1)
		hook()
	end)
	if player.Character then
		hook()
	end
end

return Controls
