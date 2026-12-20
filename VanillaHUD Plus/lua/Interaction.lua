local script = RequiredScript:lower()
local I = VHUDPlus.settings.INTERACTION

local tenths = {}
local function seconds_text(t)
	local key = math.floor(t * 10 + 0.5)
	local text = tenths[key]
	if not text then
		text = string.format("%.1fs", key / 10)
		tenths[key] = text
	end
	return text
end

local function interrupt_pressed(input)
	if I.EQUIPMENT_PRESS_INTERRUPT then
		return input.btn_use_item_press
	end
	return input.btn_interact_press
end

local function wrap_interaction_state(class, timers)
	local update_timers = class[timers]
	class[timers] = function(self, t, ...)
		self:_check_interaction_locked(t)
		return update_timers(self, t, ...)
	end
	local check_action_interact = class._check_action_interact
	if check_action_interact then
		function class:_check_action_interact(t, input, ...)
			if not self:_check_interact_toggle(t, input) then
				return check_action_interact(self, t, input, ...)
			end
		end
	end
end

if script == "lib/units/beings/player/states/playerstandard" then
	local HIDE_STATES = { bleed_out = true, fatal = true, incapacitated = true, arrested = true, jerry1 = true }
	local REVIVE_IGNORED = { arrested = true, bleed_out = true, fatal = true, incapacitated = true }
	local TEAMMATE = 2
	local pdth_hides_bars = PDTHHud and PDTHHud.Options:GetValue("HUD/Interaction")

	local function can_show_bar()
		return not pdth_hides_bars and not PD3ReviveProgressDisplay and not HIDE_STATES[managers.player:current_state()]
	end

	wrap_interaction_state(PlayerStandard, "_update_interaction_timers")

	function PlayerStandard:_check_interaction_locked(t)
		local mode = I.LOCK_MODE
		local min_duration = I.MIN_TIMER_DURATION
		local params = self._interact_params
		local locked = false
		if params then
			local id = params.tweak_data or ""
			if mode >= 5 then
				locked = id == "corpse_alarm_pager"
			elseif mode >= 4 then
				locked = id == "corpse_alarm_pager" or id:find("pick_lock", 1, true) ~= nil
			elseif mode >= 3 then
				locked = params.timer >= min_duration
			elseif mode >= 2 then
				locked = (params.timer or 0) - self._interact_expire_t >= min_duration
			end
		end
		if self._interaction_locked ~= locked then
			managers.hud:set_interaction_bar_locked(locked, params and params.tweak_data or "")
			self._interaction_locked = locked
		end
	end

	function PlayerStandard:_check_interact_toggle(t, input)
		if interrupt_pressed(input) and self:_interacting() then
			self:_interupt_action_interact()
			return true
		end
		return input.btn_interact_release and self._interact_params and self._interaction_locked or nil
	end

	local enter = PlayerStandard.enter
	function PlayerStandard:enter(...)
		enter(self, ...)
		local state = self._state_data
		if HIDE_STATES[managers.player:current_state()] and (state.show_reload or state.show_melee) then
			managers.hud:hide_interaction_bar(false)
			state.show_reload, state.show_melee = false, false
		end
	end

	local start_action_reload = PlayerStandard._start_action_reload
	function PlayerStandard:_start_action_reload(t, ...)
		start_action_reload(self, t, ...)
		local state = self._state_data
		if I.SHOW_RELOAD and can_show_bar() and self._equipped_unit and not self._equipped_unit:base():clip_full() then
			state.show_reload = true
			state.reload_offset = t
			managers.hud:show_interaction_bar(0, state.reload_expire_t or 0)
		end
	end

	local update_reload_timers = PlayerStandard._update_reload_timers
	function PlayerStandard:_update_reload_timers(t, ...)
		update_reload_timers(self, t, ...)
		local state = self._state_data
		if not state.show_reload or pdth_hides_bars or PD3ReviveProgressDisplay or HIDE_STATES[managers.player:current_state()] then
			return
		end
		if not state.reload_expire_t then
			managers.hud:hide_interaction_bar(true)
			state.show_reload = false
		else
			managers.hud:set_interaction_bar_width(t - state.reload_offset, state.reload_expire_t - state.reload_offset)
		end
	end

	local interupt_action_reload = PlayerStandard._interupt_action_reload
	function PlayerStandard:_interupt_action_reload(...)
		local result = interupt_action_reload(self, ...)
		if self._state_data.show_reload and not pdth_hides_bars and not PD3ReviveProgressDisplay then
			managers.hud:hide_interaction_bar(false)
			self._state_data.show_reload = false
		end
		return result
	end

	local start_action_melee = PlayerStandard._start_action_melee
	function PlayerStandard:_start_action_melee(t, input, instant, ...)
		local result = start_action_melee(self, t, input, instant, ...)
		local state = self._state_data
		if not instant and I.SHOW_MELEE and state.meleeing and can_show_bar() then
			local melee = tweak_data.blackmarket.melee_weapons[managers.blackmarket:equipped_melee_weapon()]
			state.show_melee = true
			state.melee_charge_duration = melee.stats.charge_time or 1
			managers.hud:show_interaction_bar(0, state.melee_charge_duration)
		end
		return result
	end

	local function hide_melee_bar(state)
		managers.hud:hide_interaction_bar()
		state.show_melee = false
	end

	local update_melee_timers = PlayerStandard._update_melee_timers
	function PlayerStandard:_update_melee_timers(t, ...)
		local result = update_melee_timers(self, t, ...)
		local state = self._state_data
		if state.show_melee and state.meleeing and not pdth_hides_bars and not PD3ReviveProgressDisplay then
			local charge = self:_get_melee_charge_lerp_value(t)
			if HIDE_STATES[managers.player:current_state()] or charge >= 1 then
				hide_melee_bar(state)
			else
				managers.hud:set_interaction_bar_width(state.melee_charge_duration * charge, state.melee_charge_duration)
			end
		end
		return result
	end

	local do_melee_damage = PlayerStandard._do_melee_damage
	function PlayerStandard:_do_melee_damage(...)
		if self._state_data.show_melee then
			hide_melee_bar(self._state_data)
		end
		return do_melee_damage(self, ...)
	end

	local check_action_throw_grenade = PlayerStandard._check_action_throw_grenade
	function PlayerStandard:_check_action_throw_grenade(t, input, ...)
		if input.btn_throw_grenade_press and I.SUPRESS_NADES_STEALTH and managers.groupai:state():whisper_mode()
				and t - (self._last_grenade_t or 0) >= I.STEALTH_NADE_TIMEOUT then
			self._last_grenade_t = t
			return
		end
		return check_action_throw_grenade(self, t, input, ...)
	end

	local function needs_revive(unit)
		if unit:base().is_husk_player then
			local movement = unit:movement()
			return unit:interaction():active() and movement:need_revive() and movement:current_state_name() ~= "arrested"
		end
		return unit:character_damage():need_revive()
	end

	local function show_inspire_cooldown(self, target)
		if not VHUDPlus.settings.MISCHUD.INSPIRE_HINT or REVIVE_IGNORED[self._unit:movement():current_state_name()] then
			return
		end
		local rally = self._ext_movement:rally_skill_data()
		local record = managers.groupai:state():all_criminals()[target.unit:key()]
		if not (rally and record and mvector3.distance_sq(self._pos, record.m_pos) < rally.range_sq and needs_revive(target.unit)) then
			return
		end
		if managers.player:has_disabled_cooldown_upgrade("cooldown", "long_dis_revive") then
			local cooldown = managers.player:get_disabled_cooldown_time("cooldown", "long_dis_revive")
			if cooldown > 0 then
				managers.hud:show_hint({ text = string.format(managers.localization:to_upper_text("wolfhud_inspire_hint_text"), cooldown - Application:time()) })
			end
		end
	end

	local get_intimidation_action = PlayerStandard._get_intimidation_action
	function PlayerStandard:_get_intimidation_action(prime_target, char_table, amount, primary_only, detect_only, secondary, ...)
		local voice_type, plural, target = get_intimidation_action(self, prime_target, char_table, amount, primary_only, detect_only, secondary, ...)
		if prime_target and voice_type ~= "revive" and not secondary and not detect_only and prime_target.unit_type == TEAMMATE then
			show_inspire_cooldown(self, prime_target)
		end
		return voice_type, plural, target
	end

elseif script == "lib/units/beings/player/states/playercivilian" then
	wrap_interaction_state(PlayerCivilian, "_update_interaction_timers")

elseif script == "lib/units/beings/player/states/playermaskoff" then
	wrap_interaction_state(PlayerMaskOff, "_update_interaction_timers")

elseif script == "lib/units/beings/player/states/playerdriving" then
	local update_action_timers = PlayerDriving._update_action_timers
	function PlayerDriving:_update_action_timers(t, ...)
		self:_check_interaction_locked(t)
		return update_action_timers(self, t, ...)
	end

	local start_action_exit_vehicle = PlayerDriving._start_action_exit_vehicle
	function PlayerDriving:_start_action_exit_vehicle(t)
		if not self:_interacting() then
			return start_action_exit_vehicle(self, t)
		end
	end

	local check_action_exit_vehicle = PlayerDriving._check_action_exit_vehicle
	function PlayerDriving:_check_action_exit_vehicle(t, input, ...)
		if not self:_check_interact_toggle(t, input) then
			return check_action_exit_vehicle(self, t, input, ...)
		end
	end

	function PlayerDriving:_check_interact_toggle(t, input)
		if not self:_interacting() then
			return nil
		end
		if interrupt_pressed(input) then
			self:_interupt_action_exit_vehicle()
			return true
		end
		return input.btn_interact_release and self._interaction_locked or nil
	end

	function PlayerDriving:_check_interaction_locked(t)
		local mode, min_duration = I.LOCK_MODE, I.MIN_TIMER_DURATION
		local expire_t = self._exit_vehicle_expire_t
		local locked = false
		if expire_t then
			if mode == 3 then
				locked = PlayerDriving.EXIT_VEHICLE_TIMER >= min_duration
			elseif mode == 2 then
				locked = t - (expire_t - PlayerDriving.EXIT_VEHICLE_TIMER) >= min_duration
			end
		end
		if self._interaction_locked ~= locked then
			managers.hud:set_interaction_bar_locked(locked, "")
			self._interaction_locked = locked
		end
	end

	local CAMERA_LIMITS = { driving = { 180, 20 }, passenger = { 100, 30 }, shooting = { 180, 40 } }
	function PlayerDriving:_set_camera_limits(mode)
		local limits = CAMERA_LIMITS[mode]
		if limits then
			self._camera_unit:base():set_limits(limits[1], limits[2])
		end
	end

elseif script == "lib/managers/hudmanagerpd2" then
	function HUDManager:set_interaction_bar_locked(status, tweak_entry)
		if not I.CUSTOM_HUDS_SUPPORT then
			self._hud_interaction:set_locked(status, tweak_entry)
		end
	end

	function HUDManager:press_substitute(text, new)
		return text:gsub("Hold", new)
	end

	local show_interact = HUDManager.show_interact
	function HUDManager:show_interact(data)
		if self._interact_visible and not data.force then
			return
		end
		if I.LOCK_MODE == 3 and I.MIN_TIMER_DURATION <= 0 then
			data.text = self:press_substitute(data.text, "Press")
		end
		self._interact_visible = true
		return show_interact(self, data)
	end

	local remove_interact = HUDManager.remove_interact
	function HUDManager:remove_interact()
		self._interact_visible = nil
		return remove_interact(self)
	end

	function HUDManager:show_drill_interact(...)
		if not (VoidUI and VoidUI.options.enable_interact or PD3ReviveProgressDisplay) then
			self._hud_interaction:show_drill_interact(...)
		end
	end

elseif script == "lib/managers/hud/hudinteraction" then
	local ICON_ATLAS = "guis/textures/pd2/skilltree_2/icons_atlas_2"
	local ACE = "guis/textures/pd2/skilltree_2/ace_symbol"
	local LOCKED_COLOR, UNLOCKED_COLOR = Color.green, Color.red

	local gradient = {}
	local gradient_from, gradient_to

	local function gradient_color(perc)
		local name = I.GRADIENT_COLOR
		if name == "rainbow" then
			return math.lerp(HUDInteraction.GRADIENT_COLOR_START, VHUDPlus:getColor(name, 0.4), perc)
		end
		local from = HUDInteraction.GRADIENT_COLOR_START
		if from ~= gradient_from or name ~= gradient_to then
			gradient = {}
			gradient_from, gradient_to = from, name
		end
		local key = math.floor(math.clamp(perc, 0, 1) * 100 + 0.5)
		local color = gradient[key]
		if not color then
			color = math.lerp(from, VHUDPlus:getColor(name), key / 100)
			gradient[key] = color
		end
		return color
	end

	local function no_custom_huds()
		return not I.CUSTOM_HUDS_SUPPORT
	end

	local function voidui_interact()
		return VoidUI and VoidUI.options.enable_interact
	end

	local init = HUDInteraction.init
	function HUDInteraction:init(...)
		init(self, ...)
		local interact_text = self._hud_panel:child(self._child_name_text)
		self._original_circle_radius = self._circle_radius
		self._original_interact_text_font_size = interact_text:font_size()
		self._original_invalid_text_font_size = self._hud_panel:child(self._child_ivalid_name_text):font_size()

		local player = managers.player
		local scale = I.DRILL_ICONS_SCALE
		local y = I.DRILL_ICONS_Y_POS
		local speed = player:upgrade_level("player", "drill_speed_multiplier", 0)
		local offset_speed, offset_auto = 1.82, 2.25
		if speed > 0 then
			offset_speed, offset_auto = 2.25, 1.82
		end
		local panel = self._hud_panel:panel({ layer = 1, visible = false, align = "center", y = interact_text:bottom(), x = I.DRILL_ICONS_X_POS })
		self._drill_skills_panel = panel
		local function icon(visible, col, row, divisor)
			panel:bitmap({ y = y, visible = visible, texture = ICON_ATLAS, texture_rect = { col * 80, row * 80, 80, 80 }, color = Color.white, align = "center", w = 80 * scale, h = 80 * scale, layer = 2 }):set_center_x(panel:w() / divisor)
		end
		local function ace(divisor)
			panel:bitmap({ y = y, texture = ACE, h = 100 * scale, w = 100 * scale, blend_mode = "add", color = Color.white, layer = 1 }):set_center_x(panel:w() / divisor)
		end
		icon(speed > 0, 3, 6, offset_speed)
		icon(player:upgrade_level("player", "drill_autorepair_2", 0) > 0, 5, 5, offset_auto)
		icon(player:upgrade_level("player", "silent_drill", 0) > 0, 9, 6, 2)
		if player:upgrade_level("player", "drill_autorepair_1", 0) == 1 then
			ace(2)
		end
		if speed == 2 then
			ace(offset_speed)
		end
		if no_custom_huds() then
			self:_rescale()
		end
	end

	local set_interaction_bar_width = HUDInteraction.set_interaction_bar_width
	function HUDInteraction:set_interaction_bar_width(current, total)
		set_interaction_bar_width(self, current, total)
		local timer = self._interact_time
		if timer and HUDInteraction.SHOW_TIME_REMAINING and not HUDInteraction.HIDE_TIMERS then
			local perc = current / total
			timer:set_text(seconds_text(math.max(total - current, 0)))
			timer:set_color(gradient_color(perc))
			timer:set_alpha(1)
			timer:set_visible(perc < 1)
		end
	end

	local function remove_lock_circle(self)
		if self._interact_circle_locked then
			self._interact_circle_locked:remove()
			self._interact_circle_locked = nil
		end
	end

	local show_interaction_bar = HUDInteraction.show_interaction_bar
	function HUDInteraction:show_interaction_bar(current, total)
		if no_custom_huds() then
			self:_rescale()
		end
		remove_lock_circle(self)
		local result = show_interaction_bar(self, current, total)

		HUDInteraction.SHOW_TIME_REMAINING = I.SHOW_TIME_REMAINING and not voidui_interact()
		HUDInteraction.SHOW_TIME_REMAINING_OUTLINE = I.SHOW_TIME_REMAINING_OUTLINE and not voidui_interact()
		HUDInteraction.SHOW_CIRCLE = I.SHOW_CIRCLE
		HUDInteraction.SHOW_LOCK_INDICATOR = I.SHOW_CIRCLE and I.SHOW_LOCK_INDICATOR
		HUDInteraction.LOCK_MODE = I.LOCK_MODE
		HUDInteraction.GRADIENT_COLOR_NAME = I.GRADIENT_COLOR
		HUDInteraction.GRADIENT_COLOR_START = VHUDPlus:getColor(I.GRADIENT_COLOR_START)
		HUDInteraction.HIDE_TIMERS = NepgearsyHUDReborn and NepgearsyHUDReborn:GetOption("EnableInteraction")

		if not I.SHOW_CIRCLE then
			self._interact_circle:set_visible(false)
		elseif I.LOCK_MODE > 1 and I.SHOW_LOCK_INDICATOR and no_custom_huds() then
			local radius = self._circle_radius
			self._interact_circle_locked = CircleBitmapGuiObject:new(self._hud_panel, { radius = radius, color = self._old_text and LOCKED_COLOR or UNLOCKED_COLOR, blend_mode = "normal", alpha = 0.25 })
			self._interact_circle_locked:set_position(self._hud_panel:w() / 2 - radius, self._hud_panel:h() / 2 - radius)
			self._interact_circle_locked._circle:set_render_template(Idstring("Text"))
		end

		if HUDInteraction.SHOW_TIME_REMAINING then
			local font_size = 32 * (self._circle_scale or 1) * I.TIMER_SCALE
			if self._interact_time then
				self._interact_time:set_font_size(font_size)
			else
				self._interact_time = OutlinedText:new(self._hud_panel, {
					name = "interaction_timer",
					visible = false,
					text = "",
					valign = "center",
					align = "center",
					layer = 2,
					color = HUDInteraction.GRADIENT_COLOR_START,
					font = tweak_data.menu.pd2_large_font,
					font_size = font_size,
					h = 64,
				})
			end
			local timer = self._interact_time
			timer:set_y(self._hud_panel:center_y() + self._circle_radius - 1.5 * timer:font_size())
			timer:set_text(seconds_text(total))
			timer:set_outlines_visible(HUDInteraction.SHOW_TIME_REMAINING_OUTLINE and not HUDInteraction.HIDE_TIMERS)
			timer:show()
		end
		return result
	end

	local hide_interaction_bar = HUDInteraction.hide_interaction_bar
	function HUDInteraction:hide_interaction_bar(complete, ...)
		remove_lock_circle(self)
		if self._interact_time then
			self._interact_time:set_text("")
			self._interact_time:set_visible(false)
		end
		if self._old_text then
			self._hud_panel:child(self._child_name_text):set_text(self._old_text)
			self._old_text = nil
		end
		if complete and HUDInteraction.SHOW_CIRCLE then
			local radius = self._circle_radius
			local bitmap = self._hud_panel:bitmap({ texture = "guis/textures/pd2/hud_progress_active", blend_mode = "add", align = "center", valign = "center", layer = 2, w = 2 * radius, h = 2 * radius })
			local circle = CircleBitmapGuiObject:new(self._hud_panel, { radius = radius, sides = 64, current = 64, total = 64, color = Color.white, blend_mode = "normal", layer = 3 })
			bitmap:set_position(bitmap:parent():w() / 2 - bitmap:w() / 2, bitmap:parent():h() / 2 - bitmap:h() / 2)
			circle:set_position(self._hud_panel:w() / 2 - radius, self._hud_panel:h() / 2 - radius)
			bitmap:animate(callback(self, self, "_animate_interaction_complete"), circle)
		end
		return hide_interaction_bar(self, false, ...)
	end

	function HUDInteraction:set_locked(status, tweak_entry)
		if self._interact_circle_locked then
			self._interact_circle_locked._circle:set_color(status and LOCKED_COLOR or UNLOCKED_COLOR)
		end
		if not status then
			return
		end
		local text = self._hud_panel:child(self._child_name_text)
		self._old_text = text:text()
		local locked_text = ""
		if I.SHOW_INTERRUPT_HINT then
			local loc = managers.localization
			local btn_cancel = I.EQUIPMENT_PRESS_INTERRUPT and (loc:btn_macro("use_item", true) or loc:get_default_macro("BTN_USE_ITEM")) or (loc:btn_macro("interact", true) or loc:get_default_macro("BTN_INTERACT"))
			locked_text = loc:to_upper_text(tweak_entry == "corpse_alarm_pager" and "wolfhud_int_locked_pager" or "wolfhud_int_locked", { BTN_CANCEL = btn_cancel })
		end
		text:set_text(locked_text)
	end

	local show_interact = HUDInteraction.show_interact
	function HUDInteraction:show_interact(data)
		if no_custom_huds() then
			self:_rescale()
		end
		if not self._old_text then
			return show_interact(self, data)
		end
	end

	function HUDInteraction:show_drill_interact()
		self._drill_skills_panel:set_visible(true)
	end

	local remove_interact = HUDInteraction.remove_interact
	function HUDInteraction:remove_interact(...)
		if alive(self._drill_skills_panel) then
			self._drill_skills_panel:set_visible(false)
		end
		return remove_interact(self, ...)
	end

	local destroy = HUDInteraction.destroy
	function HUDInteraction:destroy()
		if self._interact_time and self._hud_panel then
			self._interact_time:remove()
			self._interact_time = nil
		end
		destroy(self)
	end

	function HUDInteraction:_rescale(circle_scale, text_scale)
		circle_scale = circle_scale or I.CIRCLE_SCALE
		text_scale = text_scale or I.TEXT_SCALE
		if self._circle_scale == circle_scale and self._text_scale == text_scale then
			return
		end
		local interact_text = self._hud_panel:child(self._child_name_text)
		local invalid_text = self._hud_panel:child(self._child_ivalid_name_text)
		if self._circle_scale ~= circle_scale then
			self._circle_radius = self._original_circle_radius * circle_scale
			self._circle_scale = circle_scale
		end
		if self._text_scale ~= text_scale then
			interact_text:set_font_size(self._original_interact_text_font_size * text_scale)
			invalid_text:set_font_size(self._original_invalid_text_font_size * text_scale)
			self._text_scale = text_scale
		end
		interact_text:set_y(self._hud_panel:h() / 2 + self._circle_radius + interact_text:font_size() / 2)
		invalid_text:set_center_y(interact_text:center_y())
	end

elseif script == "lib/units/interactions/interactionext" then
	local jokers = {}
	local listening = false

	local function on_joker(event, key, data)
		if data.owner ~= managers.network:session():local_peer():id() then
			return
		end
		if event == "set_owner" then
			jokers[#jokers + 1] = data
			return
		end
		for i, joker in ipairs(jokers) do
			if alive(joker.unit) and tostring(joker.unit:key()) == key then
				table.remove(jokers, i)
				return
			end
		end
	end

	local function kill_oldest_joker()
		while #jokers > 0 do
			local joker = table.remove(jokers, 1)
			if alive(joker.unit) then
				local damage = joker.unit:character_damage()
				damage:damage_mission({ damage = damage._HEALTH_INIT + 1 })
				return true
			end
		end
		return false
	end

	local interact_blocked = IntimitateInteractionExt._interact_blocked
	function IntimitateInteractionExt:_interact_blocked(...)
		if not listening and managers.gameinfo then
			listening = true
			managers.gameinfo:register_listener("replace_joker_listener", "minion", "set_owner", on_joker)
			managers.gameinfo:register_listener("replace_joker_listener", "minion", "remove", on_joker)
		end
		if self.tweak_data == "hostage_convert" and VHUDPlus.settings.EQUIPMENT.REPLACE_JOKER and managers.player:chk_minion_limit_reached()
				and kill_oldest_joker() and not Network:is_server() then
			return not managers.player:has_category_upgrade("player", "convert_enemies") or managers.groupai:state():whisper_mode()
		end
		return interact_blocked(self, ...)
	end

	function BaseInteractionExt:would_be_bonus_bag(carry_id)
		local mandatory = managers.loot:get_mandatory_bags_data()
		if mandatory.carry_id ~= "none" and carry_id and carry_id ~= mandatory.carry_id then
			return true
		end
		local remaining = mandatory.amount or 0
		for _, data in ipairs(managers.loot._global.secured) do
			if not tweak_data.carry.small_loot[data.carry_id] and not tweak_data.carry[data.carry_id].is_vehicle then
				if remaining <= 1 then
					return true
				elseif mandatory.carry_id == "none" or mandatory.carry_id == data.carry_id then
					remaining = remaining - 1
				end
			end
		end
		return false
	end

	function BaseInteractionExt:get_unsecured_bag_value(carry_id, mult)
		local value = managers.money:get_bag_value(carry_id, mult)
		if self:would_be_bonus_bag(carry_id) then
			local stars = managers.job:has_active_job() and managers.job:current_difficulty_stars() or 0
			value = value + math.round(value * managers.money:get_contract_difficulty_multiplier(stars))
		end
		local skill = managers.player:upgrade_value("player", "secured_bags_money_multiplier", 1)
		return math.round(value * skill / managers.money:get_tweak_value("money_manager", "offshore_rate"))
	end

	local add_string_macros = BaseInteractionExt._add_string_macros
	function BaseInteractionExt:_add_string_macros(macros, ...)
		add_string_macros(self, macros, ...)
		macros.INTERACT = self:_btn_interact() or managers.localization:get_default_macro("BTN_INTERACT")
		macros.VALUE = ""
		local carry = self._unit and self._unit:carry_data()
		if carry then
			local carry_id = carry:carry_id()
			local carry_tweak = tweak_data.carry[carry_id]
			macros.BAG = carry_tweak and managers.localization:text(carry_tweak.name_id)
			if carry_tweak and not carry_tweak.skip_exit_secure and not (managers.crime_spree and managers.crime_spree:is_active()) then
				macros.VALUE = " (" .. managers.experience:cash_string(self:get_unsecured_bag_value(carry_id, 1)) .. ")"
			end
		end
	end

	local selected = BaseInteractionExt.selected
	function BaseInteractionExt:selected(...)
		local result = selected(self, ...)
		if result and I.DRILL_ICONS and not I.CUSTOM_HUDS_SUPPORT then
			local base = self._unit:base()
			if base and (base.is_drill or base.is_saw) then
				managers.hud:show_drill_interact()
			end
		end
		return result
	end

elseif script == "lib/managers/objectinteractionmanager" then
	local update_targeted = ObjectInteractionManager._update_targeted
	function ObjectInteractionManager:_update_targeted(player_pos, player_unit, ...)
		update_targeted(self, player_pos, player_unit, ...)
		local unit = self._active_unit
		if I.HOLD2PICK and alive(unit) and not self._active_object_locked_data then
			local base = unit:base()
			local t = Application:time()
			if base and base.small_loot and t >= (self._next_auto_pickup_t or 0) and managers.menu:get_controller():get_input_bool("interact") then
				self._next_auto_pickup_t = t + I.AUTO_PICKUP_DELAY
				self:interact(player_unit)
			end
		end
	end
end
