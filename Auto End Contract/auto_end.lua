_G.AutoEndContract = _G.AutoEndContract or { stats = {} }
local AEC = _G.AutoEndContract

AEC.STATS_GRACE = 0.25
AEC.VICTORY_TIMEOUT = 5
AEC.HARD_TIMEOUT = 15

local function log_msg(text)
	if log then
		log("[AutoEndContract] " .. tostring(text))
	end
end

local function is_host()
	return Global.game_settings and Global.game_settings.single_player or Network:is_server()
end

local function skip_mode()
	return managers.crime_spree and managers.crime_spree:is_active() or managers.dlc and managers.dlc:is_trial()
end

local function is_in_heist(peer)
	if peer.waiting_for_player_ready and not peer:waiting_for_player_ready() then
		return false
	end

	return true
end

local function peer_status(peer_id, peer)
	local function call(name)
		local f = peer[name]
		if not f then
			return "?"
		end
		local ok, v = pcall(f, peer)
		return ok and tostring(v) or "err"
	end

	return string.format("peer %s (ready=%s, spawned=%s, stats=%s)", tostring(peer_id), call("waiting_for_player_ready"), call("spawn_unit_called"), tostring(AEC.stats[peer_id] and true or false))
end

local function all_peers(check)
	local session = managers.network and managers.network:session()

	if not session then
		return true
	end

	for peer_id, peer in pairs(session:peers()) do
		if not check(peer_id, peer) then
			return false
		end
	end

	return true
end

if BaseNetworkSession and not AEC.stats_hooked then
	AEC.stats_hooked = true

	Hooks:PostHook(BaseNetworkSession, "on_statistics_recieved", "AutoEndContract_stats", function(self, peer_id)
		AEC.stats[peer_id] = true
	end)
end

if MissionEndState and not AEC.victory_hooked then
	AEC.victory_hooked = true

	Hooks:PreHook(MissionEndState, "at_enter", "AutoEndContract_reset", function(self)
		AEC.stats = {}
	end)

	Hooks:PreHook(MissionEndState, "update", "AutoEndContract_xp", function(self)
		if self._total_xp_bonus and self._aec_xp_t == nil then
			self._aec_xp_t = false
		end
	end)

	Hooks:PostHook(MissionEndState, "update", "AutoEndContract_victory", function(self)
		if self._aec_xp_t == false then
			self._aec_xp_t = Application:time()
		end

		local now = Application:time()

		self._aec_enter_t = self._aec_enter_t or now

		local xp_t = self._aec_xp_t

		if self._aec_continued or not self._success or not self._old_state or not is_host() or skip_mode() then
			return
		end

		if not managers.job:stage_success() then
			return
		end

		local hard_timeout = now >= self._aec_enter_t + AEC.HARD_TIMEOUT

		if not xp_t and not hard_timeout then
			return
		end

		if all_peers(function(peer_id, peer) return AEC.stats[peer_id] or not is_in_heist(peer) end) then
			self._aec_ready_t = self._aec_ready_t or now
		end

		local ready = self._aec_ready_t and now >= self._aec_ready_t + AEC.STATS_GRACE

		if not ready and not hard_timeout and now < xp_t + AEC.VICTORY_TIMEOUT then
			return
		end

		self._aec_continued = true
		log_msg((ready and "everyone got their XP" or "timed out waiting for players") .. (managers.job:on_last_stage() and ", leaving the victory screen" or ", going to the next day"))

		if not ready then
			all_peers(function(peer_id, peer)
				log_msg("  " .. peer_status(peer_id, peer))
				return true
			end)
		end

		local session = managers.network and managers.network:session()

		if session and Network:is_server() then
			session:send_to_peers_loaded("enter_ingame_lobby_menu", session:load_counter())
		end

		self:_clear_controller()
		managers.menu_component:close_stage_endscreen_gui()
		self:gsm():change_state_by_name("ingame_lobby_menu")
	end)
end

if IngameLobbyMenuState and not AEC.lobby_hooked then
	AEC.lobby_hooked = true

	local orig_continue = IngameLobbyMenuState.continue

	function IngameLobbyMenuState:continue(...)
		if self._aec_left or self:_continue_blocked() then
			return
		end

		self._aec_left = true

		return orig_continue(self, ...)
	end

	Hooks:PostHook(IngameLobbyMenuState, "update", "AutoEndContract_lobby", function(self)
		if self._aec_left or not is_host() or skip_mode() or not managers.job:is_job_finished() then
			return
		end

		self._aec_left = true
		log_msg("contract finished, returning to the lobby")

		local session = managers.network and managers.network:session()

		if session and Network:is_server() then
			managers.network.matchmake:set_server_joinable(true)
		end

		if Global.game_settings.single_player then
			MenuCallbackHandler:_dialog_end_game_yes()
		else
			MenuCallbackHandler:load_start_menu_lobby()
		end
	end)
end
