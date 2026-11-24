--!strict
-- Remotes. The server creates them; clients wait for them.
--   GameEvent   server -> client   (kind: string, data: table)
--   TaskAction  client -> server   (action: string, payload: any)  during a task
--   Request     client -> server   (kind: string, payload: any)    lobby, roles, parties, judging

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "TaskgamesRemotes"

local function folder(): Folder
	if RunService:IsServer() then
		local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
		if existing then
			return existing :: Folder
		end
		local f = Instance.new("Folder")
		f.Name = FOLDER_NAME
		f.Parent = ReplicatedStorage
		return f
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME) :: Folder
end

local function remote(name: string): RemoteEvent
	local f = folder()
	if RunService:IsServer() then
		local existing = f:FindFirstChild(name)
		if existing then
			return existing :: RemoteEvent
		end
		local r = Instance.new("RemoteEvent")
		r.Name = name
		r.Parent = f
		return r
	end
	return f:WaitForChild(name) :: RemoteEvent
end

return {
	GameEvent = remote("GameEvent"),
	TaskAction = remote("TaskAction"),
	Request = remote("Request"),
}
