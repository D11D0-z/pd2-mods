local key = ModPath .. '\t' .. RequiredScript
if _G[key] then return else _G[key] = true end

Hooks:PostHook(NetworkManager, "stop_network", "LobbyManager.chat_clear", function()
	Global.chat_history = {}
end)
