local C = VHUDPlus.settings.CustomHUD
if _G.IS_VR or C.HUDTYPE ~= 2 then
	return
end

local P, T = C.PLAYER, C.TEAMMATE
local script = RequiredScript

local OUTLINE_OFFSETS = { -1, -1, 1, -1, -1, 1, 1, 1 }
local OUTLINE_COLOR = Color.black:with_alpha(0.5)

local function outline_text(panel, params, text)
	params.name = nil
	params.color = OUTLINE_COLOR
	params.layer = 3
	local shadows = {}
	for i = 1, 4 do
		local shadow = panel:text(params)
		shadow:set_position(text:x() + OUTLINE_OFFSETS[i * 2 - 1], text:y() + OUTLINE_OFFSETS[i * 2])
		shadows[i] = shadow
	end
	return shadows
end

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

if script == "lib/managers/hudmanagerpd2" then
	local function player_panel(self)
		return self._teammate_panels[self.PLAYER_PANEL]
	end

	local set_stamina_value = HUDManager.set_stamina_value
	function HUDManager:set_stamina_value(value, ...)
		local panel = player_panel(self)
		if panel.set_current_stamina then
			panel:set_current_stamina(value)
		end
		return set_stamina_value(self, value, ...)
	end

	local set_max_stamina = HUDManager.set_max_stamina
	function HUDManager:set_max_stamina(value, ...)
		local panel = player_panel(self)
		if panel.set_max_stamina then
			panel:set_max_stamina(value)
		end
		return set_max_stamina(self, value, ...)
	end

	local teammate_progress = HUDManager.teammate_progress
	function HUDManager:teammate_progress(peer_id, type_index, enabled, tweak_data_id, timer, success, ...)
		teammate_progress(self, peer_id, type_index, enabled, tweak_data_id, timer, success, ...)
		local character = managers.criminals:character_data_by_peer_id(peer_id)
		if character then
			local panel = self._teammate_panels[character.panel_id]
			local label = self:_name_label_by_peer_id(peer_id)
			if label then
				panel:set_interact_text(label.panel:child("action"):text())
			end
			local interaction = T.INTERACTION
			panel:set_interact_visibility(enabled and timer and interaction.MIN_DURATION <= timer and not interaction.HIDE and interaction.TEXT)
		end
	end

	function HUDManager:update_armor_timer(t)
		player_panel(self):update_armor_timer(t)
	end

	function HUDManager:update_inspire_timer(t)
		player_panel(self):update_inspire_timer(t)
	end

	function HUDManager:show_underdog()
		if P.UNDERDOG then
			player_panel(self):show_underdog()
		else
			player_panel(self):hide_underdog()
		end
	end

	function HUDManager:hide_underdog()
		player_panel(self):hide_underdog()
	end

	function HUDManager:change_health(change)
		player_panel(self):change_health(change)
	end

	local feed_heist_time = HUDManager.feed_heist_time
	function HUDManager:feed_heist_time(t, ...)
		feed_heist_time(self, t, ...)
		player_panel(self):change_health(0)
	end

	function HUDManager:_mugshot_id_to_panel_id(id)
		for _, character in pairs(managers.criminals:characters()) do
			if character.data.mugshot_id == id then
				return character.data.panel_id
			end
		end
	end

	for method, in_custody in pairs({ set_mugshot_custody = true, set_mugshot_normal = false }) do
		local original = HUDManager[method]
		HUDManager[method] = function(self, id)
			local panel_id = self:_mugshot_id_to_panel_id(id)
			if panel_id then
				self._teammate_panels[panel_id]:set_player_in_custody(in_custody)
			end
			return original(self, id)
		end
	end

	local set_player_condition = HUDManager.set_player_condition
	function HUDManager:set_player_condition(icon_data, text)
		set_player_condition(self, icon_data, text)
		if icon_data == "mugshot_in_custody" or icon_data == "mugshot_normal" then
			player_panel(self):set_player_in_custody(icon_data == "mugshot_in_custody")
		end
	end

	function HUDManager:set_mugshot_voice(id, active)
		local panel_id = self:_mugshot_id_to_panel_id(id)
		if panel_id and panel_id ~= self.PLAYER_PANEL then
			self._teammate_panels[panel_id]:set_voice_com(active)
		end
	end

	function HUDManager:set_bulletstorm(state)
		player_panel(self):_set_bulletstorm(state)
	end

	local update = HUDManager.update
	function HUDManager:update(t, dt, ...)
		local panels = self._teammate_panels
		for i = 1, #panels do
			panels[i]:update(t, dt)
		end
		return update(self, t, dt, ...)
	end

	local function outnumbered()
		local count = 0
		for _ in pairs(managers.enemy:all_enemies()) do
			count = count + 1
			if count > 3 then
				return true
			end
		end
		return false
	end

	function HUDManager:_update_temporary_upgrades()
		local active = managers.player:has_activate_temporary_upgrade("temporary", "dmg_dampener_outnumbered")
		if active and outnumbered() then
			self:show_underdog()
		else
			self:hide_underdog()
		end
		if not active then
			self:remove_updator("_update_temporary_upgrades")
			self._temp_upgrades_updator_active = false
		end
	end

	function HUDManager:activate_temp_upgrades_updator()
		if not self._temp_upgrades_updator_active then
			self._temp_upgrades_updator_active = true
			self:add_updator("_update_temporary_upgrades", callback(self, self, "_update_temporary_upgrades"))
		end
	end

elseif script == "lib/managers/hud/hudteammate" then
	local HIDE_TIME_STATES = { bleed_out = true, fatal = true, incapacitated = true }
	local GREEN = Color("00FF00")
	local PING_GOOD, PING_OK, PING_BAD = Color("C2FC97"), Color("CEA168"), Color("E24E4E")
	local TAB_BG = Color.white / 3
	local GLOW_BLUE = Color("00AAFF")
	local VOICE_ON = { "guis/textures/pd2/jukebox_playing", 0, 0, 16, 16 }
	local VOICE_OFF = { "guis/textures/pd2/hud_tabs", 84, 34, 19, 19 }
	local ping_texts = {}

	local function radial_panel(self)
		return self._panel:child("player"):child("radial_health_panel")
	end

	local function ammo_clip(self, slot)
		return self._player_panel:child("weapons_panel"):child(slot .. "_weapon_panel"):child("ammo_clip")
	end

	local function set_infinite_clip(clip)
		clip:set_color(Color.white)
		clip:set_text("8")
		clip:set_rotation(90)
	end

	local function tab_text(panel, name, align, x, y)
		local text = panel:text({
			name = name,
			text = "|",
			layer = 4,
			color = Color.white,
			x = x,
			y = 1,
			visible = false,
			align = align,
			vertical = "top",
			font = tweak_data.hud_players.name_font,
			font_size = tweak_data.hud_players.name_size,
		})
		local _, _, w, h = text:text_rect()
		local bg = panel:bitmap({
			name = name .. "_bg",
			texture = "guis/textures/pd2/hud_tabs",
			texture_rect = { 84, 0, 44, 32 },
			layer = 2,
			color = TAB_BG,
			align = "left",
			vertical = "bottom",
			w = w + 8,
			h = h + y,
		})
		return text, bg
	end

	local function timer_text(self, name, align)
		local params = {
			name = name,
			text = "",
			color = Color.white,
			visible = false,
			align = align,
			vertical = "bottom",
			font = tweak_data.hud_players.name_font,
			font_size = 20,
			layer = 4,
		}
		local text = self._player_panel:text(params)
		if align == "right" then
			text:set_right(self._player_panel:child("radial_health_panel"):right() + 5)
		end
		return text, outline_text(self._player_panel, params, text)
	end

	local function set_timer(text, shadows, t, show)
		if t and t > 0 then
			local label = seconds_text(t)
			if text:text() ~= label then
				text:set_text(label)
				for i = 1, 4 do
					shadows[i]:set_text(label)
				end
			end
			return show
		end
		return false
	end

	local function set_visible_all(text, shadows, visible)
		if text:visible() ~= visible then
			text:set_visible(visible)
			for i = 1, 4 do
				shadows[i]:set_visible(visible)
			end
		end
	end

	local init = HUDTeammate.init
	function HUDTeammate:init(...)
		init(self, ...)
		self._setting_prefix = self._main_player and "PLAYER" or "TEAMMATE"
		self._max_name_panel_width = self._panel:w()
		self._next_latency_update_t = 0
		self._condition_icon = self._panel:child("condition_icon")
		self._condition_icon:set_color(VHUDPlus:getColor(C[self._setting_prefix].CONDITION_ICON_COLOR))
		if self._main_player then
			self:_create_stamina_circle()
			self._armor_timer, self._armor_timer_bg = timer_text(self, "armor_regen", "left")
			self._inspire_timer, self._inspire_timer_bg = timer_text(self, "inspire_timer", "right")
			self:_init_hps_meter()
			self:inject_health_glow()
			self:inject_ammo_glow()
		else
			self:_init_interact_info()
			self:_create_ping_info()
		end
	end

	local set_name = HUDTeammate.set_name
	function HUDTeammate:set_name(name, ...)
		local settings = C[self._setting_prefix]
		if not self._ai then
			if settings.TRUNCATE_TAGS then
				name = VHUDPlus:truncateNameTag(name)
			end
			if settings.RANK then
				local peer = self:peer_id() and managers.network:session():peer(self:peer_id())
				local infamy = peer and peer:rank() or managers.experience:current_rank()
				local level = peer and peer:level() or managers.experience:current_level()
				local prefix = ((infamy or 0) > 0 and (managers.experience:rank_string(infamy) .. "-") or "") .. tostring(level) .. " "
				name = prefix .. name
				self._color_pos = prefix:len()
			end
		end
		set_name(self, name, ...)
		self:_truncate_name()
	end

	function HUDTeammate:_truncate_name()
		local name_panel = self._panel:child("name")
		local name = name_panel:text()
		name_panel:set_vertical("center")
		name_panel:set_font_size(tweak_data.hud_players.name_size)
		if not C[self._setting_prefix].KILLCOUNTER.HIDE or not self._ai then
			name_panel:set_w(self._panel:w() - name_panel:x())
		end
		local _, _, w = name_panel:text_rect()
		while name_panel:x() + w > self._max_name_panel_width do
			if name_panel:font_size() > 15.1 then
				name_panel:set_font_size(name_panel:font_size() - 0.1)
			else
				name = name:sub(1, -2)
				name_panel:set_text(name)
			end
			_, _, w = name_panel:text_rect()
		end
		if self._ai then
			name_panel:set_color(T.AI_COLOR.USE and VHUDPlus:getColor(T.AI_COLOR.COLOR) or tweak_data.chat_colors[5])
		else
			name_panel:set_range_color((self._color_pos or 0) + 1, name:len() + 1, self._panel:child("callsign"):color():with_alpha(1))
		end
		self._panel:child("name_bg"):set_w(w + 4)
	end

	function HUDTeammate:_create_stamina_circle()
		local radial = radial_panel(self)
		local center_x, center_y = radial:child("radial_health"):center()
		self._stamina_bar = radial:bitmap({
			name = "radial_stamina",
			texture = "guis/textures/pd2/hud_radial_rim",
			render_template = "VertexColorTexturedRadial",
			blend_mode = "add",
			color = Color(1, 1, 0, 0),
			w = radial:w() * 0.37,
			h = radial:h() * 0.37,
			layer = 2,
			visible = P.STAMINA,
		})
		self._stamina_bar:set_center(center_x, center_y)
		self._stamina_line = radial:rect({
			color = Color.red:with_alpha(0.4),
			w = radial:w() * 0.05,
			h = 2,
			layer = 10,
			visible = P.STAMINA,
		})
		self._stamina_line:set_center(center_x, center_y)
	end

	function HUDTeammate:set_max_stamina(value)
		if self._max_stamina ~= value then
			self._max_stamina = value
			local w = self._stamina_bar:w()
			local angle = 360 * (tweak_data.player.movement_state.stamina.MIN_STAMINA_THRESHOLD / value) - 90
			self._stamina_line:set_position(0.48 * w * math.cos(angle) + w * 0.5 + self._stamina_bar:x(), 0.48 * w * math.sin(angle) + w * 0.5 + self._stamina_bar:y())
			self._stamina_line:set_rotation(angle)
		end
	end

	function HUDTeammate:set_current_stamina(value)
		local ratio = value / self._max_stamina
		if ratio ~= self._stamina_ratio then
			self._stamina_ratio = ratio
			self._stamina_bar:set_color(Color(1, ratio, 0, 0))
		end
		self:set_stamina_meter_visibility(P.STAMINA and not self._condition_icon:visible())
	end

	function HUDTeammate:set_stamina_meter_visibility(value)
		if self._stamina_bar and self._stamina_bar:visible() ~= value then
			self._stamina_bar:set_visible(value)
			self._stamina_line:set_visible(value)
		end
	end

	function HUDTeammate:_init_interact_info()
		self._interact_info_panel = self._panel:panel({ name = "interact_info_panel", visible = false })
		self._interact_info, self._interact_info_bg = tab_text(self._interact_info_panel, "interact_info", "right", 0, 0)
		self._interact_info:set_visible(true)
		self._interact_info:set_layer(3)
		self._interact_info:set_right(self._interact_info_panel:w() - 4)
		self._interact_info_bg:set_w(self._interact_info_bg:w() - 4)
	end

	function HUDTeammate:set_interact_text(text)
		if alive(self._interact_info) then
			self._interact_info:set_text(text)
			local _, _, w = self._interact_info:text_rect()
			self._interact_info_bg:set_w(w + 8)
			self._interact_info_bg:set_right(self._interact_info:right() + 4)
		end
	end

	function HUDTeammate:set_interact_visibility(visible)
		if self._interact_info_panel then
			self._interact_info_panel:set_visible(visible)
		end
	end

	local teammate_progress = HUDTeammate.teammate_progress
	function HUDTeammate:teammate_progress(enabled, tweak_data_id, timer, success, ...)
		local interaction = T.INTERACTION
		local show = timer and interaction.MIN_DURATION <= timer and not interaction.HIDE
		teammate_progress(self, enabled and show, tweak_data_id, timer, success and show, ...)
		if enabled and show and interaction.NUMBER then
			local condition_timer = self._panel:child("condition_timer")
			condition_timer:stop()
			condition_timer:animate(callback(self, self, "_animate_interact_timer"), timer)
		else
			self:_stop_interact_timer()
		end
	end

	function HUDTeammate:_animate_interact_timer(condition_timer, total_time)
		condition_timer:set_font_size(tweak_data.hud_players.timer_size)
		condition_timer:set_color(Color.white)
		condition_timer:set_visible(true)
		local t = total_time
		local shown
		while t >= 0 do
			t = t - coroutine.yield()
			local label = seconds_text(math.max(t, 0))
			if label ~= shown then
				shown = label
				condition_timer:set_text(label)
				condition_timer:set_color(math.lerp(GREEN, Color.white, t / total_time))
			end
		end
		condition_timer:set_text(seconds_text(0))
		condition_timer:set_color(GREEN)
	end

	function HUDTeammate:_stop_interact_timer()
		if alive(self._panel) then
			local condition_timer = self._panel:child("condition_timer")
			condition_timer:stop()
			condition_timer:set_visible(false)
		end
	end

	local set_condition = HUDTeammate.set_condition
	function HUDTeammate:set_condition(icon_data, ...)
		local settings = C[self._setting_prefix]
		local visible = icon_data ~= "mugshot_normal"
		self:set_stamina_meter_visibility(not visible and P.STAMINA)
		self:set_armor_timer_visibility(not visible and P.ARMOR)
		self:set_inspire_timer_visibility(not visible and P.INSPIRE)
		if HUDManager.DOWNS_COUNTER_PLUGIN and self._downs_counter then
			local hidden = visible or not settings.DOWNCOUNTER or self._ai
			self._downs_counter:set_visible(not hidden and not managers.groupai:state():whisper_mode())
		end
		if HUDManager.DETECT_COUNTER_PLUGIN and self._detection_counter then
			local hidden = visible or not settings.DETECTIONCOUNTER or self._ai
			self._detection_counter:set_visible(not hidden and not self._downs_counter:visible())
		end
		set_condition(self, icon_data, ...)
	end

	function HUDTeammate:set_player_in_custody(in_custody)
		self._is_in_custody = in_custody
		if in_custody then
			self:set_underdog_glow_visibility(false)
		end
	end

	function HUDTeammate:update_armor_timer(t)
		if not self._armor_timer then
			return
		end
		local player = managers.player:player_unit()
		local hidden = HIDE_TIME_STATES[managers.player:current_state()] or not player or player:character_damage().swansong
		set_visible_all(self._armor_timer, self._armor_timer_bg, not hidden and set_timer(self._armor_timer, self._armor_timer_bg, t, P.ARMOR) or false)
	end

	function HUDTeammate:set_armor_timer_visibility(visible)
		if self._armor_timer then
			set_visible_all(self._armor_timer, self._armor_timer_bg, visible and true or false)
		end
	end

	function HUDTeammate:update_inspire_timer(t)
		if self._inspire_timer then
			set_visible_all(self._inspire_timer, self._inspire_timer_bg, set_timer(self._inspire_timer, self._inspire_timer_bg, t, P.INSPIRE) and true or false)
		end
	end

	function HUDTeammate:set_inspire_timer_visibility(visible)
		if self._inspire_timer then
			set_visible_all(self._inspire_timer, self._inspire_timer_bg, visible and true or false)
		end
	end

	function HUDTeammate:set_inf_ammo_visibility(visible)
		if self._primary_ammo then
			self._primary_ammo:set_visible(visible)
		end
		if self._secondary_ammo then
			self._secondary_ammo:set_visible(visible)
		end
	end

	function HUDTeammate:inject_health_glow()
		local radial = self._player_panel:child("radial_health_panel")
		local glow = radial:bitmap({
			valign = "center",
			halign = "center",
			w = 70,
			h = 70,
			name = "underdog_glow",
			visible = false,
			texture = "guis/textures/pd2/hot_cold_glow",
			color = Color.yellow,
			layer = 2,
			blend_mode = "add",
		})
		glow:set_center(radial:w() / 2, radial:h() / 2)
	end

	function HUDTeammate:show_underdog()
		if not self._underdog_animation then
			local glow = radial_panel(self):child("underdog_glow")
			glow:set_visible(true)
			glow:animate(callback(self, self, "_animate_glow"))
			self._underdog_animation = true
		end
	end

	function HUDTeammate:hide_underdog()
		if self._underdog_animation then
			local glow = radial_panel(self):child("underdog_glow")
			glow:set_alpha(0)
			glow:set_visible(false)
			glow:stop()
			self._underdog_animation = nil
		end
	end

	function HUDTeammate:_animate_glow(glow)
		local t = 0
		while true do
			t = t + coroutine.yield()
			glow:set_alpha(math.abs(math.sin((4 + t) * 360)))
		end
	end

	function HUDTeammate:set_underdog_glow_visibility(visible)
		local glow = radial_panel(self):child("underdog_glow")
		if glow then
			glow:set_visible(visible and not self._is_in_custody)
		end
	end

	function HUDTeammate:_init_hps_meter()
		self._hps_meter_panel = self._panel:panel({ name = "hps_meter_panel" })
		self._hps_meter, self._hps_meter_bg = tab_text(self._hps_meter_panel, "hps_meter", "left", 4, 2)
	end

	local function hps_text(value)
		return value and value > 0 and string.format("%.2f", value) or "-"
	end

	function HUDTeammate:update_hps_meter(current_hps, total_hps)
		if not self._hps_meter then
			return
		end
		local show_current = P.SHOW_HPS_CURRENT and current_hps and current_hps > 0
		local show_total = P.SHOW_HPS_TOTAL and total_hps and total_hps > 0
		local visible = P.HPS_METER and (show_current or show_total) and true or false
		if visible then
			local text = "hps: "
			if P.SHOW_HPS_CURRENT then
				text = text .. hps_text(current_hps)
				if P.SHOW_HPS_TOTAL then
					text = text .. " / "
				end
			end
			if P.SHOW_HPS_TOTAL then
				text = text .. string.format("%.2f", total_hps or 0)
			end
			self._hps_meter:set_text(text)
			local _, _, w = self._hps_meter:text_rect()
			self._hps_meter_bg:set_w(w + 8)
		end
		self._hps_meter:set_visible(visible)
		self._hps_meter_bg:set_visible(visible)
	end

	function HUDTeammate:change_health(change)
		if not managers.player then
			return
		end
		change = change or 0
		local now = managers.player:player_timer():time()
		local passed = now - (self._last_time or now)
		self._last_time = now
		self._total_hps_time = (self._total_hps_time or 0) + passed
		self._total_hps_heal = (self._total_hps_heal or 0) + change
		self._total_hps = self._total_hps_heal / self._total_hps_time
		if now > (self._last_heal_happened or 0) + P.CURRENT_HPS_TIMEOUT then
			self._current_hps_heal, self._current_hps_time = nil, nil
		end
		self._current_hps_time = (self._current_hps_time or 0) + passed
		self._current_hps_heal = (self._current_hps_heal or 0) + change
		self._current_hps = self._current_hps_heal / self._current_hps_time
		if change > 0 then
			self._last_heal_happened = now
		end
		if now > (self._last_hps_shown or 0) + P.HPS_REFRESH_RATE then
			self._last_hps_shown = now
			self:update_hps_meter(self._current_hps, self._total_hps)
		end
	end

	function HUDTeammate:set_voice_com(status)
		local icon = status and VOICE_ON or VOICE_OFF
		self._panel:child("callsign"):set_image(icon[1], icon[2], icon[3], icon[4], icon[5])
	end

	function HUDTeammate:inject_ammo_glow()
		local weapons = self._player_panel:child("weapons_panel")
		for _, slot in ipairs({ "primary", "secondary" }) do
			local clip = ammo_clip(self, slot)
			local glow = weapons:child(slot .. "_weapon_panel"):bitmap({
				align = "center",
				w = 50,
				h = 45,
				name = slot .. "_ammo",
				visible = false,
				texture = "guis/textures/pd2/crimenet_marker_glow",
				color = GLOW_BLUE,
				layer = 2,
				blend_mode = "add",
			})
			glow:set_center(clip:x() + clip:w() / 2, clip:y() + clip:h() / 2 - 2)
			self["_" .. slot .. "_ammo"] = glow
		end
	end

	Hooks:PostHook(HUDTeammate, "set_ammo_amount_by_type", "infinite_ammo", function(self, type)
		local clip = ammo_clip(self, type)
		if self._main_player and self._bullet_storm then
			set_infinite_clip(clip)
		else
			clip:set_rotation(0)
		end
	end)

	function HUDTeammate:_set_bulletstorm(state)
		if not P.BULLETSTORM then
			return
		end
		self._bullet_storm = state
		self._primary_ammo:set_visible(state)
		self._secondary_ammo:set_visible(state)
		if state then
			self._secondary_ammo:animate(callback(self, self, "_animate_glow"))
			self._primary_ammo:animate(callback(self, self, "_animate_glow"))
			set_infinite_clip(ammo_clip(self, "primary"))
			set_infinite_clip(ammo_clip(self, "secondary"))
		end
	end

	function HUDTeammate:update(t, dt)
		self:update_latency(t, dt)
	end

	function HUDTeammate:update_latency(t)
		local ping = self._panel:child("latency")
		if not ping then
			return
		end
		local peer_id = self:peer_id()
		if not peer_id then
			if ping:text() ~= "" then
				ping:set_text("")
			end
			return
		end
		if t <= self._next_latency_update_t then
			return
		end
		self._next_latency_update_t = t + 1
		local session = managers.network:session()
		local peer = session and session:peer(peer_id)
		local latency = peer and Network:qos(peer:rpc()).ping
		if type(latency) == "number" then
			local ms = math.floor(latency + 0.5)
			local text = ping_texts[ms]
			if not text then
				text = ms .. "ms"
				ping_texts[ms] = text
			end
			ping:set_text(text)
			ping:set_color(latency < 75 and PING_GOOD or latency < 150 and PING_OK or PING_BAD)
		else
			ping:set_text(latency or "n/a")
			ping:set_color(PING_BAD)
		end
	end

	function HUDTeammate:_create_ping_info()
		self._panel:text({
			name = "latency",
			visible = T.LATENCY,
			vertical = "right",
			font_size = tweak_data.hud.small_font_size,
			align = "right",
			halign = "right",
			text = "",
			font = "fonts/font_small_mf",
			layer = 1,
			color = Color.white,
			x = -12,
			y = self._panel:child("name"):y() - tweak_data.hud.small_font_size,
			h = 50,
		})
	end

elseif script == "lib/units/beings/player/playerdamage" then
	local update = PlayerDamage.update
	function PlayerDamage:update(...)
		update(self, ...)
		managers.hud:update_armor_timer(self._regenerate_timer or 0)
	end

	local change_health = PlayerDamage.change_health
	function PlayerDamage:change_health(change)
		managers.hud:change_health(math.max(0, change or 0))
		return change_health(self, change)
	end

elseif script == "lib/units/beings/player/states/playerstandard" then
	local update = PlayerStandard.update
	function PlayerStandard:update(t, ...)
		local boost = self._ext_movement:morale_boost()
		local expire = boost and managers.enemy:get_delayed_clbk_expire_t(boost.expire_clbk_id)
		managers.hud:update_inspire_timer(expire and expire - t or -1)
		update(self, t, ...)
	end

elseif script == "lib/managers/enemymanager" then
	function EnemyManager:get_delayed_clbk_expire_t(clbk_id)
		local clbks = self._delayed_clbks
		for i = 1, #clbks do
			if clbks[i][1] == clbk_id then
				return clbks[i][2]
			end
		end
	end

elseif script == "lib/managers/playermanager" then
	local activate_temporary_upgrade = PlayerManager.activate_temporary_upgrade
	function PlayerManager:activate_temporary_upgrade(...)
		activate_temporary_upgrade(self, ...)
		managers.hud:activate_temp_upgrades_updator()
	end

	function PlayerManager:_clbk_bulletstorm_expire()
		self._bullet_storm_clbk = nil
		managers.hud:set_bulletstorm(false)
		local player = managers.player:player_unit()
		local inventory = player and player:inventory()
		if inventory then
			for id, weapon in pairs(inventory:available_selections()) do
				managers.hud:set_ammo_amount(id, weapon.unit:base():ammo_info())
			end
		end
	end

	Hooks:PostHook(PlayerManager, "add_to_temporary_property", "infinite_ammo", function(self, name, time)
		if name == "bullet_storm" and time and not self._bullet_storm_clbk then
			self._bullet_storm_clbk = "Infinite"
			managers.hud:set_bulletstorm(true)
			managers.enemy:add_delayed_clbk(self._bullet_storm_clbk, callback(self, self, "_clbk_bulletstorm_expire"), TimerManager:game():time() + time)
		end
	end)

elseif script == "lib/managers/hud/hudplayercustody" then
	local STEPS = { { 0.55, 720 }, { 0.6, 660 }, { 0.65, 595 }, { 0.7, 530 }, { 0.75, 465 }, { 0.8, 400 }, { 0.85, 335 }, { 0.9, 275 }, { 0.95, 210 }, { 1, 145 } }

	local function trade_offset()
		local scale = C.HUD_SCALE
		for i = 1, #STEPS do
			if scale < STEPS[i][1] then
				return STEPS[i][2]
			end
		end
		return 80
	end

	for method, text in pairs({ set_negotiating_visible = "trade_text2", set_can_be_trade_visible = "trade_text1" }) do
		local original = HUDPlayerCustody[method]
		HUDPlayerCustody[method] = function(self, ...)
			original(self, ...)
			local trade_text = self._hud[text]
			trade_text:set_right(trade_text:w() + trade_offset())
		end
	end
end
