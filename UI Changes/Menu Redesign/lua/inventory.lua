local M = rawget(_G, "MenuRedesign")

if not M or M.inv_loaded or not rawget(_G, "PlayerInventoryGui") then
	return
end

M.inv_loaded = true

local BLUE = Color(1, 0.059, 0.361, 0.82)
local NAVY = Color(1, 0.02, 0.035, 0.071)
local WHITE = Color(1, 1, 1, 1)
local DARK = Color(1, 0.031, 0.22, 0.549)
local LABEL = Color(1, 0.56, 0.7, 1)
local LABEL_ON = Color(1, 0.059, 0.361, 0.82)
local PALE = Color(1, 0.81, 0.88, 1)
local MUTED = Color(1, 0.66, 0.7, 0.76)
local DIM = Color(1, 0.4, 0.43, 0.48)
local HOVER = Color(1, 0.075, 0.13, 0.24)
local GREEN = Color(1, 0.49, 0.85, 0.57)
local RED = Color(1, 1, 0.54, 0.4)
local SLANT = 0.17

local Shape = {}

Shape.__index = Shape

function Shape:set_color(color)
	for i, part in ipairs(self.parts) do
		if alive(part) then
			part:set_color(color)
			part:set_alpha(self.alphas[i])
		end
	end
end

local function parallelogram(w, h, mirror, d)
	local s = SLANT * h

	if mirror then
		return {
			Vector3(s - d, h, 0), Vector3(w + d, h, 0), Vector3(w - s + d, 0, 0),
			Vector3(s - d, h, 0), Vector3(w - s + d, 0, 0), Vector3(-d, 0, 0)
		}
	end

	return {
		Vector3(-d, h, 0), Vector3(w - s + d, h, 0), Vector3(w + d, 0, 0),
		Vector3(-d, h, 0), Vector3(w + d, 0, 0), Vector3(s - d, 0, 0)
	}
end

local function disc(r, d, inset)
	local tris = {}
	local n = 96
	local R = r + d - (inset or 0)

	for i = 0, n - 1 do
		local a1, a2 = i / n * 360, (i + 1) / n * 360

		tris[#tris + 1] = Vector3(r, r, 0)
		tris[#tris + 1] = Vector3(r + math.cos(a1) * R, r + math.sin(a1) * R, 0)
		tris[#tris + 1] = Vector3(r + math.cos(a2) * R, r + math.sin(a2) * R, 0)
	end

	return tris
end

local function smooth(parent, x, y, w, h, color, layer, build, width, steps)
	local parts, alphas = M.smooth(parent, x, y, w, h, color, layer or 1, build, width, steps)

	return setmetatable({ parts = parts, alphas = alphas }, Shape)
end

local function poly(parent, x, y, w, h, color, layer, mirror)
	return smooth(parent, x, y, w, h, color, layer, function(d)
		return parallelogram(w, h, mirror, d)
	end)
end

local function circle(parent, cx, cy, r, color, layer)
	return smooth(parent, cx - r, cy - r, r * 2, r * 2, color, layer, function(d)
		return disc(r, d, 1.5 * M.pixel())
	end, 3, 7)
end

local function upper(s)
	s = tostring(s or "")

	return utf8 and utf8.to_upper and utf8.to_upper(s) or s:upper()
end

local function text(parent, str, size, color, bold, layer)
	local t = parent:text({
		text = str,
		font = bold and tweak_data.menu.pd2_large_font or tweak_data.menu.pd2_medium_font,
		font_size = size,
		color = color,
		layer = layer or 5,
		align = "center",
		vertical = "center"
	})
	local _, _, w, h = t:text_rect()

	t:set_size(math.ceil(w) + 8, math.ceil(h) + 6)

	return t
end

local function set_text(t, str, max_w, size)
	t:set_font_size(size)
	t:set_text(str)

	local _, _, w, h = t:text_rect()

	while max_w and w > max_w and size > 8 do
		size = size - 1
		t:set_font_size(size)
		_, _, w, h = t:text_rect()
	end

	t:set_size(math.ceil(w) + 8, math.ceil(h) + 6)
end

local function loadout_names()
	local data = managers.blackmarket:player_loadout_data(true)
	local function name(entry)
		return entry and upper(entry.info_text) or ""
	end
	local function mods(entry)
		local n = 0

		for _, icon in ipairs(entry and entry.info_icons or {}) do
			if icon.equipped and not icon.weapon_skin_bonus then
				n = n + 1
			end
		end

		return n > 0 and (n .. " MODS") or ""
	end
	local outfit = data.outfit or {}
	local deployable = data.deployable or {}
	local function tex(entry)
		if not entry then
			return nil
		end

		if entry.item_texture then
			return { entry.item_texture }
		end

		if entry.dual_texture_1 then
			return { entry.dual_texture_1, entry.dual_texture_2 }
		end
	end

	return {
		icons = {
			primary = tex(data.primary),
			secondary = tex(data.secondary),
			throwable = tex(data.grenade),
			melee = tex(data.melee_weapon),
			character = tex(data.character),
			mask = tex(data.mask),
			armor = tex(outfit.armor or data.armor),
			player_style = tex(outfit.player_style),
			deployable = tex(deployable),
			deployable_secondary = tex(deployable.secondary)
		},
		primary = name(data.primary),
		primary_mods = mods(data.primary),
		secondary = name(data.secondary),
		secondary_mods = mods(data.secondary),
		throwable = name(data.grenade),
		melee = name(data.melee_weapon),
		character = name(data.character),
		mask = name(data.mask),
		armor = name(outfit.armor or data.armor),
		player_style = outfit.player_style and name(outfit.player_style) or nil,
		deployable = name(deployable.primary or deployable),
		deployable_secondary = deployable.secondary and name(deployable.secondary) or nil
	}
end

local function skills_line()
	local parts = {}

	for _, page in ipairs(tweak_data.skilltree.skill_pages_order or {}) do
		parts[#parts + 1] = tostring(managers.skilltree:points_spent_in_skilltree(page))
	end

	return table.concat(parts, " · ")
end

local function perk_name()
	local current = managers.skilltree:get_specialization_value("current_specialization")
	local data = tweak_data.skilltree.specializations[current]

	return data and upper(managers.localization:text(data.name_id)) or ""
end

local function shown_profile()
	local mp = managers.multi_profile
	local lsd = rawget(_G, "LoadoutSwitchDebounce")

	return lsd and lsd.pending or mp:current_profile_index()
end

local function profile_line()
	local index = shown_profile()

	return "PROFILE " .. tostring(index) .. " · " .. upper(managers.multi_profile:profile_name(index))
end

local WEAPONS = {
	{ label = "PRIMARY", boxes = { "primary" }, key = "primary", sub = "primary_mods" },
	{ label = "SECONDARY", boxes = { "secondary" }, key = "secondary", sub = "secondary_mods" },
	{ label = "THROWABLE", boxes = { "throwable" }, key = "throwable" },
	{ label = "MELEE", boxes = { "melee" }, key = "melee" },
	{ label = "EQUIPMENT", boxes = { "deployable_primary", "deployable_secondary" }, parent = "deployable", key = "deployable", key2 = "deployable_secondary", single = true }
}

local GEAR = {
	{ label = "CHARACTER", boxes = { "character" }, key = "character" },
	{ label = "MASK", boxes = { "mask" }, key = "mask" },
	{ label = "ARMOR", boxes = { "outfit_player_style", "outfit_armor" }, parent = "armor", key = "player_style", key2 = "armor", single = true }
}

local TABS = {
	{ label = "LOADOUT" },
	{ label = "CREW", box = "crew" }
}

local STATS = {
	{ id = "armor", label = "ARMOR" },
	{ id = "health", label = "HEALTH" },
	{ id = "concealment", label = "CONCEAL" },
	{ id = "movement", label = "SPEED" },
	{ id = "dodge", label = "DODGE" },
	{ id = "crit", label = "CRIT" },
	{ id = "damage_shake", label = "STEADY" },
	{ id = "stamina", label = "STAMINA" }
}

local function make_slot(st, root, s, x, y, w, h, def, mirror)
	local slot = { def = def, mirror = mirror, rect = { x, y, w, h } }

	slot.bg = poly(root, x, y, w, h, NAVY, 2, mirror)
	slot.label = text(root, def.label, math.round(16 * s), LABEL)
	slot.name = text(root, "", math.round(30 * s), WHITE, true)
	slot.icons = root:panel({ layer = 4 })
	st.slots[#st.slots + 1] = slot

	return slot
end

local function layout_slot(slot, s)
	local x, y, w, h = unpack(slot.rect)
	local pad = 30 * s
	local count = #(slot.textures or {})
	local each = slot.def.sub and 150 * s or 64 * s
	local icon_w = count > 0 and math.min(each * count + 8 * s * (count - 1), 200 * s) or 0
	local icon_h = h - 16 * s
	local inner = w - pad * 2 - SLANT * h - (icon_w > 0 and icon_w + 16 * s or 0)

	set_text(slot.label, slot.label_text or slot.def.label, nil, math.round(16 * s))
	set_text(slot.name, slot.name_text or "", inner, math.round(30 * s))

	local block_h = slot.label:h() + slot.name:h()
	local top = y + (h - block_h) / 2

	if slot.mirror then
		slot.label:set_right(x + w - pad)
		slot.name:set_right(x + w - pad)
		slot.icons:set_shape(x + pad + SLANT * h / 2, y + 8 * s, icon_w, icon_h)
	else
		slot.label:set_left(x + pad + SLANT * h / 2)
		slot.name:set_left(x + pad + SLANT * h / 2)
		slot.icons:set_shape(x + w - pad - SLANT * h / 2 - icon_w, y + 8 * s, icon_w, icon_h)
	end

	slot.label:set_top(top)
	slot.name:set_top(slot.label:bottom())
end

local function fit_icon(panel, bitmap, x, w, h)
	local tw, th = bitmap:texture_width(), bitmap:texture_height()

	if tw <= 0 or th <= 0 then
		bitmap:set_shape(x, 0, w, h)

		return
	end

	local scale = math.min(w / tw, h / th)

	bitmap:set_size(tw * scale, th * scale)
	bitmap:set_center(x + w / 2, h / 2)
end

local function release_slot(slot)
	for _, req in ipairs(slot.requests or {}) do
		managers.menu_component:unretrieve_texture(req[1], req[2])
	end

	slot.requests = {}
end

local function load_icons(st, slot)
	slot.gen = (slot.gen or 0) + 1

	local gen = slot.gen
	local panel = slot.icons

	panel:clear()
	release_slot(slot)
	slot.bitmaps = {}

	local textures = slot.textures or {}
	local count = #textures
	local gap = 8 * st.s

	for i, path in ipairs(textures) do
		local function done(texture_ids)
			if slot.gen ~= gen or not alive(panel) then
				return
			end

			local each = (panel:w() - gap * (count - 1)) / count
			local bitmap = panel:bitmap({ texture = texture_ids, color = slot.on and DARK or WHITE, layer = 1 })

			fit_icon(panel, bitmap, (i - 1) * (each + gap), each, panel:h())
			slot.bitmaps[#slot.bitmaps + 1] = bitmap
		end

		local index = managers.menu_component:request_texture(path, done)

		if index then
			slot.requests[#slot.requests + 1] = { path, index }
		end
	end
end

local function release_icons(st)
	for _, slot in ipairs(st.slots or {}) do
		slot.gen = (slot.gen or 0) + 1
		release_slot(slot)
	end

	if st.card_req then
		managers.menu_component:unretrieve_texture(st.card_req[1], st.card_req[2])
		st.card_req = nil
	end
end

local INFAMY_CARD = "guis/textures/pd2/inv_infamycard_bg"

local function make_infamy_card(st, card)
	local s = st.s
	local x, y, w, h = unpack(card.rect)
	local ch = h - card.label:h() - 10 * s
	local cw = ch * 29 / 43
	local panel = st.root:panel({ x = x + w / 2 - cw / 2, y = y + h - ch - 5 * s, w = cw, h = ch, layer = 4 })

	st.infamy_number = text(panel, "", math.round(12 * s), Color.black, true, 2)

	local index = managers.menu_component:request_texture(INFAMY_CARD, function(ids)
		if alive(panel) then
			panel:bitmap({ texture = ids, texture_rect = { 0, 0, 29, 43 }, w = cw, h = ch, layer = 1 })
		end
	end)

	if index then
		st.card_req = { INFAMY_CARD, index }
	end
end

local function make_card(st, root, s, x, y, w, h, label, color, mirror, boxes)
	local card = { rect = { x, y, w, h }, boxes = boxes, mirror = mirror, base = color }

	card.bg = poly(root, x, y, w, h, color, 2, mirror)
	card.label = text(root, label, math.round(15 * s), color == BLUE and PALE or LABEL)
	card.name = text(root, "", math.round(26 * s), WHITE, true)
	st.cards[#st.cards + 1] = card

	return card
end

local function layout_card(card, s)
	local x, y, w, h = unpack(card.rect)
	local pad = 26 * s

	set_text(card.name, card.name_text or "", w - pad * 2 - SLANT * h, math.round(26 * s))

	local top = y + (h - card.label:h() - card.name:h()) / 2

	if card.mirror then
		card.label:set_right(x + w - pad)
		card.name:set_right(x + w - pad)
	else
		card.label:set_left(x + pad + SLANT * h / 2)
		card.name:set_left(x + pad + SLANT * h / 2)
	end

	card.label:set_top(top)
	card.name:set_top(card.label:bottom())
end

local function button(st, root, s, str, x, cy, size, action, opts)
	opts = opts or {}

	local t = text(root, str, size, opts.color or WHITE, opts.bold)
	local b = { text = t, action = action, color = opts.color or WHITE, hover_color = opts.hover or PALE }

	if opts.pad then
		local h = t:h() + opts.pad[2] * 2
		local w = t:w() + opts.pad[1] * 2

		b.bg = poly(root, x, cy - h / 2, w, h, opts.fill or NAVY, 3)
		b.fill = opts.fill or NAVY
		t:set_center(x + w / 2, cy)
		b.rect = { x, cy - h / 2, w, h }
	else
		t:set_left(x)
		t:set_center_y(cy)
		b.rect = { t:x(), t:y(), t:w(), t:h() }
	end

	b.box = opts.box
	st.buttons[#st.buttons + 1] = b

	return b
end

function M.inv_build(inv)
	M.inv_clear(inv)

	local panel = inv._fullscreen_panel

	if not alive(panel) or not alive(inv._panel) then
		return
	end

	local full = managers.gui_data:full_scaled_size()
	local ws_panel = inv._ws:panel()
	local dx, dy = (full.w - ws_panel:w()) / 2, (full.h - ws_panel:h()) / 2
	local root = panel:panel({ name = "mr_inv", layer = 200, w = full.w, h = full.h })

	root:set_position(0, 0)

	local s = full.w / 1600
	local st = { root = root, s = s, slots = {}, cards = {}, buttons = {}, stats = {}, ox = ws_panel:world_x() - dx, oy = ws_panel:world_y() - dy }

	inv._mr_inv = st

	poly(root, 120 * s, 14 * s, 1360 * s, 60 * s, BLUE, 1)

	local back = button(st, root, s, "< BACK", 160 * s, 44 * s, math.round(22 * s), function()
		managers.menu:back(true)
	end, { pad = { 34 * s, 10 * s }, fill = NAVY, color = WHITE })

	local tx = back.rect[1] + back.rect[3] + 40 * s

	for _, tab in ipairs(TABS) do
		local selected = tab.box == nil
		local b = button(st, root, s, tab.label, tx, 44 * s, math.round(22 * s), tab.box and function()
			M.inv_open_box(inv, tab.box)
		end, {
			pad = { 34 * s, 10 * s },
			bold = selected,
			fill = selected and WHITE or NAVY,
			color = selected and DARK or WHITE
		})

		b.box = tab.box
		b.static = selected
		tx = tx + b.rect[3] + 8 * s
	end

	local mp = managers.multi_profile
	local pw, ph = 400 * s, 46 * s
	local pcx, pcy = 800 * s, 724 * s
	local px = pcx - pw / 2

	poly(root, px, pcy - ph / 2, pw, ph, NAVY, 2)

	local function relabel()
		if alive(st.profile) then
			set_text(st.profile, profile_line(), pw - 180 * s, math.round(22 * s))
			st.profile:set_center(pcx, pcy)
		end
	end

	local aw, ah = 64 * s, ph - 10 * s
	local function arrow(label, x, action)
		local b = { action = action, color = WHITE, fill = BLUE }

		b.bg = poly(root, x, pcy - ah / 2, aw, ah, BLUE, 3)
		b.text = text(root, label, math.round(26 * s), WHITE, true)
		b.text:set_center(x + aw / 2, pcy)
		b.rect = { x, pcy - ah / 2, aw, ah }
		st.buttons[#st.buttons + 1] = b

		return b
	end

	arrow("<", px + SLANT * ph / 2 + 6 * s, function()
		if shown_profile() > 1 then
			mp:previous_profile()
			relabel()
		end
	end)

	arrow(">", px + pw - SLANT * ph / 2 - 6 * s - aw, function()
		if shown_profile() < mp:profile_count() then
			mp:next_profile()
			relabel()
		end
	end)

	st.profile = text(root, "", math.round(22 * s), WHITE)
	st.relabel = relabel
	relabel()

	st.wallet = root:panel({ layer = 5 })
	st.wallet_right, st.wallet_cy = 1480 * s - SLANT * 60 * s - 30 * s, 44 * s

	local col_w, slot_h, gap = 460 * s, 92 * s, 10 * s
	local y0 = 100 * s

	for i, def in ipairs(WEAPONS) do
		make_slot(st, root, s, 24 * s, y0 + (i - 1) * (slot_h + gap), col_w, slot_h, def, false)
	end

	for i, def in ipairs(GEAR) do
		make_slot(st, root, s, 1116 * s, y0 + (i - 1) * (slot_h + gap), col_w, slot_h, def, true)
	end

	local card_h = 80 * s
	local row4 = y0 + #GEAR * (slot_h + gap) + (slot_h - card_h) / 2
	local row5 = y0 + (#GEAR + 1) * (slot_h + gap) + (slot_h - card_h) / 2

	st.skills = make_card(st, root, s, 1116 * s, row5, col_w - 160 * s, card_h, "SKILLS", BLUE, true, { "skilltree" })
	st.infamy = make_card(st, root, s, 1116 * s + col_w - 150 * s, row5, 150 * s, card_h, "INFAMY", NAVY, true, { "infamy" })
	make_infamy_card(st, st.infamy)
	st.perk = make_card(st, root, s, 1116 * s, row4, col_w, card_h, "PERK DECK", NAVY, true, { "specialization" })

	local band_x, band_y, band_w, band_h = 120 * s, 782 * s, 1360 * s, 104 * s

	poly(root, band_x, band_y, band_w, band_h, BLUE, 1)

	local ccx, ccy = band_x + (40 + 42) * s, band_y + band_h / 2

	circle(root, ccx, ccy, 42 * s, NAVY, 2)

	local ring_size = 84 * s
	local function ring(alpha, radial, mirror)
		local b = root:bitmap({
			texture = "guis/textures/pd2/blackmarket/inv_detection_meter",
			render_template = radial and "VertexColorTexturedRadial" or nil,
			blend_mode = "add",
			alpha = alpha,
			w = ring_size,
			h = ring_size,
			layer = 3
		})

		if mirror then
			b:set_texture_rect(64, 0, -64, 64)
		end

		b:set_center(ccx, ccy)

		return b
	end

	ring(0.25, false, false)
	ring(0.25, false, true)
	st.det_rings = { ring(1, true, false), ring(1, true, true) }
	st.det_rings2 = { ring(0.5, true, false), ring(0.5, true, true) }
	st.detection = text(root, "", math.round(34 * s), WHITE, true)
	st.det_label = text(root, "DETECTION", math.round(11 * s), MUTED)
	st.det_cx, st.det_cy = ccx, ccy

	local gx = ccx + 42 * s + 24 * s
	local gw = band_x + band_w - SLANT * band_h - 30 * s - gx
	local tile_w = (gw - 7 * 8 * s) / 8
	local tile_h = 72 * s

	for i, def in ipairs(STATS) do
		local x = gx + (i - 1) * (tile_w + 8 * s)
		local y = ccy - tile_h / 2

		poly(root, x, y, tile_w, tile_h, NAVY, 2)

		local l = text(root, def.label, math.round(14 * s), LABEL)
		local v = text(root, "", math.round(30 * s), WHITE, true)
		local d = text(root, "", math.round(18 * s), GREEN, true)

		l:set_left(x + 20 * s + SLANT * tile_h / 2)
		l:set_top(y + 8 * s)
		st.stats[def.id] = { value = v, delta = d, x = x + 20 * s, top = l:bottom(), w = tile_w - 40 * s }
	end

	st.legend_y = band_y - 18 * s
	st.legend_right = band_x + band_w - 10 * s

	M.inv_legend(inv)
	M.inv_refresh(inv)
end

local function legend_key(inv)
	return tostring(M.pad_active()) .. tostring(inv._data and inv._data.selected_box)
end

function M.inv_legend(inv)
	local st = inv._mr_inv

	if not st or not alive(st.root) then
		return
	end

	for i = #st.buttons, 1, -1 do
		local b = st.buttons[i]

		if b.legend then
			if alive(b.text) then
				b.text:parent():remove(b.text)
			end

			table.remove(st.buttons, i)
		end
	end

	st.legend_key = legend_key(inv)

	local s = st.s
	local legend = {}
	local loc = managers.localization
	local macros = { BTN_UPDATE = loc:btn_macro("menu_update"), BTN_BACK = loc:btn_macro("back") }

	if M.pad_active() then
		local box = inv:_get_selected_box()
		local clbks = box and box.clbks or {}

		legend[1] = { loc:to_upper_text("menu_legend_hide_all", macros) }
		legend[#legend + 1] = { loc:to_upper_text("menu_ctrl_change_profile", macros) }

		if clbks.up and clbks.down then
			legend[#legend + 1] = { loc:to_upper_text("menu_legend_switch", macros) }
		end

		if clbks.right then
			legend[#legend + 1] = { loc:to_upper_text("menu_legend_preview", macros) }
		end

		if clbks.left then
			legend[#legend + 1] = { loc:to_upper_text("menu_legend_select", macros) }
		end
	else
		legend = {
			{ "[SPACE] HIDE UI" },
			{ "[RMB] PREVIEW" },
			{ "[LMB] SELECT" }
		}
	end

	for _, tb in ipairs(inv._text_buttons or {}) do
		if tb.clbk and tb.binding and alive(tb.text) then
			table.insert(legend, 2, { upper(tb.text:text()), function()
				tb.clbk(tb)
			end, PALE })
		end
	end

	local lx = st.legend_right

	for _, item in ipairs(legend) do
		local b = button(st, st.root, s, item[1], 0, st.legend_y, math.round(18 * s), item[2], { color = item[3] or MUTED, hover = WHITE })

		b.text:set_right(lx)
		b.rect = { b.text:x(), b.text:y(), b.text:w(), b.text:h() }
		b.static = not item[2]
		b.legend = true
		lx = b.text:left() - 26 * s
	end
end

local WALLET_ICONS = {
	offshore = "guis/textures/offshore_wallet/offshore_symbol",
	cash = "guis/textures/offshore_wallet/cash_symbol",
	coins = "guis/textures/offshore_wallet/coins_symbol"
}

local function money(value, sign)
	local wallet = rawget(_G, "OffshoreWallet")

	value = math.round(value)

	if wallet and wallet.compact and value >= 1000000000 then
		return sign .. wallet.compact(value)
	end

	return managers.experience:cash_string(value, sign)
end

function M.inv_wallet(st)
	local panel = st.wallet

	if not alive(panel) then
		return
	end

	panel:clear()

	local s = st.s
	local exp = managers.experience
	local sign = exp._cash_sign or "$"
	local rank = exp:current_rank()
	local username = managers.network and managers.network.account and managers.network.account:username()
	local level = "LV " .. tostring(exp:current_level())

	if rank > 0 then
		level = level .. " [" .. tostring(exp:rank_string(rank)) .. "]"
	end

	local tiles = {
		{ { text = tostring(username or managers.blackmarket:get_preferred_character_real_name()), color = WHITE, bold = true }, { text = level, color = PALE } },
		{ { icon = "offshore" }, { text = money(managers.money:offshore(), sign) } },
		{ { icon = "cash" }, { text = money(managers.money:total(), sign) } }
	}

	if managers.custom_safehouse and managers.custom_safehouse:unlocked() then
		tiles[#tiles + 1] = { { icon = "coins" }, { text = exp:cash_string(math.floor(managers.custom_safehouse:coins()), "") } }
	end

	local size = math.round(20 * s)
	local icon_size = 20 * s
	local tile_h = 40 * s
	local pad = 18 * s + SLANT * tile_h / 2
	local x = 0

	for _, tile in ipairs(tiles) do
		local left = x
		local cx = x + pad
		local objects = {}

		for i, part in ipairs(tile) do
			if part.icon then
				local icon = panel:bitmap({ texture = WALLET_ICONS[part.icon], w = icon_size, h = icon_size, color = WHITE, layer = 2 })

				icon:set_left(cx)
				objects[#objects + 1] = icon
				cx = icon:right() + 8 * s
			else
				local t = text(panel, part.text, size, part.color or WHITE, part.bold, 2)

				t:set_left(cx - 4)
				objects[#objects + 1] = t
				cx = t:right() - 4 + 10 * s
			end
		end

		local w = cx - 10 * s + pad - left

		poly(panel, left, 0, w, tile_h, NAVY, 1)

		for _, o in ipairs(objects) do
			o:set_center_y(tile_h / 2)
		end

		x = left + w + 8 * s
	end

	panel:set_size(math.max(x - 8 * s, 1), tile_h)
	panel:set_right(st.wallet_right)
	panel:set_center_y(st.wallet_cy)
end

function M.inv_clear(inv)
	local st = inv._mr_inv

	if st then
		release_icons(st)
	end

	if st and alive(st.root) and alive(st.root:parent()) then
		st.root:parent():remove(st.root)
	end

	inv._mr_inv = nil
end

function M.inv_open_box(inv, name)
	local box = inv._boxes_by_name and inv._boxes_by_name[name]

	if box and box.clbks and box.clbks.left then
		box.clbks.left(box)
	end
end

local function place_box(inv, box, root, x, y, w, h)
	if not box or not alive(box.panel) then
		return
	end

	box.panel:set_size(w, h)
	box.panel:set_world_position(root.ox + x, root.oy + y)
end

function M.inv_link(inv)
	local boxes = inv._boxes_by_name

	local function pick(...)
		for i = 1, select("#", ...) do
			local name = select(i, ...)

			if name and boxes[name] then
				return name
			end
		end
	end

	local armor = pick("outfit_armor", "outfit_player_style")
	local dep_a = pick("deployable_primary", "deployable_secondary")

	local map = {
		crew = { down = "primary" },
		primary = { up = "crew", down = "secondary", right = "character" },
		secondary = { up = "primary", down = "throwable", right = "mask" },
		throwable = { up = "secondary", down = "melee", right = armor },
		melee = { up = "throwable", down = dep_a, right = "specialization" },
		character = { up = "crew", down = "mask", left = "primary" },
		mask = { up = "character", down = armor, left = "secondary" },
		specialization = { up = armor, down = "skilltree", left = "melee" },
		skilltree = { up = "specialization", left = dep_a, right = "infamy" },
		infamy = { up = "specialization", left = "skilltree" }
	}

	map.outfit_armor = { up = "mask", down = "specialization", left = "throwable" }
	map.deployable_primary = { up = "melee", right = "skilltree" }

	for name, links in pairs(map) do
		local box = boxes[name]

		if box then
			box.links = links
		end
	end

	for _, pair in ipairs({ { "armor", armor }, { "deployable", dep_a } }) do
		local box, target = boxes[pair[1]], pair[2] and boxes[pair[2]]

		if box and target then
			box.links = target.links
		end
	end
end

function M.inv_place(inv)
	local st = inv._mr_inv
	local boxes = inv._boxes_by_name

	if not st or not boxes or not alive(st.root) then
		return
	end

	M.inv_link(inv)

	local root = st
	local keep = { mr_inv = true }

	for name, box in pairs(boxes) do
		if alive(box.panel) then
			keep[name] = true
			box.panel:set_alpha(0)
		end
	end

	for _, tb in ipairs(inv._text_buttons or {}) do
		if alive(tb.panel) then
			tb.panel:set_position(-4000, -4000)
		end
	end

	for _, child in ipairs(inv._panel:children()) do
		local name = child:name()

		if not keep[name] then
			if name == "back_button" then
				child:set_position(-4000, -4000)
			elseif child.set_visible and child:visible() and not (inv._text_buttons and M.inv_is_text_button(inv, child)) then
				child:set_visible(false)
			end
		end
	end

	local mpi = inv._multi_profile_item and inv._multi_profile_item._panel

	if alive(mpi) then
		mpi:set_position(-4000, -4000)
	end

	if alive(inv._fullscreen_panel) then
		for _, child in ipairs(inv._fullscreen_panel:children()) do
			if child ~= st.root and child.set_visible then
				child:set_visible(false)
			end
		end
	end

	for _, box in pairs(inv._mod_boxes or {}) do
		if alive(box.panel) then
			box.panel:set_visible(false)
		end
	end

	for _, slot in ipairs(st.slots) do
		local x, y, w, h = unpack(slot.rect)
		local def = slot.def
		local parent = def.parent and boxes[def.parent]

		if parent then
			place_box(inv, parent, root, x, y, w, h)

			local a, b = boxes[def.boxes[1]], boxes[def.boxes[2]]

			if a and b then
				a.panel:set_shape(0, 0, w / 2, h)
				b.panel:set_shape(w / 2, 0, w / 2, h)
			elseif a or b then
				(a or b).panel:set_shape(0, 0, w, h)
			end
		else
			place_box(inv, boxes[def.boxes[1]], root, x, y, w, h)
		end
	end

	for _, card in ipairs(st.cards) do
		local x, y, w, h = unpack(card.rect)

		place_box(inv, boxes[card.boxes[1]], root, x, y, w, h)
	end

	place_box(inv, boxes.crew, root, -4000, -4000, 1, 1)
end

function M.inv_is_text_button(inv, child)
	for _, tb in ipairs(inv._text_buttons or {}) do
		if tb.panel == child then
			return true
		end
	end

	return false
end

function M.inv_refresh(inv)
	local st = inv._mr_inv

	if not st or not alive(st.root) then
		return
	end

	local s = st.s
	local names = loadout_names()

	for _, slot in ipairs(st.slots) do
		local def = slot.def
		local a, b = names[def.key], def.key2 and names[def.key2]

		if a and a ~= "" and b and b ~= "" then
			slot.name_text = a .. " + " .. b
		else
			slot.name_text = (a ~= nil and a ~= "") and a or b or ""
		end

		local sub = def.sub and names[def.sub] or ""

		slot.label_text = sub ~= "" and (def.label .. "  ·  " .. sub) or def.label

		local textures = {}

		for _, key in ipairs({ def.key, def.key2 }) do
			for _, path in ipairs(key and names.icons[key] or {}) do
				textures[#textures + 1] = path
			end
		end

		local sig = table.concat(textures, "|")

		slot.textures = textures
		layout_slot(slot, s)

		if sig ~= slot.sig then
			slot.sig = sig
			load_icons(st, slot)
		end
	end

	st.skills.name_text = skills_line()
	st.infamy.name_text = ""
	st.perk.name_text = perk_name()

	for _, card in ipairs(st.cards) do
		layout_card(card, s)
	end

	st.infamy.label:set_center_x(st.infamy.rect[1] + st.infamy.rect[3] / 2)
	st.infamy.label:set_top(st.infamy.rect[2] + 3 * s)

	if alive(st.infamy_number) then
		local card = st.infamy_number:parent()

		set_text(st.infamy_number, managers.experience:rank_string(managers.experience:current_rank()), card:w() - 2, math.round(12 * s))
		st.infamy_number:set_center(card:w() / 2, card:h() / 2)
	end

	if st.relabel then
		st.relabel()
	end

	M.inv_wallet(st)

	local detection = inv._player_panel and inv._player_panel:child("detection_panel")
	local det_value = alive(detection) and detection:child("detection_value")

	set_text(st.detection, alive(det_value) and det_value:text() or "", nil, math.round(34 * s))
	st.detection:set_center_x(st.det_cx)
	st.detection:set_center_y(st.det_cy - 4 * s)
	st.det_label:set_center_x(st.det_cx)
	st.det_label:set_top(st.detection:bottom() - 8 * s)

	local lerp = tweak_data.player.SUSPICION_OFFSET_LERP or 0.75
	local value, maxed = managers.blackmarket:get_suspicion_offset_of_local(lerp)
	local value2 = managers.blackmarket:get_suspicion_offset_of_local(lerp, true)

	for _, b in ipairs(st.det_rings) do
		b:set_color(Color(0.5 + value * 0.5, 1, 1))
	end

	for _, b in ipairs(st.det_rings2) do
		b:set_color(Color(0.5 + value2 * 0.5, 1, 1))
	end

	st.detection:set_color(maxed and Color(1, 1, 0.165, 0) or WHITE)

	for id, row in pairs(st.stats) do
		local src = inv._player_stats_texts and inv._player_stats_texts[id]

		if src then
			set_text(row.value, src.total:text(), row.w, math.round(30 * s))
			row.value:set_left(row.x + SLANT * 72 * s / 2)
			row.value:set_top(row.top)

			local skill = src.skill:text()

			set_text(row.delta, skill or "", nil, math.round(18 * s))
			row.delta:set_color(tostring(skill):sub(1, 1) == "-" and RED or GREEN)
			row.delta:set_left(row.value:right() + 6 * s)
			row.delta:set_bottom(row.value:bottom() - 3 * s)
			row.delta:set_visible(row.delta:right() <= row.x + row.w + 20 * s)
		end
	end

	M.inv_place(inv)
	M.inv_paint(inv)
end

local function box_owner(st, selected)
	for _, slot in ipairs(st.slots) do
		for _, name in ipairs(slot.def.boxes) do
			if name == selected then
				return slot
			end
		end
	end

	for _, card in ipairs(st.cards) do
		if card.boxes[1] == selected then
			return card
		end
	end

	for _, b in ipairs(st.buttons) do
		if b.box == selected then
			return b
		end
	end
end

local function box_enabled(inv, names)
	for _, name in ipairs(names) do
		local box = inv._boxes_by_name[name]

		if box and box.clbks and box.clbks.left then
			return true
		end
	end

	return false
end

local function paint_mark(inv, st, slot, selected)
	local def = slot.def
	local boxes = inv._boxes_by_name
	local half = slot.on and not def.single and #def.boxes == 2 and boxes[def.boxes[1]] and boxes[def.boxes[2]] and (selected == def.boxes[1] and 1 or selected == def.boxes[2] and 2)

	if not half then
		if alive(slot.mark) then
			slot.mark:set_visible(false)
		end

		return
	end

	if not alive(slot.mark) then
		slot.mark = st.root:rect({ color = DARK, layer = 5 })
	end

	local s = st.s
	local x, y, w, h = unpack(slot.rect)
	local skew = SLANT * h
	local x0, x1 = x + (slot.mirror and skew or 0), x + w - (slot.mirror and 0 or skew)
	local mid = (x0 + x1) / 2
	local gap, pad = 8 * s, 24 * s
	local a, b = x0 + pad, mid - gap

	if half == 2 then
		a, b = mid + gap, x1 - pad
	end

	slot.mark:set_shape(a, y + h - 12 * s, b - a, 4 * s)
	slot.mark:set_visible(true)
end

function M.inv_paint(inv)
	local st = inv._mr_inv

	if not st or not alive(st.root) then
		return
	end

	local selected = inv._data and inv._data.selected_box
	local owner = box_owner(st, selected)

	for _, slot in ipairs(st.slots) do
		local on = owner == slot
		local enabled = box_enabled(inv, slot.def.boxes)

		slot.on = on
		paint_mark(inv, st, slot, selected)

		slot.bg:set_color(on and WHITE or NAVY)
		slot.label:set_color(on and LABEL_ON or LABEL)
		slot.name:set_color(not enabled and DIM or on and DARK or WHITE)

		for _, bitmap in ipairs(slot.bitmaps or {}) do
			if alive(bitmap) then
				bitmap:set_color(on and DARK or WHITE)
			end
		end
	end

	for _, card in ipairs(st.cards) do
		local on = owner == card
		local enabled = box_enabled(inv, card.boxes)

		card.bg:set_color(on and WHITE or card.base)
		card.label:set_color(on and LABEL_ON or card.base == BLUE and PALE or LABEL)
		card.name:set_color(not enabled and DIM or on and DARK or WHITE)
	end

	for _, b in ipairs(st.buttons) do
		if not b.static then
			local on = b.hover or owner == b

			if b.bg then
				b.bg:set_color(on and WHITE or b.fill)
				b.text:set_color(on and DARK or b.color)
			else
				b.text:set_color(on and b.hover_color or b.color)
			end
		end
	end
end

local function hit(st, x, y)
	for _, b in ipairs(st.buttons) do
		local r = b.rect

		if b.action and x >= r[1] and x <= r[1] + r[3] and y >= r[2] and y <= r[2] + r[4] then
			return b
		end
	end
end

local function guard(fn, ...)
	local ok, err = coroutine.resume(coroutine.create(fn), ...)

	if not ok and log then
		log("[MenuRedesign] inventory: " .. tostring(err))
	end
end

local mouse_moved = PlayerInventoryGui.mouse_moved

function PlayerInventoryGui:mouse_moved(o, x, y)
	local used, pointer = mouse_moved(self, o, x, y)
	local st = self._mr_inv

	if st and alive(st.root) and st.root:visible() and self._enabled and self._panel:visible() then
		local lx, ly = x - st.ox, y - st.oy
		local over = hit(st, lx, ly)

		if over ~= st.hover then
			if st.hover then
				st.hover.hover = false
			end

			st.hover = over

			if over then
				over.hover = true
				managers.menu_component:post_event("highlight")
			end

			guard(M.inv_paint, self)
		end

		if over then
			return true, "link"
		end
	end

	return used, pointer
end

local mouse_pressed = PlayerInventoryGui.mouse_pressed

function PlayerInventoryGui:mouse_pressed(button, x, y)
	local st = self._mr_inv

	if st and alive(st.root) and button == Idstring("0") and self._enabled and self._panel:visible() then
		local over = hit(st, x - st.ox, y - st.oy)

		if over then
			managers.menu_component:post_event("menu_enter")
			over.action()

			return true
		end
	end

	return mouse_pressed(self, button, x, y)
end

local function styled()
	return M.enabled() and M.style() == 1
end

Hooks:PostHook(PlayerInventoryGui, "init", "MenuRedesign_inv_init", function(self)
	if styled() then
		guard(M.inv_build, self)
	end
end)

Hooks:PreHook(PlayerInventoryGui, "close", "MenuRedesign_inv_close", function(self)
	if self._mr_inv then
		guard(M.inv_clear, self)
	end
end)

Hooks:PostHook(PlayerInventoryGui, "_update_loadout_boxes", "MenuRedesign_inv_loadout", function(self)
	if self._mr_inv then
		guard(M.inv_refresh, self)
	end
end)

Hooks:PostHook(PlayerInventoryGui, "_update_mod_boxes", "MenuRedesign_inv_mods", function(self)
	if self._mr_inv then
		guard(M.inv_place, self)
	end
end)

Hooks:PostHook(PlayerInventoryGui, "_update_specialization_box", "MenuRedesign_inv_spec", function(self)
	if self._mr_inv then
		guard(M.inv_refresh, self)
	end
end)

Hooks:PostHook(PlayerInventoryGui, "_set_selected_box", "MenuRedesign_inv_select", function(self)
	if self._mr_inv then
		guard(M.inv_paint, self)
	end
end)

Hooks:PostHook(PlayerInventoryGui, "update_box", "MenuRedesign_inv_update_box", function(self, box, params, skip_update_other)
	if self._mr_inv then
		-- LB/RB and similar only call update_box; bulk updates pass skip and refresh once at the end
		guard(skip_update_other and M.inv_place or M.inv_refresh, self)
	end
end)

function M.inv_tick(inv)
	if not styled() then
		if inv._mr_inv then
			M.inv_clear(inv)
		end

		return
	end

	if not inv._mr_inv or not alive(inv._mr_inv.root) then
		guard(M.inv_build, inv)
	end

	local st = inv._mr_inv
	local shown = shown_profile()

	if st and st.relabel and st.shown ~= shown then
		st.shown = shown
		guard(st.relabel)
	end

	if st and st.legend_key ~= legend_key(inv) then
		guard(M.inv_legend, inv)
	end
end

local CAMERA_SHIFT = 24

function M.inv_center_camera()
	local scene = managers.menu_scene
	local templates = scene and scene._scene_templates
	local inventory = templates and templates.inventory

	if inventory and inventory.target_pos and not inventory.mr_centered and scene._camera_start_rot then
		inventory.mr_centered = true
		inventory.target_pos = inventory.target_pos - scene._camera_start_rot:x() * CAMERA_SHIFT
	end
end

M.inv_center_camera()

if rawget(_G, "MenuSceneManager") then
	Hooks:PostHook(MenuSceneManager, "_set_up_templates", "MenuRedesign_inv_camera", function()
		M.inv_center_camera()
	end)
end

local special_btn_pressed = PlayerInventoryGui.special_btn_pressed
local PROFILE_LIST = Idstring("menu_preview_item")

function PlayerInventoryGui:special_btn_pressed(button, ...)
	if self._mr_inv and button == PROFILE_LIST then
		return
	end

	return special_btn_pressed(self, button, ...)
end
