-- Gathers every task definition from the modules in this folder.
-- Each module returns an array of task tables (see TaskRunner for the fields).

local TaskList = {
	all = {},
	byId = {},
}

for _, module in script:GetChildren() do
	if module:IsA("ModuleScript") then
		local ok, list = pcall(require, module)
		if ok and type(list) == "table" then
			for _, def in list do
				if TaskList.byId[def.id] then
					warn("[Taskgames] Duplicate task id:", def.id)
				else
					TaskList.byId[def.id] = def
					table.insert(TaskList.all, def)
				end
			end
		else
			warn("[Taskgames] Couldn't load task list", module.Name, list)
		end
	end
end

table.sort(TaskList.all, function(a, b)
	return a.id < b.id
end)

return TaskList
