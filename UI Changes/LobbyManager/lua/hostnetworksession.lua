local key = ModPath .. '\t' .. RequiredScript
if _G[key] then return else _G[key] = true end

local function with_custom_max(fn, ...)
	local cap = LobbyManager and LobbyManager._settings and LobbyManager._settings.max_players
	if not cap or cap == tweak_data.max_players then return fn(...) end
	local orig = tweak_data.max_players
	tweak_data.max_players = cap
	local r = fn(...)
	tweak_data.max_players = orig
	return r
end

local _orig_chk = HostNetworkSession.chk_server_joinable_state
function HostNetworkSession:chk_server_joinable_state()
	with_custom_max(_orig_chk, self)
end

local _orig_join = HostNetworkSession.on_join_request_received
function HostNetworkSession:on_join_request_received(...)
	local required = LobbyManager and LobbyManager._settings and LobbyManager._settings.infamy_permission or 0
	if required > 0 then
		local peer_rank = select(8, ...)
		if type(peer_rank) == "number" and peer_rank < required then return end
	end
	return with_custom_max(_orig_join, self, ...)
end
