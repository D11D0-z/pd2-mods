if not rawget(_G, "ModKit") then
	dofile("mods/Fixes/lua/Mod Kit/kit.lua")
end

local M = rawget(_G, "MenuRedesign") or {}

_G.MenuRedesign = M

if M.hooked or not rawget(_G, "MenuNodeMainGui") then
	return
end

M.hooked = true

local COLOR_TEXT = Color(1, 0.66, 0.70, 0.76)
local COLOR_WHITE = Color(1, 1, 1, 1)
local COLOR_ACCENT = Color(1, 0.357, 0.553, 0.937)
local COLOR_ACCENT_HOVER = Color(1, 0.49, 0.65, 1)
local COLOR_DARK = Color(1, 0.043, 0.071, 0.133)
local COLOR_LINE = Color(1, 0.23, 0.27, 0.34)
local COLOR_DISABLED = Color(1, 0.4, 0.43, 0.48)

local PRIMARY = "crimenet"
local SECONDARY = "crimenet_offline"
local EXIT = "quit"
local MARGIN = 56

function M.enabled()
	local toggles = rawget(_G, "MainMenuToggles")
	local settings = toggles and toggles.settings

	return not settings or settings.new_layout ~= false
end

local function label(row)
	local text = row.text

	if type(text) ~= "string" then
		return nil
	end

	return utf8 and utf8.to_upper and utf8.to_upper(text) or text:upper()
end

local TEXT_MARGIN = 3

local function make_text(panel, text, font, size, color, layer)
	local t = panel:text({
		text = text,
		font = tweak_data.menu.pd2_large_font,
		font_size = size,
		color = color,
		align = "center",
		layer = layer or 2
	})
	local _, _, w, h = t:text_rect()

	t:set_size(math.ceil(w) + TEXT_MARGIN * 2, math.ceil(h))

	return t
end

local function outline(panel, color, thickness)
	local parts = {
		panel:rect({ color = color, layer = 1 }),
		panel:rect({ color = color, layer = 1 }),
		panel:rect({ color = color, layer = 1 }),
		panel:rect({ color = color, layer = 1 })
	}

	return {
		parts = parts,
		layout = function(w, h)
			parts[1]:set_shape(0, 0, w, thickness)
			parts[2]:set_shape(0, h - thickness, w, thickness)
			parts[3]:set_shape(0, 0, thickness, h)
			parts[4]:set_shape(w - thickness, 0, thickness, h)
		end,
		set_color = function(c)
			for _, p in ipairs(parts) do
				p:set_color(c)
			end
		end
	}
end

local function hit_area(root, row, x, y, w, h)
	local panel = row.gui_panel

	if not alive(panel) then
		return
	end

	panel:set_size(w, h)
	panel:set_world_left(root:world_x() + x)
	panel:set_world_top(root:world_y() + y)
end

local COLOR_PLATE = Color(1, 0.03, 0.05, 0.09)

local function make_plate(root, entry, rect)
	local plate = root:rect({
		color = COLOR_PLATE,
		alpha = 0.6,
		layer = 0,
		x = rect[1],
		y = rect[2],
		w = rect[3],
		h = rect[4]
	})
	local panel = root:panel({ x = rect[1], y = rect[2], w = rect[3], h = rect[4], layer = 1 })
	local border = outline(panel, COLOR_LINE, 1)

	border.layout(rect[3], rect[4])
	entry.plate, entry.border = plate, border
end

function M.extras()
	local list = {}
	local menu = managers.menu

	list[#list + 1] = {
		extra = true,
		text = "INSTALLED MODS",
		action = function()
			menu:open_node("blt_mods")
		end
	}

	local beardlib = rawget(_G, "BeardLib")
	local menus = beardlib and beardlib.Menus

	if menus and menus.Mods then
		local waiting = menus.Mods._waiting_for_update
		local count = type(waiting) == "table" and #waiting or 0

		list[#list + 1] = {
			extra = true,
			text = "BEARDLIB MOD MANAGER" .. (count > 0 and (" (" .. count .. ")") or ""),
			action = function()
				menus.Mods:SetEnabled(true)
			end
		}
	end

	if menus and menus.Achievement then
		list[#list + 1] = {
			extra = true,
			text = "CUSTOM ACHIEVEMENTS",
			action = function()
				menus.Achievement:SetEnabled(true)
			end
		}
	end

	return list
end

local K_BLUE = Color(1, 0.06, 0.36, 0.82)
local K_BLUE_DARK = Color(1, 0.03, 0.22, 0.55)
local K_NAVY = Color(1, 0.02, 0.035, 0.07)
local K_WHITE = Color(1, 1, 1, 1)
local K_SLANT = 0.2

function M.style()
	local toggles = rawget(_G, "MainMenuToggles")
	local settings = toggles and toggles.settings

	return settings and tonumber(settings.layout_style) or 1
end

local AA_STEPS, AA_ALPHA, AA_WIDTH = 6, 0.3, 2.2

function M.pixel()
	local res = RenderSettings and RenderSettings.resolution

	return res and res.x > 0 and managers.gui_data:full_scaled_size().w / res.x or 0.5
end

function M.smooth(parent, x, y, w, h, color, layer, build, width, steps)
	local px = M.pixel() * (width or AA_WIDTH)
	local parts, alphas = {}, {}

	steps = steps or AA_STEPS

	for k = steps, 0, -1 do
		local alpha = k == 0 and 1 or AA_ALPHA

		parts[#parts + 1] = parent:polygon({
			x = x,
			y = y,
			w = w,
			h = h,
			layer = layer or 0,
			color = color,
			alpha = alpha,
			triangles = build(k * px / steps)
		})
		alphas[#alphas + 1] = alpha
	end

	return parts, alphas
end

local function para(parent, x, y, w, h, color, layer, slant)
	local s = (slant or K_SLANT) * h
	local parts, alphas = M.smooth(parent, x, y, w + s, h, color, layer, function(d)
		return {
			Vector3(-d, h, 0), Vector3(w + d, h, 0), Vector3(w + s + d, 0, 0),
			Vector3(-d, h, 0), Vector3(w + s + d, 0, 0), Vector3(s - d, 0, 0)
		}
	end)

	return {
		parts = parts,
		shift = s,
		set_color = function(c)
			for i, p in ipairs(parts) do
				if alive(p) then
					p:set_color(c)
					p:set_alpha(alphas[i])
				end
			end
		end,
		set_alpha = function(a)
			for i, p in ipairs(parts) do
				if alive(p) then
					p:set_alpha(alphas[i] * a)
				end
			end
		end,
		set_visible = function(v)
			for _, p in ipairs(parts) do
				if alive(p) then
					p:set_visible(v)
				end
			end
		end,
		remove = function()
			for _, p in ipairs(parts) do
				if alive(p) then
					p:parent():remove(p)
				end
			end
		end
	}
end

M.skew = para

local function money_string(value, sign)
	local wallet = rawget(_G, "OffshoreWallet")

	value = math.round(value)

	if wallet and wallet.compact and value >= 1000000000 then
		return sign .. wallet.compact(value)
	end

	return managers.experience:cash_string(value, sign)
end

local CARD_ICONS = {
	offshore = "guis/textures/offshore_wallet/offshore_symbol",
	cash = "guis/textures/offshore_wallet/cash_symbol",
	coins = "guis/textures/offshore_wallet/coins_symbol"
}

function M.build_card(root, W, H, scale, left, bottom_margin)
	local font = tweak_data.menu.pd2_medium_font
	local small_font = tweak_data.menu.pd2_small_font
	scale = scale or 1.4
	local medium = math.round(tweak_data.menu.pd2_medium_font_size * scale)
	local small = math.round(tweak_data.menu.pd2_small_font_size * scale)
	local sign = managers.experience._cash_sign or "$"
	local rank = managers.experience:current_rank()
	local username = managers.network and managers.network.account and managers.network.account:username()
	local name = tostring(username or managers.blackmarket:get_preferred_character_real_name())
	local level = "LV " .. tostring(managers.experience:current_level())

	if rank > 0 then
		level = level .. " [" .. tostring(managers.experience:rank_string(rank)) .. "]"
	end

	local values = {
		{ id = "offshore", text = money_string(managers.money:offshore(), sign) },
		{ id = "cash", text = money_string(managers.money:total(), sign) }
	}

	if managers.custom_safehouse and managers.custom_safehouse:unlocked() then
		values[#values + 1] = { id = "coins", text = managers.experience:cash_string(math.floor(managers.custom_safehouse:coins()), "") }
	end

	local name_text = make_text(root, name, font, medium, K_NAVY, 8)
	local level_text = make_text(root, level, font, small + 2, K_BLUE, 8)
	local icon_size = small
	local item_gap = math.round(18 * scale)
	local icon_gap = math.round(5 * scale)
	local row_w = 0
	local row_h = small

	for i, value in ipairs(values) do
		value.label = make_text(root, value.text, small_font, small, K_NAVY, 8)
		value.icon = root:bitmap({
			texture = CARD_ICONS[value.id],
			w = icon_size,
			h = icon_size,
			color = K_BLUE,
			layer = 8
		})
		value.w = icon_size + icon_gap + value.label:w()
		row_w = row_w + value.w + (i > 1 and item_gap or 0)
		row_h = math.max(row_h, value.label:h())
	end

	local head_w = name_text:w() + 12 + level_text:w()
	local head_h = math.max(name_text:h(), level_text:h())
	local border, pad_x, pad_y, line_gap = math.round(7 * scale), math.round(20 * scale), math.round(10 * scale), math.round(4 * scale)
	local w = border + pad_x * 2 + math.max(head_w, row_w)
	local h = pad_y * 2 + head_h + line_gap + row_h
	left = left or 14
	local top = H - (bottom_margin or 30) - h
	local slant = K_SLANT
	local shift = slant * h

	para(root, left - 3, top - 3, w + 6, h + 6, K_NAVY, 1)
	para(root, left, top, border, h, K_BLUE, 2)
	para(root, left + border, top, w - border, h, K_WHITE, 2)

	local function line_left(center_y)
		return left + slant * (top + h - center_y) + border + pad_x
	end

	local head_cy = top + pad_y + head_h / 2
	local x = line_left(head_cy)

	name_text:set_left(x)
	name_text:set_center_y(head_cy)
	level_text:set_left(x + name_text:w() + 12)
	level_text:set_center_y(head_cy)

	local row_cy = top + h - pad_y - row_h / 2

	x = line_left(row_cy)

	for _, value in ipairs(values) do
		value.icon:set_left(x)
		value.icon:set_center_y(row_cy)
		value.label:set_left(x + icon_size + icon_gap)
		value.label:set_center_y(row_cy)
		x = x + value.w + item_gap
	end

	return { x = left, y = top, w = w + shift, h = h }
end

function M.build_kinetic(gui, state, root, W, H, primary, secondary, tabs, exit, compact)
	local font = tweak_data.menu.pd2_medium_font
	local medium = tweak_data.menu.pd2_medium_font_size
	local small = tweak_data.menu.pd2_small_font_size

	local full = managers.gui_data:full_scaled_size()
	local dx, dy = (full.w - W) / 2, (full.h - H) / 2
	local slab_x = W * 0.52 - K_SLANT * dy

	para(root, slab_x, -dy, full.w - dx - slab_x, full.h, K_BLUE, 0)

	local list = {}

	if primary then
		primary.height, primary.size = 56, medium + 6
		list[#list + 1] = primary
	end

	if secondary then
		secondary.height, secondary.size = 44, medium
		list[#list + 1] = secondary
	end

	for _, entry in ipairs(tabs) do
		entry.height, entry.size = compact and 30 or 36, compact and small or small + 2
		list[#list + 1] = entry
	end

	if exit then
		exit.height, exit.size = 30, small
		exit.gap = compact or nil
		list[#list + 1] = exit
	end

	local gap = compact and 6 or 8
	local total = -gap

	for _, entry in ipairs(list) do
		total = total + entry.height + gap + (entry.gap and 10 or 0)
	end

	local y = math.max((H - total) / 2 - 10, 16)
	local backdrop_left = W * 0.52

	for _, entry in ipairs(list) do
		local h = entry.height

		if entry.gap then
			y = y + 10
		end

		local left = backdrop_left + K_SLANT * (H - (y + h / 2)) + 30
		local w = (W - 20) - left - K_SLANT * h
		local b = compact and 1 or 3
		local border = para(root, left - b, y - b, w + b * 2, h + b * 2, K_NAVY, 1)
		local fill = para(root, left, y, w, h, K_NAVY, 2)
		local t = make_text(root, entry.text, font, entry.size, K_WHITE, 8)

		t:set_left(left + K_SLANT * h / 2 + 18)
		t:set_center_y(y + h / 2)

		entry.text_obj = t
		entry.rect = { left, y, w + K_SLANT * h, h }
		entry.kind = "kinetic"
		entry.apply = function(on, enabled)
			border.set_color(on and K_WHITE or K_NAVY)
			fill.set_color(on and K_WHITE or K_NAVY)
			t:set_color(not enabled and COLOR_DISABLED or on and K_BLUE_DARK or K_WHITE)
		end

		if entry.extra then
			entry.hit = root:rect({ color = K_WHITE, alpha = 0, layer = 3, x = left, y = y, w = entry.rect[3], h = h })
		end

		state.entries[#state.entries + 1] = entry
		y = y + h + gap
	end

	M.place_hits(gui)
	M.refresh(gui)

	state.card = true
end

function M.is_options(gui)
	local node = gui.node

	return node and node.parameters and node:parameters().name == "options" and true or false
end

function M.is_pause(gui)
	local node = gui.node

	return node and node.parameters and node:parameters().name == "pause" and true or false
end

function M.clear(gui)
	local state = gui._mr

	if state and alive(state.root) then
		state.root:parent():remove(state.root)
	end

	gui._mr = nil
end

function M.build(gui)
	M.clear(gui)

	local compact = M.is_options(gui) or M.is_pause(gui)

	if not M.enabled() or not alive(gui.ws) or compact and M.style() ~= 1 then
		return
	end

	local ws_panel = gui.ws:panel()
	local W, H = ws_panel:w(), ws_panel:h()
	local state_name = game_state_machine and game_state_machine:current_state_name() or ""

	if state_name:find("^ingame_") then
		ws_panel:set_layer(1000)
	end

	local root = ws_panel:panel({ name = "mr_root", layer = 40 })
	local state = { root = root, entries = {} }

	gui._mr = state

	local parent = gui:item_panel_parent()

	if alive(parent) then
		parent:set_world_left(root:world_x())
		parent:set_world_top(root:world_y())
		parent:set_size(W, H)
	end

	for _, part in ipairs({ gui._topic_text2, gui._topic_line, gui._items_bottom_line }) do
		if alive(part) then
			part:set_visible(false)
		end
	end

	local tabs, primary, secondary, exit = {}, nil, nil, nil
	local pending_gap = false
	local shown = {}

	for _, row in ipairs(gui.row_items) do
		local name = row.name
		local text = label(row)

		if alive(row.gui_panel) then
			row.gui_panel:set_alpha(0)
		end

		if alive(row.menu_unselected) then
			row.menu_unselected:set_visible(false)
		end

		if compact and row.type == "divider" then
			pending_gap = true
		elseif compact and (name == "no_sbz_account" or name == "credits") then
			pending_gap = false
		elseif compact and name == "back" then
			exit = { row = row, text = "BACK", extra = true, action = function() managers.menu:back(true) end }
		elseif text and text ~= "" and row.item:visible() and row.item:parameters().text_id then
			if name == PRIMARY then
				primary = { row = row, text = text }
			elseif name == SECONDARY then
				secondary = { row = row, text = text }
			elseif name == EXIT then
				exit = { row = row, text = text }
			elseif not row.item:parameters().no_text and name ~= "ad_dummy" then
				tabs[#tabs + 1] = { row = row, text = text, gap = pending_gap or nil }
				pending_gap = false
			end
		end
	end

	for _, entry in ipairs(tabs) do
		shown[entry.row] = true
	end

	for _, entry in pairs({ a = primary, b = secondary, c = exit }) do
		shown[entry.row] = true
	end

	-- rows this layout drops (credits etc.) must not take the selection, nothing would be highlighted
	for _, row in ipairs(gui.row_items) do
		local item = row.item

		if shown[row] then
			if item._mr_no_select then
				item.no_select, item._mr_no_select = nil, nil
			end
		elseif not item.no_select then
			item.no_select, item._mr_no_select = true, true
		end
	end

	if M.style() == 1 then
		return M.build_kinetic(gui, state, root, W, H, primary, secondary, tabs, exit, compact)
	end
	local font = tweak_data.menu.pd2_medium_font
	local small = tweak_data.menu.pd2_small_font_size
	local medium = tweak_data.menu.pd2_medium_font_size

	local x = MARGIN + 8
	local tab_y = 10

	for _, entry in ipairs(tabs) do
		local t = make_text(root, entry.text, font, small + 2, COLOR_TEXT)
		local rect = { x - 12, tab_y - 8, t:w() + 24, t:h() + 18 }

		make_plate(root, entry, rect)
		t:set_position(x, tab_y)
		entry.text_obj = t
		entry.rect = rect
		entry.kind = "tab"
		state.entries[#state.entries + 1] = entry

		if entry.extra then
			entry.hit = root:rect({ color = COLOR_WHITE, alpha = 0, layer = 3, x = rect[1], y = rect[2], w = rect[3], h = rect[4] })
		end

		x = x + t:w() + 36
	end

	if exit then
		local t = make_text(root, exit.text, font, small, COLOR_DISABLED)

		t:set_right(W - MARGIN - 8)
		t:set_top(tab_y + 1)

		local rect = { t:left() - 12, t:top() - 8, t:w() + 24, t:h() + 18 }

		make_plate(root, exit, rect)
		exit.text_obj = t
		exit.kind = "exit"
		exit.rect = rect
		state.entries[#state.entries + 1] = exit
	end

	local bottom = H - MARGIN
	local right = W - MARGIN

	if primary then
		local w, h = 230, 52
		local rect = { right - w, bottom - h, w, h }
		local box = root:rect({ color = COLOR_ACCENT, layer = 1, x = rect[1], y = rect[2], w = w, h = h })
		local t = make_text(root, primary.text, font, medium, COLOR_DARK)

		make_plate(root, primary, { rect[1] - 3, rect[2] - 3, w + 6, h + 6 })
		t:set_center(box:center())
		primary.box, primary.text_obj, primary.kind = box, t, "primary"
		primary.rect = rect
		state.entries[#state.entries + 1] = primary
		right = right - w - 16
	end

	if secondary then
		local w, h = 190, 52
		local rect = { right - w, bottom - h, w, h }

		make_plate(root, secondary, rect)

		local t = make_text(root, secondary.text, font, small + 2, COLOR_TEXT)

		t:set_center(rect[1] + w / 2, rect[2] + h / 2)
		secondary.text_obj, secondary.kind = t, "secondary"
		secondary.rect = rect
		state.entries[#state.entries + 1] = secondary
	end

	M.place_hits(gui)
	M.refresh(gui)
end

function M.place_hits(gui)
	local state = gui._mr

	if not state or not alive(state.root) then
		return
	end

	local parent = gui:item_panel_parent()

	if alive(parent) then
		parent:set_world_left(state.root:world_x())
		parent:set_world_top(state.root:world_y())
		parent:set_size(state.root:w(), state.root:h())
	end

	local placed = {}

	for _, entry in ipairs(state.entries) do
		if entry.row then
			local r = entry.rect

			placed[entry.row] = true
			hit_area(state.root, entry.row, r[1], r[2], r[3], r[4])
		end
	end

	for _, row in ipairs(gui.row_items) do
		if not placed[row] and alive(row.gui_panel) then
			row.gui_panel:set_size(0, 0)
			row.gui_panel:set_position(-1000, -1000)
		end
	end
end

local function apply_entry(entry, on, enabled)
	if entry.apply then
		entry.apply(on, enabled)
	elseif entry.kind == "primary" then
		entry.box:set_color(on and COLOR_ACCENT_HOVER or COLOR_ACCENT)
		entry.border.set_color(on and COLOR_WHITE or COLOR_ACCENT)
	else
		local color = not enabled and COLOR_DISABLED or on and COLOR_WHITE or COLOR_TEXT

		if entry.kind == "exit" and enabled then
			color = on and COLOR_WHITE or COLOR_DISABLED
		end

		entry.text_obj:set_color(color)
		entry.border.set_color(on and COLOR_WHITE or COLOR_LINE)
		entry.plate:set_alpha(on and 0.8 or 0.6)
	end
end

function M.pad_active()
	local sis = rawget(_G, "SeamlessInputSwitch")

	return (sis and sis.active_family == "gamepad") or not managers.menu:is_pc_controller()
end

function M.refresh(gui)
	local state = gui._mr

	if not state or not alive(state.root) then
		return
	end

	local marker = gui._marker_data and gui._marker_data.marker

	if alive(marker) then
		marker:set_visible(false)
	end

	local menu = managers.menu and managers.menu:active_menu()
	local selected = menu and menu.logic and menu.logic:selected_item()
	local name = selected and selected:name()

	if state.last_sel and name and name ~= state.last_sel and not state.hover then
		state.kbd = true
	end

	state.last_sel = name or false

	if not state.hover and M.pad_active() then
		state.kbd = true
	end

	for _, entry in ipairs(state.entries) do
		local on = state.hover == entry or state.kbd and entry.row and entry.row.name == name or false
		local enabled = not entry.row or entry.row.item:enabled()

		if entry.last_on ~= on or entry.last_enabled ~= enabled then
			entry.last_on, entry.last_enabled = on, enabled
			apply_entry(entry, on, enabled)
		end
	end
end

local BG_UNITS = {
	"units/menu/menu_scene/menu_cylinder",
	"units/menu/menu_scene/menu_cylinder_pattern",
	"units/menu/menu_scene/menu_smokecylinder1",
	"units/menu/menu_scene/menu_smokecylinder2",
	"units/menu/menu_scene/menu_smokecylinder3"
}

local function is_back_label(value)
	-- Seamless Input Switch swaps [ESC] for a pad button in this label
	return value:find("[ESC]", 1, true) or value == managers.localization:to_upper_text("menu_back")
end

local function hide_back_legend(panel, depth, all)
	for _, child in ipairs(panel:children()) do
		if child.text and child.set_text then
			local value = child:text()

			if type(value) == "string" and is_back_label(value) then
				if all or child:layer() < 0 or child:alpha() < 0.9 then
					child:set_visible(false)
				else
					child:set_color(K_WHITE)
				end
			end
		elseif child.children and depth < 3 and child:name() ~= "mr_root" and child:name() ~= "mr_card_root" and child:name() ~= "mr_inv" then
			hide_back_legend(child, depth + 1, all)
		end
	end
end

function M.remove_card()
	local root = M.card_root

	M.card_root = nil

	if alive(root) and alive(root:parent()) then
		root:parent():remove(root)
	end
end

local function install_profile_hook()
	if M.profile_hooked or not rawget(_G, "MenuComponentManager") then
		return
	end

	M.profile_hooked = true

	Hooks:PostHook(MenuComponentManager, "create_player_profile_gui", "MenuRedesign_profile", function(self)
		M.remove_card()

		local profile = self._player_profile_gui

		if profile and alive(profile._panel) and M.enabled() and M.style() == 1 and alive(self._ws) then
			profile._panel:set_visible(false)
			M.profile_hidden = true

			local parent = self._ws:panel()
			local root = parent:panel({ name = "mr_card_root", layer = profile._panel:layer() })

			M.card_root = root

			local ok, err = coroutine.resume(coroutine.create(M.build_card), root, parent:w(), parent:h())

			if not ok and log then
				log("[MenuRedesign] card: " .. tostring(err))
			end
		end
	end)

	Hooks:PostHook(MenuComponentManager, "close_player_profile_gui", "MenuRedesign_profile_close", function()
		M.remove_card()
	end)
end

local function guard(fn, gui)
	local ok, err = coroutine.resume(coroutine.create(fn), gui)

	if not ok and log then
		log("[MenuRedesign] " .. tostring(err))
	end
end

local function install_inventory_hook()
	if M.inventory_hooked or not rawget(_G, "PlayerInventoryGui") then
		return
	end

	M.inventory_hooked = true

	dofile("mods/UI Changes/Menu Redesign/lua/inventory.lua")
end

function M.is_sub(gui)
	if getmetatable(gui) ~= MenuNodeGui then
		return false
	end

	local menu = managers.menu and managers.menu:active_menu()
	local stack = menu and menu.logic and menu.logic._node_stack
	local found = false

	for _, node in ipairs(stack or {}) do
		if found and node == gui.node then
			return true
		end

		found = found or node:parameters().name == "options"
	end

	return false
end

local SLIDER_ON = Color(1, 0.78, 0.86, 0.98)
local SLIDER_OFF = Color(1, 0.09, 0.17, 0.32)
local SUB_PARTS = { "gui_text", "gui_title", "gui_option", "gui_icon", "gui_slider_text", "choice_text", "arrow_left", "arrow_right", "current_of_total" }

local function flatten_blend(panel)
	for _, child in ipairs(panel:children()) do
		if child.children then
			flatten_blend(child)
		elseif child.set_blend_mode then
			child:set_blend_mode("normal")
		end
	end
end

local function visible_span(panel, span)
	for _, child in ipairs(panel:children()) do
		if child:visible() and child:alpha() > 0 then
			if child.children then
				visible_span(child, span)
			elseif child:w() > 0 and not child.set_gradient_points and (not child.color or child:color().alpha > 0) then
				local x, w = child:world_left(), child:w()

				if child.text_rect and child:text() ~= "" then
					local tx, _, tw = child:text_rect()

					x, w = tx, tw
				end

				span[1] = math.min(span[1], x)
				span[2] = math.max(span[2], x + w)
			end
		end
	end
end

function M.paint_row(gui, row)
	local state = gui._mrs
	local strip = state and state.strips[row]

	if not strip or not row.item then
		return
	end

	local on = row.highlighted and true or false
	local color = not row.item:enabled() and COLOR_DISABLED or on and K_BLUE_DARK or K_WHITE

	for _, key in ipairs(SUB_PARTS) do
		local part = row[key]

		if alive(part) and part.set_color then
			part:set_color(color)
		end
	end

	if alive(row.gui_panel) and row.gui_panel.set_text then
		row.gui_panel:set_color(color)
	end

	if alive(row.gui_slider_gfx) then
		local fill = on and SLIDER_ON or SLIDER_OFF

		row.gui_slider_gfx:set_gradient_points({ 0, fill, 1, fill })
	end

	strip.set_color(on and K_WHITE or K_NAVY)

	if strip.corner then
		strip.set_visible(on)
	end
end

local function is_corner(row)
	return row.item and row.item:parameters().pd2_corner and alive(row.gui_text) and true or false
end

-- BACK [ESC] sits outside the list, so its strip hangs on the root and only shows while selected
local function corner_strip(root, text)
	local pad, w, h = 14, text:w(), text:h()
	local x = text:world_left() - root:world_x() - pad - K_SLANT * h / 2
	local strip = para(root, x, text:world_top() - root:world_y(), w + pad * 2, h, K_WHITE, 1)

	strip.corner = true
	text:set_blend_mode("normal")

	return strip
end

function M.paint_corners(gui)
	for row, strip in pairs(gui._mrs.strips) do
		if strip.corner then
			M.paint_row(gui, row)
		end
	end
end

function M.layout_sub(gui)
	local state = gui._mrs
	local panel = gui.item_panel

	if not state or not alive(panel) or not alive(state.root) then
		return
	end

	for _, strip in pairs(state.strips) do
		strip.remove()
	end

	state.strips = {}
	state.slab:clear()

	local span = { math.huge, -math.huge }
	local rows = {}

	for _, row in ipairs(gui.row_items) do
		if is_corner(row) then
			state.strips[row] = corner_strip(state.root, row.gui_text)
			M.paint_row(gui, row)
		elseif row.type ~= "divider" and alive(row.gui_panel) and row.gui_panel:visible() then
			rows[#rows + 1] = row

			if row.gui_panel.children then
				visible_span(row.gui_panel, span)
			else
				span[1] = math.min(span[1], row.gui_panel:world_left())
				span[2] = math.max(span[2], row.gui_panel:world_right())
			end
		end
	end

	if #rows == 0 then
		return
	end

	local pad = 18
	local left = span[1] - panel:world_x() - pad
	local layer = gui.layers.items - 3

	for _, row in ipairs(rows) do
		local h = row.gui_panel:h() - 3
		local w = math.min(span[2] + pad, panel:world_right() - K_SLANT * h) - panel:world_x() - left

		state.strips[row] = para(panel, left, row.gui_panel:y() + 1.5, w, h, K_NAVY, layer)
		M.paint_row(gui, row)
	end

	local root = state.root
	local full = managers.gui_data:full_scaled_size()
	local W, H = root:w(), root:h()
	local dx, dy = (full.w - W) / 2, (full.h - H) / 2
	local slab_x = W * 0.52 - K_SLANT * dy

	para(state.slab, slab_x, -dy, full.w - dx - slab_x, full.h, K_BLUE, 0)
	M.clip_sub(gui)
end

function M.clip_sub(gui)
	local state = gui._mrs
	local parent = gui._item_panel_parent

	if not state or not alive(parent) then
		return
	end

	local top, bottom = parent:world_top(), parent:world_bottom()

	for row, strip in pairs(state.strips) do
		local panel = row.gui_panel
		local inside = alive(panel) and panel:visible() and panel:world_top() >= top - 1 and panel:world_bottom() <= bottom + 1

		if not strip.corner then
			strip.set_visible(inside or false)
		end
	end
end

function M.build_sub(gui)
	if gui._mrs and alive(gui._mrs.root) then
		gui._mrs.root:parent():remove(gui._mrs.root)
	end

	gui._mrs = nil

	if not M.enabled() or M.style() ~= 1 or not alive(gui.ws) or not alive(gui.item_panel) then
		return
	end

	local ws_panel = gui.ws:panel()
	local root = ws_panel:panel({ name = "mrs_root", layer = gui.layers.first - 3 })

	gui._mrs = {
		root = root,
		slab = root:panel({ layer = 0 }),
		strips = {}
	}

	for _, row in ipairs(gui.row_items) do
		if alive(row.gui_panel) and row.gui_panel.children then
			flatten_blend(row.gui_panel)
		elseif alive(row.gui_panel) and row.gui_panel.set_blend_mode then
			row.gui_panel:set_blend_mode("normal")
		end

		if row.item and row.item.set_slider_color then
			row.item:set_slider_color(K_BLUE)
			row.item:set_slider_highlighted_color(K_BLUE)
		end
	end

	M.layout_sub(gui)
end

local function guard_row(fn, gui, row)
	local ok, err = coroutine.resume(coroutine.create(fn), gui, row)

	if not ok and log then
		log("[MenuRedesign] sub: " .. tostring(err))
	end
end

Hooks:PostHook(MenuNodeGui, "_set_item_positions", "MenuRedesign_sub_layout", function(self)
	if self._mrs then
		guard_row(M.layout_sub, self)
	end
end)

Hooks:PostHook(MenuNodeGui, "scroll_update", "MenuRedesign_sub_scroll", function(self)
	if self._mrs then
		M.clip_sub(self)
	end
end)

Hooks:PostHook(MenuNodeGui, "_highlight_row_item", "MenuRedesign_sub_highlight", function(self, row)
	if self._mrs and row then
		guard_row(M.paint_row, self, row)
	end
end)

Hooks:PostHook(MenuNodeGui, "_fade_row_item", "MenuRedesign_sub_fade", function(self, row)
	if self._mrs and row then
		guard_row(M.paint_row, self, row)
	end
end)

Hooks:PostHook(MenuNodeGui, "reload_item", "MenuRedesign_sub_reload", function(self, item)
	if self._mrs and item then
		guard_row(M.paint_row, self, self:row_item(item))
	end
end)

Hooks:PostHook(MenuNodeGui, "_align_marker", "MenuRedesign_sub_marker", function(self)
	if self._mrs and self._marker_data and alive(self._marker_data.marker) then
		self._marker_data.marker:hide()
	end
end)

Hooks:PostHook(MenuNodeMainGui, "_setup_item_rows", "MenuRedesign_build", function(self)
	guard(M.build, self)
end)

Hooks:PostHook(MenuNodeGui, "_setup_item_rows", "MenuRedesign_build_options", function(self)
	if M.is_options(self) or M.is_pause(self) then
		guard(M.build, self)
	elseif M.is_sub(self) then
		guard(M.build_sub, self)
	end
end)

Hooks:PostHook(MenuNodeGui, "_set_item_positions", "MenuRedesign_hits_options", function(self)
	if self._mr then
		guard(M.place_hits, self)
	end
end)

Hooks:PostHook(MenuNodeGui, "_align_marker", "MenuRedesign_marker_options", function(self)
	if self._mr and self._marker_data and alive(self._marker_data.marker) then
		self._marker_data.marker:hide()
	end
end)

Hooks:PostHook(MenuNodeGui, "_highlight_row_item", "MenuRedesign_highlight_options", function(self)
	if self._mr then
		guard(M.refresh, self)
	end
end)

Hooks:PostHook(MenuNodeMainGui, "_set_item_positions", "MenuRedesign_hits", function(self)
	guard(M.place_hits, self)
end)

Hooks:PostHook(MenuNodeMainGui, "_align_marker", "MenuRedesign_marker", function(self)
	if self._mr and self._marker_data and alive(self._marker_data.marker) then
		self._marker_data.marker:hide()
	end
end)

Hooks:PostHook(MenuNodeMainGui, "_highlight_row_item", "MenuRedesign_highlight", function(self)
	if self._mr then
		guard(M.refresh, self)
	end
end)

local function active_gui()
	local menu = managers.menu and managers.menu:active_menu()
	local renderer = menu and menu.renderer

	return renderer and renderer.active_node_gui and renderer:active_node_gui()
end

local BLOCKING_MENUS = { "Mods", "Achievement" }
local LEFT_BUTTON = Idstring("0")

local function blocked()
	local beardlib = rawget(_G, "BeardLib")
	local menus = beardlib and beardlib.Menus

	if not menus then
		return false
	end

	for i = 1, #BLOCKING_MENUS do
		local entry = menus[BLOCKING_MENUS[i]]
		local menu = entry and entry._menu

		if menu and menu._enabled then
			return true
		end
	end

	return false
end

local function install_input()
	if M.input_hooked or not rawget(_G, "MenuInput") then
		return
	end

	M.input_hooked = true

	Hooks:PostHook(MenuInput, "mouse_moved", "MenuRedesign_mouse_moved", function(self, o, x, y, mouse_ws)
		local gui = active_gui()
		local state = gui and gui._mr

		if not state or blocked() then
			return
		end

		-- MenuInput:update calls this every frame without a workspace; a parked cursor must not beat the pad
		if not mouse_ws and M.pad_active() then
			state.hover = nil

			return
		end

		local mx, my = self:_modified_mouse_pos(x, y)
		local hover

		for _, entry in ipairs(state.entries) do
			local r = entry.rect

			if r and mx >= r[1] and mx <= r[1] + r[3] and my >= r[2] and my <= r[2] + r[4] then
				hover = entry
			end
		end

		state.hover = hover
		state.kbd = false

		if hover and hover.extra then
			managers.mouse_pointer:set_pointer_image("link")
		end
	end)

	Hooks:PostHook(MenuInput, "mouse_pressed", "MenuRedesign_mouse_pressed", function(self, o, button, x, y)
		local gui = active_gui()
		local state = gui and gui._mr

		if not state or blocked() or button ~= LEFT_BUTTON then
			return
		end

		local mx, my = self:_modified_mouse_pos(x, y)

		for _, entry in ipairs(state.entries) do
			if entry.extra and alive(entry.hit) and entry.hit:inside(mx, my) then
				local ok, err = coroutine.resume(coroutine.create(entry.action))

				if not ok and log then
					log("[MenuRedesign] " .. tostring(err))
				end

				return
			end
		end
	end)
end

local function lobby_panels()
	local comp = managers.menu_component
	local list = {}

	if comp then
		for _, gui in ipairs({ comp._contract_gui, comp._mission_briefing_gui, comp._ingame_contract_gui }) do
			for _, key in ipairs({ "_panel", "_fullscreen_panel" }) do
				if gui and alive(gui[key]) then
					list[#list + 1] = gui[key]
				end
			end
		end
	end

	return list
end

local function cover_lobby(on)
	if on then
		M.covered = M.covered or {}

		for _, panel in ipairs(lobby_panels()) do
			if panel:visible() then
				panel:set_visible(false)
				M.covered[#M.covered + 1] = panel
			end
		end
	elseif M.covered then
		for _, panel in ipairs(M.covered) do
			if alive(panel) then
				panel:set_visible(true)
			end
		end

		M.covered = nil
	end
end

local function place_saving()
	local savefile = managers.savefile
	local script = savefile and savefile._gui_script
	local data = managers.gui_data
	local panel = script and script.panel

	if not panel or not data or not alive(panel) then
		return
	end

	local full, safe = data:full_scaled_size(), data:safe_scaled_size()
	local key = full.w .. "x" .. full.h .. "/" .. safe.w .. "x" .. safe.h

	if M.save_key ~= key or M.save_panel ~= panel then
		M.save_key, M.save_panel = key, panel
		panel:set_position(-(full.w - safe.w) / 2, (full.h - safe.h) / 2 - 16)
	end
end

local function refresh_tick()
	place_saving()

	local menu = managers.menu and managers.menu:active_menu()

	if not menu and not rawget(_G, "MenuSetup") then
		cover_lobby(false)

		return
	end

	install_input()
	install_profile_hook()
	install_inventory_hook()

	local renderer = menu and menu.renderer
	local gui = active_gui()
	local mine = gui and gui._mr and true or false
	local bottom = renderer and renderer._bottom_text

	if alive(bottom) then
		if mine or gui and gui._mrs then
			bottom:set_visible(false)
			M.bottom_hidden = true
		elseif M.bottom_hidden then
			bottom:set_visible(true)
			M.bottom_hidden = false
		end
	end

	local profile = managers.menu_component and managers.menu_component._player_profile_gui
	local card = mine and gui._mr.card

	local styled = M.enabled() and M.style() == 1
	local inventory = managers.menu_component and managers.menu_component._player_inventory_gui

	cover_lobby((mine and M.is_options(gui) or gui and gui._mrs) and true or false)

	M.tick_n = (M.tick_n or 0) + 1

	local slow = M.tick_n % 4 == 0 or gui ~= M.last_gui or inventory ~= M.last_inventory

	M.last_gui, M.last_inventory = gui, inventory

	if profile and alive(profile._panel) and styled then
		profile._panel:set_visible(false)
		M.profile_hidden = true

		if not alive(M.card_root) and managers.menu_component._ws and os.clock() > (M.card_retry or 0) then
			M.card_retry = os.clock() + 2
			managers.menu_component:refresh_player_profile_gui()
		end
	elseif not styled and M.profile_hidden and profile and alive(profile._panel) then
		M.remove_card()
		profile._panel:set_visible(true)
		M.profile_hidden = false
	end

	local full_ws = managers.menu_component and managers.menu_component._fullscreen_ws

	if slow and styled and full_ws then
		local ok, err = coroutine.resume(coroutine.create(hide_back_legend), full_ws:panel(), 0, false)

		if not ok and log and not M.full_err then
			M.full_err = true
			log("[MenuRedesign] fullscreen legend: " .. tostring(err))
		end
	end

	if inventory and alive(inventory._panel) and M.inv_tick then
		local ok, err = coroutine.resume(coroutine.create(M.inv_tick), inventory)

		if not ok and log and err ~= M.inv_err then
			M.inv_err = err
			log("[MenuRedesign] inventory: " .. tostring(err))
		end
	end

	local scene = managers.menu_scene

	if scene and alive(scene._bg_unit) then
		if styled then
			if (not M.bg_units or not alive(M.bg_units[1])) and os.clock() >= (M.bg_retry or 0) then
				M.bg_retry = os.clock() + 2

				local names = {}

				for _, path in ipairs(BG_UNITS) do
					names[Idstring(path):key()] = true
				end

				M.bg_units = {}

				for _, unit in ipairs(World:find_units_quick("all")) do
					if names[unit:name():key()] then
						M.bg_units[#M.bg_units + 1] = unit
						unit:set_visible(false)
					end
				end
			end
		elseif M.bg_units then
			for _, unit in ipairs(M.bg_units) do
				if alive(unit) then
					unit:set_visible(true)
				end
			end

			M.bg_units = nil
		end
	end

	if card and alive(gui._legends_panel) then
		gui._legends_panel:set_visible(false)
	end

	if slow and gui and alive(gui.ws) and (card or styled) then
		local ok, err = coroutine.resume(coroutine.create(hide_back_legend), gui.ws:panel(), 0, card and M.is_options(gui))

		if not ok and log and not M.legend_err then
			M.legend_err = true
			log("[MenuRedesign] legend: " .. tostring(err))
		end

		-- the legend pass paints BACK white, put the selected color back
		if gui._mrs then
			M.paint_corners(gui)
		end
	end

	if card and alive(gui._version_string) then
		gui._version_string:set_visible(false)
	end

	if mine and alive(gui._mr.root) then
		gui._mr.root:set_visible(not blocked())
	end

	if mine then
		local comp = managers.menu_component and managers.menu_component._blt_notifications

		if comp then
			comp._enabled = false

			if alive(comp._panel) then
				comp._panel:set_visible(false)
			end

			if alive(comp._beardlib_panel) then
				comp._beardlib_panel:set_visible(false)
			end
		end

		if slow then
			M.place_hits(gui)
		end

		M.refresh(gui)
	end
end

ModKit.every("MenuRedesign_refresh", 0.05, function()
	local ok, err = coroutine.resume(coroutine.create(refresh_tick))

	if not ok and log and err ~= M.last_err then
		M.last_err = err
		log("[MenuRedesign] tick: " .. tostring(err))
	end
end, "menu game paused")

local reposition_original = MenuNodeMainGui._reposition_items

function MenuNodeMainGui:_reposition_items(...)
	if self._mr then
		return
	end

	return reposition_original(self, ...)
end

local reposition_original_node = MenuNodeGui._reposition_items

function MenuNodeGui:_reposition_items(...)
	if self._mr then
		return
	end

	return reposition_original_node(self, ...)
end
