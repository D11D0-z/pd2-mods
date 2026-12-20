local key = ModPath .. '\t' .. RequiredScript
if _G[key] then return else _G[key] = true end

local _orig_init = CrewManagementGui.init
function CrewManagementGui:init(...)
	LobbyManager:restore_max_nr_team_ai()
	local r = _orig_init(self, ...)
	LobbyManager:patch_max_nr_team_ai()
	return r
end

local _orig_map = CrewManagementGui._create_member_loadout_map
function CrewManagementGui:_create_member_loadout_map(...)
	LobbyManager:restore_max_nr_team_ai()
	local r = _orig_map(self, ...)
	LobbyManager:patch_max_nr_team_ai()
	return r
end
