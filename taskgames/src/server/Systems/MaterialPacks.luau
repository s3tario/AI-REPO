-- Loads the free PBR material packs listed in Shared/Assets and uses them to
-- override Roblox's base materials (grass, brick, wood, plaster...), which
-- upgrades the whole house, grounds and studio at once. Runs in the
-- background; anything that fails to load is skipped with a warning.

local InsertService = game:GetService("InsertService")
local MaterialService = game:GetService("MaterialService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Assets = require(ReplicatedStorage:WaitForChild("Shared").Assets)

local MaterialPacks = {}

MaterialPacks.loaded = {} :: { string }
MaterialPacks.overrides = {} :: { [string]: string }

local function skipped(name: string): boolean
	for _, word in Assets.SkipVariants do
		if string.find(string.lower(name), string.lower(word), 1, true) then
			return true
		end
	end
	return false
end

function MaterialPacks.load()
	local taken: { [Enum.Material]: boolean } = {}
	for _, pack in Assets.MaterialPacks do
		local ok, model = pcall(function()
			return InsertService:LoadAsset(pack.id)
		end)
		if not ok or not model then
			warn(string.format("[Taskgames] Material pack %s (%d) didn't load. Open https://create.roblox.com/store/asset/%d and press Get. (%s)", pack.name, pack.id, pack.id, tostring(model)))
			continue
		end
		table.insert(MaterialPacks.loaded, pack.name)
		for _, d in model:GetDescendants() do
			if d:IsA("MaterialVariant") and not skipped(d.Name) then
				d.Parent = MaterialService
				local base = d.BaseMaterial
				if not taken[base] then
					local set = pcall(function()
						MaterialService:SetBaseMaterialOverride(base, d.Name)
					end)
					if set then
						taken[base] = true
						MaterialPacks.overrides[base.Name] = d.Name
					end
				end
			end
		end
		model:Destroy()
	end
end

function MaterialPacks.start()
	task.spawn(MaterialPacks.load)
end

return MaterialPacks
