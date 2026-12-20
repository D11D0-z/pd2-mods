local E = VHUDPlus.settings.EnemyHealthbar
local script = RequiredScript:lower()

if script == "lib/managers/hudmanager" then
	Color.orange = Color.orange or Color("FF8800")

	local OUTLINE = { -1, -1, 1, 1, -1, 1, 1, -1 }
	local FULL = Color(1, 1, 1, 1)
	local HEALTH_RECT = { 2, 18, 232, 11 }
	local SHIELD_RECT = { 2, 34, 232, 11 }
	local fmt = string.format

	EnemyHealthCircle = class()

	function EnemyHealthCircle:init(hud)
		local size = E.SCALE
		self._no_target = true
		self._ratio = 1
		self._enemyhealthbar_settings = {}
		self._circle_health_panel = hud.panel:panel({ name = "circle_health_panel", h = size + 20, y = E.ENEMY_HEALTH_VERTICAL_OFFSET, valign = "top", layer = 0 })
		self._circle_health_panel:set_x(self._circle_health_panel:x() + E.ENEMY_HEALTH_HORIZONTAL_OFFSET)
		local panel = self._circle_health_panel:panel({ name = "enemy_health_circle_panel", visible = false, layer = 1, w = size, h = size, x = self._circle_health_panel:center() - size / 2 })
		panel:set_bottom(self._circle_health_panel:h())
		self.circle_health_panel = panel
		self.circle_health = panel:bitmap({ name = "enemy_circle", texture = "guis/textures/pd2/hud_health", texture_rect = { 128, 0, -128, 128 }, render_template = "VertexColorTexturedRadial", align = "center", blend_mode = "normal", color = FULL, w = size, h = size, layer = 2 })
		self._damage_indicator = panel:bitmap({ name = "damage_indicator", texture = "guis/textures/pd2/hud_radial_rim", blend_mode = "add", alpha = 0, color = FULL, w = size, h = size, layer = 1, align = "center" })
		self._texts = {}
		for i = 0, 4 do
			local text = panel:text({
				name = i == 0 and "health_num" or ("health_num_bg" .. i),
				text = "",
				layer = i == 0 and 5 or i == 1 and 4 or 1,
				alpha = 0.9,
				color = i == 0 and Color.white or Color.black,
				w = size,
				h = size,
				vertical = "center",
				align = "center",
				font = tweak_data.menu.pd2_large_font,
			})
			if i > 0 then
				text:set_position(OUTLINE[i * 2 - 1], OUTLINE[i * 2])
			end
			self._texts[i + 1] = text
		end
		self._health_num = self._texts[1]
	end

	function EnemyHealthCircle:_set_texts(text, size, outline_size)
		local scale = E.ENEMY_TEXT_SIZE / 30
		size, outline_size = size * scale, outline_size * scale
		if self._font_size ~= size then
			self._font_size = size
			self._texts[1]:set_font_size(size)
			for i = 2, 5 do
				self._texts[i]:set_font_size(outline_size)
			end
		end
		for i = 1, 5 do
			self._texts[i]:set_text(text)
		end
	end

	function EnemyHealthCircle:set_health(current, total)
		current = math.max(current, 0)
		if current == self._current and total == self._total then
			return
		end
		self._current, self._total = current, total
		if current >= 1000000 then
			self:_set_texts(fmt("%.1f", current / 1000000) .. "M", 24, 24)
		elseif current > 999 then
			self:_set_texts(fmt(current < 10000 and "%.1f" or "%.0f", current / 1000) .. "K", 27.5, 27)
		else
			self:_set_texts(fmt("%.0f", current), 30, 30)
		end
		local ratio = total > 0 and current / total or 0
		if ratio < self._ratio then
			self._damage_was_fatal = ratio <= 0
			self._damage_indicator:stop()
			self._damage_indicator:animate(callback(self, self, "_animate_damage_taken"))
		end
		if ratio ~= self._ratio then
			self._ratio = ratio
			self.circle_health:set_color(Color(1, ratio, 1, 1))
		end
	end

	function EnemyHealthCircle:set_visible(visible)
		if self._no_target then
			if visible and E.ENABLED then
				self._no_target = false
				self.circle_health_panel:set_visible(true)
			end
		elseif not visible then
			self._no_target = true
			self.circle_health_panel:animate(callback(self, self, "_animate_hide_decay"))
		end
	end

	function EnemyHealthCircle:_animate_hide_decay(circle)
		local t = 1.5
		while t > 0 and self._no_target do
			t = t - coroutine.yield()
			circle:set_alpha(t / 1.5)
		end
		if self._no_target then
			circle:set_visible(false)
		end
		circle:set_alpha(1)
	end

	function EnemyHealthCircle:_animate_damage_taken(indicator)
		local base = VHUDPlus:getColor(self._damage_was_fatal and E.ENEMY_KILL_COLOR or E.ENEMY_HURT_COLOR)
		local t, red_t = 1.5, 0.5
		local last_c
		indicator:set_alpha(1)
		while t > 0 do
			local dt = coroutine.yield()
			t = t - dt
			red_t = math.clamp(red_t - dt, 0, 1)
			local c = red_t / 0.5
			if c ~= last_c then
				last_c = c
				indicator:set_color(Color(c + base.r, c + base.g, c + base.b))
			end
			indicator:set_alpha(t / 1.5)
		end
		indicator:set_alpha(0)
	end

	function EnemyHealthCircle:update_setting(setting, value)
		self._enemyhealthbar_settings[setting] = value
	end

	local setup_player_info_hud_pd2 = HUDManager._setup_player_info_hud_pd2
	function HUDManager:_setup_player_info_hud_pd2(...)
		setup_player_info_hud_pd2(self, ...)
		self.enemyhealth = EnemyHealthCircle:new(managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2))
	end

	function HUDManager:set_enemy_health(data)
		if self.enemyhealth and data and data.current and data.total then
			self.enemyhealth:set_health(data.current, data.total)
		end
	end

	function HUDManager:set_enemy_health_visible(visible)
		if self.enemyhealth then
			self.enemyhealth:set_visible(visible and not E.ENABLED_ALT)
		end
	end

	function HUDManager:change_enemyhealthbar_setting(setting, value)
		if self.enemyhealth then
			self.enemyhealth:update_setting(setting, value)
		end
	end

	local function label(panel, name, text, alpha, font_size, halign, visible)
		local t = panel:text({ name = name, text = text, blend_mode = "normal", alpha = alpha, halign = halign, font = tweak_data.hud.medium_font, font_size = font_size, color = Color.white, align = "center", layer = 1, visible = visible })
		local _, _, w, h = t:text_rect()
		t:set_size(w, h)
		return t
	end

	Hooks:PostHook(HUDManager, "_player_hud_layout", "WolfHUDPostHUDManagerPlayerInfoHUDLayout", function(self)
		self._shield = false
		local main = managers.hud:script(PlayerBase.PLAYER_INFO_HUD_PD2).panel:panel({ name = "unit_health_main", halign = "grow", valign = "grow" })
		local panel = main:panel({ name = "unit_health_panel", visible = false })
		self._unit_health_panel = panel
		self._unit_bar = panel:bitmap({ name = "unit_health", texture = "guis/textures/pd2/healthshield", texture_rect = HEALTH_RECT, blend_mode = "normal" })
		self._unit_bar_bg = panel:bitmap({ name = "unit_shield", texture = "guis/textures/pd2/healthshield", texture_rect = { 1, 1, 234, 13 }, blend_mode = "normal" })
		self._unit_health_text = label(panel, "unit_health_text", "250000/250000", 1, 20, "right")
		self._unit_health_enemy_text = label(panel, "unit_health_enemy_text", "SWAT VAN TURRET", 1, 22, "left")
		self._unit_health_enemy_location = label(panel, "unit_health_enemy_location", "^", 0.75, 20, "center", E.SHOW_POINTER)
		self._unit_bar:set_w(self._unit_bar:w() - 2)
		local cx, cy = panel:center_x(), panel:center_y() - 190
		self._unit_bar:set_center(cx, cy)
		self._unit_bar_bg:set_center(cx, cy)
		self:_place_unit_health_texts()
		self._unit_health_enemy_location:set_center_x(self._unit_bar_bg:center_x())
		self._unit_health_enemy_location:set_top(self._unit_bar_bg:bottom())
	end)

	function HUDManager:_place_unit_health_texts()
		local bg = self._unit_bar_bg
		self._unit_health_text:set_right(bg:right())
		self._unit_health_text:set_bottom(bg:top())
		self._unit_health_enemy_text:set_left(bg:left())
		self._unit_health_enemy_text:set_bottom(bg:top())
	end

	local function over(duration, fn)
		local t = 0
		while t < duration do
			t = t + coroutine.yield()
			fn(math.min(t / duration, 1))
		end
	end

	local function fade_in(panel)
		panel:set_visible(true)
		local start = panel:alpha()
		over(0.25, function(o)
			panel:set_alpha(math.lerp(start, 1, o))
		end)
	end

	local function fade_out(panel)
		if panel:alpha() >= 0.9 then
			over(0.5, function() end)
		end
		local start = panel:alpha()
		over(1.5, function(o)
			panel:set_alpha(math.lerp(start, 0, o))
		end)
		panel:set_visible(false)
	end

	function HUDManager:set_unit_health_visible(visible, shield)
		if visible then
			self._shield = shield or false
		end
		local panel = self._unit_health_panel
		if visible == true and not self._unit_health_visible and E.ENABLED_ALT then
			self._unit_health_visible = true
			self._unit_health_enemy_location:set_visible(E.SHOW_POINTER)
			panel:stop()
			panel:animate(fade_in)
		elseif visible == false and self._unit_health_visible then
			self._unit_health_visible = nil
			panel:stop()
			panel:animate(fade_out)
		end
		if E.ENABLED_ALT then
			self:set_enemy_health_visible(false)
		end
	end

	local function animate_bar(bar, from, to, ratio, rect)
		if to < from then
			over(0.2, function(o)
				local w = math.lerp(from, to, o)
				bar:set_w(w)
				bar:set_texture_rect(rect[1], rect[2], w, rect[4])
			end)
		end
		bar:set_w(ratio * (rect[3] - 2))
		bar:set_texture_rect(rect[1], rect[2], rect[3] * ratio, rect[4])
	end

	function HUDManager:set_unit_health(current, total, tweak_table)
		if not current or not total then
			return
		end
		total = math.min(total, 999999999)
		current = math.clamp(current, 0, total)
		if current == self._unit_current and total == self._unit_total and tweak_table == self._unit_tweak and self._shield == self._unit_shield then
			return
		end
		self._unit_current, self._unit_total, self._unit_tweak, self._unit_shield = current, total, tweak_table, self._shield
		local ratio = total > 0 and current / total or 0
		local money = managers.money
		local text = money:add_decimal_marks_to_string(tostring(current))
		if total > 0 then
			text = text .. "/" .. money:add_decimal_marks_to_string(tostring(total))
		end
		self._unit_health_enemy_text:set_text(VHUDPlus:getCharacterName(tweak_table, true))
		self._unit_health_text:set_text(text)
		for _, t in ipairs({ self._unit_health_text, self._unit_health_enemy_text }) do
			local _, _, w, h = t:text_rect()
			t:set_size(w, h)
		end
		self:_place_unit_health_texts()
		self._unit_health_text:set_color(ratio <= 0.1 and Color.red or ratio <= 0.25 and Color.yellow or Color.white)
		local bar = self._unit_bar
		bar:stop()
		bar:animate(animate_bar, bar:width(), (self._unit_bar_bg:w() - 4) * ratio, ratio, self._shield and SHIELD_RECT or HEALTH_RECT)
	end

	function HUDManager:set_unit_health_rotation(angle)
		if self._unit_rotation ~= angle then
			self._unit_rotation = angle
			self._unit_health_enemy_location:set_rotation(angle)
		end
	end

elseif script == "lib/units/beings/player/states/playerstandard" then
	local mvec_set, mvec_sub, mvec_cross, mvec_norm, mvec_dot = mvector3.set, mvector3.subtract, mvector3.cross, mvector3.normalize, mvector3.dot
	local to_unit = Vector3()
	local right = Vector3()

	function PlayerStandard:getUnitRotation(unit)
		if not alive(unit) then
			return 360
		end
		local fwd = self._ext_camera:forward()
		unit:m_position(to_unit)
		mvec_sub(to_unit, self._ext_camera:position())
		mvec_cross(right, fwd, math.UP)
		mvec_norm(right)
		return math.floor(math.atan2(-mvec_dot(to_unit, right), mvec_dot(to_unit, fwd)))
	end

	local function character_name(unit)
		local name = unit:base() and unit:base()._tweak_table or "ENEMY"
		if name == "robbers_safehouse" and unit:interaction() then
			return CriminalsManager.convert_new_to_old_character_workname(unit:interaction().character or name)
		end
		return name
	end

	local function report(visible, current, total, name, shield, rotation)
		local hud = managers.hud
		if E.ENABLED_ALT then
			hud:set_unit_health_rotation(rotation or 0)
			hud:set_unit_health_visible(visible, shield)
			if current and name then
				hud:set_unit_health(math.floor(current), math.floor(total), name)
			end
		else
			if current and hud.enemyhealth then
				hud.enemyhealth:set_health(current, total)
			end
			hud:set_enemy_health_visible(visible)
		end
	end

	Hooks:PostHook(PlayerStandard, "_update_fwd_ray", "VHUDPlus_EnemyHealth", function(self)
		if not (E.ENABLED or E.ENABLED_ALT) then
			return
		end
		local ray = self._fwd_ray
		local unit = ray and ray.unit
		if not unit or type(unit) ~= "userdata" then
			report(false)
			return
		end
		if unit:in_slot(8) and alive(unit:parent()) then
			unit = unit:parent()
		end
		if E.IGNORE_CIVILIAN_HEALTH and managers.enemy:is_civilian(unit) or E.IGNORE_TEAM_AI_HEALTH and unit:in_slot(16) then
			return
		end
		local damage = alive(unit) and unit:character_damage()
		if damage and unit:in_slot(25) and not damage:dead() then
			self._last_unit = nil
			local name = unit:base():get_name_id() or "TURRET"
			if damage:needs_repair() then
				report(true, (damage._health or 0) * 10, (damage._HEALTH_INIT or 0) * 10, name)
			else
				report(true, (damage._shield_health or 0) * 10, (damage._SHIELD_HEALTH_INIT or 0) * 10, name, true)
			end
			return
		end
		if damage and (unit:in_slot(12) or unit:in_slot(21) or unit:in_slot(22) or unit:in_slot(16)) and not damage:dead() then
			self._last_unit = unit
			report(true, (damage._health or 0) * 10, (damage._HEALTH_INIT or 0) * 10, character_name(unit))
			return
		end
		if damage and E.SHOW_VEHICLE and unit:in_slot(39) and unit:vehicle_driving() and not self._seat then
			self._last_unit = nil
			report(true, damage._health or 0, damage._current_max_health or damage._HEALTH_INIT or 0, string.upper(unit:vehicle_driving()._tweak_data.name or "VEHICLE"))
			return
		end
		local last = self._last_unit
		local last_damage = alive(last) and last:character_damage()
		if not last_damage then
			report(false)
			return
		end
		local angle = (self:getUnitRotation(last) + 360) % 360
		local visible = not last_damage:dead() and (angle >= 350 or angle <= 10)
		if not visible then
			self._last_unit = nil
		end
		report(visible, (last_damage._health or 0) * 10, (last_damage._HEALTH_INIT or 0) * 10, character_name(last), nil, 360 - angle)
	end)

elseif script == "lib/states/ingamearrested" then
	Hooks:PostHook(IngameArrestedState, "at_enter", "WolfHUDPostIngameArrestedAtEnter", function()
		if managers.hud then
			managers.hud:set_unit_health_visible(false, false)
			managers.hud:set_enemy_health_visible(false)
		end
	end)

elseif script == "lib/managers/statisticsmanager" then
	local in_custody = StatisticsManager.in_custody
	function StatisticsManager:in_custody(...)
		managers.hud:set_unit_health_visible(false)
		managers.hud:set_enemy_health_visible(false)
		return in_custody(self, ...)
	end
end
