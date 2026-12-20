local key = ModPath .. '\t' .. RequiredScript
if _G[key] then return else _G[key] = true end

local _orig = MenuCrimeNetCrimeSpreeContractInitiator.modify_node
function MenuCrimeNetCrimeSpreeContractInitiator:modify_node(original_node, data)
	data = data or {}

	if not data.id and data.job_id == "crime_spree" then
		data.id = "crime_spree"
	end

	local node = _orig(self, original_node, data)

	if data.smart_matchmaking or data.server then return node end

	if Global.game_settings.single_player then
		if node:item("toggle_ai") then LobbyManager:insert_max_bots(node) end
		return node
	end

	if node:item("lobby_permission") then
		LobbyManager:insert_lobby_name_input(node)
		LobbyManager:insert_max_players(node)
		LobbyManager:insert_min_infamy(node)
		LobbyManager:insert_replace_bots(node)
	end
	if node:item("toggle_ai") then LobbyManager:insert_max_bots(node) end

	return node
end
