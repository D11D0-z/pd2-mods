if not DynamicSuspicionIndicatorsManager then return end
local DI = DynamicSuspicionIndicatorsManager
DI.HudItem = DI.HudItem or {}
local H  = DI.HudItem
local WO = DI.WaypointOverlay
local A  = DI.Assets
local alive = DI.Game.alive
local U = DI.Units
local Glyph = DI.HudGlyph

H._items = H._items or {}
H._panel = H._panel or nil
H._ws    = H._ws    or nil

local ITEM_POOL_MAX = 24
H._free = H._free or {}

local function _variant(is_obj, obj_fill, suspicion, question, alert)
	return (is_obj and 1 or 0) + (obj_fill and 2 or 0) + (suspicion and 4 or 0) + (question and 8 or 0) + (alert and 16 or 0)
end

local function _snapshot(el, is_text)
	if not alive(el) then return nil end
	local x, y = el:position()
	local w, h = el:size()
	return {
		x = x, y = y, w = w, h = h,
		color   = el.color and el:color() or nil,
		alpha   = el.alpha and el:alpha() or nil,
		visible = el:visible(),
		text    = is_text and el:text() or nil,
	}
end

local function _restore(el, s)
	if not (s and alive(el)) then return end
	Glyph.forget(el)
	if s.text then el:set_text(s.text) end
	el:set_size(s.w, s.h)
	el:set_position(s.x, s.y)
	if s.color then el:set_color(s.color) end
	if s.alpha then el:set_alpha(s.alpha) end
	el:set_visible(s.visible)
end

local function _take(variant, kind)
	local free = H._free[variant]
	local item = free and table.remove(free)
	while item and not alive(item.panel) do
		item = table.remove(free)
	end
	if not item then return nil end
	for field, snap in pairs(item._snap) do
		_restore(item[field], snap)
	end
	item.kind = kind
	item._active_frames, item._had_waypoint = nil, nil
	item._kind_tex_for, item._kind_textures = nil, nil
	return item
end

function H.init_panel(panel, ws)
	H._panel = panel
	H._ws    = ws
	H._free, H._prewarmed, H._prewarm_done = {}, nil, nil
end

function H.destroy(key)
	local item = H._items[key]
	H._items[key] = nil
	if not (item and H._panel and alive(H._panel) and alive(item.panel)) then return end
	local variant = item._variant
	local free = variant and H._free[variant]
	if variant and item._snap and (not free or #free < ITEM_POOL_MAX) then
		if not free then
			free = {}
			H._free[variant] = free
		end
		item.panel:set_visible(false)
		Glyph.forget(item.panel)
		free[#free + 1] = item
	else
		H._panel:remove(item.panel)
	end
end

function H.destroy_all()
	if not (H._panel and alive(H._panel)) then
		if next(H._items) ~= nil or next(H._free) ~= nil then
			H._items = {}
			H._free = {}
		end
		return
	end
	for key in pairs(H._items) do
		H.destroy(key)
	end
end

local function _numeric_text_allowed(rec, cfg)
	if not (cfg and cfg.show_numeric_values) then return false end
	if rec.kind == "obj" then return cfg.show_numeric_targets end
	return cfg.show_numeric_observers and cfg.show_numeric_observer_units
end

local paint = {}
local function _decide_paint(rec, layout, kind_icon_visible, cfg, hide_for_wo)
	if rec._target_alert then
		paint.show_text = cfg.show_targets and not hide_for_wo
		paint.show_kind_icon = false
		paint.fill_eye = false
		return paint
	end
	local fully_alerted = type(rec.progress) == "number" and rec.progress >= 0.999
	local is_suspicion  = layout == "suspicion"
	local vanilla_suspicion = is_suspicion and not A.uses_icons_mode(cfg.icon_style)
	paint.show_text      = _numeric_text_allowed(rec, cfg) and (is_suspicion or not fully_alerted) and not hide_for_wo
	paint.show_kind_icon = kind_icon_visible and not vanilla_suspicion
	paint.fill_eye       = rec.kind == "obj" or vanilla_suspicion
	return paint
end

local function _adjust_sy(base_sy, rec_kind, role, sy_offset_hint, off, m_edge, pnl_h)
	local sy = base_sy
	if rec_kind ~= "obj" and not off then sy = sy + 26 end
	if role and role.target and role.observer and not off then
		sy = sy + ((rec_kind == "obj") and 28 or -18)
		sy = math.clamp(sy, m_edge, pnl_h - m_edge)
	end
	if sy_offset_hint ~= 0 and not off then
		sy = sy + sy_offset_hint
		sy = math.clamp(sy, m_edge, pnl_h - m_edge)
	end
	return sy
end

local function _alpha_for_distance(dist)
	return math.clamp(1 - (dist - 800) / 4000, 0.75, 1)
end

local function _should_show(off, layout, has_wo_overlay)
	if off then return false end
	if layout == "suspicion" and has_wo_overlay then return false end
	return true
end

local function _hide_for_waypoint_overlay(rec, layout, has_wo, cfg)
	return rec.kind ~= "obj" and layout ~= "suspicion" and has_wo
end

local function _paint_kind_icon(item, rec, fill_color, kind_textures)
	if not (item.kind_icon and alive(item.kind_icon)) then return end
	if not (DI.WaypointOverlay and alive(rec.unit)) then
		Glyph.set_visible(item.kind_icon, false)
		return
	end
	local kt = kind_textures or A.kind_textures
	Glyph.paint_kind_bitmap(item.kind_icon, item, U.npc_kind(rec.unit), kt, fill_color)
end

local _build_question_text = Glyph.build_question_text
local _build_question_fill = Glyph.build_question_fill

local function _build_item(panel, kind, want_obj_fill, suspicion_layout, suspicion_question, target_alert, CURIOUS)
	local size      = 14
	local icon_size = WO.icon_size
	local with_eye  = kind == "obj" and not target_alert
	local with_icon = (not with_eye) and suspicion_layout and not suspicion_question
	local pnl_w, pnl_h, txt_x, txt_y, txt_align, txt_w
	if with_eye then
		pnl_w, pnl_h = size + 36, size + 4
		txt_x, txt_y, txt_align = size + 2, 2, "left"
		txt_w = pnl_w - txt_x
	elseif with_icon or suspicion_question then
		pnl_w, pnl_h = 36, icon_size + 2 + size + 4
		txt_x, txt_y, txt_align = 0, icon_size + 2, "center"
		txt_w = pnl_w
	elseif target_alert then
		pnl_w, pnl_h = 22, size + 6
		txt_x, txt_y, txt_align = 0, 1, "center"
		txt_w = pnl_w
	else
		pnl_w, pnl_h = 36, size + 4
		txt_x, txt_y, txt_align = 0, 2, "center"
		txt_w = pnl_w
	end
	local pnl = panel:panel({ w = pnl_w, h = pnl_h })
	local eye, hollow, clip, kind_icon
	if suspicion_question then
		local icon_x = (pnl_w - icon_size) * 0.5
		hollow, clip, eye = _build_question_fill(pnl, {
			hollow_name = "dp_susp_hollow", clip_name = "dp_susp_clip", filled_name = "dp_susp_filled",
			texture = A.vanilla_curious,
			size = icon_size, extra_h = 0, x = icon_x, y = 0,
			hollow_color = CURIOUS:with_alpha(0.7),
		})
	elseif with_eye then
		if want_obj_fill then
			hollow, clip, eye = _build_question_fill(pnl, {
				hollow_name = "dp_obj_hollow", clip_name = "dp_obj_clip", filled_name = "dp_obj_filled",
				size = size, extra_h = 4, x = 0, y = 0, font_size = size + 4,
				hollow_color = CURIOUS:with_alpha(0.7),
			})
		else
			eye = _build_question_text(pnl, "dp_obj_symbol", 2, size, size + 4, 0, 0, Color.white)
		end
	elseif with_icon then
		kind_icon = pnl:bitmap({
			name = "dp_obs_kind_icon",
			w = icon_size, h = icon_size, x = (pnl_w - icon_size) * 0.5, y = 0,
			layer = 2, color = Color.white, visible = false,
		})
	end
	local shadow = pnl:text({
		text = "0%", font = A.font_hud, font_size = size,
		color = Color.black:with_alpha(0.7),
		x = txt_x + 1, y = txt_y + 1, layer = 1,
		w = txt_w, align = txt_align,
	})
	local txt = pnl:text({
		text = "0%", font = A.font_hud, font_size = size,
		color = Color.white,
		x = txt_x, y = txt_y, layer = 3,
		w = txt_w, align = txt_align,
	})
	return {
		panel = pnl, eye = eye, hollow = hollow, clip = clip, kind_icon = kind_icon,
		txt = txt, shadow = shadow, kind = kind,
		size = suspicion_question and icon_size or size,
		_text_size = size,
		_with_obj_fill = want_obj_fill,
		_suspicion_layout = suspicion_layout and true or false,
		_suspicion_question = suspicion_question and true or false,
		_target_alert = target_alert and true or false,
		_kind_tex_for = nil,

		_variant = _variant(kind == "obj", want_obj_fill, suspicion_layout, suspicion_question, target_alert),
		_snap = {
			panel = _snapshot(pnl),
			eye = _snapshot(eye, with_eye),
			hollow = _snapshot(hollow, with_eye),
			clip = _snapshot(clip),
			kind_icon = _snapshot(kind_icon),
			txt = _snapshot(txt, true),
			shadow = _snapshot(shadow, true),
		},
	}
end

local function _request(key, kind, layout, cfg, CURIOUS)
	local want_alert = (kind == "obj") and layout == "target_alert"
	local want_obj_fill = (kind == "obj") and cfg.show_target_fill and not want_alert or false
	local want_suspicion = (kind ~= "obj") and (layout == "suspicion") or false
	local want_question = want_suspicion and not A.uses_icons_mode(cfg.icon_style)
	local item = H._items[key]
	if item and alive(item.panel) then
		if item._with_obj_fill ~= want_obj_fill
			or item._suspicion_layout ~= want_suspicion
			or item._suspicion_question ~= want_question
			or item._target_alert ~= want_alert then
			H.destroy(key)
		else
			return item
		end
	end
	item = _take(_variant(kind == "obj", want_obj_fill, want_suspicion, want_question, want_alert), kind)
		or _build_item(H._panel, kind, want_obj_fill, want_suspicion, want_question, want_alert, CURIOUS)
	H._items[key] = item
	return item
end

local PREWARM = {
	{ obj = false, suspicion = false, n = 8 },
	{ obj = false, suspicion = true,  n = 4 },
	{ obj = true,  suspicion = false, n = 4 },
}

function H.prewarm_step(cfg)
	if H._prewarm_done or not cfg or not (H._panel and alive(H._panel)) then return end
	local made = H._prewarmed or {}
	H._prewarmed = made
	for _, p in ipairs(PREWARM) do
		local obj_fill = p.obj and cfg.show_target_fill and true or false
		local question = p.suspicion and not A.uses_icons_mode(cfg.icon_style) or false
		local variant = _variant(p.obj, obj_fill, p.suspicion, question, false)
		if (made[variant] or 0) < p.n then
			made[variant] = (made[variant] or 0) + 1
			local item = _build_item(H._panel, p.obj and "obj" or "npc", obj_fill, p.suspicion, question, false, DI.Color.CURIOUS)
			item.panel:set_visible(false)
			local free = H._free[variant]
			if not free then
				free = {}
				H._free[variant] = free
			end
			free[#free + 1] = item
			return
		end
	end
	H._prewarm_done = true
end

local function _wo_has_overlay_for(unit)
	return WO and WO.has_overlay_for_unit and WO:has_overlay_for_unit(unit) or false
end

local tmp_dir, tmp_anchor = Vector3(), Vector3()
local ANCHOR_UP_OBJ, ANCHOR_UP = Vector3(0, 0, 35), Vector3(0, 0, 30)

local function _project_anchor(anchor, view)
	local dir = tmp_dir
	mvector3.set(dir, anchor)
	mvector3.subtract(dir, view.cam_pos)
	mvector3.normalize(dir)
	local sx, sy, off
	if mvector3.dot(view.fwd, dir) > 0 then
		local sp = view.ws:world_to_screen(view.cam, anchor)
		sx = sp.x * view.scale_x
		sy = sp.y * view.scale_y
		off = (sx < view.m_edge or sx > view.pnl_w - view.m_edge
			or sy < view.m_edge or sy > view.pnl_h - view.m_edge)
	else
		off = true
		local dx = mvector3.dot(dir, view.right)
		local dy = mvector3.dot(dir, view.up)
		sx = (dx >= 0) and (view.pnl_w - view.m_edge) or view.m_edge
		sy = view.pnl_h * 0.5 - dy * view.pnl_h * 0.4
	end
	sx = math.clamp(sx, view.m_edge, view.pnl_w - view.m_edge)
	sy = math.clamp(sy, view.m_edge, view.pnl_h - view.m_edge)
	return sx, sy, off
end

local function _paint_item(item, rec, pct, fill_color, text_color, paint, p_show, CURIOUS, kind_textures)
	local show_text = paint.show_text and (item._active_frames or 0) >= 2
	Glyph.paint_text_pair(item.txt, item.shadow, show_text, pct, text_color)

	if item.kind_icon and alive(item.kind_icon) then
		if paint.show_kind_icon then
			_paint_kind_icon(item, rec, fill_color, kind_textures)
		else
			Glyph.set_visible(item.kind_icon, false)
		end
	end

	if paint.fill_eye and item.eye then
		if item._with_obj_fill and alive(item.clip) then
			local sz = item.size
			local has_progress = type(p_show) == "number"
			local fp = has_progress and math.clamp(p_show, 0, 1) or 0
			Glyph.render_clipped_fill(item.clip, item.eye, sz + 4, 0, fp, fill_color)
			if alive(item.hollow) then
				local hollow_color = has_progress and CURIOUS or DI.Color.UNKNOWN
				local a = math.max(0, 1 - fp * 1.4)
				if item._hc_base ~= hollow_color or item._hc_a ~= a then
					item._hc = hollow_color:with_alpha(a)
					item._hc_base, item._hc_a = hollow_color, a
				end
				Glyph.set_color(item.hollow, item._hc)
			end
		else
			Glyph.set_color(item.eye, fill_color)
		end
	elseif item.eye then
		Glyph.set_visible(item.eye, false)
		Glyph.set_visible(item.hollow, false)
		Glyph.set_visible(item.clip, false)
	end
end

local view = { m_edge = 30 }
local view_rot = Rotation()
local view_fwd, view_right, view_up, view_cam_pos = Vector3(), Vector3(), Vector3(), Vector3()
local function _build_view(cam, panel, ws)
	local hud_p = panel:parent()
	local ws_p  = ws:panel()
	view.cam, view.ws = cam, ws
	if cam.m_rotation and cam.m_position then
		cam:m_rotation(view_rot)
		mrotation.y(view_rot, view_fwd)
		mrotation.x(view_rot, view_right)
		mrotation.z(view_rot, view_up)
		cam:m_position(view_cam_pos)
		view.fwd, view.right, view.up, view.cam_pos = view_fwd, view_right, view_up, view_cam_pos
	else
		local rot = cam:rotation()
		view.fwd, view.right, view.up = rot:y(), rot:x(), rot:z()
		view.cam_pos = cam:position()
	end
	view.pnl_w, view.pnl_h = hud_p:w(), hud_p:h()
	view.scale_x = view.pnl_w / math.max(1, ws_p:w())
	view.scale_y = view.pnl_h / math.max(1, ws_p:h())
	return view
end

local function _unit_anchor(unit)
	if not alive(unit) then return nil end
	local movement = unit.movement and unit:movement()
	if movement and movement.m_head_pos then
		local head = movement:m_head_pos()
		if head then return head end
	end
	return unit:position()
end

function H.place_records(records, roles, allowed, cfg, cam)
	for key in pairs(H._items) do
		if not allowed[key] then H.destroy(key) end
	end
	if not (H._panel and alive(H._panel) and cam) then return end

	if _G.DP and _G.DP._colors_dirty then
		DI.Color.refresh_from_settings()
		_G.DP._colors_dirty = false
	end
	if not next(allowed) then return end
	local CURIOUS = DI.Color.CURIOUS
	local view    = _build_view(cam, H._panel, H._ws)

	for key, rec in pairs(records) do
		if allowed[key] then
			local p_show = rec.display or rec.progress
			local phase  = rec.phase or DI.Phase.UNCOVER
			local p_text = rec.progress

			local layout
			if rec._target_alert then
				layout = "target_alert"
			elseif rec.kind == "obj" then
				layout = "obj"
			elseif phase == DI.Phase.SUSPICION then
				layout = "suspicion"
			else
				layout = "flat"
			end

			local kind_icon_visible = layout == "suspicion"
			local sy_offset = layout == "suspicion" and -24 or 0

			local item = _request(key, rec.kind, layout, cfg, CURIOUS)
			local unit = rec.unit
			local head = _unit_anchor(unit)
			item._active_frames = (item._active_frames or 0) + 1
			if not head then
				Glyph.set_visible(item.panel, false)
			else
				local anchor = tmp_anchor
				mvector3.set(anchor, head)
				mvector3.add(anchor, rec.kind == "obj" and ANCHOR_UP_OBJ or ANCHOR_UP)
				local sx, sy, off = _project_anchor(anchor, view)

				sy = _adjust_sy(sy, rec.kind, roles[unit:key()], sy_offset, off, view.m_edge, view.pnl_h)

				local has_wo  = _wo_has_overlay_for(unit)
				item._had_waypoint = item._had_waypoint or has_wo
				local visible = _should_show(off, layout, has_wo)
				if not visible then
					Glyph.set_visible(item.panel, false)
				else
					local hide_wo = _hide_for_waypoint_overlay(rec, layout, item._had_waypoint, cfg)
					local paint   = _decide_paint(rec, layout, kind_icon_visible, cfg, hide_wo)
					local pct, fill_color, text_color
					if rec._target_alert then
						pct        = "!"
						fill_color = DI.Color.ALERTED
						text_color = DI.Color.ALERTED
					elseif p_text == nil then
						pct        = "?%"
						fill_color = DI.Color.UNKNOWN
						text_color = DI.Color.UNKNOWN
					else
						pct        = DI.HudView.pct_str(phase, p_text)
						fill_color = DI.HudView.fill_color(phase, p_show or 0)
						text_color = DI.HudView.fill_color(phase, p_text)
					end
					local kt = A.kind_textures_for(cfg.icon_style)
					_paint_item(item, rec, pct, fill_color, text_color, paint, p_show, CURIOUS, kt)
					Glyph.set_visible(item.panel, true)
					Glyph.set_center(item.panel, sx, sy)
					Glyph.set_alpha(item.panel, _alpha_for_distance(mvector3.distance(anchor, view.cam_pos)))
				end
			end
		end
	end
end
