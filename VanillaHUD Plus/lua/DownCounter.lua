local C = VHUDPlus.settings.CustomHUD
if _G.IS_VR or C.HUDTYPE ~= 2 and C.HUDTYPE ~= 3 then
	return
end

local script = RequiredScript:lower()

if script == "lib/managers/hudmanagerpd2" then
	HUDManager.DOWNS_COUNTER_PLUGIN = true
	HUDManager.DETECT_COUNTER_PLUGIN = true

	function HUDManager:set_hud_mode(mode)
		for _, panel in pairs(self._teammate_panels or {}) do
			panel:set_hud_mode(mode)
		end
	end

	HUDManager.set_player_revives = HUDManager.set_player_revives or function(self, i, revive_amount)
		self._teammate_panels[i]:set_revives_amount(revive_amount)
	end

elseif script == "lib/managers/hud/hudteammate" and not HUDManager.CUSTOM_TEAMMATE_PANELS then
	local LOW_RISK, HIGH_RISK = Color(1, 0, 0.8, 1), Color(1, 1, 0.2, 0)

	local function listener_id(self)
		return "HealthRadial_whisper_mode_listener" .. tostring(self._id)
	end

	local function stealth()
		return managers.groupai:state():whisper_mode()
	end

	local function counter(self, name, color, visible)
		return self._health_panel:text({
			name = name,
			color = color,
			align = "center",
			vertical = "center",
			w = self._health_panel:w(),
			h = self._health_panel:h(),
			font_size = self._main_player and 16 or 13,
			font = tweak_data.menu.pd2_medium_font,
			layer = 2,
			visible = visible and not self._ai or false,
		})
	end

	Hooks:PostHook(HUDTeammate, "init", "WolfHUD_DownCounter_HUDTeammate_init", function(self)
		self._health_panel = self._health_panel or self._player_panel:child("radial_health_panel")
		self._condition_icon = self._condition_icon or self._panel:child("condition_icon")
		self._setting_prefix = self._main_player and "PLAYER" or "TEAMMATE"
		local settings = C[self._setting_prefix]
		local condition_shown = self._condition_icon and self._condition_icon:visible()
		self._down_counter = settings.DOWNCOUNTER
		self._detection_risk = settings.DETECTIONCOUNTER
		self.vis_down = condition_shown or not settings.DOWNCOUNTER or self._ai
		self.vis_detect = condition_shown or not settings.DETECTIONCOUNTER or self._ai

		self._health_panel:bitmap({
			name = "risk_indicator_bg",
			texture = "guis/textures/pd2/hot_cold_glow",
			texture_rect = { 0, 0, 64, 64 },
			blend_mode = "normal",
			color = Color.black,
			alpha = 0.6,
			w = self._health_panel:w(),
			h = self._health_panel:h(),
			layer = 1,
		})
		self._downs_counter = counter(self, "downs", Color.white, settings.DOWNCOUNTER)
		self._detection_counter = counter(self, "detection", Color.red, settings.DETECTIONCOUNTER)
		self:set_detection()

		if managers.gameinfo then
			managers.gameinfo:register_listener(listener_id(self), "whisper_mode", "change", callback(self, self, "_whisper_mode_change"), nil, true)
		end
		local revive_panel = self._panel:child("player"):child("revive_panel")
		if revive_panel then
			revive_panel:set_visible(settings.NEWDOWNCOUNTER)
		end
	end)

	Hooks:PostHook(HUDTeammate, "remove_panel", "WolfHUD_DownCounter_HUDTeammate_remove_panel", function(self)
		managers.gameinfo:unregister_listener(listener_id(self), "whisper_mode", "change")
	end)

	Hooks:PostHook(HUDTeammate, "set_peer_id", "WolfHUD_DownCounter_HUDTeammate_set_peer_id", function(self)
		self:set_detection()
	end)

	Hooks:PostHook(HUDTeammate, "set_callsign", "WolfHUD_DownCounter_HUDTeammate_set_callsign", function(self)
		if self._main_player then
			self:set_detection()
		end
	end)

	local set_revives_amount = HUDTeammate.set_revives_amount
	function HUDTeammate:set_revives_amount(revive_amount)
		set_revives_amount(self, revive_amount)
		self._health_panel = self._health_panel or self._player_panel:child("radial_health_panel")
		self._downs_counter = self._health_panel:child("downs")
		if self._downs_counter then
			self._downs_counter:set_text(tostring(math.max(revive_amount - 1, 0)))
		end
	end

	local function refresh_counters(self, in_stealth)
		if self._downs_counter then
			self._downs_counter:set_visible(not self.vis_down and not in_stealth)
		end
		if self._detection_counter then
			self._detection_counter:set_visible(not self.vis_detect and in_stealth)
		end
	end

	function HUDTeammate:_whisper_mode_change(status)
		self._downs_counter:set_visible(not self.vis_down and not status)
		self._detection_counter:set_visible(not self.vis_detect and stealth())
	end

	HUDTeammate.set_downs = HUDTeammate.set_downs or function(self)
		refresh_counters(self, stealth())
	end

	local function local_risk(self)
		local lerp = tweak_data.player.SUSPICION_OFFSET_LERP or 0.75
		if self._main_player then
			return math.round(managers.blackmarket:get_suspicion_offset_of_local(lerp) * 100)
		elseif self:peer_id() then
			return math.round(managers.blackmarket:get_suspicion_offset_of_peer(managers.network:session():peer(self:peer_id()), lerp) * 100)
		end
	end

	HUDTeammate.set_detection = HUDTeammate.set_detection or function(self, risk)
		risk = risk or local_risk(self)
		if self._risk and (not risk or risk == self._risk) then
			return
		end
		self._risk = risk
		if risk and self._detection_counter then
			self._detection_counter:set_text(tostring(risk))
			self._detection_counter:set_color(risk < 50 and LOW_RISK or HIGH_RISK)
		end
		refresh_counters(self, stealth())
	end
end
