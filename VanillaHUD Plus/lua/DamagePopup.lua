local P = VHUDPlus.settings.DamagePopupNew

if RequiredScript == "lib/units/civilians/civiliandamage" then
	if CivilianDamage._vhp_popup_hooked then
		return
	end
	CivilianDamage._vhp_popup_hooked = true
	local on_damage_received = CivilianDamage._on_damage_received
	function CivilianDamage:_on_damage_received(data, ...)
		CopDamage._process_popup_damage(self, data)
		return on_damage_received(self, data, ...)
	end
	return
end

if RequiredScript ~= "lib/units/enemies/cop/copdamage" or CopDamage._process_popup_damage then
	return
end

local mvec_add, mvec_set, mvec_set_static, mvec_sub = mvector3.add, mvector3.set, mvector3.set_static, mvector3.subtract
local math_atan2, math_sin, math_abs = math.atan2, math.sin, math.abs

local PANEL_W, PANEL_H = 150, 100
local GLOW_TEXTURE_RECT = { 1, 1, 62, 62 }
local OUTLINE = { -1, -1, 1, 1, 1, -1, -1, 1 }

local cam_delta = Vector3()
local world_pos = Vector3()
local x_axis = Vector3()
local y_axis = Vector3()

local function destroy_all(popup)
	local gui = World:newgui()
	for i = #popup.wss, 1, -1 do
		local ws = popup.wss[i]
		ws:panel():stop()
		gui:destroy_workspace(ws)
		popup.wss[i] = nil
	end
end

local function animate(panel, popup, ws, texts, killshot, glow)
	local unit = popup.unit
	local runtime = P.DURATION
	local scale = P.SCALE
	local rainbow = glow and P.SHOW_RAINBOW_POPUPS
	local flash_speed = 90 * P.DAMAGE_KILL_FLASH_SPD
	local rise = killshot and P.FATAL_HIT_CHG_PER_TICK or P.HIT_CHG_PER_TICK
	local offset = P.DAMAGE_VERT_OFFSET
	local head = Vector3()
	mvec_set(head, unit:movement():m_head_pos())
	local lift = 0
	local time = 0
	while time < runtime do
		time = time + coroutine.yield()
		local fade = (runtime - time) / runtime
		for i = 1, #texts do
			texts[i]:set_alpha(fade)
		end
		if alive(unit) then
			mvec_set(head, unit:movement():m_head_pos())
		end
		local player = managers.player:player_unit()
		local rot = 0
		local angle = 0
		if alive(player) then
			mvec_set(cam_delta, player:camera():position())
			mvec_sub(cam_delta, head)
			angle = math_atan2(cam_delta.y, cam_delta.x)
			angle = angle < 0 and angle - 90 or angle + 90
			rot = 90 - (90 - angle) % 180
			rot = rot < -90 and rot + 180 or rot > 90 and rot - 180 or rot
		end
		if glow then
			if rainbow then
				texts[5]:set_color(Color(math_sin(405 * time) / 2 + 0.5, math_sin(420 * time + 60) / 2 + 0.5, math_sin(435 * time + 120) / 2 + 0.5))
				glow:set_color(Color(math_sin(435 * time + 120) / 2 + 0.5, math.cos(420 * time + 60) / 2 + 0.5, math_sin(405 * time) / 2 + 0.5))
			end
			glow:set_alpha(math_abs(math_sin(flash_speed * time)) * fade)
		end
		lift = lift + rise
		mvec_set(world_pos, head)
		mvec_set_static(x_axis, 0, 0, offset + lift)
		mvec_add(world_pos, x_axis)
		mvec_set_static(x_axis, scale, rot, 0)
		mvec_set_static(y_axis, 0, 0, -scale)
		ws:set_world(PANEL_W, PANEL_H, world_pos, x_axis, y_axis)
		if angle > 0 then
			ws:mirror_x()
		end
	end
	local wss = popup.wss
	for i = 1, #wss do
		if wss[i] == ws then
			table.remove(wss, i)
			break
		end
	end
	World:newgui():destroy_workspace(ws)
end

local function show_alt_popup(damage_ext, damage, killshot, headshot)
	local popup = damage_ext._vhp_popup
	local unit = damage_ext._unit
	if not popup then
		popup = { unit = unit, wss = {}, damage = 0 }
		damage_ext._vhp_popup = popup
		if Utils:IsInGameState() then
			unit:base():add_destroy_listener("HoxPopUp" .. tostring(unit:key()), function()
				destroy_all(popup)
			end)
		end
	end
	if #popup.wss > 0 and not P.SHOW_DAMAGE_PER_HIT then
		destroy_all(popup)
		damage = damage + popup.damage
	end
	popup.damage = damage

	local scale = P.SCALE
	mvec_set(world_pos, unit:movement():m_head_pos())
	mvec_set_static(x_axis, 0, 0, P.DAMAGE_VERT_OFFSET)
	mvec_add(world_pos, x_axis)
	mvec_set_static(x_axis, scale, 0, 0)
	mvec_set_static(y_axis, 0, 0, -scale)
	local ws = World:newgui():create_world_workspace(PANEL_W, PANEL_H, world_pos, x_axis, y_axis)
	local panel = ws:panel():panel({ name = "text_panel", layer = 0 })
	local text = string.format("%d", damage * 10)
	if killshot then
		text = text .. " " .. managers.localization:get_default_macro("BTN_SKULL")
	end
	local params = { text = text, align = "left", vertical = "bottom", font = tweak_data.menu.pd2_large_font, font_size = scale, color = Color.black, layer = 2 }
	local texts = {}
	for i = 1, 4 do
		local shadow = panel:text(params)
		shadow:set_position(OUTLINE[i * 2 - 1], OUTLINE[i * 2])
		texts[i] = shadow
	end
	params.color = VHUDPlus:getColor(killshot and P.HEADSHOT_COLOR or P.COLOR)
	params.layer = 3
	texts[5] = panel:text(params)

	local glow
	if killshot and headshot then
		glow = ws:panel():panel({ name = "glow_panel", layer = 0 }):bitmap({
			name = "headshotpanel",
			texture = "guis/textures/pd2/crimenet_marker_glow",
			x = -100,
			y = -35,
			texture_rect = GLOW_TEXTURE_RECT,
			h = 200,
			w = 300,
			color = VHUDPlus:getColor(P.GLOW_COLOR),
			blend_mode = "add",
			layer = 1,
			align = "left",
			rotation = 360,
		})
	end
	panel:animate(animate, popup, ws, texts, killshot, glow)
	popup.wss[#popup.wss + 1] = ws
end

local function popup_text(damage_ext, damage, headshot, fresh)
	damage_ext._dmg_value = (not fresh and damage_ext._dmg_value or 0) + damage * 10
	return math.floor(damage_ext._dmg_value) .. ((P.DISPLAY_MODE == 3 and headshot) and "!" or "")
end

local function waypoint_color(critical, headshot, color_id)
	if not color_id then
		return VHUDPlus:getColor(P[critical and "CRITICAL_COLOR" or headshot and "HEADSHOT_COLOR" or "COLOR"])
	end
	local ai = VHUDPlus.settings.CustomHUD.TEAMMATE.AI_COLOR
	return color_id == 5 and ai.USE and VHUDPlus:getColor(ai.COLOR) or tweak_data.chat_colors[color_id]
end

function CopDamage:show_popup(damage, dead, headshot, critical, color_id)
	local waypoints = managers.waypoints
	if not waypoints then
		return
	end
	local id = "damage_wp_" .. tostring(self._unit:key())
	local waypoint = waypoints:get_waypoint(id)
	local color = waypoint_color(critical, headshot, color_id):with_alpha(P.ALPHA)
	local duration = P.DURATION
	if waypoint and not waypoint:is_deleted() then
		waypoints:set_waypoint_duration(id, "duration", duration)
		waypoints:set_waypoint_label(id, "label", popup_text(self, damage, headshot))
		waypoints:set_waypoint_setting(id, "color", color)
		waypoints:set_waypoint_component_setting(id, "icon", "show", dead)
		return
	end
	waypoints:add_waypoint(id, "CustomWaypoint", {
		unit = self._unit,
		offset = Vector3(10, 10, P.HEIGHT),
		scale = 2 * P.SCALE_ALT,
		color = color,
		visible_distance = { min = 30, max = 10000 },
		rescale_distance = { start_distance = 500, end_distance = 3000, final_scale = 0.5 },
		fade_duration = { start = 0.5, stop = 1, alpha = true },
		icon = { type = "icon", show = dead, scale = P.SKULL_SCALE, texture = "guis/textures/pd2/risklevel_blackscreen", texture_rect = { 0, 0, 64, 64 }, blend_mode = "normal", on_minimap = false },
		label = { type = "label", show = true, text = popup_text(self, damage, headshot, true) },
		duration = { type = "duration", show = false, initial_value = duration, fade_duration = { start = 0, stop = 1, position = Vector3(0, 0, 30) } },
		component_order = { P.SKULL_ALIGN == 1 and { "icon", "label" } or { "label", "icon" }, { "duration" } },
	})
end

function CopDamage:_process_popup_damage(data)
	local mode = P.DISPLAY_MODE
	local attacker = alive(data.attacker_unit) and data.attacker_unit
	local damage = tonumber(data.damage) or 0
	if mode <= 1 or not attacker or damage < 0.1 then
		return
	end
	local killer = VHUDPlus.damage_source(attacker, true)
	if not alive(killer) or not alive(self._unit) then
		return
	end
	local body = data.col_ray and data.col_ray.body or self._sync_ibody_popup and self._unit:body(self._sync_ibody_popup)
	local headshot = body and self.is_head and self:is_head(body) or false
	if mode == 2 then
		if killer:in_slot(2) then
			self:show_popup(damage, self._dead, headshot, data.critical_hit)
		end
	else
		local color_id = managers.criminals:character_color_id_by_unit(killer)
		if color_id then
			self:show_popup(damage, self._dead, headshot, false, color_id)
		end
	end
end

local on_damage_received = CopDamage._on_damage_received
function CopDamage:_on_damage_received(data, ...)
	self:_process_popup_damage(data)
	self._sync_ibody_popup = nil
	return on_damage_received(self, data, ...)
end

for _, name in ipairs({ "sync_damage_bullet", "sync_damage_melee" }) do
	local original = CopDamage[name]
	local body_arg = name == "sync_damage_bullet" and 3 or 4
	CopDamage[name] = function(self, ...)
		local i_body = select(body_arg, ...)
		if i_body then
			self._sync_ibody_popup = i_body
		end
		return original(self, ...)
	end
end

local update_debug_ws = CopDamage._update_debug_ws
function CopDamage:_update_debug_ws(info, ...)
	if P.SHOW_DAMAGE_POPUP_ALT and info then
		local damage = tonumber(info.damage) or 0
		local attacker = alive(info.attacker_unit) and info.attacker_unit
		if attacker and attacker:base() and attacker:base().thrower_unit then
			attacker = attacker:base():thrower_unit()
		end
		if alive(attacker) and damage >= 0.1 and attacker:in_slot(2) then
			local explosive = info.variant == "explosion" or info.variant == "fire"
			show_alt_popup(self, damage, self._dead, not explosive and info.col_ray and info.col_ray.body and info.headshot)
		end
	end
	self._sync_ibody_popup = nil
	return update_debug_ws(self, info, ...)
end
