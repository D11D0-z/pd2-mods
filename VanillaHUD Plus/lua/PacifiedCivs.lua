local H = VHUDPlus.settings.HUDSuspicion
local wolf_style = H.SHOW_PACIFIED_CIVILIANS_WOLFDEFAULT

local ICONS = {
	civilian = {
		subdued = wolf_style and "guis/textures/menu_singletick" or "assets/guis/textures/civilian_subdued",
		alerted = "assets/guis/textures/civilian_alerted",
		curious = "assets/guis/textures/civilian_curious",
	},
	guard = { alerted = "assets/guis/textures/guard_alerted", curious = "assets/guis/textures/guard_curious", subdued = "assets/guis/textures/guard_curious" },
	camera = { alerted = "assets/guis/textures/camera_alerted", curious = "assets/guis/textures/camera_curious", subdued = "assets/guis/textures/camera_curious" },
}

local function colors(color)
	return { color, color:with_alpha(0.75) }
end

local COLORS = {
	called = colors(Color(1, 0, 0)),
	calling = colors(Color(1, 0, 0)),
	subdued = colors(wolf_style and Color(0, 0.65, 1) or Color("008000")),
	alerted = colors(Color(1, 0.2, 0)),
	curious = colors(Color(0, 0.65, 1)),
}

local WOLF_SUBDUED = Color(0, 0.71, 1)
local WOLF_SUBDUED_ARROW = Color(0, 0.35, 0.5):with_alpha(0.75)
local GREEN = Color(0, 1, 0)
local GREEN_ARROW = Color(0.75, 0, 0.3, 0)
local ALERTED_ARROW

local waypoint_ids = {}
local function waypoint_of(obs_key)
	local id = waypoint_ids[obs_key]
	if not id then
		id = "susp1" .. tostring(obs_key)
		waypoint_ids[obs_key] = id
	end
	return managers.hud._hud.waypoints[id]
end

local function observer_state(data, unit)
	local status = data.status
	if status == "called" or status == "calling" then
		return status
	end
	local anim = unit:anim_data()
	if anim and anim.drop then
		return "subdued"
	end
	return data.alerted and "alerted" or "curious"
end

local function observer_type(unit)
	if managers.enemy:is_civilian(unit) then
		return "civilian"
	end
	return unit:character_damage() and "guard" or "camera"
end

local function update_default_icon(data, waypoint, unit)
	local anim = unit:anim_data()
	if anim and anim.drop and H.SHOW_PACIFIED_CIVILIANS then
		if not data._subdued_civ then
			data._alerted_civ, data._subdued_civ = nil, true
			if wolf_style then
				waypoint.bitmap:set_image("guis/textures/menu_singletick")
				waypoint.bitmap:set_color(WOLF_SUBDUED)
				waypoint.arrow:set_color(WOLF_SUBDUED_ARROW)
			else
				waypoint.bitmap:set_color(GREEN)
				waypoint.arrow:set_color(GREEN_ARROW)
			end
		end
	elseif data.alerted and not data._alerted_civ then
		data._subdued_civ, data._alerted_civ = nil, true
		ALERTED_ARROW = ALERTED_ARROW or tweak_data.hud.detected_color:with_alpha(0.75)
		waypoint.bitmap:set_image("guis/textures/hud_icons")
		waypoint.bitmap:set_texture_rect(479, 433, 32, 32)
		waypoint.bitmap:set_color(Color.white)
		waypoint.arrow:set_color(ALERTED_ARROW)
	end
end

local function update_alt_icon(data, waypoint, unit)
	local state = observer_state(data, unit)
	if data._vhp_state == state and data._vhp_status == data.status and data._vhp_waypoint == waypoint then
		return
	end
	data._vhp_state, data._vhp_status, data._vhp_waypoint = state, data.status, waypoint
	if state ~= "called" and state ~= "calling" then
		waypoint.bitmap:set_image(ICONS[observer_type(unit)][state])
	end
	local color = COLORS[state]
	waypoint.bitmap:set_color(color[1])
	waypoint.arrow:set_color(color[2])
end

local upd_criminal_suspicion_progress = GroupAIStateBase._upd_criminal_suspicion_progress
function GroupAIStateBase:_upd_criminal_suspicion_progress(...)
	local hud_data = self._ai_enabled and self._suspicion_hud_data
	if hud_data and next(hud_data) and managers.hud then
		local alt = H.SHOW_PACIFIED_CIVILIANS_ALT_ICON
		if not alt or H.SHOW_PACIFIED_CIVILIANS then
			for obs_key, data in pairs(hud_data) do
				local unit = data.u_observer
				if alive(unit) then
					local waypoint = waypoint_of(obs_key)
					if waypoint then
						if alt then
							update_alt_icon(data, waypoint, unit)
						elseif managers.enemy:is_civilian(unit) then
							update_default_icon(data, waypoint, unit)
						end
					end
				end
			end
		end
	end
	return upd_criminal_suspicion_progress(self, ...)
end
