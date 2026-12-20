local key = ModPath .. '\t' .. tostring(RequiredScript)
if _G[key] then return else _G[key] = true end

local is_steam = SystemInfo:matchmaking() == Idstring("MM_STEAM")
local is_epic  = SystemInfo:matchmaking() == Idstring("MM_EPIC")

local steam_ready = is_steam and NetworkMatchMakingSTEAM ~= nil and not _G[ModPath .. "lm_steam_wrapped"]
if steam_ready then _G[ModPath .. "lm_steam_wrapped"] = true end
local epic_ready = is_epic and NetworkMatchMakingEPIC ~= nil and not _G[ModPath .. "lm_epic_wrapped"]
if epic_ready then _G[ModPath .. "lm_epic_wrapped"] = true end

local NAME_DELAY_KEY = "LobbyManager_name_apply"

local function lm_apply_name(self)
	local name = LobbyManager._custom_name
	if name and name ~= "" and self._lobby_attributes and self.lobby_handler then
		self._lobby_attributes.owner_name = name
		self.lobby_handler:set_lobby_data(self._lobby_attributes)
	end
	DelayedCalls:Add(NAME_DELAY_KEY .. "_sa", 1, function()
		LobbyManager:apply_lobby_name()
	end)
end

if steam_ready then
	local _orig_set_attributes = NetworkMatchMakingSTEAM.set_attributes
	function NetworkMatchMakingSTEAM:set_attributes(settings)
		_orig_set_attributes(self, settings)
		lm_apply_name(self)
	end
end

if epic_ready then
	local _orig_set_attributes = NetworkMatchMakingEPIC.set_attributes
	function NetworkMatchMakingEPIC:set_attributes(settings)
		_orig_set_attributes(self, settings)
		lm_apply_name(self)
	end
end

Hooks:Add("BaseNetworkSessionOnEnteredLobby", "LM_entered_lobby", function()
	if not Network:is_server() then return end
	LobbyManager:apply_lobby_name()
end)

Hooks:Add("NetworkManagerOnPeerAdded", "LM_peer_added", function()
	if not Network:is_server() then return end
	local name = LobbyManager._custom_name
	if not name or name == "" then return end
	local mm = managers.network and managers.network.matchmake
	if not mm or not mm._lobby_attributes then return end
	mm._lobby_attributes.owner_name = name
	if mm.lobby_handler then
		mm.lobby_handler:set_lobby_data(mm._lobby_attributes)
	end
end)

if steam_ready then
	local _orig_set_server_joinable = NetworkMatchMakingSTEAM.set_server_joinable
	function NetworkMatchMakingSTEAM:set_server_joinable(state)
		_orig_set_server_joinable(self, state)
		DelayedCalls:Remove(NAME_DELAY_KEY)
		if state and Network:is_server() then
			LobbyManager:apply_lobby_name()
			DelayedCalls:Add(NAME_DELAY_KEY, 2, function()
				LobbyManager:apply_lobby_name()
			end)
		end
	end

	local _orig_destroy_game = NetworkMatchMakingSTEAM.destroy_game
	function NetworkMatchMakingSTEAM:destroy_game(...)
		DelayedCalls:Remove(NAME_DELAY_KEY)
		return _orig_destroy_game(self, ...)
	end
end

if epic_ready then
	local _orig_set_server_joinable = NetworkMatchMakingEPIC.set_server_joinable
	function NetworkMatchMakingEPIC:set_server_joinable(state)
		_orig_set_server_joinable(self, state)
		DelayedCalls:Remove(NAME_DELAY_KEY)
		if state and Network:is_server() then
			LobbyManager:apply_lobby_name()
			DelayedCalls:Add(NAME_DELAY_KEY, 2, function()
				LobbyManager:apply_lobby_name()
			end)
		end
	end

	local _orig_destroy_game = NetworkMatchMakingEPIC.destroy_game
	function NetworkMatchMakingEPIC:destroy_game(...)
		DelayedCalls:Remove(NAME_DELAY_KEY)
		return _orig_destroy_game(self, ...)
	end
end
