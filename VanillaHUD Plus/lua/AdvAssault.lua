local script = RequiredScript:lower()
local A = VHUDPlus.settings.AssaultBanner
local enhanced_obj = VHUDPlus.settings.CustomHUD.ENABLED_ENHANCED_OBJECTIVE
local ASSAULT_IDS = { hud_adv_assault = true, hud_assault_assault = true, hud_assault_alpha = true, ["NepgearsyHUDReborn/HUD/AssaultCorner/Coming"] = true }

if script == "lib/managers/hud/hudassaultcorner" then
	local center_assault = A.USE_CENTER_ASSAULT
	local hide_casing = A.HIDE_CASING_MODE_PANEL

	local function corner_timer(box, name, tweak_hud)
		local timer = HUDHeistTimer:new({ panel = box:panel({ name = name, x = 4 }) }, tweak_hud)
		local text = timer._timer_text
		text:set_font_size(tweak_data.hud_corner.assault_size)
		text:set_font(Idstring(tweak_data.hud_corner.assault_font))
		text:set_align("left")
		text:set_vertical("center")
		text:set_color(Color.white:with_alpha(0.9))
		return timer
	end

	local init = HUDAssaultCorner.init
	function HUDAssaultCorner:init(tweak_hud, ...)
		init(self, tweak_hud, ...)
		local hud = self._hud_panel
		if center_assault then
			local assault = hud:child("assault_panel")
			if alive(assault) then
				local right = hud:w() / 2 + 150
				assault:set_right(right)
				hud:child("casing_panel"):set_right(right)
				hud:child("casing_panel"):child("icon_casingbox"):set_visible(hide_casing)
				hud:child("point_of_no_return_panel"):set_right(right)
				hud:child("buffs_panel"):set_x(assault:right())
				self._vip_bg_box:set_x(0)
			end
			if not enhanced_obj then
				self._assault_timer = corner_timer(self._bg_box, "assault_timer_panel", tweak_hud)
				self._casing_timer = corner_timer(self._casing_bg_box, "casing_timer_panel", tweak_hud)
			end
		end

		if A.WAVE_COUNTER and self:should_display_waves() then
			local waves = hud:child("wave_panel")
			if alive(waves) then
				waves:set_alpha(0)
			end
			local assault = hud:child("assault_panel")
			if alive(assault) then
				local box = self._bg_box
				self._wave_text = assault:text({
					name = "num_waves",
					text = self:get_completed_waves_string(),
					valign = "center",
					vertical = "center",
					align = "center",
					halign = "right",
					w = box and box:w() - 5 or 100,
					h = 14,
					layer = 1,
					color = Color.white,
					alpha = 0.8,
					font = "fonts/font_medium_shadow_mf",
					font_size = tweak_data.hud.active_objective_title_font_size * 0.9,
				})
				self._wave_text:set_top(box and box:bottom() or 40)
				self._wave_text:set_right(box and box:right() or 575)
			end
		end
	end

	local function sync_timer(timer, box, t)
		timer:set_time(t)
		local second = math.floor(t)
		if timer._vhp_second == second then
			return
		end
		timer._vhp_second = second
		local _, _, w = timer._timer_text:text_rect()
		local text_panel = box:child("text_panel")
		if w ~= timer._vhp_width and alive(text_panel) and box:w() >= 242 then
			timer._vhp_width = w
			text_panel:set_w(box:w() - (w + 8))
			text_panel:set_x(w + 8)
		end
	end

	function HUDAssaultCorner:feed_heist_time(t)
		if self._assault_timer then
			sync_timer(self._assault_timer, self._bg_box, t)
			sync_timer(self._casing_timer, self._casing_bg_box, t)
		end
	end

	local start_assault = HUDAssaultCorner._start_assault
	function HUDAssaultCorner:_start_assault(text_list, ...)
		for i, id in ipairs(text_list) do
			if ASSAULT_IDS[id] then
				text_list[i] = "hud_adv_assault"
			end
		end
		return start_assault(self, text_list, ...)
	end

	local function refresh_waves(self)
		if alive(self._wave_text) then
			self._wave_text:set_text(self:get_completed_waves_string())
		end
	end

	for _, name in ipairs({ "_animate_wave_started", "_animate_wave_completed" }) do
		local original = HUDAssaultCorner[name]
		HUDAssaultCorner[name] = function(self, ...)
			refresh_waves(self)
			return original(self, ...)
		end
	end

	local set_assault_wave_number = HUDAssaultCorner.set_assault_wave_number
	function HUDAssaultCorner:set_assault_wave_number(...)
		if alive(self._wave_text) then
			refresh_waves(self)
			self._wave_text:animate(callback(self, self, "_animate_wave_text"))
		end
		return set_assault_wave_number(self, ...)
	end

	function HUDAssaultCorner:_animate_wave_text(object)
		local t = 2
		object:set_alpha(0.8)
		while t > 0 do
			t = t - coroutine.yield()
			object:set_alpha(0.75 + 0.25 * math.sin(t * 720))
		end
		object:set_alpha(0.8)
	end

	function HUDAssaultCorner:locked_assault(status)
		local assault = self._hud_panel:child("assault_panel")
		local icon = assault and assault:child("icon_assaultbox")
		if icon then
			icon:set_image(status and "guis/textures/pd2/hud_icon_padlockbox" or "guis/textures/pd2/hud_icon_assaultbox")
		end
	end

	if hide_casing then
		function HUDAssaultCorner:show_casing() end
		function HUDAssaultCorner:hide_casing() end
	end

elseif script == "lib/managers/hudmanagerpd2" then
	local mui_fix = A.MUI_ASSAULT_FIX
	local center_assault = A.USE_CENTER_ASSAULT

	local function heist_timer_visible(self, visible)
		self._hud_heist_timer._heist_timer_panel:set_visible(visible)
	end

	local function corner_opened(self)
		if not mui_fix and (enhanced_obj or not center_assault) then
			heist_timer_visible(self, true)
		elseif not mui_fix then
			heist_timer_visible(self, false)
		end
	end

	function HUDManager:_locked_assault(status)
		status = Network:is_server() and (managers.groupai:state():get_hunt_mode() or false) or status
		if (self._assault_locked or false) ~= status then
			if self._hud_assault_corner then
				self._hud_assault_corner:locked_assault(status)
			end
			self._assault_locked = status
		end
		return self._assault_locked or false
	end

	local show_casing = HUDManager.show_casing
	function HUDManager:show_casing(...)
		corner_opened(self)
		if center_assault and self:alive("guis/mask_off_hud") then
			self:script("guis/mask_off_hud").mask_on_text:set_y(50)
		end
		show_casing(self, ...)
	end

	local hide_casing = HUDManager.hide_casing
	function HUDManager:hide_casing(...)
		hide_casing(self, ...)
		if not mui_fix and not enhanced_obj then
			heist_timer_visible(self, true)
		end
	end

	local sync_start_assault = HUDManager.sync_start_assault
	function HUDManager:sync_start_assault(...)
		corner_opened(self)
		local state = managers.groupai:state()
		state._wave_counter = (state._wave_counter or 0) + 1
		sync_start_assault(self, ...)
	end

	local sync_end_assault = HUDManager.sync_end_assault
	function HUDManager:sync_end_assault(...)
		sync_end_assault(self, ...)
		if not mui_fix then
			heist_timer_visible(self, true)
		end
	end

	local show_point_of_no_return_timer = HUDManager.show_point_of_no_return_timer
	function HUDManager:show_point_of_no_return_timer(...)
		corner_opened(self)
		show_point_of_no_return_timer(self, ...)
	end

	local hide_point_of_no_return_timer = HUDManager.hide_point_of_no_return_timer
	function HUDManager:hide_point_of_no_return_timer(...)
		hide_point_of_no_return_timer(self, ...)
		if not mui_fix then
			heist_timer_visible(self, false)
		end
	end

	local feed_heist_time = HUDManager.feed_heist_time
	function HUDManager:feed_heist_time(t, ...)
		if self._hud_assault_corner then
			self._hud_assault_corner:feed_heist_time(t)
		end
		feed_heist_time(self, t, ...)
	end

	local function raise_timer(timer_msg, timer)
		if timer_msg and timer then
			timer_msg:set_y(65)
			timer:set_y(math.round(timer_msg:bottom() - 6))
		end
	end

	local create_downed_hud = HUDManager._create_downed_hud
	function HUDManager:_create_downed_hud(...)
		create_downed_hud(self, ...)
		local downed = self._hud_player_downed
		if center_assault and downed then
			local panel = downed._hud_panel
			raise_timer(panel and panel:child("downed_panel"):child("timer_msg"), downed._hud and downed._hud.timer)
		end
	end

	local create_custody_hud = HUDManager._create_custody_hud
	function HUDManager:_create_custody_hud(...)
		create_custody_hud(self, ...)
		local custody = self._hud_player_custody
		if center_assault and custody then
			local panel = custody._hud_panel and custody._hud_panel:child("custody_panel")
			raise_timer(panel and panel:child("timer_msg"), custody._timer)
		end
	end

elseif script == "lib/managers/localizationmanager" then
	local SPACER = string.rep(" ", 10)
	local function zero()
		return 0
	end

	local text = LocalizationManager.text
	function LocalizationManager:text(string_id, ...)
		if ASSAULT_IDS[string_id] and string_id ~= "hud_assault_assault" then
			return self:hud_adv_assault()
		end
		return text(self, string_id, ...)
	end

	local function phase_time_left(state, tweak, data, value, mult)
		local left = data.phase_end_t - state._t
		if data.phase == "build" then
			local sustain = math.lerp(value(state, tweak.sustain_duration_min), value(state, tweak.sustain_duration_max), 0.5) * mult(state, tweak.sustain_duration_balance_mul)
			left = left + sustain + tweak.fade_duration
		elseif data.phase == "sustain" then
			left = left + tweak.fade_duration
		end
		return left
	end

	function LocalizationManager:hud_adv_assault()
		if not A.USE_ADV_ASSAULT then
			return self:text("hud_assault_assault")
		end
		if managers.hud and managers.hud:_locked_assault() then
			return self:text("wolfhud_locked_assault")
		end
		local tweak = tweak_data.group_ai.besiege.assault
		local state = managers.groupai:state()
		local data = Network:is_server() and state and state._task_data.assault
		if not (tweak and data and data.active) then
			return self:text("hud_assault_assault")
		end
		local value = state._get_difficulty_dependent_value or zero
		local mult = state._get_balancing_multiplier or zero
		local spawns = value(state, tweak.force_pool) * mult(state, tweak.force_pool_balance_mul)
		local left = phase_time_left(state, tweak, data, value, mult)
		local sep = SPACER .. self:text("hud_assault_end_line") .. SPACER
		return self:text("wolfhud_advassault_phase_title") .. "  " .. self:text("wolfhud_advassault_phase_" .. data.phase)
			.. sep .. self:text("wolfhud_advassault_spawns_title") .. "  " .. math.round(math.max(spawns - data.force_spawned, 0))
			.. sep .. (left < 0 and self:text("wolfhud_advassault_time_overdue") or (self:text("wolfhud_advassault_time_title") .. "  " .. string.format("%.2f", left)))
	end
end
