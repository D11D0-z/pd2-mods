local script = RequiredScript:lower()

local function apply_lobby_filter(diff_filter)
	if diff_filter > 8 then
		managers.network.matchmake:add_lobby_filter("difficulty", diff_filter - 6, "equalto_or_greater_than")
	end
end

local function patch_load_user_filters(class)
	local load_user_filters = class.load_user_filters
	function class:load_user_filters(...)
		load_user_filters(self, ...)
		apply_lobby_filter(managers.user:get_setting("crimenet_filter_difficulty"))
	end
end

if script == "lib/managers/menumanager" then
	local FAST_NET_CORE, FAST_NET, FAST_NET_FRIENDS = "fast_net_core", "fast_net", "fast_net_friends"

	local function server_list_node(name, legends)
		local args = {
			_meta = "node",
			back_callback = "stop_multiplayer",
			gui_class = "MenuNodeTableGui",
			menu_components = "",
			modifier = "MenuSTEAMHostBrowser",
			name = name,
			refresh = "MenuSTEAMHostBrowser",
			stencil_align = "right",
			stencil_image = "bg_creategame",
			topic_id = "menu_play_online",
			type = "MenuNodeServerList",
			update = "MenuSTEAMHostBrowser",
			scene_state = "safe",
		}
		for i, legend in ipairs(legends) do
			args[i] = { _meta = "legend", name = legend, pc = legend ~= "menu_legend_select" and legend ~= "menu_legend_back" and "true" or nil }
		end
		local node = MenuNodeServerList:new(args)
		node:set_callback_handler(MenuCallbackHandler:new())
		return node
	end

	Hooks:Add("MenuManagerSetupCustomMenus", "VHUDPlus_FastNetSetup", function()
		MenuHelper:NewMenu(FAST_NET_CORE)
		MenuHelper:NewMenu(FAST_NET)
		MenuHelper:NewMenu(FAST_NET_FRIENDS)
	end)

	Hooks:Add("MenuManagerPopulateCustomMenus", "VHUDPlus_FastNetPopulate", function()
		MenuHelper:AddButton({ id = "play_STEAM_online", title = "menu_play_online", desc = "menu_play_online_help", callback = "find_online_games", next_node = FAST_NET, menu_id = FAST_NET_CORE })
		MenuHelper:AddButton({ id = "play_STEAM_online_with_friends", title = "menu_play_with_friends", desc = "menu_play_with_friends_help", callback = "find_online_games_with_friends", next_node = FAST_NET_FRIENDS, menu_id = FAST_NET_CORE })
	end)

	Hooks:Add("MenuManagerBuildCustomMenus", "VHUDPlus_FastNetBuild", function(menu_manager, nodes)
		nodes[FAST_NET_CORE] = MenuHelper:BuildMenu(FAST_NET_CORE)
		if VHUDPlus.settings.INVENTORY.FastNETENABLED and nodes.main and not menu_restore_beta then
			MenuHelper:AddMenuItem(nodes.main, FAST_NET_CORE, "fastnet_sa", "menu_fastnet_help", "crimenet", "before")
		end
		MenuHelper:BuildMenu(FAST_NET)
		MenuHelper:BuildMenu(FAST_NET_FRIENDS)
		nodes[FAST_NET] = server_list_node(FAST_NET, { "menu_legend_select", "wolfhud_fastnet_update", "wolfhud_fastnet_filters", "menu_legend_back" })
		nodes[FAST_NET_FRIENDS] = server_list_node(FAST_NET_FRIENDS, { "menu_legend_select", "wolfhud_fastnet_update", "menu_legend_back" })
	end)

	local create_legends = MenuNodeGui._create_legends
	function MenuNodeGui:_create_legends(node)
		create_legends(self, node)
		local is_pc = managers.menu:is_pc_controller()
		local loc = managers.localization
		local macros = {
			BTN_X = loc:btn_macro(is_pc and "menu_update" or "menu_toggle_legends") or loc:get_default_macro("BTN_X"),
			BTN_Y = loc:btn_macro(is_pc and "menu_toggle_filters" or "menu_update") or loc:get_default_macro("BTN_Y"),
			BTN_BACK = loc:btn_macro("back"),
		}
		local parts = {}
		for i, legend in pairs(node:legends()) do
			local visible = legend.visible_callback
			if (not is_pc or legend.pc) and (not visible or node.callback_handler[visible](node.callback_handler, self)) then
				parts[#parts + 1] = (i > 1 and "  " or "") .. utf8.to_upper(loc:text(legend.string_id, macros))
			end
		end
		local text = self._legends_panel:child(0)
		text:set_text(table.concat(parts))
		local _, _, w, h = text:text_rect()
		text:set_size(w, h)
		self:_layout_legends()
	end

	function MenuCallbackHandler:save_crimenet_filters()
		managers.savefile:save_setting(true)
		managers.network.matchmake:search_lobby(managers.network.matchmake:search_friends_only())
	end

	function MenuCallbackHandler:load_filters()
		local matchmake = managers.network.matchmake
		if matchmake and matchmake.load_user_filters then
			matchmake:load_user_filters()
			matchmake:search_lobby(matchmake:search_friends_only())
		end
	end

	function MenuSTEAMHostBrowser:add_filter(node)
	end

	local find_online_games = MenuCallbackHandler._find_online_games
	function MenuCallbackHandler:_find_online_games(friends_only)
		MenuCallbackHandler:play_online_game()
		find_online_games(self, friends_only)
	end

	function MenuCallbackHandler:setup_join_cs_manager(item)
		local params = item:parameters()
		if params.is_crime_spree then
			managers.crime_spree:join_server(params)
		end
	end

	local KICK_SUFFIX = { [0] = "disabled", "server", "vote" }
	local JOB_PLAN_SUFFIX = { "plan_loud", "plan_stealth" }

	local function job_plan_icon(job_plan)
		return job_plan == 1 and utf8.char(57364) or job_plan == 2 and utf8.char(57363) or ""
	end

	local function room_info(room, attributes)
		local numbers = attributes.numbers
		local matchmake = managers.network.matchmake
		local loc = managers.localization
		local jobs = tweak_data.narrative.jobs
		local level_index, job_index = matchmake:_split_attribute_number(numbers[1], 1000)
		local level_id = tweak_data.levels:get_level_name_from_index(level_index)
		local level = level_id and tweak_data.levels[level_id]
		local level_name = level and level.name_id and loc:text(level.name_id) or "LEVEL NAME ERROR"
		local job_id = tweak_data.narrative:get_job_name_from_index(math.floor(job_index))
		local job = job_id and jobs[job_id]
		local job_name = job and loc:text(job.name_id) or "CONTRACTLESS"
		local job_days = job and table.maxn(job.job_wrapper and jobs[job.job_wrapper[1]].chain or job.chain) or 1
		local state = numbers[4]
		local state_id = tweak_data:index_to_server_state(state)
		local crime_spree = attributes.crime_spree
		local cs_mission = attributes.crime_spree_mission
		local cs_mission_name = "CONTRACTLESS"
		if cs_mission then
			local mission = managers.crime_spree:get_mission(cs_mission)
			if mission then
				local tweak = tweak_data.levels[mission.level.level_id]
				cs_mission_name = loc:text(tweak and tweak.name_id or "UNKNOWN")
			end
		end
		local multi_day = job_name ~= level_name and job_name ~= "CONTRACTLESS" and level_name ~= "CONTRACTLESS" and job_days > 1
		local display_job = job_name .. (multi_day and (" (" .. level_name .. ")") or "")
		local skirmish = attributes.skirmish
		return {
			job = job,
			display_job = display_job,
			pro = job and job.professional or false,
			days = job_days,
			level_name = job_id,
			real_level_name = display_job,
			level_id = level_id,
			state = state,
			state_name = state_id and loc:text("menu_lobby_server_state_" .. state_id) or "UNKNOWN",
			difficulty = tweak_data:index_to_difficulty(numbers[2]) or "error",
			difficulty_num = numbers[2] or 2,
			is_one_down = (tonumber(attributes.one_down) or 0) == 1,
			num_plrs = numbers[5],
			kick_option = numbers[8],
			kick_option_name = "menu_kick_" .. (KICK_SUFFIX[numbers[8]] or "error"),
			job_plan = numbers[10],
			job_plan_name = "menu_" .. (JOB_PLAN_SUFFIX[numbers[10]] or "any"),
			is_crime_spree = crime_spree and crime_spree >= 0,
			crime_spree = crime_spree,
			crime_spree_mission = cs_mission,
			crime_spree_mission_name = cs_mission_name,
			mutators = attributes.mutators,
			is_skirmish = skirmish and skirmish > 0,
			skirmish = skirmish,
			skirmish_wave = attributes.skirmish_wave,
			mods = attributes.mods,
		}
	end

	local SYNCED_FIELDS = { "level_name", "level_id", "real_level_name", "state", "state_name", "difficulty", "num_plrs", "is_crime_spree", "crime_spree", "crime_spree_mission", "crime_spree_mission_name", "difficulty_num", "is_one_down", "mutators", "job_plan", "job_plan_name" }

	local function sort_key(params)
		return (params.is_crime_spree and params.crime_spree or params.difficulty_num or 2) + (params.is_one_down and 0.5 or 0)
	end

	function MenuSTEAMHostBrowser:refresh_node(node, info, friends_only)
		if not info then
			managers.menu:add_back_button(node)
			return node
		end
		local matchmake = managers.network.matchmake
		local dead = {}
		for _, item in ipairs(node:items()) do
			local params = item:parameters()
			if not params.back and not params.filter and not params.pd2_corner then
				dead[params.room_id] = true
			end
		end
		for i, room in ipairs(info.room_list) do
			local attributes = info.attribute_list[i]
			if matchmake:is_server_ok(friends_only, room, attributes, nil) and attributes.numbers then
				dead[room.room_id] = nil
				local data = room_info(room, attributes)
				local listed = data.state == 1 or data.job
				local item = node:item(room.room_id)
				local host_name = tostring(room.owner_name):gsub("\n", "")
				if not item and listed then
					data.name = room.room_id
					data.room_id = room.room_id
					data.host_name = host_name
					data.friend = matchmake:is_user_friend(room.owner_id, room.owner_account_id)
					data.callback = "setup_join_cs_manager connect_to_lobby"
					data.localize = false
					data.columns = {
						utf8.to_upper(host_name),
						utf8.to_upper(data.is_crime_spree and data.crime_spree_mission_name or data.display_job),
						utf8.to_upper(data.state_name),
						tostring(data.num_plrs) .. "/4 ",
						job_plan_icon(data.job_plan),
					}
					data.job, data.display_job = nil, nil
					node:add_item(node:create_item({ type = "ItemServerColumn" }, data))
				elseif listed then
					local params = item:parameters()
					local columns = params.columns
					if params.real_level_name ~= data.real_level_name then
						columns[2] = utf8.to_upper(data.display_job)
					end
					if params.state ~= data.state then
						columns[3] = data.state_name
					end
					if params.num_plrs ~= data.num_plrs then
						columns[4] = tostring(data.num_plrs) .. "/4 "
					end
					if params.job_plan ~= data.job_plan then
						columns[5] = job_plan_icon(data.job_plan)
					end
					params.room_id = room.room_id
					for _, key in ipairs(SYNCED_FIELDS) do
						params[key] = data[key]
					end
				elseif item then
					node:delete_item(room.room_id)
				end
			end
		end
		for room_id in pairs(dead) do
			node:delete_item(room_id)
		end
		table.sort(node:items(), function(a, b)
			local pa, pb = a:parameters(), b:parameters()
			local da, db = sort_key(pa), sort_key(pb)
			return da < db or da == db and (pa.num_plrs or 0) < (pb.num_plrs or 0)
		end)
		managers.menu:add_back_button(node)
		return node
	end

	local SERVER_COUNTS = { 10, 20, 30, 40, 50, 60, 70 }
	local DIFFICULTIES = {
		{ "menu_any", -1 },
		{ "menu_difficulty_normal", 2 },
		{ "menu_difficulty_hard", 3 },
		{ "menu_difficulty_very_hard", 4 },
		{ "menu_difficulty_overkill", 5 },
		{ "menu_difficulty_easy_wish", 6 },
		{ "menu_difficulty_apocalypse", 7 },
		{ "menu_difficulty_sm_wish", 8 },
		{ "menu_difficulty_hard", 9, "+" },
		{ "menu_difficulty_very_hard", 10, "+" },
		{ "menu_difficulty_overkill", 11, "+" },
		{ "menu_difficulty_easy_wish", 12, "+" },
		{ "menu_difficulty_apocalypse", 13, "+" },
	}

	local function set_options(item, options)
		item:clear_options()
		for _, option in ipairs(options) do
			item:add_option(CoreMenuItemOption.ItemOption:new({ _meta = "option", text_id = option[1], value = option[2], localize = false }))
		end
		item:_show_options(nil)
	end

	local modify_node = MenuCrimeNetFiltersInitiator.modify_node
	function MenuCrimeNetFiltersInitiator:modify_node(original_node, ...)
		local node = modify_node(self, original_node, ...)
		local max_lobbies = node:item("max_lobbies_filter")
		if max_lobbies then
			local options = {}
			for i, count in ipairs(SERVER_COUNTS) do
				options[i] = { tostring(count), count }
			end
			set_options(max_lobbies, options)
		end
		local diff_filter = node:item("difficulty_filter")
		if diff_filter then
			local options = {}
			for i, d in ipairs(DIFFICULTIES) do
				options[i] = { managers.localization:text(d[1]) .. (d[3] or ""), d[2] }
			end
			set_options(diff_filter, options)
			local filter = (managers.network.matchmake:lobby_filters() or {}).difficulty
			if filter then
				diff_filter:set_value(filter.value + (filter.comparision_type == "equal" and 0 or 6))
			end
		end
		return node
	end

	local choice_difficulty_filter = MenuCallbackHandler.choice_difficulty_filter
	function MenuCallbackHandler:choice_difficulty_filter(item, ...)
		choice_difficulty_filter(self, item, ...)
		apply_lobby_filter(item:value())
	end

	local add_filters = MenuCrimeNetFiltersInitiator.add_filters
	function MenuCrimeNetFiltersInitiator:add_filters(node)
		add_filters(self, node)
		if VHUDPlus.settings.INVENTORY.FastNetSortHeistsA then
			table.sort(node:item("job_id_filter")._all_options, function(a, b)
				return b:parameters().text_id ~= "menu_any" and a:parameters().text_id < b:parameters().text_id
			end)
		end
	end

elseif script == "lib/network/matchmaking/networkmatchmakingsteam" then
	function NetworkMatchMakingSTEAM:reset_crash_fix()
		local usr = managers.user
		usr:set_setting("crimenet_gamemode_filter", usr:get_default_setting("crimenet_gamemode_filter"))
		self:load_user_filters()
	end
	patch_load_user_filters(NetworkMatchMakingSTEAM)

elseif script == "lib/network/matchmaking/networkmatchmakingepic" then
	patch_load_user_filters(NetworkMatchMakingEPIC)

elseif script == "lib/managers/crimenetmanager" then
	local function fix_preset_difficulties(presets)
		for _, preset in pairs(presets or {}) do
			if preset.difficulty_id > 8 then
				local min_difficulty = preset.difficulty_id - 6
				preset.difficulty_id = math.round(min_difficulty + math.rand(8 - min_difficulty))
				preset.difficulty = tweak_data:index_to_difficulty(preset.difficulty_id)
			end
		end
	end
	for _, name in ipairs({ "_setup", "update_difficulty_filter" }) do
		local original = CrimeNetManager[name]
		CrimeNetManager[name] = function(self, ...)
			original(self, ...)
			fix_preset_difficulties(self._presets)
		end
	end

elseif script == "lib/managers/menu/nodes/menunodeserverlist" then
	function MenuNodeServerList:_setup_columns()
		self:_add_column({ text = "", proportions = 1.4, align = "left" })
		self:_add_column({ text = "", proportions = 1.6, align = "right" })
		self:_add_column({ text = "", proportions = 1.4, align = "right" })
		self:_add_column({ text = "", proportions = 0.2, align = "right" })
		self:_add_column({ text = "", proportions = 0.1, align = "center" })
	end

elseif script == "lib/managers/menu/renderers/menunodetablegui" then
	local function small_font()
		return tweak_data.menu.pd2_small_font, tweak_data.menu.pd2_small_font_size
	end

	function MenuNodeTableGui:_setup_panels(node)
		MenuNodeTableGui.super._setup_panels(self, node)
		local pad = tweak_data.menu.info_padding
		local mini_info = self.safe_rect_panel:panel({ x = pad, w = self._info_bg_rect:w() - pad * 38, h = 35 })
		mini_info:set_top(self._info_bg_rect:bottom() + pad - 12)
		local font, size = small_font()
		self._mini_info_text = mini_info:text({
			w = mini_info:w(),
			h = 35,
			align = "left",
			halign = "top",
			vertical = "top",
			font = font,
			font_size = size + 2,
			color = Color.white,
			layer = self.layers.items,
			text = "",
		})
	end

	function MenuNodeTableGui:completed_job(job_id, difficulty, require_one_down)
		local job_stats = managers.statistics._global.sessions.jobs
		local jobs = tweak_data.narrative.jobs
		local function count(id)
			local prefix = tostring(id) .. "_" .. tostring(difficulty)
			return (job_stats[prefix .. "_od_completed"] or 0) + (require_one_down and 0 or job_stats[prefix .. "_completed"] or 0)
		end
		local wrapper
		if tweak_data.narrative:has_job_wrapper(job_id) then
			wrapper = jobs[job_id].job_wrapper
		elseif tweak_data.narrative:is_wrapped_to_job(job_id) then
			wrapper = jobs[jobs[job_id].wrapped_to_job].job_wrapper
		end
		if not wrapper then
			return count(job_id)
		end
		local total = 0
		for _, id in ipairs(wrapper) do
			total = total + count(id)
		end
		return total
	end

	local function server_row(self, row_item)
		local params = row_item.item:parameters()
		local columns = row_item.node:columns()
		local total_proportions = row_item.node:parameters().total_proportions
		local safe_rect = self:_scaled_size()
		local screen = tweak_data.screen_colors
		local font_size = PDTH_Menu and tweak_data.menu.server_list_font_size or math.round(row_item.font_size * 0.77)
		row_item.gui_panel = self.item_panel:panel({ x = safe_rect.width / 2 - 80, w = safe_rect.width / 2 + 80 - tweak_data.menu.info_padding })
		row_item.gui_columns = {}
		local x = 0
		for i, data in ipairs(columns) do
			local color = i == 1 and params.friend and screen.friend_color or i == 2 and params.pro and screen.pro_color or params.mutators and screen.mutators_color or row_item.color
			local text = row_item.gui_panel:text({
				x = row_item.position.x,
				align = data.align,
				halign = data.align,
				vertical = "center",
				font = row_item.font,
				font_size = font_size,
				color = color,
				layer = self.layers.items,
				text = params.columns[i],
			})
			row_item.gui_columns[i] = text
			local _, _, _, h = text:text_rect()
			local w = data.proportions / total_proportions * row_item.gui_panel:w()
			text:set_h(h)
			text:set_w(w + (i == 2 and 10 or 0))
			text:set_x(x)
			x = x + w
		end
		local _, _, _, h = row_item.gui_columns[1]:text_rect()
		row_item.gui_panel:set_height(h)

		x = row_item.gui_columns[2]:right()
		row_item.difficulty_icons = {}
		local function badge(text, color, font, size)
			return row_item.gui_panel:text({ x = x, w = 60, h = h, align = "right", halign = "center", vertical = "center", font = font, font_size = size, color = color, layer = self.layers.items, text = text })
		end
		if params.is_crime_spree then
			row_item.difficulty_icons[1] = badge(managers.experience:cash_string(tonumber(params.crime_spree), "") .. managers.localization:get_default_macro("BTN_SPREE_TICKET"), screen.crime_spree_risk, row_item.font, font_size)
		elseif params.is_skirmish then
			badge(managers.localization:to_upper_text("menu_skirmish_wave_number", { wave = params.skirmish_wave }), screen.skirmish_color, tweak_data.menu.pd2_small_font, tweak_data.menu.server_list_font_size)
		else
			for i = 3, params.difficulty_num do
				local difficulty_id = tweak_data:index_to_difficulty(i)
				row_item.difficulty_icons[i] = row_item.gui_panel:bitmap({
					texture = difficulty_id and tweak_data.gui.blackscreen_risk_textures[difficulty_id] or "guis/textures/pd2/risklevel_blackscreen",
					x = x,
					w = h,
					h = h,
					layer = self.layers.items,
					color = params.is_one_down and screen.one_down or screen.risk,
				})
				x = x + 14
			end
		end
	end

	local function mutator_names(mutators)
		local names = {}
		managers.mutators:set_crimenet_lobby_data(mutators)
		for id in pairs(mutators) do
			local mutator = managers.mutators:get_mutator_from_id(id)
			if mutator then
				names[#names + 1] = mutator:name()
			end
		end
		managers.mutators:set_crimenet_lobby_data(nil)
		table.sort(names)
		return table.concat(names, "\n")
	end

	local function info_texts(self, row_item)
		local params = row_item.item:parameters()
		local loc = managers.localization
		local panel = row_item.gui_info_panel
		local font, font_size = small_font()
		local prime = tweak_data.hud.prime_color
		local screen = tweak_data.screen_colors
		local function add(name, text, color)
			row_item[name] = panel:text({ name = name, text = text, font = font, font_size = font_size, color = color, align = "left", vertical = "center", w = 256, h = font_size, layer = 1 })
		end
		local function title(name, id, suffix)
			add(name, utf8.to_upper(loc:text(id)) .. suffix)
		end
		local difficulty_text = params.is_crime_spree and (managers.experience:cash_string(tonumber(params.crime_spree), "") .. loc:get_default_macro("BTN_SPREE_TICKET"))
			or params.is_skirmish and loc:to_upper_text("menu_skirmish_wave_number", { wave = params.skirmish_wave })
			or loc:to_upper_text(tweak_data.difficulty_name_ids[params.difficulty])
		local stat = self:completed_job(params.level_name, tweak_data:index_to_difficulty(params.difficulty_num))
		title("server_title", "menu_lobby_server_title", " ")
		add("server_text", utf8.to_upper(params.host_name), prime)
		title("server_info_title", "menu_lobby_server_state_title", " ")
		add("server_info_text", utf8.to_upper(params.state_name) .. " " .. tostring(params.num_plrs) .. "/4 ", prime)
		add("server_mutators_text", params.mutators and "MUTATORS ENABLED" or "", screen.mutators_color_text)
		add("crime_spree_text", params.is_crime_spree and "[CRIME SPREE]" or "", screen.crime_spree_risk)
		title("level_title", "menu_lobby_campaign_title", " ")
		add("level_text", utf8.to_upper(params.real_level_name) .. " ", prime)
		add("level_pro_text", params.pro and "PRO JOB" or "", screen.pro_color)
		title("days_title", "menu_lobby_days_title", "  ")
		add("days_text", tostring(math.max(params.days, 1)), prime)
		title("difficulty_title", "menu_lobby_difficulty_title", " ")
		add("difficulty_text", difficulty_text, prime)
		add("one_down_text", loc:to_upper_text("menu_one_down"), screen.one_down)
		title("job_plan_title", "menu_lobby_job_plan_title", " ")
		add("job_plan_text", utf8.to_upper(loc:text("menu_job_plan_" .. tostring(params.job_plan))), prime)
		add("stats_title", loc:to_upper_text("menu_stat_job_new"))
		add("stats_text", loc:to_upper_text("menu_stat_job_completed_new", { stat = tostring(stat) }) .. " ", prime)
		add("mutators_title", loc:to_upper_text("menu_mutators") .. ":  ")
		add("mutators_list", utf8.to_upper(params.mutators and mutator_names(params.mutators) or ""), prime)
	end

	local create_menu_item = MenuNodeTableGui._create_menu_item
	function MenuNodeTableGui:_create_menu_item(row_item)
		if row_item.type ~= "server_column" then
			return create_menu_item(self, row_item)
		end
		server_row(self, row_item)
		local params = row_item.item:parameters()
		row_item.gui_info_panel = self.safe_rect_panel:panel({ visible = false, layer = self.layers.items, w = self:_left_align(), h = self._item_panel_parent:h() })
		row_item.heist_name = row_item.gui_info_panel:text({ visible = false, text = utf8.to_upper(params.level_name), layer = self.layers.items, font = self.font, font_size = tweak_data.menu.challenges_font_size, color = row_item.color, align = "left", vertical = "left" })
		row_item.heist_briefing = row_item.gui_info_panel:text({
			align = "left",
			halign = "top",
			vertical = "top",
			font = tweak_data.menu.pd2_small_font,
			font_size = tweak_data.menu.pd2_small_font_size,
			color = Color.white,
			layer = self.layers.items,
			text = params.level_id and managers.localization:text(tweak_data.levels[params.level_id].briefing_id) or "",
			wrap = true,
			word_wrap = true,
		})
		info_texts(self, row_item)
		self:_align_server_column(row_item)
		row_item.menu_unselected = self.item_panel:bitmap({ visible = false, texture = "guis/textures/menu_unselected", layer = -1 })
		row_item.menu_unselected:set_color(params.is_expanded and Color(0.5, 0.5, 0.5) or Color.white)
	end

	local function round_pos(text)
		text:set_position(math.round(text:x()), math.round(text:y()))
	end

	local function line(row_item, title, text, y)
		local _, _, w = title:text_rect()
		title:set_x(tweak_data.menu.info_padding)
		title:set_y(y)
		title:set_w(w)
		text:set_lefttop(title:righttop())
		text:set_w(row_item.gui_info_panel:w())
		round_pos(text)
	end

	local function follow(row_item, prev, text, fit)
		text:set_lefttop(prev:righttop())
		text:set_w(row_item.gui_info_panel:w())
		round_pos(text)
		if fit then
			local _, _, w = text:text_rect()
			text:set_w(w + fit)
		end
	end

	function MenuNodeTableGui:_align_server_column(row_item)
		local params = row_item.item:parameters()
		local pad = tweak_data.menu.info_padding
		local offset = 22 * tweak_data.scale.lobby_info_offset_multiplier
		local panel_w = row_item.gui_info_panel:w()
		self:_align_item_gui_info_panel(row_item.gui_info_panel)

		line(row_item, row_item.server_title, row_item.server_text, pad)
		line(row_item, row_item.server_info_title, row_item.server_info_text, pad + offset)
		follow(row_item, row_item.server_info_text, row_item.server_mutators_text, 0)
		follow(row_item, row_item.server_mutators_text, row_item.crime_spree_text)

		line(row_item, row_item.level_title, row_item.level_text, pad + offset * 2)
		local _, _, level_w = row_item.level_text:text_rect()
		row_item.level_text:set_w(level_w)
		follow(row_item, row_item.level_text, row_item.level_pro_text)

		line(row_item, row_item.days_title, row_item.days_text, pad + offset * 3)
		line(row_item, row_item.difficulty_title, row_item.difficulty_text, pad + offset * 4)
		local _, _, diff_w = row_item.difficulty_text:text_rect()
		row_item.difficulty_text:set_w(diff_w + 8)
		follow(row_item, row_item.difficulty_text, row_item.one_down_text)
		row_item.one_down_text:set_visible(params.is_one_down or false)
		line(row_item, row_item.job_plan_title, row_item.job_plan_text, pad + offset * 5)
		line(row_item, row_item.stats_title, row_item.stats_text, pad + offset * 6)

		local mutators = params.mutators and true or false
		local list, title = row_item.mutators_list, row_item.mutators_title
		local _, _, _, list_h = list:text_rect()
		list:set_w(panel_w)
		list:set_h(list_h)
		list:set_bottom(self._info_bg_rect:h() - 2 * pad)
		list:set_visible(mutators)
		local _, _, title_w = title:text_rect()
		title:set_x(pad)
		title:set_w(title_w)
		title:set_visible(mutators)
		title:set_top(list:top())
		list:set_left(title:right())
		title:set_position(math.round(title:x()), math.floor(title:y()))
		list:set_position(math.round(list:x()), math.floor(list:y()))

		local _, _, _, name_h = row_item.heist_name:text_rect()
		row_item.heist_name:set_height(name_h)
		row_item.heist_name:set_w(panel_w)
		local briefing = row_item.heist_briefing
		briefing:set_w(panel_w)
		briefing:set_shape(briefing:text_rect())
		briefing:set_position(math.round(pad), math.round(pad + offset * 7 + pad * 2))
	end

	local LEFT_MOUSE = Idstring("0")
	function MenuNodeTableGui:mouse_pressed(button, x, y)
		MenuNodeTableGui.super.mouse_pressed(self, button, x, y)
		if button == LEFT_MOUSE and self._mini_info_text:inside(x, y) then
			managers.network.account:overlay_activate("url", "https://store.steampowered.com/stats")
			return true
		end
	end

	function MenuNodeTableGui:mouse_moved(o, x, y)
		local inside = self._mini_info_text:inside(x, y)
		return inside, inside and "link"
	end
end
