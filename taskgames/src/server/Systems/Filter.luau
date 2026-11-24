-- Roblox text filtering for anything a player types that others will see
-- (written answers, Taskman shout-outs). Required by Roblox's community rules.

local TextService = game:GetService("TextService")

local Filter = {}

local MAX_LENGTH = 300

function Filter.broadcast(player: Player, text: string): string
	if type(text) ~= "string" then
		return ""
	end
	text = string.sub(text, 1, MAX_LENGTH)
	text = (string.gsub(text, "[%c]", " "))
	if text:match("^%s*$") then
		return ""
	end
	local ok, result = pcall(function()
		local filtered = TextService:FilterStringAsync(text, player.UserId, Enum.TextFilterContext.PublicChat)
		return filtered:GetNonChatStringForBroadcastAsync()
	end)
	if ok and type(result) == "string" then
		return result
	end
	-- If filtering is unavailable we must not show the raw text.
	return "[answer hidden: text filter unavailable]"
end

return Filter
