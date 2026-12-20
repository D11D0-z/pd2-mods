local C = VHUDPlus.settings.CustomHUD
if _G.IS_VR or C.HUDTYPE < 2 or C.HUDTYPE > 4 then
	return
end

local P, T = C.PLAYER, C.TEAMMATE
local script = RequiredScript:lower()

if script == "lib/units/enemies/cop/copdamage" then
	if CopDamage._process_kill then
		return
	end

	local function report_player_weapon_kill(unit, variant)
		local state = managers.player:get_current_state()
		local weapon = state and state._equipped_unit
		local base = alive(weapon) and weapon:base()
		if not base then
			return
		end
		local projectile = "bullet"
		if base._projectile_type_index then
			projectile = tweak_data:get_raw_value("blackmarket", "projectiles", "_projectiles_index", base._projectile_type_index)
		end
		if projectile == (variant or "") then
			local weapon_tweak = base:weapon_tweak_data()
			local slot = weapon_tweak.use_data and weapon_tweak.use_data.selection_index
			managers.hud:increment_teammate_kill_count_detailed(HUDManager.PLAYER_PANEL, unit, base:get_name_id(), weapon_tweak.category, slot)
		end
	end

	function CopDamage:_process_kill(data)
		local attacker = data and alive(data.attacker_unit) and data.attacker_unit
		local killer = attacker and VHUDPlus.damage_source(attacker)
		if not (alive(killer) and alive(self._unit)) then
			return
		end
		local special_ids = managers.statistics and managers.statistics.special_unit_ids or {}
		local is_special = managers.groupai:state():is_enemy_special(self._unit) or table.contains(special_ids, self._unit:base()._tweak_table)
		local body = data.col_ray and data.col_ray.body or self._sync_ibody_killcount and self._unit:body(self._sync_ibody_killcount)
		local headshot = body and self.is_head and self:is_head(body) or false
		if killer:in_slot(2) then
			managers.hud:increment_teammate_kill_count(HUDManager.PLAYER_PANEL, is_special, headshot)
			report_player_weapon_kill(self._unit, data.variant)
		else
			local crim = managers.criminals:character_data_by_unit(killer)
			if crim and crim.panel_id then
				managers.hud:increment_teammate_kill_count(crim.panel_id, is_special, headshot)
			end
		end
	end

	local update_debug_ws = CopDamage._update_debug_ws
	function CopDamage:_update_debug_ws(data, ...)
		update_debug_ws(self, data, ...)
		if self._dead then
			self:_process_kill(data)
		end
		self._sync_ibody_killcount = nil
	end

	for name, body_arg in pairs({ sync_damage_bullet = 3, sync_damage_melee = 4 }) do
		local original = CopDamage[name]
		CopDamage[name] = function(self, ...)
			local i_body = select(body_arg, ...)
			if i_body then
				self._sync_ibody_killcount = i_body
			end
			return original(self, ...)
		end
	end

elseif script == "lib/units/equipment/sentry_gun/sentrygunbase" then
	local sync_setup = SentryGunBase.sync_setup
	function SentryGunBase:sync_setup(upgrade_lvl, peer_id, ...)
		sync_setup(self, upgrade_lvl, peer_id, ...)
		self._owner_id = self._owner_id or peer_id
	end

elseif script == "lib/managers/statisticsmanager" then
	local shot_fired = StatisticsManager.shot_fired
	function StatisticsManager:shot_fired(data, ...)
		shot_fired(self, data, ...)
		local name_id = data.name_id or data.weapon_unit:base():get_name_id()
		local weapon_tweak = tweak_data.weapon[name_id]
		local slot = weapon_tweak and weapon_tweak.use_data and weapon_tweak.use_data.selection_index
		if slot then
			local shots = self._global.session.shots_by_weapon[name_id]
			local accuracy = shots and shots.total > 0 and math.floor(100 * shots.hits / shots.total) or 0
			managers.hud:set_teammate_weapon_accuracy(HUDManager.PLAYER_PANEL, slot, accuracy)
		end
		managers.hud:set_teammate_accuracy(HUDManager.PLAYER_PANEL, self:session_hit_accuracy())
	end

elseif script == "lib/managers/hudmanagerpd2" then
	HUDManager.KILL_COUNTER_PLUGIN = true
	HUDManager.ACCURACY_PLUGIN = true

	local function noop() end

	HUDManager.increment_teammate_kill_count = HUDManager.increment_teammate_kill_count or function(self, i, is_special, headshot)
		self._teammate_panels[i]:increment_kill_count(is_special, headshot)
	end

	HUDManager.reset_teammate_kill_count = HUDManager.reset_teammate_kill_count or function(self, i)
		self._teammate_panels[i]:reset_kill_count()
	end

	HUDManager.set_teammate_accuracy = HUDManager.set_teammate_accuracy or function(self, i, value)
		self._teammate_panels[i]:set_accuracy(value)
	end

	HUDManager.increment_teammate_kill_count_detailed = HUDManager.increment_teammate_kill_count_detailed or noop
	HUDManager.set_teammate_weapon_accuracy = HUDManager.set_teammate_weapon_accuracy or noop

	function HUDManager:teampanels_height()
		return P.SHOW_ACCURACY and not P.KILLCOUNTER.HIDE and 140 or 120
	end

elseif script == "lib/managers/hud/hudteammate" and not HUDManager.CUSTOM_TEAMMATE_PANELS then
	local percent_texts = {}

	local function counter_settings(self)
		return C[self._setting_prefix].KILLCOUNTER
	end

	local function name_anchor(self)
		local name = self._panel:child("name")
		return (self._main_player or T.INTERACTION.TEXT) and name:bottom() or name:top()
	end

	local function icon_and_text(panel, icon_params, text, color, shrink)
		local h = panel:h()
		icon_params.w = h * 0.75
		icon_params.h = h
		icon_params.blend_mode = "normal"
		icon_params.layer = 0
		icon_params.color = color
		local icon = panel:bitmap(icon_params)
		local label = panel:text({
			name = shrink and "kills_text" or "accuracy_text",
			text = text,
			layer = 1,
			color = color,
			w = panel:w() - (shrink and icon:w() or 0),
			h = h,
			vertical = "center",
			align = "right",
			font_size = h,
			font = tweak_data.hud_players.name_font,
		})
		label:set_right(panel:w())
		return icon, label
	end

	local function fit_icon(panel, icon, label)
		local _, _, w = label:text_rect()
		icon:set_right(panel:w() - w - icon:w() * 0.15)
	end

	local init = HUDTeammate.init
	function HUDTeammate:init(...)
		init(self, ...)
		self._setting_prefix = self._main_player and "PLAYER" or "TEAMMATE"
		self:_init_killcount()
		self:init_accuracy()
	end

	function HUDTeammate:_init_killcount()
		local settings = counter_settings(self)
		self._kills_panel = self._panel:panel({ name = "kills_panel", visible = not settings.HIDE, w = 150, h = 20, halign = "right" })
		self._kills_panel:set_rightbottom(self._panel:child("player"):right(), name_anchor(self))
		self._kill_icon, self._kills_text = icon_and_text(self._kills_panel, { texture = "guis/textures/pd2/cn_miniskull", texture_rect = { 0, 0, 12, 16 } }, "-", VHUDPlus:getColor(settings.COLOR), true)
		self:reset_kill_count()
	end

	function HUDTeammate:init_accuracy()
		if not self._main_player then
			return
		end
		self._accuracy_panel = self._panel:panel({ name = "accuracy_panel", visible = P.SHOW_ACCURACY, w = 100, h = 20, halign = "right" })
		local kills = self._kills_panel
		self._accuracy_panel:set_rightbottom(self._panel:child("player"):right(), kills and kills:visible() and kills:top() or self._panel:child("name"):bottom())
		self._accuracy_icon, self._accuracy_text = icon_and_text(self._accuracy_panel, { texture = "guis/textures/pd2/pd2_waypoints", texture_rect = { 96, 0, 32, 32 } }, "0%", Color.white)
		self:set_accuracy(0)
	end

	function HUDTeammate:increment_kill_count(is_special, headshot)
		self._kill_count = self._kill_count + 1
		if is_special then
			self._kill_count_special = self._kill_count_special + 1
		end
		if headshot then
			self._headshot_kills = self._headshot_kills + 1
		end
		self:_update_kill_count_text()
	end

	function HUDTeammate:_update_kill_count_text()
		local settings = counter_settings(self)
		local text = tostring(self._kill_count)
		if settings.SHOW_SPECIAL_KILLS then
			text = text .. "/" .. self._kill_count_special
		end
		if settings.SHOW_HEADSHOT_KILLS then
			text = text .. " (" .. self._headshot_kills .. ")"
		end
		self._kills_text:set_text(text)
		fit_icon(self._kills_panel, self._kill_icon, self._kills_text)
		if (self._main_player or T.INTERACTION.TEXT) and not settings.HIDE then
			self._max_name_panel_width = self._kills_panel:x() + self._kill_icon:x() - 4
			self:_truncate_name()
		end
		local color = VHUDPlus:getColor(settings.COLOR)
		self._kill_icon:set_color(color)
		self._kills_text:set_color(color)
	end

	function HUDTeammate:reset_kill_count()
		self._kill_count, self._kill_count_special, self._headshot_kills = 0, 0, 0
		self:_update_kill_count_text()
	end

	local set_name = HUDTeammate.set_name
	function HUDTeammate:set_name(name, ...)
		if name ~= self._name then
			self._name = name
			self:reset_kill_count()
		end
		return set_name(self, name, ...)
	end

	local set_state = HUDTeammate.set_state
	function HUDTeammate:set_state(...)
		set_state(self, ...)
		self._kills_panel:set_visible(not counter_settings(self).HIDE and (not self._ai or T.KILLCOUNTER.SHOW_BOT_KILLS))
		self._kills_panel:set_bottom(self._ai and self._panel:child("player"):bottom() or name_anchor(self))
	end

	function HUDTeammate:set_accuracy(value)
		if not self._accuracy_text or self._accuracy_value == value then
			return
		end
		self._accuracy_value = value
		local text = percent_texts[value]
		if not text then
			text = value .. "%"
			percent_texts[value] = text
		end
		self._accuracy_text:set_text(text)
		fit_icon(self._accuracy_panel, self._accuracy_icon, self._accuracy_text)
		if P.KILLCOUNTER.HIDE and P.SHOW_ACCURACY then
			self._max_name_panel_width = self._accuracy_panel:x() + self._accuracy_icon:x() - 4
			self:_truncate_name()
		end
	end

	HUDTeammate._truncate_name = HUDTeammate._truncate_name or function() end
end
