if not DynamicSuspicionIndicatorsManager then return end
local DI = DynamicSuspicionIndicatorsManager
DI.WaypointOverlay = DI.WaypointOverlay or {}
local WO = DI.WaypointOverlay
WO.Render = WO.Render or {}
local R = WO.Render
local VR = WO.VR

local alive = DI.Game.alive
local A = DI.Assets
local Glyph = DI.HudGlyph

local _paint_text_pair = Glyph.paint_text_pair
local _kind_texture = Glyph.kind_texture
local _set_bitmap_image = Glyph.set_bitmap_image
local _set_alert = Glyph.set_kind_alert
local _set_kind = Glyph.set_kind_fill
local _set_visible = Glyph.set_visible
local _set_alpha = Glyph.set_alpha
local _set_color = Glyph.set_color
local _render_clipped_fill = Glyph.render_clipped_fill

local function _show_overlay(ov, visible)
	_set_visible(ov.hollow, visible)
	_set_visible(ov.clip, visible)
end

local function _show_vanilla_fill(ov, visible)
	_set_visible(ov.vanilla_hollow, visible)
	_set_visible(ov.vanilla_clip, visible)
end

local function _resize_vanilla_overlay(ov, sz, bx, by)
	if alive(ov.vanilla_hollow) then
		ov.vanilla_hollow:set_w(sz) ov.vanilla_hollow:set_h(sz)
		ov.vanilla_hollow:set_x(bx) ov.vanilla_hollow:set_y(by)
	end
	if alive(ov.vanilla_clip) then
		ov.vanilla_clip:set_w(sz) ov.vanilla_clip:set_h(sz)
		ov.vanilla_clip:set_x(bx) ov.vanilla_clip:set_y(by)
	end
	if alive(ov.vanilla_eye) then
		ov.vanilla_eye:set_w(sz) ov.vanilla_eye:set_h(sz)
	end
	Glyph.forget(ov.vanilla_hollow)
	Glyph.forget(ov.vanilla_clip)
	Glyph.forget(ov.vanilla_eye)
	ov.vanilla_size   = sz
	ov.vanilla_base_y = by
end

local function _render_fill(ov, p, color)
	if ov.is_vr and VR and VR.render_cropped_fill then
		VR.render_cropped_fill(ov.clip, ov.filled, ov.size, ov.base_y, p, color)
	else
		_render_clipped_fill(ov.clip, ov.filled, ov.size, ov.base_y, p, color)
	end
end

local function _render_vanilla_fill(ov, fp, p_icon, fill_color)
	if ov.is_vr and VR and VR.render_cropped_fill then
		VR.render_cropped_fill(ov.vanilla_clip, ov.vanilla_eye, ov.vanilla_size, ov.vanilla_base_y, fp, fill_color)
	else
		_render_clipped_fill(ov.vanilla_clip, ov.vanilla_eye, ov.vanilla_size, ov.vanilla_base_y, fp, fill_color)
	end
	_set_color(ov.vanilla_hollow, (p_icon == nil) and DI.Color.UNKNOWN or DI.Color.CURIOUS)
	_set_alpha(ov.vanilla_hollow, 0.85)
end

local function _want_percent(ov, arrow_active, is_alerted, cfg)
	local numeric_gate = arrow_active and cfg.show_numeric_observer_waypoints
	                  or (not arrow_active) and cfg.show_numeric_observer_units
	return cfg and cfg.show_numeric_values and cfg.show_numeric_observers
		and numeric_gate and not is_alerted
		and (ov._active_frames or 0) >= 2
end

local function _write_vanilla_arrow(ov, arrow_alive, arrow_active, want, arrow_color)
	if arrow_alive then
		if arrow_active and want then
			ov.vanilla_arrow:set_alpha(0)
		else
			ov.vanilla_arrow:set_alpha(1)
			ov.vanilla_arrow:set_color(arrow_color)
		end
	end
end

local function _draw_arrow_percent(ov, pct, arrow_color, is_alerted, cfg, arrow_alive, arrow_active)
	local numeric_gate = arrow_active and cfg.show_numeric_observer_waypoints
	                  or (not arrow_active) and cfg.show_numeric_observer_units
	local want = cfg and cfg.show_numeric_values and cfg.show_numeric_observers
		and numeric_gate and not is_alerted
		and (ov._active_frames or 0) >= 2
	if arrow_alive then
		if arrow_active and want then
			ov.vanilla_arrow:set_alpha(0)
		else
			ov.vanilla_arrow:set_alpha(1)
			ov.vanilla_arrow:set_color(arrow_color)
		end
	end
	local cx = ov.base_x + ov.size * 0.5
	local cy = ov.base_y + ov.size * 1.15 + 2
	_paint_text_pair(ov.pct_text, ov.pct_shadow, want, pct, arrow_color, cx, cy)
end

local function _apply_calling_mode(ov)
	if alive(ov.vanilla_bitmap) then
		ov.vanilla_bitmap:set_alpha(1)
		ov.vanilla_bitmap:set_visible(true)
	end
	_show_overlay(ov, false)
	_show_vanilla_fill(ov, false)
	_set_visible(ov.pct_text, false)
	_set_visible(ov.pct_shadow, false)
	if alive(ov.vanilla_arrow) then ov.vanilla_arrow:set_alpha(1)    end
end

local function _hide_subdued_text(ov)
	_set_visible(ov.pct_text, false)
	_set_visible(ov.pct_shadow, false)
end

local function _apply_subdued_alert_mode(ov, kind_textures)
	if alive(ov.vanilla_bitmap) then ov.vanilla_bitmap:set_alpha(0) end
	if alive(ov.vanilla_arrow)  then ov.vanilla_arrow:set_alpha(0)  end
	_show_vanilla_fill(ov, false)
	local image_ok = true
	if alive(ov.hollow) then
		if ov._subdued_mode ~= "alert" then
			image_ok = _set_bitmap_image(ov.hollow, _kind_texture(kind_textures, ov.kind or "civilian", "alerted"))
		end
		_set_visible(ov.hollow, true)
		_set_color(ov.hollow, DI.Color.ALERTED)
		_set_alpha(ov.hollow, 1)
	end
	_set_visible(ov.clip, false)
	_set_visible(ov.filled, false)
	_hide_subdued_text(ov)
	ov.kind_set = false
	ov._subdued_mode = image_ok and "alert" or nil
end

local function _apply_subdued_vhp_mode(ov)
	if alive(ov.vanilla_bitmap) then ov.vanilla_bitmap:set_alpha(0) end
	if alive(ov.vanilla_arrow)  then ov.vanilla_arrow:set_alpha(0)  end
	_show_vanilla_fill(ov, false)
	local image_ok = true
	if alive(ov.hollow) then
		_set_visible(ov.hollow, true)
		if ov._subdued_mode ~= "check" then
			local hollow = ov.hollow
			image_ok = pcall(hollow.set_image, hollow, A.menu_singletick)
		end
		_set_color(ov.hollow, DI.Color.CURIOUS)
		_set_alpha(ov.hollow, 1)
	end
	_set_visible(ov.clip, false)
	_hide_subdued_text(ov)
	ov.kind_set = false
	ov._subdued_mode = image_ok and "check" or nil
end

local function _apply_icons_mode(ov, alerted, p_icon, fill_color, kind_textures)
	if alive(ov.vanilla_bitmap) then ov.vanilla_bitmap:set_alpha(0) end
	_show_overlay(ov, true)
	_set_visible(ov.filled, true)
	_show_vanilla_fill(ov, false)
	_set_alert(ov, alerted, kind_textures)
	_render_fill(ov, (type(p_icon) == "number") and p_icon or 0, fill_color)
	_set_color(ov.hollow, p_icon == nil and DI.Color.UNKNOWN or DI.Color.CURIOUS)
	_set_alpha(ov.hollow, alerted and 0 or 0.85)
end

local function _apply_vanilla_mode(ov, alerted, p_icon, fill_color, cfg)
	local icon_style = cfg.icon_style or 1
	_show_overlay(ov, false)
	if ov._van_mode ~= icon_style then
		_resize_vanilla_overlay(ov, ov.vanilla_size_orig, ov.vanilla_base_x_orig, ov.vanilla_base_y_orig)
		ov._van_mode = icon_style
	end
	if alerted then
		if alive(ov.vanilla_bitmap) then
			local bmp = ov.vanilla_bitmap
			pcall(bmp.set_image, bmp, A.vanilla_alert)
			ov.vanilla_bitmap:set_color(fill_color)
			ov.vanilla_bitmap:set_alpha(1)
		end
		_show_vanilla_fill(ov, false)
	else
		if alive(ov.vanilla_bitmap) then ov.vanilla_bitmap:set_alpha(0) end
		_show_vanilla_fill(ov, true)
		_render_vanilla_fill(ov, (type(p_icon) == "number") and p_icon or 0, p_icon, fill_color)
	end
end

-- Fast path for an unchanged "normal" icon: every DSI-owned element write in the
-- full path is change-only (Glyph cache), so when all of its inputs match the last
-- full render those are no-ops. Only the writes to the game-owned waypoint bitmap
-- and arrow are repeated, because vanilla re-sets their colour/alpha itself.
local function _sig_matches(sig, ov, state, cfg, kind_textures, arrow_active, active2)
	return sig.valid
		and sig.cfg == cfg and sig.kt == kind_textures
		and sig.alerted == state.alerted and sig.p_icon == state.p_icon and sig.pct == state.pct
		and sig.fill == state.fill_color and sig.arrow_c == state.arrow_color and sig.icons == state.icons_on
		and sig.kind == ov.kind and sig.okt == ov._kind_textures and sig.kind_set == ov.kind_set
		and sig.swap == ov._alerted_swap and sig.van_mode == ov._van_mode
		and sig.bx == ov.base_x and sig.by == ov.base_y and sig.size == ov.size
		and sig.vs == ov.vanilla_size and sig.vby == ov.vanilla_base_y
		and sig.aa == arrow_active and sig.a2 == active2
end

local function _sig_store(sig, ov, state, cfg, kind_textures, arrow_active, active2)
	sig.valid = true
	sig.cfg, sig.kt = cfg, kind_textures
	sig.alerted, sig.p_icon, sig.pct = state.alerted, state.p_icon, state.pct
	sig.fill, sig.arrow_c, sig.icons = state.fill_color, state.arrow_color, state.icons_on
	sig.kind, sig.okt, sig.kind_set = ov.kind, ov._kind_textures, ov.kind_set
	sig.swap, sig.van_mode = ov._alerted_swap, ov._van_mode
	sig.bx, sig.by, sig.size = ov.base_x, ov.base_y, ov.size
	sig.vs, sig.vby = ov.vanilla_size, ov.vanilla_base_y
	sig.aa, sig.a2 = arrow_active, active2
end

function R.apply(ov, state, cfg, kind_textures)
	local sig = ov._sig
	if sig and state.kind == "normal" and not ov.is_vr and not ov._subdued_mode then
		local arrow_alive = alive(ov.vanilla_arrow)
		local arrow_active = arrow_alive and ov.vanilla_arrow:visible()
		local active2 = (ov._active_frames or 0) >= 2
		if _sig_matches(sig, ov, state, cfg, kind_textures, arrow_active, active2) then
			local bmp = ov.vanilla_bitmap
			if alive(bmp) then
				if state.icons_on or not state.alerted then
					bmp:set_alpha(0)
				else
					pcall(bmp.set_image, bmp, A.vanilla_alert)
					bmp:set_color(state.fill_color)
					bmp:set_alpha(1)
				end
			end
			_write_vanilla_arrow(ov, arrow_alive, arrow_active, _want_percent(ov, arrow_active, state.alerted, cfg), state.arrow_color)
			return
		end
	end
	if sig then sig.valid = false end
	if state.kind == "subdued" and ov.kind_set and ov._subdued_mode then
		ov._subdued_mode = nil
	end
	if state.kind ~= "subdued" and ov._subdued_mode then
		ov._subdued_mode = nil
		_set_kind(ov, ov.kind or "civilian", kind_textures)
	end
	if state.kind == "hidden" then
		_show_overlay(ov, false)
		_show_vanilla_fill(ov, false)
		_hide_subdued_text(ov)
		if alive(ov.vanilla_bitmap) then ov.vanilla_bitmap:set_alpha(0) end
		if alive(ov.vanilla_arrow) then ov.vanilla_arrow:set_alpha(0) end
		return
	end
	if state.kind == "calling" then
		_apply_calling_mode(ov)
		return
	end
	if state.kind == "subdued" then
		if ov.kind == "civilian" and cfg.subdued_check_icon then
			_apply_subdued_vhp_mode(ov)
		else
			_apply_subdued_alert_mode(ov, kind_textures)
		end
		return
	end

	if state.icons_on then
		_apply_icons_mode(ov, state.alerted, state.p_icon, state.fill_color, kind_textures)
	else
		_apply_vanilla_mode(ov, state.alerted, state.p_icon, state.fill_color, cfg)
	end
	local arrow_alive = alive(ov.vanilla_arrow)
	local arrow_active = arrow_alive and ov.vanilla_arrow:visible()
	_draw_arrow_percent(ov, state.pct, state.arrow_color, state.alerted, cfg, arrow_alive, arrow_active)
	if not ov.is_vr then
		sig = sig or {}
		ov._sig = sig
		_sig_store(sig, ov, state, cfg, kind_textures, arrow_active, (ov._active_frames or 0) >= 2)
	end
end
