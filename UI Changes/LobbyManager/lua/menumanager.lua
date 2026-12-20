local key = ModPath .. '\t' .. RequiredScript
if _G[key] then return else _G[key] = true end

_G.LobbyManager = _G.LobbyManager or {}

LobbyManager._path                    = ModPath

LobbyManager._save_path               = SavePath .. "lobby_manager.txt"

LobbyManager._custom_name             = LobbyManager._custom_name or ""
LobbyManager._original_MAX_NR_TEAM_AI = LobbyManager._original_MAX_NR_TEAM_AI or 3
LobbyManager._settings = LobbyManager._settings or { max_players = 4, max_bots = 3, lobby_name = "", infamy_permission = 0, replace_bots = false }

function LobbyManager:save()
	local f = io.open(self._save_path, "w+")
	if f then f:write(json.encode(self._settings)) f:close() end
end

function LobbyManager:load()
	local f = io.open(self._save_path, "r")
	if f then
		for k, v in pairs(json.decode(f:read("*all")) or {}) do self._settings[k] = v end
		f:close()
	end

	Global.game_settings.max_players    = self._settings.max_players
	Global.game_settings.max_bots       = self._settings.max_bots
	Global.game_settings.team_ai        = (self._settings.max_bots or 3) > 0
	Global.game_settings.team_ai_option = self._settings.max_bots

	if self._settings.lobby_permission      ~= nil then Global.game_settings.permission              = self._settings.lobby_permission      end
	if self._settings.reputation_permission ~= nil then Global.game_settings.reputation_permission   = self._settings.reputation_permission end

	if self._settings.drop_in ~= nil then
		Global.game_settings.drop_in_option = self._settings.drop_in
		Global.game_settings.drop_in_allowed = self._settings.drop_in ~= 0
	end

	if self._settings.job_plan  ~= nil then Global.game_settings.job_plan  = self._settings.job_plan  end
	if self._settings.auto_kick ~= nil then Global.game_settings.auto_kick = self._settings.auto_kick end
	if self._settings.kick_option ~= nil then Global.game_settings.kick_option = self._settings.kick_option end

	self._custom_name = self._settings.lobby_name or ""
	self:patch_max_nr_team_ai()
end

function LobbyManager:effective_bot_count()
	local max_bots = Global.game_settings.max_bots or self._settings.max_bots or 0
	if not self._settings.replace_bots then return max_bots end
	local humans = 1
	local session = managers.network and managers.network:session()
	if session and session.amount_of_players then
		humans = session:amount_of_players() or 1
	end
	return math.max(0, max_bots - (humans - 1))
end

function LobbyManager:patch_max_nr_team_ai()
	local n = self:effective_bot_count()
	if type(n) == "number" then
		CriminalsManager.MAX_NR_TEAM_AI = n
	end
end

function LobbyManager:rebalance_bots_ingame()
	if not self._settings.replace_bots then return end
	if not Network:is_server() then return end
	self:patch_max_nr_team_ai()
	self:apply_bots_ingame(self:effective_bot_count())
end

function LobbyManager:restore_max_nr_team_ai()
	CriminalsManager.MAX_NR_TEAM_AI = self._original_MAX_NR_TEAM_AI
end

function LobbyManager:apply_bots_ingame(count)
	if not Network:is_server() then return end
	if not game_state_machine or not game_state_machine:verify_game_state(GameStateFilters.any_ingame_playing) then return end

	local state = managers.groupai:state()

	for i = 1, self._original_MAX_NR_TEAM_AI do
		state:remove_one_teamAI()
	end

	if count <= 0 then return end

	local orig_chars = managers.criminals._characters
	local orig_local = managers.criminals._local_character

	CriminalsManager.MAX_NR_TEAM_AI = count
	managers.criminals = CriminalsManager:new()
	managers.criminals._characters = orig_chars
	managers.criminals._local_character = orig_local

	managers.criminals._loadout_slots = {}
	for i = 1, self._original_MAX_NR_TEAM_AI do
		managers.criminals._loadout_slots[i] = {}
	end

	local pu = managers.player:player_unit()
	if pu then
		local criminal = state._criminals[pu:key()]
		if criminal and criminal.status == "dead" then criminal.status = nil end
	end

	state:fill_criminal_team_with_AI()
end

function LobbyManager:sync_name_from_ui()
	local item = self._contract_name_item
	if not item then return end
	local val = item:value() or ""
	if val == self._custom_name then return end
	self._custom_name         = val
	self._settings.lobby_name = val
	self:save()
end

function LobbyManager:apply_lobby_name()
	local mm = managers.network and managers.network.matchmake
	if not mm or not mm.lobby_handler or not mm._lobby_attributes then return end
	local name = self._custom_name ~= "" and self._custom_name or managers.network.account:username_id()
	mm._lobby_attributes.owner_name = name
	mm.lobby_handler:set_lobby_data(mm._lobby_attributes)
end

function LobbyManager:set_lobby_name(name)
	self._custom_name         = name or ""
	self._settings.lobby_name = self._custom_name
	self:save()
	self:apply_lobby_name()
	self:sync_edit_node()
	if managers.chat then
		local mm = managers.network and managers.network.matchmake
		local display = mm and mm._lobby_attributes and mm._lobby_attributes.owner_name or self._custom_name
		managers.chat:feed_system_message(ChatManager.GAME, "[LobbyManager] Lobby name set to: \"" .. tostring(display) .. "\"")
	end
end

function LobbyManager:print_lobby_info()
	if not managers.chat then return end
	local mm = managers.network and managers.network.matchmake
	local name = mm and mm._lobby_attributes and mm._lobby_attributes.owner_name or "(no lobby)"
	managers.chat:feed_system_message(ChatManager.GAME, "[LobbyManager] Current lobby name: \"" .. tostring(name) .. "\"")
end

function LobbyManager:sync_edit_node()
	local node = self._edit_node
	if not node then return end
	local name_item = node:item("lm_lobby_name")
	if name_item then name_item:set_value(self._custom_name or "") end
	local players_item = node:item("lm_max_players")
	if players_item then players_item:set_value(Global.game_settings.max_players or self._settings.max_players) end
	local bots_item = node:item("lm_max_bots")
	if bots_item then bots_item:set_value(Global.game_settings.max_bots or self._settings.max_bots) end
	local infamy_item = node:item("lm_min_infamy")
	if infamy_item then infamy_item:set_value(self._settings.infamy_permission or 0) end
	local replace_item = node:item("lm_replace_bots")
	if replace_item then replace_item:set_value(self._settings.replace_bots and "on" or "off") end
end

local function safe_insert_before(node, item, anchor)
	if anchor then
		for k, v in pairs(node._items) do
			if v._parameters and v._parameters.name == anchor then
				table.insert(node._items, k, item) return
			end
		end
	end
	table.insert(node._items, item)
end

local function safe_replace(node, item, target)
	for k, v in pairs(node._items) do
		if v._parameters and v._parameters.name == target then
			node._items[k] = item return true
		end
	end
end

local function ensure_lm_callbacks(handler)
	if not handler then return end
	for _, cb in ipairs({ "lm_input_lobby_name", "lm_choice_max_players", "lm_choice_max_bots", "lm_choice_min_infamy", "lm_toggle_replace_bots" }) do
		if not handler[cb] then handler[cb] = MenuCallbackHandler[cb] end
	end
end

function LobbyManager:insert_lobby_name_input(node)
	if node:item("lm_lobby_name") then return end
	ensure_lm_callbacks(node.callback_handler)
	local item = node:create_item({ type = "MenuItemInput", input_limit = 64 }, {
		name = "lm_lobby_name", text_id = "lm_menu_lobby_name", help_id = "lm_menu_lobby_name_help",
		callback = "lm_input_lobby_name", localize = true, visible_callback = "is_multiplayer"
	})
	item:set_value(self._custom_name or "")
	item:set_callback_handler(node.callback_handler)
	safe_insert_before(node, item, "lobby_permission")
end

function LobbyManager:insert_max_players(node)
	if node:item("lm_max_players") then return end
	ensure_lm_callbacks(node.callback_handler)
	local data = { type = "MenuItemMultiChoice" }
	for i = 1, CriminalsManager.MAX_NR_CRIMINALS do
		table.insert(data, { _meta = "option", localize = false, text_id = i, value = i })
	end
	local item = node:create_item(data, {
		name = "lm_max_players", text_id = "lm_menu_max_players", help_id = "lm_menu_max_players_help",
		callback = "lm_choice_max_players", localize = true, visible_callback = "is_multiplayer"
	})
	item:set_value(Global.game_settings.max_players or self._settings.max_players)
	item:set_callback_handler(node.callback_handler)
	safe_insert_before(node, item, "lobby_permission")
end

function LobbyManager:insert_max_bots(node)
	if node:item("lm_max_bots") then return end
	ensure_lm_callbacks(node.callback_handler)
	local data = { type = "MenuItemMultiChoice" }
	for i = 0, self._original_MAX_NR_TEAM_AI do
		table.insert(data, { _meta = "option", localize = false, text_id = i, value = i })
	end
	local item = node:create_item(data, {
		name = "lm_max_bots", text_id = "lm_menu_max_bots", help_id = "lm_menu_max_bots_help",
		callback = "lm_choice_max_bots", localize = true
	})
	item:set_value(Global.game_settings.max_bots or self._settings.max_bots)
	item:set_callback_handler(node.callback_handler)
	if not safe_replace(node, item, "toggle_ai") then table.insert(node._items, item) end
end

function LobbyManager:insert_min_infamy(node)
	if node:item("lm_min_infamy") then return end
	ensure_lm_callbacks(node.callback_handler)
	local data = { type = "MenuItemMultiChoice" }
	local levels = { 0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,50,75,100,150,200,250,300,400,500 }
	for _, v in ipairs(levels) do
		table.insert(data, { _meta = "option", localize = false, text_id = v == 0 and "None" or v, value = v })
	end
	local item = node:create_item(data, {
		name = "lm_min_infamy", text_id = "lm_menu_min_infamy", help_id = "lm_menu_min_infamy_help",
		callback = "lm_choice_min_infamy", localize = true, visible_callback = "is_multiplayer"
	})
	item:set_value(self._settings.infamy_permission or 0)
	item:set_callback_handler(node.callback_handler)
	safe_insert_before(node, item, "lobby_reputation_permission")
end

function LobbyManager:insert_replace_bots(node)
	if node:item("lm_replace_bots") then return end
	ensure_lm_callbacks(node.callback_handler)
	local data = {
		type = "CoreMenuItemToggle.ItemToggle",
		{ _meta = "option", icon = "guis/textures/menu_tickbox", value = "on",  x = 24, y = 0, w = 24, h = 24, s_icon = "guis/textures/menu_tickbox", s_x = 24, s_y = 24, s_w = 24, s_h = 24 },
		{ _meta = "option", icon = "guis/textures/menu_tickbox", value = "off", x = 0,  y = 0, w = 24, h = 24, s_icon = "guis/textures/menu_tickbox", s_x = 0,  s_y = 24, s_w = 24, s_h = 24 },
	}
	local item = node:create_item(data, {
		name = "lm_replace_bots", text_id = "lm_menu_replace_bots", help_id = "lm_menu_replace_bots_help",
		callback = "lm_toggle_replace_bots", localize = true, visible_callback = "is_multiplayer"
	})
	item:set_value(self._settings.replace_bots and "on" or "off")
	item:set_callback_handler(node.callback_handler)
	safe_insert_before(node, item, "lobby_permission")
end

local function restore_difficulty(node, attempt)
	local difficulty = node:item("difficulty")
	if not difficulty then return end
	if not difficulty:parameters().gui_node then
		attempt = (attempt or 0) + 1
		if attempt < 30 then
			DelayedCalls:Add("LobbyManager_restore_diff", 0, function()
				restore_difficulty(node, attempt)
			end)
		end
		return
	end
	if LobbyManager._settings.difficulty ~= nil then
		difficulty:set_value(LobbyManager._settings.difficulty)
		MenuCallbackHandler:change_contract_difficulty(difficulty)
	end
	local toggle_one_down = node:item("toggle_one_down")
	if toggle_one_down and LobbyManager._settings.one_down ~= nil then
		toggle_one_down:set_value(LobbyManager._settings.one_down and "on" or "off")
		MenuCallbackHandler:choice_crimenet_one_down(toggle_one_down)
	end
end

local function patch_node(node, data)
	data = data or {}
	if data.smart_matchmaking or data.server then return end
	if Global.game_settings.single_player then
		if node:item("toggle_ai") then LobbyManager:insert_max_bots(node) end
		restore_difficulty(node)
		return
	end
	if node:item("lobby_permission") then
		LobbyManager:insert_lobby_name_input(node)
		LobbyManager:insert_max_players(node)
		LobbyManager:insert_min_infamy(node)
		LobbyManager:insert_replace_bots(node)
		LobbyManager._contract_name_item = node:item("lm_lobby_name")
	end
	if node:item("toggle_ai") then LobbyManager:insert_max_bots(node) end
	restore_difficulty(node)
end

Hooks:Add("LocalizationManagerPostInit", "LM_loc", function(loc)
	loc:load_localization_file(LobbyManager._path .. "loc/english.txt", false)
end)

Hooks:Add("MenuManagerInitialize", "LM_init", function()
	if DS_BW and DS_BW.settings then DS_BW.settings.lobbyname = false end

	if not LobbyManager._original_captured then
		LobbyManager._original_MAX_NR_TEAM_AI = CriminalsManager.MAX_NR_TEAM_AI
		LobbyManager._original_captured = true
	end

	LobbyManager:load()
	LobbyManager:apply_lobby_name()

	function MenuCallbackHandler:lm_choice_max_players(item)
		local val = item:value()
		Global.game_settings.max_players   = val
		LobbyManager._settings.max_players = val
		LobbyManager:save()
		LobbyManager:sync_edit_node()
		if Network:is_server() and managers.network:session() then
			managers.network:session():chk_server_joinable_state()
		end
	end

	function MenuCallbackHandler:lm_choice_max_bots(item)
		local val = item:value()
		Global.game_settings.max_bots       = val
		Global.game_settings.team_ai        = val > 0
		Global.game_settings.team_ai_option = val
		LobbyManager._settings.max_bots     = val
		LobbyManager:save()
		LobbyManager:sync_edit_node()
		LobbyManager:patch_max_nr_team_ai()
		LobbyManager:apply_bots_ingame(LobbyManager:effective_bot_count())
	end

	function MenuCallbackHandler:lm_toggle_replace_bots(item)
		LobbyManager._settings.replace_bots = item:value() == "on"
		LobbyManager:save()
		LobbyManager:sync_edit_node()
		LobbyManager:patch_max_nr_team_ai()
		LobbyManager:apply_bots_ingame(LobbyManager:effective_bot_count())
	end

	function MenuCallbackHandler:lm_input_lobby_name(item)
		LobbyManager:set_lobby_name(item:value() or "")
		item:set_value(LobbyManager._custom_name)
	end

	function MenuCallbackHandler:lm_choice_min_infamy(item)
		local val = item:value()
		LobbyManager._settings.infamy_permission = val
		LobbyManager:save()
		LobbyManager:sync_edit_node()
	end

	if not LobbyManager._start_job_hooked then
		LobbyManager._start_job_hooked = true
		local _orig_start_job = MenuCallbackHandler.start_job
		function MenuCallbackHandler:start_job(job_data)
			LobbyManager:sync_name_from_ui()
			LobbyManager._contract_name_item = nil
			local result = _orig_start_job(self, job_data)
			if Network:is_server() then
				LobbyManager:apply_lobby_name()
				DelayedCalls:Add("LobbyManager_name_apply_startjob", 2, function()
					LobbyManager:apply_lobby_name()
				end)
			end
			return result
		end
	end

	if not LobbyManager._uma_hooked then
		LobbyManager._uma_hooked = true
		local _orig_uma = MenuCallbackHandler.update_matchmake_attributes
		function MenuCallbackHandler:update_matchmake_attributes()
			_orig_uma(self)
			if Network:is_server() then
				LobbyManager:apply_lobby_name()
			end
		end
	end

	if not LobbyManager._settings_hooks_hooked then
		LobbyManager._settings_hooks_hooked = true

		local function _save_perm()
			LobbyManager._settings.lobby_permission = Global.game_settings.permission
			LobbyManager:save()
		end
		local _orig_cp1 = MenuCallbackHandler.choice_crimenet_lobby_permission
		function MenuCallbackHandler:choice_crimenet_lobby_permission(item)
			_orig_cp1(self, item) _save_perm()
		end
		local _orig_cp2 = MenuCallbackHandler.choice_lobby_permission
		function MenuCallbackHandler:choice_lobby_permission(item)
			_orig_cp2(self, item) _save_perm()
		end

		local function _save_rep()
			LobbyManager._settings.reputation_permission = Global.game_settings.reputation_permission
			LobbyManager:save()
		end
		local _orig_rep1 = MenuCallbackHandler.choice_lobby_reputation_permission
		function MenuCallbackHandler:choice_lobby_reputation_permission(item)
			_orig_rep1(self, item) _save_rep()
		end
		local _orig_rep2 = MenuCallbackHandler.choice_crimenet_lobby_reputation_permission
		if _orig_rep2 then
			function MenuCallbackHandler:choice_crimenet_lobby_reputation_permission(item)
				_orig_rep2(self, item) _save_rep()
			end
		end

		local function _save_drop_in(item)
			if item and item.value then
				LobbyManager._settings.drop_in = item:value()
				LobbyManager:save()
			end
		end
		local _orig_di = MenuCallbackHandler.choice_crimenet_drop_in
		function MenuCallbackHandler:choice_crimenet_drop_in(item)
			if _orig_di then _orig_di(self, item) end
			_save_drop_in(item)
		end
		local _orig_di2 = MenuCallbackHandler.choice_drop_in
		function MenuCallbackHandler:choice_drop_in(item)
			if _orig_di2 then _orig_di2(self, item) end
			_save_drop_in(item)
		end

		local _orig_diff = MenuCallbackHandler.change_contract_difficulty
		function MenuCallbackHandler:change_contract_difficulty(item)
			_orig_diff(self, item)
			if item and item.value then
				LobbyManager._settings.difficulty = item:value()
				LobbyManager:save()
			end
		end

		local _orig_od = MenuCallbackHandler.choice_crimenet_one_down
		function MenuCallbackHandler:choice_crimenet_one_down(item)
			_orig_od(self, item)
			if item and item.value then
				LobbyManager._settings.one_down = item:value() == "on"
				LobbyManager:save()
			end
		end

		local function _save_job_plan()
			LobbyManager._settings.job_plan = Global.game_settings.job_plan
			LobbyManager:save()
		end
		local _orig_jp1 = MenuCallbackHandler.choice_crimenet_lobby_job_plan
		function MenuCallbackHandler:choice_crimenet_lobby_job_plan(item)
			_orig_jp1(self, item) _save_job_plan()
		end
		local _orig_jp2 = MenuCallbackHandler.choice_lobby_job_plan
		function MenuCallbackHandler:choice_lobby_job_plan(item)
			_orig_jp2(self, item) _save_job_plan()
		end

		local _orig_ko = MenuCallbackHandler.choice_kicking_option
		function MenuCallbackHandler:choice_kicking_option(item)
			_orig_ko(self, item)
			LobbyManager._settings.kick_option = Global.game_settings.kick_option
			LobbyManager:save()
		end

		local _orig_ak = MenuCallbackHandler.choice_crimenet_auto_kick
		function MenuCallbackHandler:choice_crimenet_auto_kick(item)
			_orig_ak(self, item)
			LobbyManager._settings.auto_kick = Global.game_settings.auto_kick
			LobbyManager:save()
		end
	end
end)

Hooks:Add("MenuManagerBuildCustomMenus", "LM_build", function(_, nodes)
	if nodes.edit_game_settings then
		LobbyManager._edit_node = nodes.edit_game_settings
		LobbyManager:insert_lobby_name_input(nodes.edit_game_settings)
		LobbyManager:insert_max_players(nodes.edit_game_settings)
		LobbyManager:insert_max_bots(nodes.edit_game_settings)
		LobbyManager:insert_min_infamy(nodes.edit_game_settings)
		LobbyManager:insert_replace_bots(nodes.edit_game_settings)
	end
end)

Hooks:Add("NetworkManagerOnPeerAdded", "LM_rebalance_bots_added", function()
	if not Network:is_server() then return end
	DelayedCalls:Add("LobbyManager_rebalance_bots", 0, function()
		LobbyManager:rebalance_bots_ingame()
	end)
end)

Hooks:Add("BaseNetworkSessionOnPeerRemoved", "LM_rebalance_bots_removed", function()
	if not Network:is_server() then return end
	DelayedCalls:Add("LobbyManager_rebalance_bots", 0, function()
		LobbyManager:rebalance_bots_ingame()
	end)
end)

Hooks:Add("MenuManagerOnOpenNode", "LM_refresh_edit", function(_, node)
	if node and node.name and node:name() == "edit_game_settings" then
		LobbyManager:sync_edit_node()
	end
end)

local _orig_cn = MenuCrimeNetContractInitiator.modify_node
function MenuCrimeNetContractInitiator:modify_node(original_node, data)
	local node = _orig_cn(self, original_node, data)
	patch_node(node, data)
	return node
end

local _orig_sk = MenuSkirmishContractInitiator.modify_node
function MenuSkirmishContractInitiator:modify_node(original_node, data)
	local node = _orig_sk(self, original_node, data)
	patch_node(node, data)
	return node
end
