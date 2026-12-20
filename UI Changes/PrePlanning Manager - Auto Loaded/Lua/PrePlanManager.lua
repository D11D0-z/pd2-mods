local requiredScript = string.lower(RequiredScript)

local function loc(id, macros) return managers.localization:text(id, macros) end

local function refresh_active_menu()
	local open = managers.menu and managers.menu._open_menus
	local menu = open and open[#open]
	if menu and menu.logic then menu.logic:refresh_node(menu.logic:selected_node()) end
end

if requiredScript == "lib/managers/menumanager" then
	local ATLAS = "guis/dlcs/big_bank/textures/pd2/pre_planning/drawtools_atlas"
	local BUTTONS = {
		{ "save_preplanning", "wolfhud_preplanning_save", "save_preplanning", "guis/textures/icon_saving" },
		{ "load_preplanning", "wolfhud_preplanning_load", "set_load_mode", "guis/textures/icon_loading", nil, true },
		{ "delete_preplanning", "wolfhud_preplanning_delete", "set_delete_mode", ATLAS, { 2, 0, 29, 29 }, true },
		{ "auto_load_preplanning", "wolfhud_preplanning_auto_load", "set_auto_load_mode", "guis/textures/icon_loading", nil, true },
		{ "toggle_auto_load_preplanning", "wolfhud_preplanning_toggle_auto_load", "toggle_auto_load_preplanning", "guis/textures/icon_loading" },
		{ "reset_preplanning", "wolfhud_preplanning_reset", "reset_preplanning", ATLAS, { 30, 0, 29, 29 } },
		{ "full_reset_preplanning", "wolfhud_preplanning_reset_all", "full_reset_preplanning", ATLAS, { 30, 0, 29, 29 }, false, true }
	}
	local ITEM_DATA = { type = "CoreMenuItem.Item" }

	local modifiy_node_preplanning_original = MenuPrePlanningInitiator.modifiy_node_preplanning
	function MenuPrePlanningInitiator:modifiy_node_preplanning(node, ...)
		local open = managers.menu and managers.menu._open_menus
		local active = open and open[#open]
		local nodes = active.logic and active.logic._data._nodes
		local node_name = PrePlanningManager.saved_plans_node
		if nodes and not nodes[node_name] then
			local node_class = CoreSerialize.string_to_classtable("MenuNodeTable")
			if node_class then
				nodes[node_name] = node_class:new({ _meta = "node", back_callback = "", gui_class = "MenuNodePrePlanningGui",
					menu_components = "preplanning_map preplanning_chats", modifier = "MenuPrePlanningInitiator", name = node_name,
					no_menu_wrapper = true, refresh = "MenuPrePlanningInitiator", current_category = "none" })
				local handler = CoreSerialize.string_to_classtable("MenuCallbackHandler")
				if handler then nodes[node_name]:set_callback_handler(handler:new()) end
			end
		end

		local results = { modifiy_node_preplanning_original(self, node, ...) }
		local new_node = table.remove(results, 1)

		self:create_divider(node, "end_regular_menu", nil, 16, nil)
		self:create_divider(node, "title_preplanning_manager", loc("wolfhud_preplanning_manager_title"), nil, tweak_data.screen_colors.text)

		local host_mp = Network:is_server() and not Global.game_settings.single_player
		for _, b in ipairs(BUTTONS) do
			if not b[7] or host_mp then
				new_node:add_item(new_node:create_item(ITEM_DATA, {
					name = b[1], text_id = b[2], callback = b[3], next_node = b[6] and node_name or nil,
					tooltip = { name = loc(b[2] .. "_tooltip_title"), desc = loc(b[2] .. "_tooltip_desc"), texture = b[4], texture_rect = b[5], errors = {} }
				}))
			end
		end
		return new_node, unpack(results)
	end

	local MODE_TITLES = { [0] = "wolfhud_preplanning_delete", [1] = "wolfhud_preplanning_load", [2] = "wolfhud_preplanning_auto_load" }
	local PLAN_ICONS = { { "<GHOST>", "endscreen/stealth_bonus" }, { "<SKULL>", "risklevel_blackscreen" } }

	function MenuPrePlanningInitiator:modifiy_node_preplanning_saved_plans(node, item_name, selected_item)
		local saved_plans = PrePlanningManager.get_saved_plans()
		local text_color = tweak_data.screen_colors.text
		if table.size(saved_plans) <= 0 then
			self:create_divider(node, "title_category_saved_plans", loc("wolfhud_preplanning_error_no_saved_plans"), nil, text_color)
			return node, "title_category_saved_plans"
		end

		local mode = PrePlanningManager._PREPLANNING_MODE
		self:create_divider(node, "title_category_saved_plans", loc(MODE_TITLES[mode] or MODE_TITLES[2]), nil, text_color)
		if mode == 0 then selected_item = nil end

		for name in pairs(saved_plans) do
			if not node:item(name) then
				local display, icon = name, nil
				for _, tag in ipairs(PLAN_ICONS) do
					if display:find(tag[1]) then
						display, icon = display:gsub(tag[1], ""), tag[2]
						break
					end
				end
				node:add_item(node:create_item({ type = "CoreMenuItem.Item" }, {
					name = name, text_id = display, localize = false, callback = "saved_plan_clbk", enabled = true,
					tooltip = { name = display, desc = managers.preplanning and managers.preplanning:saved_assets_name(name),
						texture = "guis/textures/pd2/" .. (icon or "feature_crimenet_heat"), texture_rect = not icon and { 0, 0, 1, 1 } }
				}))
			end
			selected_item = selected_item or name
		end

		table.sort(node:items(), function(a, b)
			if a._type == "divider" then return true elseif b._type == "divider" then return false end
			return tostring(a:parameters().name):upper() < tostring(b:parameters().name):upper()
		end)
		return node, selected_item
	end

	local function pp_call(method, ...)
		if managers.preplanning then managers.preplanning[method](managers.preplanning, ...) end
	end
	function MenuCallbackHandler:save_preplanning() pp_call("save_preplanning") end
	function MenuCallbackHandler:reset_preplanning() pp_call("reset_preplanning") end
	function MenuCallbackHandler:full_reset_preplanning() pp_call("reset_preplanning", true) end
	function MenuCallbackHandler:toggle_auto_load_preplanning() pp_call("toggle_auto_load") end
	function MenuCallbackHandler:set_delete_mode() PrePlanningManager._PREPLANNING_MODE = 0 end
	function MenuCallbackHandler:set_load_mode() PrePlanningManager._PREPLANNING_MODE = 1 end
	function MenuCallbackHandler:set_auto_load_mode() PrePlanningManager._PREPLANNING_MODE = 2 end

	local MODE_ACTIONS = { [0] = "delete_preplanning", [1] = "load_preplanning", [2] = "auto_load_preplanning" }
	function MenuCallbackHandler:saved_plan_clbk(item)
		local params = item:parameters() or {}
		pp_call(MODE_ACTIONS[PrePlanningManager._PREPLANNING_MODE] or MODE_ACTIONS[2], params.name or "")
	end

elseif requiredScript == "lib/managers/preplanningmanager" then
	local PP = PrePlanningManager

	if not PP._PREPLANNING_SETUP then
		PP._SAVE_FOLDER = Application:nice_path(SavePath .. "PreplanningData/", true):gsub("\\", "/")
		PP._SAVE_FILE = PP._SAVE_FOLDER .. "/Unknown.json"
		PP._SAVED_PLANS = nil
		PP.saved_plans_node = "preplanning_saved_plans"
		PP._PREPLANNING_MODE = 1
		PP._PREPLANNING_MAX_PLANS = 10
		PP._DEFAULT_PLAN_NAMES = { "Alfa", "Bravo", "Charlie", "Delta", "Echo", "Foxtrott", "Golf", "Hotel", "India", "Juliett", "Kilo", "Lima", "Mike", "November", "Oscar" }
		PP._LEVEL_ID_SUB = { "_night", "_day" }
		PP._LEVEL_ID_OVERWRITES = { gallery = "framing_frame_1", firestarter_3 = "branchbank" }

		function PP.set_path()
			local level_id = managers.crime_spree and managers.job and managers.job:current_level_id()
			if level_id then
				level_id = PP._LEVEL_ID_OVERWRITES[level_id] or level_id
				for _, s in pairs(PP._LEVEL_ID_SUB) do level_id = level_id:gsub(s, "") end
				PP._SAVE_FILE = string.format("%s%s.json", PP._SAVE_FOLDER, level_id or "Unknown")
			end
		end

		function PP.load_plans()
			local file = io.open(PP._SAVE_FILE, "r")
			if file then
				PP._SAVED_PLANS = json.decode(file:read("*all"))
				file:close()
			end
			PP._SAVED_PLANS = PP._SAVED_PLANS or {}
		end

		function PP.has_saved_plans()
			return PP._SAVED_PLANS and table.size(PP._SAVED_PLANS) > 0
		end

		function PP.has_free_save_slot()
			return PP._SAVED_PLANS and table.size(PP._SAVED_PLANS) < PP._PREPLANNING_MAX_PLANS
		end

		function PP.has_current_plan()
			local pp = managers.preplanning
			if not pp then return false end
			local session = managers.network:session()
			local peer_id = session and session:local_peer():id()
			local votes = peer_id and pp:get_player_votes(peer_id) or {}
			return table.size(pp._reserved_mission_elements or {}) > 0 or table.size(votes) > 0
		end

		function PP.save_plans()
			PP.ensure_folder()
			local file = io.open(PP._SAVE_FILE, "w+")
			if not file then
				managers.preplanning:notify_user("wolfhud_preplanning_msg_file_creation_failed", { FILE = PP._SAVE_FILE }, true)
				return
			end
			file:write(PP._SAVED_PLANS and table.size(PP._SAVED_PLANS) > 0 and json.encode(PP._SAVED_PLANS) or "{}")
			file:close()
			return true
		end

		function PP.get_saved_plans()
			if not PP._SAVED_PLANS then
				PP.set_path()
				PP.load_plans()
			end
			return PP._SAVED_PLANS
		end

		PP._PREPLANNING_SETUP = true
	end

	PP._PREPLANNING_MODE = PP._PREPLANNING_MODE or 1
	PP._SAVE_FOLDER = PP._SAVE_FOLDER or Application:nice_path(SavePath .. "PreplanningData/", true):gsub("\\", "/")

	function PP.ensure_folder()
		if not WolfHUDPrePlan:DirectoryExists(PP._SAVE_FOLDER) and not WolfHUDPrePlan:createDirectory(PP._SAVE_FOLDER) then
			managers.preplanning:notify_user("wolfhud_preplanning_msg_folder_creation_failed", { FOLDER = PP._SAVE_FOLDER }, true)
		end
	end

	local function settings_file() return PP._SAVE_FOLDER .. "/auto_load.txt" end

	local function write_setting(value)
		PP.ensure_folder()
		local file = io.open(settings_file(), "w+")
		if file then
			file:write(value and "true" or "false")
			file:close()
		end
		PP.AUTO_LOAD = value
	end

	local function can_unlock(td)
		return (not td.dlc_lock or managers.dlc:is_dlc_unlocked(td.dlc_lock))
			and (not td.upgrade_lock or managers.player:has_category_upgrade(td.upgrade_lock.category, td.upgrade_lock.upgrade))
	end

	local function lock_text(td)
		if td.upgrade_lock then return loc("menu_asset_buy_all_req_skill") end
		return loc("menu_asset_buy_all_req_dlc", { dlc = loc(managers.menu:get_dlc_by_id(td.dlc_lock).name_id) })
	end

	local function group_by_category(assets)
		local list, by_name = {}, {}
		for _, a in ipairs(assets) do
			local name = utf8.to_upper(managers.preplanning:get_category_name_by_type(a.type))
			local cat = by_name[name]
			if not cat then
				cat = { category = name, assets = {} }
				by_name[name] = cat
				list[#list + 1] = cat
			end
			cat.assets[#cat.assets + 1] = { type = a.type, id = a.id, index = a.index }
		end
		return list
	end

	local function asset_lines(category, colors, full)
		local pp = managers.preplanning
		local text, cost, locked = "", 0, false
		for _, a in ipairs(category.assets) do
			local td = pp:get_tweak_data_by_type(a.type)
			local ok = can_unlock(td)
			if ok then cost = cost + pp:get_type_cost(a.type) end
			if full or not ok then
				if not ok then
					colors[#colors + 1] = tweak_data.screen_color_grey
					text = text .. "##"
				end
				text = text .. "   -" .. pp:get_type_name(a.type)
				if full then
					local location = pp:get_element_name_by_type_index(a.type, a.index)
					if not string.match(location, "ERROR") then text = text .. " - " .. location end
					text = text .. " (" .. pp:get_type_cost_text(a.type) .. ")"
				end
				if not ok then
					colors[#colors + 1] = tweak_data.screen_colors.important_1
					text = text .. "##" .. (full and " " or "  ") .. lock_text(td) .. (full and "" or "\n")
					locked = true
				end
				if full then text = text .. "\n" end
			end
		end
		return text, cost, locked
	end

	local function buy_plan(assets, votes)
		local pp = managers.preplanning
		for _, d in ipairs(assets) do
			local td = pp:get_tweak_data_by_type(d.type)
			if pp:can_reserve_mission_element(d.type) and can_unlock(td) then pp:reserve_mission_element(d.type, d.id) end
		end
		local peer_id = managers.network:session():local_peer():id()
		for _, d in ipairs(votes) do
			if pp:can_vote_on_plan(d.type, peer_id) then pp:mass_vote_on_plan(d.type, d.id) end
		end
		if pp._rebuy_assets then pp._rebuy_assets.reminder_active = false end
	end

	local function new_dialog(title)
		return { title = loc(title), text = "", text_formating_color_table = {}, use_text_formating = true, w = 600 }
	end

	local function confirm(title, desc, on_yes)
		QuickMenu:new(loc(title), desc, {
			{ text = loc("dialog_yes"), callback = function() on_yes() refresh_active_menu() end },
			{ text = loc("dialog_no"), is_cancel_button = true }
		}, true)
	end

	function PrePlanningManager:save_preplanning()
		PP.get_saved_plans()
		if not PP.has_free_save_slot() then
			managers.preplanning:notify_user("wolfhud_preplanning_msg_no_save_slot", {}, true)
		elseif not PP.has_current_plan() then
			managers.preplanning:notify_user("wolfhud_preplanning_msg_no_current_plan", {}, true)
		else
			local default_name = ""
			for _, name in ipairs(PP._DEFAULT_PLAN_NAMES) do
				if not PP._SAVED_PLANS[name] then default_name = name break end
			end
			local plan_str = managers.preplanning and managers.preplanning:current_assets_name() or ""
			QuickInputMenu:new(loc("wolfhud_preplanning_dialog_save"), loc("wolfhud_preplanning_dialog_save_desc", { PLAN = plan_str }), default_name, {
				{ text = loc("wolfhud_dialog_save"), callback = function(_, _, _, text) if managers.preplanning then managers.preplanning:save_preplanning_clbk(text) end end },
				{ text = loc("dialog_cancel"), is_cancel_button = true }
			}, true)
		end
	end

	function PrePlanningManager:auto_load_preplanning(name)
		confirm("wolfhud_preplanning_auto_load", loc("wolfhud_preplanning_auto_load_dialog_desc", { NAME = name }), function()
			managers.preplanning:auto_load_preplanningg_clbk(name)
		end)
	end

	function PrePlanningManager:auto_load_preplanningg_clbk(name)
		local plans = PP._SAVED_PLANS
		if plans and plans[name] then
			for _, plan in pairs(plans) do
				if plan.default then plan.default = false end
			end
			plans[name].default = true
			if PP.save_plans() then
				managers.preplanning:notify_user("wolfhud_preplanning_msg_auto_load_selection_success", {}, false)
				return
			end
		end
		managers.preplanning:notify_user("wolfhud_preplanning_msg_auto_load_selection_failed", {}, true)
	end

	function PrePlanningManager:toggle_auto_load()
		local on = not PP.AUTO_LOAD
		write_setting(on)
		managers.preplanning:notify_user(on and "wolfhud_preplanning_toggle_auto_load_on" or "wolfhud_preplanning_toggle_auto_load_off", {}, true)
	end

	Hooks:PostHook(MissionBriefingGui, "create_asset_tab", "PrePlanManagerAutoLoaded_auto_load_plan", function()
		if not managers.assets:is_unlock_asset_allowed() or PP.AUTO_LOADED == managers.preplanning then return end
		PP._SAVE_FOLDER = Application:nice_path(SavePath .. "PreplanningData/", true):gsub("\\", "/")
		local file = io.open(settings_file(), "r")
		if file then
			PP.AUTO_LOAD = file:read() == "true"
			file:close()
		else
			write_setting(false)
		end
		if not PP.AUTO_LOAD then return end

		PP.AUTO_LOADED = managers.preplanning
		PP._SAVE_FILE = PP._SAVE_FOLDER .. "/Unknown.json"
		PP._SAVED_PLANS = nil
		PP._PREPLANNING_MODE = 1
		for _, plan in pairs(PP.get_saved_plans()) do
			if plan.default then
				PP:load_default_plan(plan)
				return
			end
		end
	end)

	function PrePlanningManager:load_default_plan(plan)
		local pp = managers.preplanning
		local assets, votes = plan.assets or {}, plan.votes or {}
		local dialog = new_dialog("wolfhud_preplanning_auto_load")
		local total, all_loaded = 0, true

		for _, v in pairs(votes) do total = total + pp:get_type_cost(v.type) end
		for _, category in ipairs(group_by_category(assets)) do
			local text, cost, locked = asset_lines(category, dialog.text_formating_color_table, false)
			total = total + cost
			if locked then
				all_loaded = false
				dialog.text = dialog.text .. category.category .. " \n" .. text
			end
		end
		dialog.text = dialog.text .. "\n"

		if total < managers.money:total() then
			buy_plan(assets, votes)
		else
			dialog.text = dialog.text .. "##" .. loc("bm_menu_not_enough_cash") .. "##"
			table.insert(dialog.text_formating_color_table, tweak_data.screen_colors.important_1)
			all_loaded = false
		end

		if not all_loaded then
			dialog.focus_button = 1
			dialog.button_list = { { text = loc("dialog_ok"), cancel_button = true } }
			managers.system_menu:show(dialog)
		end
	end

	function PrePlanningManager:save_preplanning_clbk(name)
		if not name or name == "" then return end
		local peer_id = managers.network and managers.network:session():local_peer():id()
		local assets, votes = {}, {}
		PP._SAVED_PLANS = PP._SAVED_PLANS or {}
		local old = PP._SAVED_PLANS[name]
		local default = old and old.default ~= nil and old.default or false

		for element_id, element in pairs(self._reserved_mission_elements) do
			if element.peer_id == peer_id then
				local etype, index = unpack(element.pack)
				assets[#assets + 1] = { id = element_id, type = etype, index = index }
			end
		end
		for _, data in pairs(self:get_current_majority_votes() or {}) do
			local etype, index = unpack(data)
			votes[#votes + 1] = { id = self:get_mission_element_id(etype, index), type = etype, index = index }
		end

		local data = { assets = #assets > 0 and assets or nil, votes = #votes > 0 and votes or nil, default = default }
		PP._SAVED_PLANS[name] = (data.assets or data.votes) and data or nil
		if PP.save_plans() then
			managers.preplanning:notify_user("wolfhud_preplanning_msg_saved_success", {}, false)
		else
			PP._SAVED_PLANS[name] = nil
		end
	end

	function PrePlanningManager:load_preplanning(name)
		local plan = PP._SAVED_PLANS and PP._SAVED_PLANS[name]
		if not plan then return end
		local pp = managers.preplanning
		local assets, votes = plan.assets or {}, plan.votes or {}
		local dialog = new_dialog("menu_item_preplanning_rebuy")
		local money, favors = 0, 0

		for _, v in pairs(votes) do
			local location = pp:get_element_name_by_type_index(v.type, v.index)
			dialog.text = dialog.text .. utf8.to_upper(pp:get_category_name_by_type(v.type)) .. "\n  -" .. pp:get_type_name(v.type)
			if not string.match(location, "ERROR") then dialog.text = dialog.text .. " - " .. location end
			dialog.text = dialog.text .. " (" .. pp:get_type_cost_text(v.type) .. ") \n \n"
			money = money + pp:get_type_cost(v.type)
			favors = favors + pp:get_type_budget_cost(v.type)
		end
		for _, category in ipairs(group_by_category(assets)) do
			local text, cost = asset_lines(category, dialog.text_formating_color_table, true)
			dialog.text = dialog.text .. category.category .. " \n" .. text
			money = money + cost
		end
		dialog.text = dialog.text .. "\n"

		if money < managers.money:total() then
			dialog.text = dialog.text .. loc("dialog_preplanning_rebuy_assets", { price = managers.experience:cash_string(money), favor = favors })
			dialog.focus_button = 2
			dialog.button_list = {
				{ text = loc("dialog_yes"), callback_func = function() buy_plan(assets, votes) end },
				{ cancel_button = true, text = loc("dialog_no") }
			}
		else
			dialog.text = dialog.text .. "##" .. loc("bm_menu_not_enough_cash") .. "##"
			table.insert(dialog.text_formating_color_table, tweak_data.screen_colors.important_1)
			dialog.focus_button = 1
			dialog.button_list = { { text = loc("dialog_ok"), cancel_button = true } }
		end
		managers.system_menu:show(dialog)
	end

	function PrePlanningManager:reset_preplanning(full_reset)
		if not PP.has_current_plan() then
			managers.preplanning:notify_user("wolfhud_preplanning_msg_no_current_plan", {}, true)
			return
		end
		local peer_id = managers.network and managers.network:session():local_peer():id()
		local everyone = full_reset and PP.server_master_planner and Network:is_server()
		for element_id, element in pairs(self._reserved_mission_elements or {}) do
			if everyone or element.peer_id == peer_id then self:unreserve_mission_element(element_id) end
		end
		for plan in pairs(self:get_player_votes(peer_id) or {}) do
			local location = self:_current_location_data()
			local default_plan = plan and location and location.default_plans and location.default_plans[plan]
			local default_element = self:get_default_plan_mission_element(default_plan)
			if default_plan and default_element then self:vote_on_plan(default_plan, default_element:id()) end
		end
		managers.preplanning:notify_user("wolfhud_preplanning_msg_reseted_success", {}, true)
	end

	function PrePlanningManager:delete_preplanning(name)
		confirm("wolfhud_preplanning_dialog_delete", loc("wolfhud_preplanning_dialog_delete_desc", { NAME = name }), function()
			managers.preplanning:delete_preplanning_clbk(name)
		end)
	end

	function PrePlanningManager:delete_preplanning_clbk(name)
		if PP._SAVED_PLANS and PP._SAVED_PLANS[name] then
			PP._SAVED_PLANS[name] = nil
			if PP.save_plans() then
				managers.preplanning:notify_user("wolfhud_preplanning_msg_deleted_success", {}, false)
				return
			end
		end
		managers.preplanning:notify_user("wolfhud_preplanning_msg_deleted_failed", {}, true)
	end

	local function element_line(self, name, etype, index, strict, plan_data)
		local by_type = self._mission_elements_by_type[etype]
		local element = by_type and by_type[index]
		local line = " - " .. name
		if not element then return line .. "\n" end
		local element_name = self:get_element_name(element)
		if strict and (not element_name or element_name:lower():find("error") or (plan_data and plan_data.pos_not_important)) then
			return line .. "\n"
		end
		return string.format("%s (%s)\n", line, element_name)
	end

	local function plan_name(element_type)
		local data = tweak_data and tweak_data.preplanning.types[element_type]
		return data and data.name_id and loc(data.name_id) or "", data
	end

	local function costs_line(money, favours)
		return loc("menu_pp_tooltip_costs", { money = managers.experience:cash_string(money), budget = favours })
	end

	function PrePlanningManager:current_assets_name()
		local text = ""
		local peer_id = managers.network and managers.network:session():local_peer():id()
		local assets, votes, defaults = self._reserved_mission_elements or {}, self:get_player_votes(peer_id) or {}, self:get_default_votes() or {}

		if table.size(votes) > 0 or table.size(defaults) > 0 then
			text = text .. loc("wolfhud_preplanning_votes_title") .. "\n"
			for plan, data in pairs(votes) do
				local etype, index = unpack(data)
				text = text .. element_line(self, (plan_name(etype)), etype, index, false)
				defaults[plan] = nil
			end
			for plan, data in pairs(defaults) do
				local etype, index = unpack(data)
				local name, pdata = plan_name(etype)
				text = text .. element_line(self, name, etype, index, true, pdata)
				defaults[plan] = nil
			end
			text = text .. "\n"
		end

		if table.size(assets) > 0 then
			text = text .. loc("wolfhud_preplanning_assets_title") .. "\n"
			for _, element in pairs(assets) do
				if element.peer_id == peer_id then
					local etype, index = unpack(element.pack)
					text = text .. element_line(self, self:get_type_name(etype), etype, index, true)
				end
			end
		end
		return text .. costs_line(self:get_reserved_local_cost(), self:get_current_budget())
	end

	function PrePlanningManager:saved_assets_name(name)
		local text = ""
		local plan = PP._SAVED_PLANS and PP._SAVED_PLANS[name]
		if plan then
			local assets, votes = plan.assets or {}, plan.votes or {}
			if table.size(votes) > 0 then
				text = text .. loc("wolfhud_preplanning_votes_title") .. "\n"
				for _, d in pairs(votes) do
					local pname, pdata = plan_name(d.type)
					text = text .. element_line(self, pname, d.type, d.index, true, pdata)
				end
				text = text .. "\n"
			end
			if table.size(assets) > 0 then
				text = text .. loc("wolfhud_preplanning_assets_title") .. "\n"
				for _, d in pairs(assets) do
					text = text .. element_line(self, self:get_type_name(d.type), d.type, d.index, true)
				end
			end
		end
		return text .. costs_line(self:get_saved_costs(name))
	end

	function PrePlanningManager:get_saved_costs(name)
		local money, favours = 0, 0
		local plan = PP._SAVED_PLANS and PP._SAVED_PLANS[name]
		if plan then
			for _, list in ipairs({ plan.votes or {}, plan.assets or {} }) do
				for _, d in pairs(list) do
					money = money + self:get_type_cost(d.type)
					favours = favours + self:get_type_budget_cost(d.type, 0)
				end
			end
		end
		return money, favours
	end

	function PrePlanningManager:get_default_votes()
		local votes = {}
		local location = self:_current_location_data()
		for plan, element_type in pairs(location and location.default_plans or {}) do
			if element_type and self:get_default_plan_mission_element(element_type) then votes[plan] = { element_type, 1 } end
		end
		return votes
	end

	function PrePlanningManager:notify_user(text_id, macros, show_SP)
		local message = loc(text_id, macros)
		if not Global.game_settings.single_player then
			managers.chat:feed_system_message(ChatManager.GAME, message)
		elseif show_SP then
			QuickMenu:new(loc("wolfhud_preplanning_manager_title"), message, { text = loc("dialog_ok"), is_cancel_button = true }, true)
		end
	end

elseif requiredScript == "lib/managers/menu/preplanningmapgui" then
	local set_map_position_to_item_original = PrePlanningMapGui.set_map_position_to_item
	function PrePlanningMapGui:set_map_position_to_item(item, ...)
		if item then return set_map_position_to_item_original(self, item, ...) end
	end
end
