-- Loads the detailed prop models listed in Shared/Assets.PropModels and hands
-- them to Props as templates. Runs in the background; anything that fails to
-- load (or has scripts in it) is skipped and the built-in prop is used.

local InsertService = game:GetService("InsertService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)
local Props = require(script.Parent.Parent.Props)

local PropModels = {}
PropModels.loaded = {} :: { string }

function PropModels.load()
	local folder = Instance.new("Folder")
	folder.Name = "PropTemplates"
	folder.Parent = ServerStorage
	for kind, id in Assets.PropModels do
		if not Props.has(kind) then
			continue
		end
		local ok, asset = pcall(function()
			return InsertService:LoadAsset(id)
		end)
		if not ok or not asset then
			warn(string.format("[Taskgames] Prop model %s (%d) didn't load; using the built-in one. Open https://create.roblox.com/store/asset/%d and press Get. (%s)", kind, id, id, tostring(asset)))
			continue
		end
		local hasParts = false
		for _, d in asset:GetDescendants() do
			if d:IsA("BaseScript") or d:IsA("ModuleScript") or d:IsA("Sound") or d:IsA("ProximityPrompt") or d:IsA("ClickDetector") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				hasParts = true
			end
		end
		if hasParts then
			local template = Instance.new("Model")
			template.Name = kind
			for _, c in asset:GetChildren() do
				c.Parent = template
			end
			template.Parent = folder
			Props.templates[kind] = template
			table.insert(PropModels.loaded, kind)
		end
		asset:Destroy()
	end
end

function PropModels.start()
	task.spawn(PropModels.load)
end

return PropModels
