if not DynamicSuspicionIndicatorsManager then
	return
end
local DI = DynamicSuspicionIndicatorsManager
DI.WaypointOverlay = DI.WaypointOverlay or {}
local WO = DI.WaypointOverlay
local alive = DI.Game.alive
local U = DI.Units
local A = DI.Assets
local Glyph = DI.HudGlyph
local View = DI.HudView
local Render = WO.Render
local VR = WO.VR
local STATIC_CHECK_INTERVAL = 0.1
local EMPTY = {}

WO.icon_size = 22
WO.arrow_size = 15
WO.percent_font_size = 14
WO._overlays = WO._overlays or {}
WO._calling_obs = WO._calling_obs or {}

local function _waypoint_panel(wp_data)
	if not wp_data then
		return nil
	end
	local panel = wp_data.waypoint_panel or wp_data.panel
	if not (panel and alive(panel)) and alive(wp_data.bitmap) then
		local ok, p = pcall(function()
			return wp_data.bitmap:parent()
		end)
		if ok and alive(p) then
			panel = p
		end
	end
	return panel
end

local OVERLAY_ELEMENTS = { "hollow", "clip", "filled", "vanilla_hollow", "vanilla_clip", "vanilla_eye", "pct_text", "pct_shadow" }

local function _destroy_overlay(ov)
	if not ov then
		return
	end
	if ov.vr then
		if VR and VR.destroy then
			VR.destroy(ov.vr)
		else
			_destroy_overlay(ov.vr)
		end
		ov.vr = nil
	end
	local panel = alive(ov.panel) and ov.panel
	for _, name in ipairs(OVERLAY_ELEMENTS) do
		local el = ov[name]
		if alive(el) then
			pcall(el.set_visible, el, false)
			pcall(el.set_alpha, el, 0)
			if panel then
				pcall(panel.remove, panel, el)
			end
		end
	end
end
WO._destroy_overlay = _destroy_overlay

local POOL_PREWARM = 12
local POOL_MAX = 40
local HOLLOW_COLOR = Color.white:with_alpha(0.7)
local V_HOLLOW_COLOR = Color.white:with_alpha(0.3)
local SHADOW_COLOR = Color.black:with_alpha(0.8)

WO._pool = WO._pool or {}
WO._pins = WO._pins or {}

local function _pool_panel()
	local panel = WO._pool_panel
	if panel and alive(panel) then
		return panel
	end
	return nil
end

function WO:set_pool_panel(panel)
	self._pool_panel = panel
	self._pool = {}
	self._pins = {}
	self._pin_panel = nil
	self._pin_queue, self._pin_queue_for, self._pinned_for = nil, nil, nil
	self._prewarmed = 0
end

local function _new_elements(panel)
	local tex = A.kind_textures.civilian.curious
	local vtex = A.vanilla_curious
	local fsize = WO.percent_font_size
	local els = { panel = panel }
	els.hollow = panel:bitmap({ name = "dp_hollow", texture = tex, layer = 1, blend_mode = "normal", visible = false })
	els.clip = panel:panel({ name = "dp_clip", layer = 2, visible = false })
	els.filled = els.clip:bitmap({ name = "dp_filled", texture = tex, layer = 1, blend_mode = "normal" })
	els.vanilla_hollow = panel:bitmap({ name = "dp_v_hollow", texture = vtex, layer = 1, blend_mode = "normal", visible = false })
	els.vanilla_clip = panel:panel({ name = "dp_v_clip", layer = 2, visible = false })
	els.vanilla_eye = els.vanilla_clip:bitmap({ name = "dp_v_eye", texture = vtex, layer = 1, blend_mode = "normal" })
	els.pct_shadow = panel:text({
		name = "dp_pct_shadow", text = "", font = A.font_hud, font_size = fsize, color = SHADOW_COLOR,
		layer = 4, visible = false, w = 80, h = 22, align = "center", vertical = "center",
	})
	els.pct_text = panel:text({
		name = "dp_pct", text = "", font = A.font_hud, font_size = fsize, color = Color.white,
		layer = 5, visible = false, w = 80, h = 22, align = "center", vertical = "center",
	})
	return els
end

local function _setup_bitmap(el, texture, x, y, w, h, color, visible)
	Glyph.forget(el)
	el:set_image(texture)
	el:set_size(w, h)
	el:set_position(x, y)
	el:set_color(color)
	el:set_alpha(1)
	el:set_visible(visible)
end

local function _setup_panel(el, x, y, w, h, visible)
	Glyph.forget(el)
	el:set_size(w, h)
	el:set_position(x, y)
	el:set_visible(visible)
end

local function _setup_text(el, color)
	Glyph.forget(el)
	el:set_text("")
	el:set_size(80, 22)
	el:set_position(0, 0)
	el:set_color(color)
	el:set_visible(false)
end

local function _setup_elements(els, base_x, base_y, size, v_base_x, v_base_y, v_w, v_h)
	local tex = A.kind_textures.civilian.curious
	local vtex = A.vanilla_curious
	_setup_bitmap(els.hollow, tex, base_x, base_y, size, size, HOLLOW_COLOR, true)
	_setup_panel(els.clip, base_x, base_y, size, size, true)
	_setup_bitmap(els.filled, tex, 0, 0, size, size, Color.white, true)
	_setup_bitmap(els.vanilla_hollow, vtex, v_base_x, v_base_y, v_w, v_h, V_HOLLOW_COLOR, false)
	_setup_panel(els.vanilla_clip, v_base_x, v_base_y, v_w, v_h, false)
	_setup_bitmap(els.vanilla_eye, vtex, 0, 0, v_w, v_h, Color.white, true)
	_setup_text(els.pct_shadow, SHADOW_COLOR)
	_setup_text(els.pct_text, Color.white)
end

local function _release_overlay(ov)
	if not ov then
		return
	end
	local pool = WO._pool
	if ov._pooled and _pool_panel() and #pool < POOL_MAX then
		local intact = true
		for _, name in ipairs(OVERLAY_ELEMENTS) do
			if not alive(ov[name]) then
				intact = false
				break
			end
		end
		if intact then
			if ov.vr then
				if VR and VR.destroy then
					VR.destroy(ov.vr)
				else
					_destroy_overlay(ov.vr)
				end
				ov.vr = nil
			end
			local els = { panel = ov.panel }
			for _, name in ipairs(OVERLAY_ELEMENTS) do
				local el = ov[name]
				el:set_visible(false)
				Glyph.forget(el)
				els[name] = el
			end
			pool[#pool + 1] = els
			return
		end
	end
	_destroy_overlay(ov)
end
WO._release_overlay = _release_overlay

local PIN_KINDS = { "civilian", "guard", "security", "murky", "camera" }

function WO:_pin_step(panel, cfg)
	local kind_textures = A.kind_textures_for(cfg and cfg.icon_style)
	if self._pinned_for == kind_textures then
		return
	end
	if self._pin_queue_for ~= kind_textures then
		local queue = {}
		for _, kind in ipairs(PIN_KINDS) do
			local set = kind_textures and kind_textures[kind]
			if set then
				queue[#queue + 1] = set.curious
				queue[#queue + 1] = set.alerted
			end
		end
		queue[#queue + 1] = A.vanilla_curious
		queue[#queue + 1] = A.vanilla_alert
		queue[#queue + 1] = A.menu_singletick
		self._pin_queue, self._pin_queue_for = queue, kind_textures
	end
	local queue = self._pin_queue
	while #queue > 0 do
		local texture = table.remove(queue)
		if texture and self._pins[texture] == nil then
			local pin_panel = self._pin_panel
			if not (pin_panel and alive(pin_panel)) then
				pin_panel = panel:panel({ name = "dp_texture_pins", visible = false, w = 1, h = 1 })
				self._pin_panel = pin_panel
			end
			local ok, bitmap = pcall(pin_panel.bitmap, pin_panel, { texture = texture, w = 1, h = 1, visible = false })
			self._pins[texture] = ok and bitmap or false
			return
		end
	end
	self._pinned_for = kind_textures
end

function WO:prewarm_step(cfg)
	local panel = _pool_panel()
	if not panel then
		return
	end
	if (self._prewarmed or 0) < POOL_PREWARM then
		self._prewarmed = (self._prewarmed or 0) + 1
		if #self._pool < POOL_PREWARM then
			self._pool[#self._pool + 1] = _new_elements(panel)
		end
		return
	end
	self:_pin_step(panel, cfg)
end

local _set_kind = Glyph.set_kind_fill

local function _set_xy(el, x, y)
	if alive(el) then
		el:set_x(x)
		el:set_y(y)
		Glyph.forget_position(el)
	end
end

local function _texture_name(bitmap)
	return bitmap:texture_name()
end

local function _texture_size(bitmap)
	return bitmap:texture_width(), bitmap:texture_height()
end

local function _arrow_height(ov, arrow, width)

	if ov._arrow_size_source == arrow and ov._arrow_size_aspect then
		return ov._arrow_size_aspect * width
	end
	local name_ok, texture_name = pcall(_texture_name, arrow)
	local cacheable = name_ok and texture_name ~= nil
	if not cacheable or ov._arrow_size_source ~= arrow or ov._arrow_size_texture ~= texture_name then
		local size_ok, texture_width, texture_height = pcall(_texture_size, arrow)
		if
			size_ok
			and type(texture_width) == "number"
			and type(texture_height) == "number"
			and texture_width > 0
			and texture_height > 0
		then
			local aspect = texture_height / texture_width
			if cacheable then
				ov._arrow_size_source = arrow
				ov._arrow_size_texture = texture_name
				ov._arrow_size_aspect = aspect
			end
			return aspect * width
		end
		ov._arrow_size_source = nil
		ov._arrow_size_texture = nil
		ov._arrow_size_aspect = nil
		return width
	end
	return (ov._arrow_size_aspect or 1) * width
end

local function _sync_overlay_geometry(ov)
	if not alive(ov.vanilla_bitmap) then
		return false
	end

	if ov.resize_vanilla_arrow and alive(ov.vanilla_arrow) then
		local w = WO.arrow_size
		local h = _arrow_height(ov, ov.vanilla_arrow, w)
		if ov.vanilla_arrow:w() ~= w or ov.vanilla_arrow:h() ~= h then
			local ax, ay = ov.vanilla_arrow:center()
			ov.vanilla_arrow:set_size(w, h)
			ov.vanilla_arrow:set_center(ax, ay)
		end
	end

	local cx, cy = ov.vanilla_bitmap:center()
	local base_x = cx - ov.size * 0.5
	local base_y = cy - ov.size * 0.5
	if ov.base_x ~= base_x or ov.base_y ~= base_y then
		ov.base_x = base_x
		ov.base_y = base_y
		_set_xy(ov.hollow, base_x, base_y)
		_set_xy(ov.clip, base_x, base_y)
	end

	local van_size = ov.vanilla_size or ov.vanilla_size_orig
	local van_x = cx - van_size * 0.5
	local van_y = cy - van_size * 0.5
	ov.vanilla_base_x_orig = cx - ov.vanilla_size_orig * 0.5
	ov.vanilla_base_y_orig = cy - ov.vanilla_size_orig * 0.5
	if ov.vanilla_base_x ~= van_x or ov.vanilla_base_y ~= van_y then
		ov.vanilla_base_x = van_x
		ov.vanilla_base_y = van_y
		_set_xy(ov.vanilla_hollow, van_x, van_y)
		_set_xy(ov.vanilla_clip, van_x, van_y)
	end

	return true
end

local function _tick_lifecycle(ov, sd, npc_kind, kind_textures)
	local unit = ov.observer_unit
	local unit_changed = false
	local unit_ok = alive(unit)
	if not unit_ok and sd and alive(sd.u_observer) then
		unit = sd.u_observer
		ov.observer_unit = unit
		unit_changed = true
		unit_ok = true
	end
	if
		unit_ok
		and npc_kind
		and (unit_changed or ov._kind_textures ~= kind_textures or (not ov.kind_set and not ov._subdued_mode))
	then
		local kind = npc_kind(unit)
		local changed = ov.kind ~= kind or ov._kind_textures ~= kind_textures
		if changed or (not ov.kind_set and not ov._subdued_mode) then
			_set_kind(ov, kind, kind_textures)
			if changed then
				ov._subdued_mode = nil
			end
		end
	end
	return unit_ok
end

local function _is_calling(sd)
	return type(sd) == "table" and (sd.status == "calling" or sd.status == "called")
end

local function _obs_is_calling(obs_key, sd)
	return WO._calling_obs[obs_key] or _is_calling(sd)
end

local overlay_units, overlay_units_frame = {}, nil
function WO:has_overlay_for_unit(unit)
	if not (self._overlays and alive(unit)) then
		return false
	end
	local frame = DI.frame_id
	if frame == nil or overlay_units_frame ~= frame then
		overlay_units_frame = frame
		for k in pairs(overlay_units) do
			overlay_units[k] = nil
		end
		for _, ov in pairs(self._overlays) do
			if alive(ov.observer_unit) then
				overlay_units[ov.observer_unit:key()] = true
			end
		end
	end
	return overlay_units[unit:key()] == true
end

function WO:install_hooks()
	if not DI.Game.has_hud_manager() then
		return
	end
	DI.Game.patch_hud_manager("add_waypoint", "_dp_aw_orig", function(self_hud, orig, id, data)
		local r = orig(self_hud, id, data)
		local ok, err = pcall(function()
			if type(id) == "string" and id:lower():find("^susp2") then
				WO._calling_obs[id:sub(6)] = true
			end
			local wp = self_hud._hud and self_hud._hud.waypoints and self_hud._hud.waypoints[id]
			WO:attach(id, wp)
		end)
		if not ok then
			DI.Logger.once("warn", "waypoint:add-hook-failed", "waypoint overlay attach failed: " .. tostring(err))
		end
		return r
	end)
	DI.Game.patch_hud_manager("remove_waypoint", "_dp_rw_orig", function(self_hud, orig, id, ...)
		_release_overlay(WO._overlays[id])
		WO._overlays[id] = nil
		if type(id) == "string" and id:lower():find("^susp2") then
			WO._calling_obs[id:sub(6)] = nil
		end
		return orig(self_hud, id, ...)
	end)
end

function WO:attach(id, wp_data, preview_observer)
	if not (id and wp_data) then
		return
	end
	local alert_preview = preview_observer ~= nil
	if alert_preview then
		if type(id) ~= "string" or id == "" or not alive(preview_observer) then
			return
		end
	elseif not (type(id) == "string" and id:lower():find("^susp1")) then
		return
	end
	if not alive(wp_data.bitmap) then
		return
	end
	if self._overlays[id] then
		return
	end

	local panel = _waypoint_panel(wp_data)
	if not (panel and alive(panel)) then
		return
	end

	local resize_vanilla_arrow = not alive(wp_data.panel)
	local base_arrow_color = alive(wp_data.arrow) and wp_data.arrow:color() or DI.Color.CURIOUS
	local size = self.icon_size
	local fsize = self.percent_font_size
	local cx, cy = wp_data.bitmap:center()
	local base_x = cx - size * 0.5
	local base_y = cy - size * 0.5

	wp_data.bitmap:set_alpha(0)

	local v_w = wp_data.bitmap:w()
	local v_h = wp_data.bitmap:h()
	local v_base_x = cx - v_w * 0.5
	local v_base_y = cy - v_h * 0.5

	local pool_panel = not alert_preview and not wp_data.panel and not wp_data.waypoint_panel
		and not alive(wp_data.bitmap_world) and _pool_panel()
	local els
	if pool_panel then
		els = table.remove(self._pool) or _new_elements(pool_panel)
	else
		els = _new_elements(panel)
	end
	_setup_elements(els, base_x, base_y, size, v_base_x, v_base_y, v_w, v_h)

	local ov = {
		panel = els.panel,
		_pooled = pool_panel and true or nil,
		hollow = els.hollow,
		clip = els.clip,
		filled = els.filled,
		pct_text = els.pct_text,
		pct_shadow = els.pct_shadow,
		vanilla_bitmap = wp_data.bitmap,
		vanilla_arrow = wp_data.arrow,
		vanilla_hollow = els.vanilla_hollow,
		vanilla_clip = els.vanilla_clip,
		vanilla_eye = els.vanilla_eye,
		vanilla_base_y = v_base_y,
		vanilla_size = v_h,
		vanilla_size_orig = v_h,
		vanilla_base_x_orig = v_base_x,
		vanilla_base_y_orig = v_base_y,
		resize_vanilla_arrow = resize_vanilla_arrow,
		base_arrow_color = base_arrow_color,
		size = size,
		base_x = base_x,
		base_y = base_y,
		kind = "civilian",
		kind_set = false,
		observer_unit = preview_observer,
		alert_preview = alert_preview,
		_observer_key_text = not alert_preview and id:sub(6) or nil,
		_van_mode = nil,
	}
	if VR and VR.create_overlay and alive(wp_data.bitmap_world) then
		ov.vr = VR.create_overlay(wp_data.bitmap_world, size, fsize, base_arrow_color)
	end

	self._overlays[id] = ov
	if HUDManager and HUDManager.vhp_projector and not alert_preview then
		ov.followed = true
		wp_data.vhp_follow = function(wp)
			if WO._overlays[id] ~= ov then
				wp.vhp_follow = nil
			elseif alive(ov.hollow) and alive(ov.clip) then
				_sync_overlay_geometry(ov)
			end
		end
	end
	return ov
end

local susp_key_text = setmetatable({}, { __mode = "k" })
local susp_map, susp_map_n = {}, 0
local SUSP_MAP_MAX = 512

local function _refresh_susp_map(susp_hud)
	if susp_map_n > SUSP_MAP_MAX then
		susp_map, susp_map_n = {}, 0
	end
	for key in pairs(susp_hud) do
		local text = susp_key_text[key]
		if not text then
			text = tostring(key)
			if type(key) == "userdata" or type(key) == "table" then
				susp_key_text[key] = text
			end
		end
		if susp_map[text] == nil then
			susp_map_n = susp_map_n + 1
		end
		susp_map[text] = key
	end
end

function WO:update(deps)
	if next(self._overlays) == nil then
		return
	end
	local npc_kind = deps.npc_kind
	local records = deps.records or EMPTY
	local cfg = deps.cfg or EMPTY
	local hide_idle_observer = deps.hide_idle_observer
	local kind_textures = A.kind_textures_for(cfg.icon_style)
	local icons_on = A.uses_icons_mode(cfg.icon_style)
	local now_t = DI.Game.app_time()
	local check_static = not self._next_static_check_t or now_t >= self._next_static_check_t
	if check_static then
		self._next_static_check_t = now_t + STATIC_CHECK_INTERVAL
	end

	local g = DI.Game.groupai()
	local susp_hud = g and g._suspicion_hud_data
	local susp_map_fresh = false

	for id, ov in pairs(self._overlays) do
		if not (alive(ov.hollow) and alive(ov.clip) and alive(ov.filled)) or not (ov.followed and alive(ov.vanilla_bitmap) or _sync_overlay_geometry(ov)) then
			_release_overlay(ov)
			self._overlays[id] = nil
		elseif not (ov._static and not check_static and not ov.vr) then
			local obs_key, sd
			if not ov.alert_preview then
				obs_key = ov._observer_key_text or id:sub(6)
				ov._observer_key_text = obs_key
				if susp_hud then
					sd = ov._suspicion_key and susp_hud[ov._suspicion_key]
					if not sd then

						local key = susp_map[obs_key]
						if not (key ~= nil and susp_hud[key]) and not susp_map_fresh then
							susp_map_fresh = true
							_refresh_susp_map(susp_hud)
							key = susp_map[obs_key]
						end
						ov._suspicion_key = key
						sd = key ~= nil and susp_hud[key] or nil
					end
				end
			end

			local unit_alive = _tick_lifecycle(ov, sd, npc_kind, kind_textures)
			local unit = ov.observer_unit
			local rec, hide_idle = nil, false
			if not ov.alert_preview and unit_alive then
				local ukey = unit:key()
				rec = records[ukey]
				hide_idle = hide_idle_observer and hide_idle_observer(ukey)
			end
			if rec then
				ov._active_frames = (ov._active_frames or 0) + 1
			else
				ov._active_frames = 0
			end

			local state = ov._state or {}
			ov._state = state
			state.alerted, state.icons_on = nil, nil
			if not ov.alert_preview and _obs_is_calling(obs_key, sd) then
				state.kind = "calling"
			elseif ov.kind == "civilian" and not ov.alert_preview and U.is_subdued(unit, sd) then
				state.kind = "subdued"
			elseif not ov.alert_preview and hide_idle and not rec and not (sd and sd.alerted) then
				state.kind = "hidden"
			else
				local is_alerted = ov.alert_preview or (sd and sd.alerted) or false
				local phase, p_icon, p_text

				if is_alerted then
					phase, p_icon, p_text = DI.Phase.ALERTED, 1, 1
				elseif unit_alive then
					if rec and rec.progress == nil then
						phase = rec.phase or DI.Phase.UNCOVER
					else
						p_icon = (rec and rec.display) or (rec and rec.progress) or 0
						p_text = (rec and rec.progress) or p_icon
						phase = (rec and rec.phase) or DI.Phase.UNCOVER
					end
				else
					phase, p_icon, p_text = DI.Phase.UNCOVER, 0, 0
				end

				phase = phase or DI.Phase.UNCOVER
				local pct, fill_color, arrow_color
				if p_text ~= nil then
					pct = View.pct_str(phase, p_text)
					fill_color = View.fill_color(phase, p_icon or 0)
					arrow_color = View.fill_color(phase, p_text)
				else
					pct = "?%"
					fill_color = DI.Color.UNKNOWN
					arrow_color = ov.base_arrow_color or DI.Color.CURIOUS
				end

				state.kind = "normal"
				state.alerted = is_alerted
				state.p_icon = p_icon
				state.pct = pct
				state.fill_color = fill_color
				state.arrow_color = arrow_color
				state.icons_on = icons_on
			end
			ov._static = state.kind == "calling" or state.kind == "subdued" or (state.alerted and state.icons_on)
			if VR and VR.should_hide_screen_overlay and VR.should_hide_screen_overlay(ov) then
				VR.hide_screen_overlay(ov)
			else
				Render.apply(ov, state, cfg, kind_textures)
			end
			if VR and VR.update then
				VR.update(ov, state, cfg, kind_textures, _sync_overlay_geometry, Render.apply, _set_kind)
			end
		end
	end
end

function WO:destroy_all()
	for _, ov in pairs(self._overlays) do
		_release_overlay(ov)
	end
	self._overlays = {}
	self._calling_obs = {}
	self._next_static_check_t = nil
end
