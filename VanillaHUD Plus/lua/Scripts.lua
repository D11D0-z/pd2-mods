local script = RequiredScript:lower()
local S = VHUDPlus.settings

if script == "lib/managers/hudmanagerpd2" then
	local set_teammate_ammo_amount = HUDManager.set_teammate_ammo_amount
	function HUDManager:set_teammate_ammo_amount(id, selection_index, max_clip, current_clip, current_left, max, ...)
		if S.CustomHUD.HUDTYPE == 3 and managers.user:get_setting("alt_hud_ammo") and current_left - current_clip >= 0 then
			current_left = current_left - current_clip
			max = max - current_clip
		end
		return set_teammate_ammo_amount(self, id, selection_index, max_clip, current_clip, current_left, max, ...)
	end

	local function screen_effect(name, color, setting, i, data)
		local panel = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_FULLSCREEN_PD2).panel
		local effect = panel:child(name) or panel:bitmap({
			name = name,
			visible = false,
			texture = "assets/guis/textures/custom_effect",
			layer = 0,
			color = color,
			blend_mode = "add",
			w = panel:w(),
			h = panel:h(),
		})
		if i == 4 and data.current > 0 and data.current < data.total then
			effect:set_visible(S.MISCHUD[setting])
			effect:animate(managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2).flash_icon, 4000000000)
		else
			effect:stop()
			effect:set_visible(false)
		end
	end

	for method, effect in pairs({
		set_teammate_ability_radial = { "chico_injector_left", Color(1, 0.6, 0), "KINGPIN_EFFECT" },
		set_teammate_custom_radial = { "swan_song_left", Color(0, 0.7, 1), "SWAN_SONG_EFFECT" },
	}) do
		local original = HUDManager[method]
		HUDManager[method] = function(self, i, data)
			screen_effect(effect[1], effect[2], effect[3], i, data)
			return original(self, i, data)
		end
	end

	local function custom_scaling()
		return not (HSAS or NepgearsyHUDReborn or _G.IS_VR)
	end

	Hooks:PreHook(HUDManager, "_setup_player_info_hud_pd2", "wolfhud_scaling", function(self)
		if custom_scaling() then
			managers.gui_data:layout_scaled_fullscreen_workspace(managers.hud._saferect)
		end
	end)

	core:module("CoreGuiDataManager")
	function GuiDataManager:layout_scaled_fullscreen_workspace(ws)
		if not custom_scaling() then
			return
		end
		local res = RenderSettings.resolution
		local scale = 2 - _G.VHUDPlus.settings.CustomHUD.HUD_SCALE
		local aspect_width = 1280 / self:_aspect_ratio()
		local h = math.round(scale * math.max(720, aspect_width))
		local w = math.round(scale * math.max(1280, aspect_width / h))
		local ratio = w / h
		local safe_w, safe_h = math.round(0.95 * res.x), math.round(0.95 * res.y)
		local sh = math.min(safe_h, safe_w / ratio)
		local sw = math.min(safe_w, safe_h * ratio)
		ws:set_screen(w, h, res.x / 2 - sh * ratio / 2, res.y / 2 - sw / ratio / 2, math.min(sw, sh * ratio))
	end

elseif script == "lib/tweak_data/timespeedeffecttweakdata" then
	local init = TimeSpeedEffectTweakData.init
	local function disable(effects)
		for name, data in pairs(effects) do
			if name ~= "mission_effects" and type(data) == "table" then
				if data.speed and data.sustain then
					data.speed, data.fade_in_delay, data.fade_in, data.sustain, data.fade_out = 1, 0, 0, 0, 0
				else
					disable(data)
				end
			end
		end
	end
	function TimeSpeedEffectTweakData:init(...)
		init(self, ...)
		if S.SkipIt.NO_SLOWMOTION then
			disable(self)
		end
	end

elseif script == "lib/units/weapons/raycastweaponbase" then
	for _, name in ipairs({ "init", "setup" }) do
		local original = RaycastWeaponBase[name]
		RaycastWeaponBase[name] = function(self, ...)
			local result = original(self, ...)
			if S.MISCHUD.SHOOT_THROUGH_BOTS then
				self._bullet_slotmask = self._bullet_slotmask - World:make_slot_mask(16)
			end
			return result
		end
	end

elseif script == "lib/units/contourext" then
	if S.MISCHUD.JOKER_CONTOUR_NEW and not FadingContour then
		local friendly = ContourExt._types.friendly
		local default_color = friendly.color
		friendly.color = nil
		local listening = false

		local function recolor(unit, color)
			if alive(unit) and unit:contour() then
				unit:contour():change_color("friendly", color)
			end
		end

		local function on_minion_owner(event, key, data)
			if data.owner then
				managers.gameinfo:add_scheduled_callback(key .. "_joker_contour", 0.01, function()
					recolor(data.unit, tweak_data.chat_colors[data.owner] or default_color)
				end)
			end
		end

		local add = ContourExt.add
		function ContourExt:add(type, ...)
			local result = add(self, type, ...)
			if result and type == "friendly" then
				self:change_color("friendly", default_color)
			end
			if not listening and managers.gameinfo then
				listening = true
				managers.gameinfo:register_listener("joker_contour_listener", "minion", "set_owner", on_minion_owner)
			end
			return result
		end
	end

elseif script == "lib/tweak_data/weapontweakdata" then
	local init = WeaponTweakData.init
	function WeaponTweakData:init(...)
		init(self, ...)
		self.basset_crew.rays = 6
		self.x_basset_crew.rays = 6
	end

elseif script == "lib/managers/objectinteractionmanager" then
	local function remove_contour(unit)
		if alive(unit) then
			unit:contour():remove(tweak_data.interaction.corpse_alarm_pager.contour_preset)
		end
	end

	local function on_pager_answered(event, key, data)
		managers.enemy:add_delayed_clbk("contour_remove_" .. key, function()
			remove_contour(data.unit)
		end, Application:time() + 0.01)
	end

	local init = ObjectInteractionManager.init
	function ObjectInteractionManager:init(...)
		init(self, ...)
		if managers.gameinfo and S.HUDSuspicion.REMOVE_ANSWERED_PAGER_CONTOUR then
			managers.gameinfo:register_listener("pager_contour_remover", "pager", "set_answered", on_pager_answered)
		end
	end

elseif script == "lib/managers/hud/hudassaultcorner" then
	local init = HUDAssaultCorner.init
	function HUDAssaultCorner:init(...)
		init(self, ...)
		local hostages = self._hud_panel:child("hostages_panel")
		if alive(hostages) and S.HUDList.ENABLED and not S.HUDList.ORIGNIAL_HOSTAGE_BOX then
			hostages:set_alpha(0)
		end
	end

elseif script == "lib/tweak_data/levelstweakdata" then
	local get_music_event = LevelsTweakData.get_music_event
	function LevelsTweakData:get_music_event(stage)
		local result = get_music_event(self, stage)
		if result and stage == "control" and S.MISCHUD.SHUFFLE_MUSIC then
			if self.can_change_music then
				managers.music:check_music_switch()
			else
				self.can_change_music = true
			end
		end
		return result
	end

elseif script == "core/lib/managers/menu/reference_input/coremenuinput" then
	core:module("CoreMenuInput")

	local function on_fast_net()
		local node = managers.menu:active_menu().logic:selected_node()
		return node:parameters().name == "fast_net"
	end

	function MenuInput:update(t, dt)
		self:_check_releases()
		self:any_keyboard_used()

		local axis_timer = self:axis_timer()
		if axis_timer.y > 0 then
			self:set_axis_y_timer(axis_timer.y - dt)
		end
		if axis_timer.x > 0 then
			self:set_axis_x_timer(axis_timer.x - dt)
		end

		if self:_input_hijacked() then
			local item = self._logic:selected_item()
			if item and item.INPUT_ON_HIJACK then
				self._item_input_action_map[item.TYPE](item, self._controller)
			end
			return false
		end

		local controller = self._controller
		if not (self._accept_input and controller) then
			return true
		end

		if axis_timer.y <= 0 then
			if self:menu_up_input_bool() then
				self:prev_item()
				self:set_axis_y_timer(self:menu_up_pressed() and 0.3 or 0.12)
			elseif self:menu_down_input_bool() then
				self:next_item()
				self:set_axis_y_timer(self:menu_down_pressed() and 0.3 or 0.12)
			end
		end

		if axis_timer.x <= 0 then
			local item = self._logic:selected_item()
			if item then
				self._item_input_action_map[item.TYPE](item, controller)
			end
		end

		local pc = managers.menu:is_pc_controller()
		local update_pressed = controller:get_input_pressed("menu_update")
		if pc and update_pressed or not pc and controller:get_input_pressed("menu_toggle_legends") then
			self._logic:update_node()
		end
		if (pc and controller:get_input_pressed("menu_toggle_filters") or not pc and update_pressed) and on_fast_net() then
			managers.menu:open_node("crimenet_filters", {})
			managers.network.matchmake:load_user_filters()
		end
		return true
	end

elseif script == "lib/managers/statisticsmanager" then
	local TANK_IDS = { "tank", "tank_green", "tank_black", "tank_skull", "tank_medic", "tank_mini", "tank_hw" }

	local function peer_uid(peer_id)
		local peer = peer_id and managers.network:session():peer(peer_id)
		return peer and peer:user_id() or managers.network.account:player_id()
	end

	local shot_fired = StatisticsManager.shot_fired
	function StatisticsManager:shot_fired(...)
		local value = shot_fired(self, ...)
		if managers.hud and managers.hud.update_stats_screen then
			managers.hud:update_stats_screen("accuracy")
		end
		return value
	end

	local session_enemy_killed_by_type = StatisticsManager.session_enemy_killed_by_type
	function StatisticsManager:session_enemy_killed_by_type(enemy, type)
		if enemy == "non_special" then
			return self:session_enemy_killed_by_type("total", type) - self:session_total_specials_kills()
		end
		return session_enemy_killed_by_type(self, enemy, type)
	end

	function StatisticsManager:enemy_killed_by_type(enemy, type)
		if enemy == "non_special" then
			return self:enemy_killed_by_type("total", type) - self:total_specials_kills()
		end
		local killed = self._global.killed
		return killed and killed[enemy] and killed[enemy][type] or 0
	end

	local function sum_kills(self, ids, method)
		local count = 0
		for _, id in ipairs(ids) do
			count = count + self[method](self, id, "count")
		end
		return count
	end

	function StatisticsManager:total_specials_kills()
		return sum_kills(self, self.special_unit_ids, "enemy_killed_by_type")
	end

	function StatisticsManager:session_total_tanks_killed()
		return sum_kills(self, TANK_IDS, "session_enemy_killed_by_type")
	end

	function StatisticsManager:total_tanks_killed()
		return sum_kills(self, TANK_IDS, "enemy_killed_by_type")
	end

	function StatisticsManager:total_downed_alltime()
		return self._global.downed.bleed_out + self._global.downed.incapacitated
	end

	function StatisticsManager:session_total_revives()
		local revives = self._global.session.revives
		return { revives.player_count, revives.npc_count }
	end

	function StatisticsManager:total_revives()
		local revives = self._global.revives
		return { revives.player_count, revives.npc_count }
	end

	function StatisticsManager:session_damage(peer_id)
		return math.round(self._session_damage and self._session_damage[peer_uid(peer_id)] or 0)
	end

	function StatisticsManager:session_damage_string(peer_id)
		return managers.money:add_decimal_marks_to_string(tostring(self:session_damage(peer_id)))
	end

	function StatisticsManager:add_session_damage(damage, peer_id)
		local uid = peer_uid(peer_id)
		self._session_damage = self._session_damage or {}
		self._session_damage[uid] = (self._session_damage[uid] or 0) + damage * 10
	end

	function StatisticsManager:reset_session_damage(peer_id)
		self._session_damage = self._session_damage or {}
		self._session_damage[peer_uid(peer_id)] = 0
	end

	function StatisticsManager:most_session_damage()
		local best_uid, best = nil, 0
		for uid, damage in pairs(self._session_damage or {}) do
			damage = math.round(damage)
			if damage > best then
				best_uid, best = uid, damage
			end
		end
		local name = best_uid and managers.network.account:username_id(best_uid) or managers.localization:text("debug_undecided")
		return string.format("%s (%s)", name, managers.money:add_decimal_marks_to_string(tostring(best)))
	end

elseif script == "lib/units/enemies/cop/copdamage" then
	if CopDamage._process_damage then
		return
	end

	function CopDamage:_process_damage(info)
		local attacker = alive(info.attacker_unit) and info.attacker_unit
		local damage = tonumber(info.damage) or 0
		if not attacker or damage < 0.1 then
			return
		end
		local dealer = VHUDPlus.damage_source(attacker)
		if not alive(dealer) then
			return
		end
		if dealer:in_slot(2) then
			if managers.statistics then
				managers.statistics:add_session_damage(damage)
			end
			if managers.hud and managers.hud.update_stats_screen then
				managers.hud:update_stats_screen()
			end
		else
			local peer_id = managers.criminals:character_peer_id_by_unit(dealer)
			if peer_id then
				managers.statistics:add_session_damage(damage, peer_id)
			end
		end
	end

	local update_debug_ws = CopDamage._update_debug_ws
	function CopDamage:_update_debug_ws(info, ...)
		if type(info) == "table" then
			self:_process_damage(info)
		end
		return update_debug_ws(self, info, ...)
	end

elseif script == "lib/units/civilians/civiliandamage" then
	if CivilianDamage._vhp_stats_hooked then
		return
	end
	CivilianDamage._vhp_stats_hooked = true
	local on_damage_received = CivilianDamage._on_damage_received
	function CivilianDamage:_on_damage_received(info, ...)
		if type(info) == "table" then
			CopDamage._process_damage(self, info)
		end
		return on_damage_received(self, info, ...)
	end

elseif script == "lib/managers/menu/stageendscreengui" then
	local set_stats = StatsTabItem.set_stats
	function StatsTabItem:set_stats(stats_data, ...)
		if table.contains(stats_data, "best_killer") then
			table.insert(stats_data, 6, "most_damage")
		elseif table.contains(stats_data, "favourite_weapon") then
			if managers.objectives:total_objectives(Global.level_data and Global.level_data.level_id) > 0 then
				table.insert(stats_data, 1, "completed_objectives")
			end
			table.insert(stats_data, 6, "session_damage")
		end
		set_stats(self, stats_data, ...)
	end

	local feed_statistics = StageEndScreenGui.feed_statistics
	function StageEndScreenGui:feed_statistics(data, ...)
		local new_data = clone(data) or {}
		new_data.most_damage = tostring(managers.statistics:most_session_damage())
		new_data.session_damage = tostring(managers.statistics:session_damage_string())
		feed_statistics(self, new_data, ...)
	end

	local feed_item_statistics = StatsTabItem.feed_statistics
	function StatsTabItem:feed_statistics(stats_data, ...)
		local new_data = clone(stats_data) or {}
		if managers.statistics:started_session_from_beginning() then
			new_data.completed_objectives = managers.localization:text("menu_completed_objectives_of", {
				COMPLETED = stats_data.total_objectives,
				TOTAL = stats_data.total_objectives,
				PERCENT = stats_data.completed_ratio,
			})
		end
		feed_item_statistics(self, new_data, ...)
	end

elseif script == "core/lib/managers/subtitle/coresubtitlepresenter" then
	core:module("CoreSubtitlePresenter")
	local misc = _G.VHUDPlus.settings.MISCHUD

	local function subtitle_text(panel, name, x, color, layer, font_size)
		return panel:child(name) or panel:text({
			name = name,
			x = x,
			y = x,
			font = "fonts/font_medium_mf",
			font_size = font_size,
			color = color,
			align = "center",
			vertical = "bottom",
			layer = layer,
			wrap = true,
			word_wrap = true,
		})
	end

	function OverlayPresenter:show_text(text, duration)
		self.__font_name = "fonts/font_medium_mf"
		self._text_scale = misc.SCALE
		local font_size = self.__font_size * misc.SCALE
		local label = subtitle_text(self.__subtitle_panel, "label", 0, Color.white, 1, font_size)
		local shadow = subtitle_text(self.__subtitle_panel, "shadow", 1, Color.black, 0, font_size)
		label:set_text(text)
		shadow:set_text(text)
		label:set_font_size(font_size)
		shadow:set_font_size(font_size)
		shadow:set_visible(misc.SUB)
	end

	local on_resolution_changed = OverlayPresenter._on_resolution_changed
	function OverlayPresenter:_on_resolution_changed(...)
		on_resolution_changed(self, ...)
		self:apply_bottom_offset()
	end

	function OverlayPresenter:set_bottom(offset)
		if self._bottom_off ~= offset then
			self._bottom_off = offset
			self:apply_bottom_offset()
		end
	end

	function OverlayPresenter:apply_bottom_offset()
		local panel = self.__subtitle_panel
		if panel then
			panel:set_height(misc.SUB_HEIGHT)
			for _, name in ipairs({ "label", "shadow" }) do
				local text = panel:child(name)
				if text then
					text:set_size(panel:w(), panel:h())
				end
			end
		end
	end
end
