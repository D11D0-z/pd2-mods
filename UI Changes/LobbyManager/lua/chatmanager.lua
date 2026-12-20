local key = ModPath .. '\t' .. RequiredScript
if _G[key] then return else _G[key] = true end

local _orig = ChatManager.send_message
function ChatManager:send_message(channel_id, sender, message)
	if not string.is_nil_or_empty(message) and Network:is_server()
	   and LobbyManager and LobbyManager.set_lobby_name then

		local cmd = string.match(message, "^/(%S+)")
		if cmd then
			cmd = string.lower(cmd)

			if cmd == "ln" then
				local arg = string.match(message, "^/%S+%s+(.+)$")
				if not arg or string.is_nil_or_empty(arg) then
					LobbyManager:print_lobby_info()
				elseif string.lower(arg) == "reset" then
					LobbyManager:set_lobby_name("")
				else
					LobbyManager:set_lobby_name(arg)
				end
				return

			elseif cmd == "li" then
				LobbyManager:print_lobby_info()
				return
			end
		end
	end

	return _orig(self, channel_id, sender, message)
end

Global.chat_history = Global.chat_history or {}

local HISTORY_MAX = 100
local replayed = setmetatable({}, { __mode = "k" })

Hooks:PreHook(ChatManager, "_receive_message", "LobbyManager.chat_history", function(self, channel_id, name, message, color, icon)
	if channel_id ~= ChatManager.GAME or not managers.network or not managers.network:session() then
		return
	end

	local list = Global.chat_history
	list[#list + 1] = { name = name, message = message, color = color, icon = icon }

	if #list > HISTORY_MAX then
		table.remove(list, 1)
	end
end)

Hooks:PostHook(ChatManager, "register_receiver", "LobbyManager.chat_replay", function(self, channel_id, receiver)
	if channel_id ~= ChatManager.GAME or replayed[receiver] or #Global.chat_history == 0 then
		return
	end

	replayed[receiver] = true

	DelayedCalls:Add("LobbyManager.chat_replay." .. tostring(receiver), 0.1, function()
		for _, m in ipairs(Global.chat_history) do
			coroutine.resume(coroutine.create(function()
				receiver:receive_message(m.name, m.message, m.color, m.icon)
			end))
		end
	end)
end)
