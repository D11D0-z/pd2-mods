local OutfitStreamFix = _G.OutfitStreamFix

local function level_start_blocked(state)
	if not state._delay_start_t then
		return false
	end

	local session = managers.network:session()

	return state._file_streamer_max_workload or Network:is_server() and not session:are_peers_done_streaming() or
		not session:are_all_peer_assets_loaded()
end

local function level_start_reason(state)
	if state._file_streamer_max_workload then
		return "local file streaming, workload " .. tostring(state._file_streamer_max_workload)
	end

	return OutfitStreamFix:peer_states()
end

if not OutfitStreamFix._waitingforplayers_hooked then
	OutfitStreamFix._waitingforplayers_hooked = true

	local orig_update = IngameWaitingForPlayersState.update

	function IngameWaitingForPlayersState:update(t, dt, ...)
		orig_update(self, t, dt, ...)

		if OutfitStreamFix.LOADWATCH and managers.network:session() then
			OutfitStreamFix:watch("level start", level_start_blocked(self), function()
				return level_start_reason(self)
			end)
		end
	end
end
