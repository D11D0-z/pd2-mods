local function only_host_spawn_players(self, is_drop_in)
	if not managers.network:has_spawn_points() then
		return
	end

	if not self._spawn_point_beanbag then
		self:_create_spawn_point_beanbag()
	end

	if Network:is_server() then
		if not self._local_peer then
			return
		end

		local id = self:_get_next_spawn_point_id()

		local local_character = self._local_peer:character()
		self._local_peer:spawn_unit(id, false, local_character ~= "random" and local_character)

		self:set_game_started(true)
	end

	managers.groupai:state():fill_criminal_team_with_AI(is_drop_in)
end

local function start()
    managers.chat:send_message(1, "", "Starting heist solo...")

    local synced_peers = {}
    for _, peer in pairs(managers.network:session():peers()) do
        if peer:synched() then
            table.insert(synced_peers, peer)
        end
    end

    local original = HostNetworkSession.spawn_players
    HostNetworkSession.spawn_players = only_host_spawn_players

    local state = game_state_machine:current_state()
    state._starting_game_intro = true
    if managers.preplanning:has_current_level_preplanning() then
        managers.preplanning:execute_reserved_mission_elements()
    end
    managers.assets:check_triggers("asset")
    local variant = managers.groupai:state():blackscreen_variant() or 0
    state:sync_start(variant)
end

if LuaNetworking:IsMultiplayer() and LuaNetworking:IsHost() and game_state_machine:current_state_name() == "ingame_waiting_for_players" then
    start()
end
